#!/bin/bash
set -euo pipefail

dnf install -y httpd php8.3 php8.3-fpm php8.3-mysqlnd awscli-2

install -d -m 0750 -o root -g apache /etc/minipro2
curl --fail --silent --show-error --retry 5 \
  https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem \
  -o /etc/minipro2/rds-ca.pem
chmod 0644 /etc/minipro2/rds-ca.pem

cat > /etc/minipro2/database.json <<'DB_CONFIG'
${config}
DB_CONFIG
chown root:apache /etc/minipro2/database.json
chmod 0640 /etc/minipro2/database.json

cat > /var/www/html/index.php <<'PHP_SOURCE'
${php}
PHP_SOURCE

printf 'OK\n' > /var/www/html/healthz
restorecon -RF /var/www/html
systemctl enable --now php-fpm httpd