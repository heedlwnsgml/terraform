#!/bin/bash

dnf install -y httpd mod_ssl
echo WEB >> /var/www/html/index.html

systemctl enable --now httpd