#!/usr/bin/env bash
# Set hostname, regenerate clone identity, and apply role Netplan. Run from VM console.
set -euo pipefail
ROLE="${1:-}"
case "$ROLE" in gw|web|db) ;; *) echo "Usage: sudo bash $0 <gw|web|db>" >&2; exit 1;; esac
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/$ROLE.yaml"
[ -f "$SRC" ] || { echo "Missing $SRC" >&2; exit 1; }
echo "Detected interfaces:"
ip -br link
for nic in $(grep -oE 'enp[0-9]+s[0-9]+' "$SRC" | sort -u); do
  ip link show "$nic" >/dev/null 2>&1 || { echo "Interface $nic not found; edit $SRC to match this guest." >&2; exit 1; }
done
hostnamectl set-hostname "$ROLE"
if grep -q '^127\.0\.1\.1' /etc/hosts; then sed -i "s/^127\.0\.1\.1.*/127.0.1.1 $ROLE/" /etc/hosts; else echo "127.0.1.1 $ROLE" >> /etc/hosts; fi
if [ ! -f /var/lib/lab1-identity-reset ]; then
  rm -f /etc/machine-id /var/lib/dbus/machine-id
  systemd-machine-id-setup
  rm -f /etc/ssh/ssh_host_*
  ssh-keygen -A
  touch /var/lib/lab1-identity-reset
fi
mkdir -p /etc/cloud/cloud.cfg.d
echo 'network: {config: disabled}' > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
if [ -f /etc/netplan/50-cloud-init.yaml ]; then
  mkdir -p /root/netplan-backup
  mv /etc/netplan/50-cloud-init.yaml /root/netplan-backup/
fi
install -m 600 -o root -g root "$SRC" /etc/netplan/50-lab.yaml
netplan generate
netplan try
echo "Press Enter in the netplan prompt to keep the configuration. Then inspect:"
ip -br addr
ip route
echo "Reboot to complete clone identity changes: sudo reboot"
