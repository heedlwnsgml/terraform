#!/bin/bash
dnf install -y httpd
echo "my ASG + LB" > /var/www/html/index.html
systemctl enable --now httpd