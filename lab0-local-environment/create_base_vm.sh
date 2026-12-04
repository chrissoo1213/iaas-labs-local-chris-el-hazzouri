#!/usr/bin/env bash
# Create ubuntu-base with NAT + host-only networking. Does not start the VM.
set -euo pipefail

VM_NAME="${VM_NAME:-ubuntu-base}"
CPUS="${CPUS:-2}"
RAM_MB="${RAM_MB:-2048}"
DISK_MB="${DISK_MB:-20480}"
SSH_HOST_PORT="${SSH_HOST_PORT:-2222}"
HOSTONLY_IP="${HOSTONLY_IP:-192.168.56.1}"
ISO="${ISO:-}"

fail() { echo "ERROR: $*" >&2; exit 1; }
command -v VBoxManage >/dev/null 2>&1 || fail "VBoxManage is not in PATH. Install VirtualBox first."
[ -n "$ISO" ] && [ -f "$ISO" ] || fail "Set ISO=/path/to/Ubuntu-Server.iso"
VBoxManage list vms | grep -Fq '"'"$VM_NAME"'"' && fail "VM '$VM_NAME' already exists."

HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '')"
if [ -z "$HOSTONLY_IF" ]; then
  VBoxManage hostonlyif create >/dev/null
  HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '')"
fi
[ -n "$HOSTONLY_IF" ] || fail "Could not create a host-only interface. Configure it in VirtualBox Network Manager."
VBoxManage hostonlyif ipconfig "$HOSTONLY_IF" --ip "$HOSTONLY_IP" --netmask 255.255.255.0

VBoxManage createvm --name "$VM_NAME" --ostype Ubuntu_64 --register >/dev/null
VBoxManage modifyvm "$VM_NAME" --memory "$RAM_MB" --cpus "$CPUS" --vram 16 \
  --ioapic on --rtcuseutc on --boot1 dvd --boot2 disk --boot3 none --boot4 none \
  --nic1 nat --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF"
VBoxManage modifyvm "$VM_NAME" --natpf1 "ssh,tcp,127.0.0.1,${SSH_HOST_PORT},,22"

CFG="$(VBoxManage showvminfo "$VM_NAME" --machinereadable | sed -n 's/^CfgFile="\(.*\)"//p' | tr -d '')"
VM_DIR="$(dirname "$CFG")"
DISK="$VM_DIR/$VM_NAME.vdi"
VBoxManage createmedium disk --filename "$DISK" --size "$DISK_MB" --format VDI --variant Standard >/dev/null
VBoxManage storagectl "$VM_NAME" --name SATA --add sata --controller IntelAhci --portcount 2
VBoxManage storageattach "$VM_NAME" --storagectl SATA --port 0 --device 0 --type hdd --medium "$DISK"
VBoxManage storageattach "$VM_NAME" --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$ISO"

echo "Created $VM_NAME. Host-only interface: $HOSTONLY_IF. Start it in VirtualBox to install Ubuntu Server."
echo "After installation, SSH via: ssh -p $SSH_HOST_PORT ubuntu@127.0.0.1"
