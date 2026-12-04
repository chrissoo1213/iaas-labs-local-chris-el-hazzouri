#!/usr/bin/env bash
# Disable SSH password authentication only after confirming a public key exists.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash $0" >&2; exit 1; }
TARGET_USER="${SUDO_USER:-ubuntu}"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
AUTH_KEYS="$HOME_DIR/.ssh/authorized_keys"
DROPIN="/etc/ssh/sshd_config.d/00-lab-hardening.conf"

[ -s "$AUTH_KEYS" ] && grep -qE '^(ssh-|ecdsa-|sk-)' "$AUTH_KEYS" || {
  echo "No public key found in $AUTH_KEYS. Install one with ssh-copy-id first." >&2; exit 1;
}
mkdir -p /etc/ssh/sshd_config.d
[ ! -f "$DROPIN" ] || cp "$DROPIN" "$DROPIN.bak"
cat > "$DROPIN" <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
CONF
chmod 644 "$DROPIN"
if ! sshd -t; then
  [ ! -f "$DROPIN.bak" ] || mv "$DROPIN.bak" "$DROPIN"
  [ -f "$DROPIN.bak" ] || rm -f "$DROPIN"
  echo "Invalid sshd configuration; change rolled back." >&2
  exit 1
fi
systemctl reload ssh 2>/dev/null || systemctl restart ssh
sshd -T | grep -E '^(passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|permitrootlogin|maxauthtries) '
echo "Keep this session open. Test a new key-authenticated SSH session before disconnecting."
