# IaaS Labs — Chris El Hazzouri

EPITA Bachelor S5 — local infrastructure-as-a-service labs using VirtualBox and Ubuntu Server.

This repository organizes the practical work into a reusable base environment (Lab 0) and a segmented multi-VM network (Lab 1). The scripts are intended as starting points: verify VM interface names, host-only network settings, and firewall behavior on your own machine before applying them.

## Labs

- [`lab0-local-environment/`](lab0-local-environment/) — prepare and harden an Ubuntu Server base VM.
- [`lab1-local-network/`](lab1-local-network/) — create a router/bastion, DMZ web server, and private PostgreSQL backend.

## Lab 1 topology

| Network | CIDR | Interfaces / addresses | Role |
|---|---|---|---|
| VirtualBox NAT | `10.0.2.0/24` | `gw` NAT adapter via DHCP | Internet uplink |
| Host-only admin | `192.168.56.0/24` | Host `.1`, `gw` `.10` | Admin SSH and HTTP test entry |
| DMZ | `10.10.1.0/24` | `gw` `.1`, `web` `.10` | Public-facing Nginx |
| Backend | `10.10.2.0/24` | `gw` `.1`, `db` `.10` | PostgreSQL, reachable from web only |

## Security model

- `gw` is the only router between networks and uses nftables with a default-drop forwarding policy.
- Host administration enters through `gw`; web and database administration use SSH ProxyJump.
- Only `web (10.10.1.10)` may reach `db (10.10.2.10)` on TCP/5432.
- The database is additionally restricted by UFW and PostgreSQL `pg_hba.conf`.
- NAT masquerading is used for outbound traffic from the internal networks.

## Before running

1. Install VirtualBox and Ubuntu Server 24.04 LTS.
2. Complete Lab 0 and create the `clean-install` snapshot.
3. Check `VBoxManage list hostonlyifs`; adapt the host-only network if it is not `192.168.56.0/24`.
4. Check network interface names with `ip -br link` in each guest before applying Netplan or nftables.

No machine-specific verification result is claimed here. Run the scripts and `lab1-local-network/verify.sh` on your own host, then save your actual output as evidence. Never commit passwords, private keys, VM disks, or host-specific secrets.

## Author

Chris El Hazzouri — EPITA, Bachelor S5.
