#!/usr/bin/env bash
# Verify 4 permitted and 4 prohibited paths. Run on host after Part D cleanup.
set -uo pipefail
GW_HOSTONLY_IP="${GW_HOSTONLY_IP:-192.168.56.10}"
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new)
PASS_N=0; FAIL_N=0; WARN_N=0
ok() { echo "[PASS] $*"; PASS_N=$((PASS_N+1)); }
bad() { echo "[FAIL] $*"; FAIL_N=$((FAIL_N+1)); }
warn() { echo "[WARN] $*"; WARN_N=$((WARN_N+1)); }
allowed() {
  local label="$1"; shift
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "ALLOWED $label"; else bad "ALLOWED $label: $(echo "$out" | tail -n1)"; fi
}
blocked() {
  local label="$1"; shift
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then bad "BLOCKED $label unexpectedly succeeded"
  elif echo "$out" | grep -qiE 'timed out|timeout|operation timed out'; then ok "BLOCKED $label (timeout)"
  else warn "BLOCKED $label failed but not by timeout: $(echo "$out" | tail -n1)"; fi
}
echo "== Lab 1 verification: $(date '+%Y-%m-%d %H:%M:%S') =="
if ssh "${SSH_OPTS[@]}" lab-gw true >/dev/null 2>&1; then ok "SSH to gw"; else bad "Cannot reach lab-gw; check VM state, SSH config and key"; exit 1; fi
allowed 'host -> web:80 via DNAT' curl -sS -m 6 -o /dev/null -f "http://$GW_HOSTONLY_IP/"
allowed 'host -> web SSH via bastion' ssh "${SSH_OPTS[@]}" lab-web true
allowed 'web -> db:5432' ssh "${SSH_OPTS[@]}" lab-web 'nc -vz -w 3 10.10.2.10 5432'
allowed 'db -> Internet through gw' ssh "${SSH_OPTS[@]}" lab-db 'curl -sS -m 8 -o /dev/null -f https://example.com'
blocked 'host -> db:22 directly' ssh -F /dev/null -o BatchMode=yes -o ConnectTimeout=5 ubuntu@10.10.2.10 true
blocked 'web -> db:22' ssh "${SSH_OPTS[@]}" lab-web 'nc -vz -w 3 10.10.2.10 22'
blocked 'gw -> db:5432' ssh "${SSH_OPTS[@]}" lab-gw 'nc -vz -w 3 10.10.2.10 5432'
blocked 'db -> web:80' ssh "${SSH_OPTS[@]}" lab-db 'nc -vz -w 3 10.10.1.10 80'
echo "Result: $PASS_N passed, $FAIL_N failed, $WARN_N warning(s)"
[ "$FAIL_N" -eq 0 ]
