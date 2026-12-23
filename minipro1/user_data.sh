#!/bin/bash
# docker 설치
sudo dnf install -y docker
sudo systemctl enable --now docker

# web 설치
sudo dnf install -y httpd mod_ssl
echo "myDevEC2" | sudo tee -a /var/www/html/index.html
sudo systemctl enable --now httpd