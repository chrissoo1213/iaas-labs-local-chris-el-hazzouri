#!/usr/bin/env bash
# Install Nginx and host firewall rules on web. Run inside web.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }
ip -4 addr show | grep -Fq '10.10.1.10/24' || { echo "Expected 10.10.1.10/24; apply Netplan first." >&2; exit 1; }
ping -c 1 -W 3 10.10.1.1 >/dev/null || { echo "Gateway 10.10.1.1 is unreachable." >&2; exit 1; }
apt-get update
apt-get install -y nginx postgresql-client curl ufw
cat > /var/www/html/index.html <<'HTML'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>IaaS Lab Web</title></head>
<body><h1>Lab 1 — DMZ web server</h1><p>Nginx is running on 10.10.1.10.</p></body></html>
HTML
systemctl enable --now nginx
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow from 10.10.1.1 to any port 22 proto tcp comment 'SSH from bastion'
ufw allow 80/tcp comment 'HTTP published through gateway'
ufw allow from 192.168.56.0/24 to any port 22 proto tcp comment 'TEMPORARY provisioning access'
ufw --force enable
ufw status numbered
