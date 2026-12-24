#!/bin/bash
dnf install -y httpd
echo WEB >> /var/www/html/index.html
systemctl enable --now httpd
