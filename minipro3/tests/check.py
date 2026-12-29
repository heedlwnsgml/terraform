"""배포된 실습 환경의 정상 HTTP 요청과 읽기 전용 AWS 조회만 사용한다."""
import json
import sys
import subprocess
import time
from urllib.request import urlopen

def run(*args):
    result = subprocess.run(args, capture_output=True, text=True, check=True)
    return json.loads(result.stdout)

def aws(region, *args):
    return run("aws", *args, "--region", region, "--output", "json",
               "--no-cli-pager")

def check(label, passed):
    print(("[ OK ] " if passed else "[ FAIL ] ") + label)
    if not passed:
        raise SystemExit(1)

def performance(url):
    from concurrent.futures import ThreadPoolExecutor

    def fetch(index):
        start = time.monotonic()

        try:
            with urlopen(url + "/healthz", timeout=10) as r:
                status = r.status
                body = r.read()

                if status != 200 or body != b"ok":
                    raise RuntimeError(
                        f"HTTP {status}, body={body!r}"
                    )

            elapsed = (time.monotonic() - start) * 1000

            print(
                f"[ OK ] Request {index:02d} "
                f"| HTTP 200 | {elapsed:.2f} ms"
            )

            return elapsed

        except Exception as exc:
            elapsed = (time.monotonic() - start) * 1000

            print(
                f"[ FAIL ] Request {index:02d} "
                f"| {elapsed:.2f} ms "
                f"| {type(exc).__name__}: {exc}"
            )

            return None

        finally:
            time.sleep(0.3)

    all_passed = True

    for workers in (1, 4):
        print("=" * 55)
        print(f"Performance Test | Workers: {workers}")
        print(f"URL: {url}/healthz")
        print("=" * 55)

        with ThreadPoolExecutor(max_workers=workers) as pool:
            results = list(pool.map(fetch, range(1, 21)))

        times = [t for t in results if t is not None]

        success = len(times)
        failed = 20 - success

        print("-" * 55)
        print(f"Total Requests : 20")
        print(f"Success        : {success}")
        print(f"Failed         : {failed}")
        print(f"Success Rate   : {success / 20 * 100:.1f}%")

        if times:
            times.sort()

            average = sum(times) / success
            p95 = times[(95 * success + 99) // 100 - 1]

            print(f"Minimum        : {min(times):.2f} ms")
            print(f"Maximum        : {max(times):.2f} ms")
            print(f"Average        : {average:.2f} ms")
            print(f"P95            : {p95:.2f} ms")

            passed = success == 20 and p95 <= 1000
        else:
            passed = False

        if passed:
            print("[ OK ] Performance Test 성공")
        else:
            print("[ FAIL ] Performance Test 실패")
            all_passed = False

        print("=" * 55)

    if not all_passed:
        sys.exit(1)

def security(a):
    from functools import partial
    query = partial(aws, a["region"])
    s = a["service"]
    groups = query("ec2", "describe-security-groups", "--group-ids",
                 a["alb_sg"], a["web_sg"])["SecurityGroups"]
    def only(group, port, source, key, value):
        rules = next(g for g in groups if g["GroupId"] == group)["IpPermissions"]
        if len(rules) != 1:
            return False
        rule = rules[0]
        keys = ["UserIdGroupPairs", "IpRanges", "Ipv6Ranges", "PrefixListIds"]
        return (rule["IpProtocol"] == "tcp"
                and rule["FromPort"] == rule["ToPort"] == port
                and sum(len(rule[k]) for k in keys) == 1
                and bool(rule[source]) and rule[source][0][key] == value)

        # ALB 보안 그룹 복수 공인 IP 검사
    alb_rules = next(
        g for g in groups
        if g["GroupId"] == a["alb_sg"]
    )["IpPermissions"]

    expected_cidrs = set(a["cidrs"])
    actual_cidrs = set()

    valid = bool(expected_cidrs)

    for rule in alb_rules:
        if (
            rule["IpProtocol"] != "tcp"
            or rule.get("FromPort") != 80
            or rule.get("ToPort") != 80
            or rule.get("Ipv6Ranges")
            or rule.get("UserIdGroupPairs")
            or rule.get("PrefixListIds")
        ):
            valid = False

        for item in rule.get("IpRanges", []):
            actual_cidrs.add(item["CidrIp"])

    check(
        "ALB multiple /32",
        valid
        and actual_cidrs == expected_cidrs
        and all(c.endswith("/32") for c in actual_cidrs)
    )

    check("ECS from ALB", only(a["web_sg"], 8080, "UserIdGroupPairs",
                               "GroupId", a["alb_sg"]))
    b = query("s3api", "get-public-access-block", "--bucket", a["bucket"])
    flags = b["PublicAccessBlockConfiguration"]
    check("S3 public block", len(flags) == 4 and all(flags.values()))
    svc = query("ecs", "describe-services", "--cluster", s["cluster"],
              "--services", s["service"])["services"][0]
    check("ECS steady", svc["runningCount"] == svc["desiredCount"] == 1
          and svc["deployments"][0]["rolloutState"] == "COMPLETED"
          and len(svc["deployments"]) == 1)
    task = query("ecs", "describe-task-definition", "--task-definition",
               svc["taskDefinition"])["taskDefinition"]
    c = task["containerDefinitions"][0]
    check("non-root + read-only", c["user"] == "10001:10001"
          and c["readonlyRootFilesystem"] and not c.get("privileged")
          and "ALL" in c["linuxParameters"]["capabilities"]["drop"]
          and not task.get("taskRoleArn"))
    repo = query("ecr", "describe-repositories", "--repository-names",
               a["repo"])["repositories"][0]
    check("ECR immutable", repo["imageTagMutability"] == "IMMUTABLE")
    tasks = query("ecs", "list-tasks", "--cluster", s["cluster"],
                "--service-name", s["service"])["taskArns"]
    check("one running task", len(tasks) == 1)
    live = query("ecs", "describe-tasks", "--cluster", s["cluster"],
               "--tasks", tasks[0])["tasks"][0]
    digest = live["containers"][0]["imageDigest"]
    scan = query("ecr", "describe-image-scan-findings", "--repository-name",
               a["repo"], "--image-id", "imageDigest=" + digest)
    check("scan complete", scan["imageScanStatus"]["status"] == "COMPLETE")
    counts = scan["imageScanFindings"].get("findingSeverityCounts") or {}
    check("HIGH + CRITICAL = 0", not any(counts.get(k, 0)
                                        for k in ["HIGH", "CRITICAL"]))

if __name__ == "__main__":
    try:
        a = run("terraform", "output", "-json", "audit")
        if sys.argv[1:] == ["perf"]:
            performance(a["service"]["url"])
        elif sys.argv[1:] == ["security"]:
            security(a)
        else:
            sys.exit("python3 tests/check.py perf|security")
    except Exception as exc:
        print("[ FAIL ]", type(exc).__name__, str(exc))
        sys.exit(1)
