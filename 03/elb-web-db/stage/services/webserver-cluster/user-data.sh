#!/bin/bash

dnf install -y httpd

sed -i "s/^Listen 80$/Listen ${server_port}/" /etc/httpd/conf/httpd.conf

cat > /var/www/html/index.html <<EOF
<h1>Hello, World</h1>
<p>DB address: ${db_address}</p>
<p>DB port: ${db_port}</p>
EOF

systemctl enable --now httpd