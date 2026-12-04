#!/usr/bin/env bash
# First configuration of the Ubuntu Server base VM.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash $0 [hostname]" >&2; exit 1; }
NEW_HOSTNAME="${1:-ubuntu-base}"
TZ_NAME="${TZ_NAME:-Europe/Paris}"
export DEBIAN_FRONTEND=noninteractive

hostnamectl set-hostname "$NEW_HOSTNAME"
if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1 $NEW_HOSTNAME/" /etc/hosts
else
  echo "127.0.1.1 $NEW_HOSTNAME" >> /etc/hosts
fi
timedatectl set-timezone "$TZ_NAME"
apt-get update
apt-get -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" full-upgrade
apt-get install -y curl wget git vim nano htop tree net-tools dnsutils unattended-upgrades
apt-get -y autoremove
systemctl enable --now ssh 2>/dev/null || systemctl enable --now ssh.socket 2>/dev/null || true
systemctl enable --now unattended-upgrades

echo "Hostname: $(hostname)"
echo "Timezone: $(timedatectl show -p Timezone --value)"
ip -br addr
[ ! -f /var/run/reboot-required ] || echo "Reboot recommended: sudo reboot"
