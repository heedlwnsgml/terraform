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
    def fetch(_):
        t = time.monotonic()
        with urlopen(url + "/healthz", timeout=4) as r:
            if r.status != 200 or r.read() != b"ok":
                raise RuntimeError("healthz")
        elapsed = 1000 * (time.monotonic() - t)
        time.sleep(0.3)
        return elapsed
    for workers in (1, 4):
        with ThreadPoolExecutor(workers) as pool:
            times = list(pool.map(fetch, range(20)))
        p95 = sorted(times)[18]
        print(f"workers={workers} mean={sum(times)/20:.1f}ms p95={p95:.1f}ms")
        check("HTTP 20/20, p95 <= 1000 ms", p95 <= 1000)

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

    check("ALB /32", only(a["alb_sg"], 80, "IpRanges", "CidrIp", a["cidr"]))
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
        print("[ FAIL ]", type(exc).__name__, "verify status and permissions")
        sys.exit(1)
