#!/usr/bin/env bash
# Install PostgreSQL and restrict it to web. Run inside db. Prompts securely for password.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }
DB_USER="${DB_USER:-labuser}"
DB_NAME="${DB_NAME:-labdb}"
DB_IP="10.10.2.10"
WEB_IP="10.10.1.10"
GW_IP="10.10.2.1"
ip -4 addr show | grep -Fq "$DB_IP/24" || { echo "Expected $DB_IP/24; apply Netplan first." >&2; exit 1; }
ping -c 1 -W 3 "$GW_IP" >/dev/null || { echo "Gateway $GW_IP is unreachable." >&2; exit 1; }
read -r -s -p "Set PostgreSQL password for ${DB_USER}: " DB_PASSWORD; echo
[ "${#DB_PASSWORD}" -ge 12 ] || { echo "Use at least 12 characters." >&2; exit 1; }
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y postgresql ufw
PGVER="$(ls /etc/postgresql | sort -V | tail -n1)"
PGCONF="/etc/postgresql/$PGVER/main"
mkdir -p "$PGCONF/conf.d"
printf "listen_addresses = 'localhost,%s'\n" "$DB_IP" > "$PGCONF/conf.d/lab1-network.conf"
HBA_LINE="host    $DB_NAME    $DB_USER    $WEB_IP/32    scram-sha-256"
grep -Fqx "$HBA_LINE" "$PGCONF/pg_hba.conf" || echo "$HBA_LINE" >> "$PGCONF/pg_hba.conf"
systemctl restart postgresql
# The password is supplied through psql's stdin variable mechanism; it is not put in the shell history.
if sudo -u postgres psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'" | grep -q 1; then
  sudo -u postgres psql -v ON_ERROR_STOP=1 --set=dbpw="$DB_PASSWORD" -c "ALTER ROLE $DB_USER WITH LOGIN PASSWORD :'dbpw';"
else
  sudo -u postgres psql -v ON_ERROR_STOP=1 --set=dbpw="$DB_PASSWORD" -c "CREATE ROLE $DB_USER WITH LOGIN PASSWORD :'dbpw';"
fi
if ! sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" | grep -q 1; then
  sudo -u postgres createdb -O "$DB_USER" "$DB_NAME"
fi
unset DB_PASSWORD
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow from "$GW_IP" to any port 22 proto tcp comment 'SSH from bastion'
ufw allow from "$WEB_IP" to any port 5432 proto tcp comment 'PostgreSQL from web only'
ufw allow from 192.168.56.0/24 to any port 22 proto tcp comment 'TEMPORARY provisioning access'
ufw --force enable
ufw status numbered
ss -tlnp | grep -E '5432|State' || true
