#!/usr/bin/env bash
# Create linked clones gw/web/db and attach the lab networks. Run on host.
set -euo pipefail
BASE="${BASE:-ubuntu-base}"
SNAP="${SNAP:-clean-install}"
RAM_MB="${RAM_MB:-1024}"
CPUS="${CPUS:-1}"
fail() { echo "ERROR: $*" >&2; exit 1; }
command -v VBoxManage >/dev/null 2>&1 || fail "VBoxManage not found."
VBoxManage list vms | grep -Fq '"'"$BASE"'"' || fail "Base VM '$BASE' not found; complete Lab 0 first."
STATE="$(VBoxManage showvminfo "$BASE" --machinereadable | sed -n 's/^VMState="\(.*\)"//p' | tr -d '')"
[ "$STATE" = poweroff ] || [ "$STATE" = aborted ] || fail "Power off $BASE before cloning (current state: $STATE)."
for vm in gw web db; do
  if VBoxManage list vms | grep -Fq '"'"$vm"'"'; then fail "VM '$vm' already exists. Remove it or choose another name."; fi
done
HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '')"
[ -n "$HOSTONLY_IF" ] || fail "No host-only interface. Create one in VirtualBox Network Manager."
if ! VBoxManage snapshot "$BASE" list 2>/dev/null | grep -Fq "Name: $SNAP"; then
  VBoxManage snapshot "$BASE" take "$SNAP" --description "Clean base for local IaaS Lab 1"
fi
for vm in gw web db; do
  VBoxManage clonevm "$BASE" --snapshot "$SNAP" --options link --name "$vm" --register >/dev/null
  VBoxManage modifyvm "$vm" --memory "$RAM_MB" --cpus "$CPUS" --macaddress1 auto --macaddress2 auto
  VBoxManage modifyvm "$vm" --natpf1 delete ssh 2>/dev/null || true
done
VBoxManage modifyvm gw --nic1 nat --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF" \
  --nic3 intnet --intnet3 lab-dmz --nic4 intnet --intnet4 lab-back
VBoxManage modifyvm web --nic1 intnet --intnet1 lab-dmz --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF"
VBoxManage modifyvm db --nic1 intnet --intnet1 lab-back --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF"
for vm in gw web db; do
  echo "--- $vm ---"
  VBoxManage showvminfo "$vm" --machinereadable | grep -E '^(nic[1-4]|intnet[1-4]|hostonlyadapter[1-4])=' || true
done
echo "Created gw, web and db. Start/configure one VM at a time; see README.md."
