#!/usr/bin/env bash
# Configure gw as IPv4 router + nftables firewall. Run inside gw.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
for nic in enp0s3 enp0s8 enp0s9 enp0s10; do
  ip link show "$nic" >/dev/null 2>&1 || { echo "Missing $nic; inspect ip -br link and update nftables.conf." >&2; exit 1; }
done
apt-get update
apt-get install -y nftables conntrack
if command -v ufw >/dev/null 2>&1; then ufw disable || true; fi
echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/99-lab-router.conf
sysctl --system >/dev/null
[ -f /etc/nftables.conf ] && cp -n /etc/nftables.conf /etc/nftables.conf.lab-backup || true
install -m 644 "$HERE/nftables.conf" /etc/nftables.conf
nft -c -f /etc/nftables.conf
nft -f /etc/nftables.conf
systemctl enable --now nftables
sysctl -n net.ipv4.ip_forward
nft list ruleset
