# Lab 0 — Local environment

| Script | Where to run it | Purpose |
|---|---|---|
| `create_base_vm.sh` | Host | Creates `ubuntu-base` in VirtualBox with NAT + host-only adapters |
| `post_install.sh` | Inside the VM | Installs common tools, configures hostname/timezone, updates packages |
| `harden_ssh.sh` | Inside the VM | Disables password SSH login after verifying a public key is installed |

## 1. Create the VM

```bash
ISO=/path/to/ubuntu-24.04-live-server-amd64.iso bash create_base_vm.sh
```

Optional overrides: `VM_NAME`, `CPUS`, `RAM_MB`, `DISK_MB`, `SSH_HOST_PORT`, `HOSTONLY_IP`.

## 2. Install Ubuntu

Start the VM in VirtualBox, install Ubuntu Server, create the `ubuntu` user, and enable OpenSSH Server. After the installation reboot, remove the ISO when prompted.

## 3. Post-install

Copy the scripts into the VM and run:

```bash
sudo bash post_install.sh ubuntu-base
```

## 4. SSH key authentication

On the host, create a key if needed and install its public key:

```bash
ssh-keygen -t ed25519
ssh-copy-id -p 2222 ubuntu@127.0.0.1
```

Keep an active session open while hardening SSH. In the VM:

```bash
sudo bash harden_ssh.sh
```

Open a second terminal and confirm key login works before closing the original session. Finally, shut down the VM cleanly and take a VirtualBox snapshot named `clean-install`.
