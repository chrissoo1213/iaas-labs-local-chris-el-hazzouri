#!/usr/bin/env bash
# Power off lab VMs, or delete them with --delete after confirmation.
set -uo pipefail
MODE="${1:-}"
command -v VBoxManage >/dev/null 2>&1 || { echo "VBoxManage not found." >&2; exit 1; }
VMS=(gw web db)
for vm in "${VMS[@]}"; do
  if VBoxManage list runningvms | grep -Fq '"'"$vm"'"'; then
    VBoxManage controlvm "$vm" acpipowerbutton || true
  fi
done
for _ in $(seq 1 30); do
  running=0
  for vm in "${VMS[@]}"; do VBoxManage list runningvms | grep -Fq '"'"$vm"'"' && running=1 || true; done
  [ "$running" -eq 1 ] || break
  sleep 2
done
for vm in "${VMS[@]}"; do
  if VBoxManage list runningvms | grep -Fq '"'"$vm"'"'; then
    echo "$vm did not shut down cleanly; forcing power off."
    VBoxManage controlvm "$vm" poweroff || true
  fi
done
if [ "$MODE" = "--delete" ]; then
  read -r -p "This permanently deletes gw, web and db including their disks. Type YES: " answer
  [ "$answer" = YES ] || { echo "Cancelled."; exit 0; }
  for vm in "${VMS[@]}"; do
    VBoxManage list vms | grep -Fq '"'"$vm"'"' && VBoxManage unregistervm "$vm" --delete || true
  done
else
  echo "Lab VMs are powered off (not deleted). Use --delete to remove them."
fi
