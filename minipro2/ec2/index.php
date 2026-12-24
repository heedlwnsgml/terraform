<?php
declare(strict_types=1);

header('Content-Type: text/plain; charset=utf-8');
header('Cache-Control: no-store');

try {
    $config = json_decode(
        file_get_contents('/etc/minipro2/database.json'),
        true,
        512,
        JSON_THROW_ON_ERROR
    );

    $region = explode(':', $config['secret_arn'], 6)[3];
    $command = 'AWS_PAGER="" /usr/bin/aws secretsmanager get-secret-value'
        . ' --no-cli-pager --cli-connect-timeout 3 --cli-read-timeout 5'
        . ' --region ' . escapeshellarg($region)
        . ' --secret-id ' . escapeshellarg($config['secret_arn'])
        . ' --query SecretString --output text';

    exec($command, $lines, $exitCode);
    if ($exitCode !== 0) {
        throw new RuntimeException('Unable to retrieve database credentials');
    }

    $secret = json_decode(implode("\n", $lines), true, 512, JSON_THROW_ON_ERROR);
    mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
    $connection = mysqli_init();
    $connection->options(MYSQLI_OPT_CONNECT_TIMEOUT, 5);
    $connection->options(MYSQLI_OPT_SSL_VERIFY_SERVER_CERT, true);
    $connection->ssl_set(null, null, '/etc/minipro2/rds-ca.pem', null, null);
    $connection->real_connect(
        $config['host'],
        $secret['username'],
        $secret['password'],
        $config['database'],
        $config['port'],
        null,
        MYSQLI_CLIENT_SSL
    );

    $connection->query('SELECT 1');
    $connection->close();

    echo "WEB/WAS OK\n";
    echo 'Web host: ' . gethostname() . "\n";
    echo "Aurora MySQL TLS connection OK\n";
} catch (Throwable $error) {
    error_log('Mini Project 2 database check failed: ' . get_class($error));
    http_response_code(503);
    echo "Database connection unavailable\n";
}