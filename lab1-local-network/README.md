# Lab 1 — Build and secure a local multi-VM network

The lab builds three Ubuntu Server VMs: `gw` (router, NAT, firewall and bastion), `web` (Nginx in a DMZ), and `db` (PostgreSQL in a backend subnet).

## Requirements

- VirtualBox installed on the host.
- Lab 0 completed; `ubuntu-base` exists and has a clean snapshot named `clean-install`.
- Approximately 3 GiB of free RAM while the three 1 GiB guests run.
- Ubuntu Server guest account with sudo access.

## Network plan

| Network | CIDR | Adapter | Addressing |
|---|---|---|---|
| Internet | `10.0.2.0/24` | NAT | `gw` DHCP |
| Admin / published | `192.168.56.0/24` | Host-only | host `.1`, `gw` `.10` |
| DMZ | `10.10.1.0/24` | Internal `lab-dmz` | `gw` `.1`, `web` `.10` |
| Backend | `10.10.2.0/24` | Internal `lab-back` | `gw` `.1`, `db` `.10` |

The host-only network is used temporarily by `web` and `db` for initial provisioning. Remove those temporary adapters and corresponding UFW `TEMPORARY` rules in Part D.

## Part A — VMs and static addressing

1. Power off `ubuntu-base` cleanly.
2. On the host, run `bash create_lab_vms.sh`.
3. Start and configure one clone at a time. The web and database VMs have a temporary host-only NIC to allow provisioning.
4. Copy this lab directory into each guest, then from its VirtualBox console run:

   ```bash
   sudo bash netplan/install_netplan.sh gw   # on gw
   sudo bash netplan/install_netplan.sh web  # on web
   sudo bash netplan/install_netplan.sh db   # on db
   ```

5. At `netplan try`, verify the address/route then press Enter to keep the configuration. Reboot each guest.

Interface names can differ. Check `ip -br link` and edit the YAML and nftables interface names before applying if needed.

## Part B — Router, NAT and names

On `gw`:

```bash
sudo bash gw/setup_gw.sh
sudo nft list ruleset
```

From `web` and `db`, verify the default route points to the gateway (`10.10.1.1` and `10.10.2.1`, respectively), then test outbound connectivity. On `gw`, inspect connection tracking with `sudo conntrack -L`.

Add the needed local name records to `/etc/hosts` on the guests that use them. For example, on `web`:

```text
10.10.2.10 db.iaas.test
```

## Part C — Host firewalls and services

On `web`:

```bash
sudo bash web/setup_web.sh
```

On `db`:

```bash
sudo bash db/setup_db.sh
```

The database script prompts for a strong PostgreSQL password without echoing it. Do not pass passwords on the command line or commit them to Git. Test PostgreSQL from `web`, and document the three enforcement layers: router nftables, db UFW, and PostgreSQL `pg_hba.conf`.

## Part D — Isolation and verification

1. On `web` and `db`, inspect `sudo ufw status numbered` and remove the rule marked `TEMPORARY`.
2. Power off both guests and remove their host-only Adapter 2 in VirtualBox. Their only network path should now be through `gw`.
3. On the host, merge the example SSH settings into `~/.ssh/config` after reviewing the identity file path:

   ```bash
   cat ssh_config.example >> ~/.ssh/config
   ```

4. Run `bash verify.sh | tee verify_output.txt`. The script checks four intended working flows and four intended blocked flows. Investigate every warning/failure; do not report an unrun test as passed.
5. Practice break/fix scenarios: wrong default gateway on `web`, missing forward rule on `gw`, and incorrect UFW source address on `db`.

## Expected flow matrix

| Flow | Expected | Main enforcement |
|---|---|---|
| Host → web TCP/80 via `gw` | Allow | DNAT + web UFW |
| Host → web SSH via bastion | Allow | gw input + SSH ProxyJump + web UFW |
| web → db TCP/5432 | Allow | gw forward + db UFW + `pg_hba.conf` |
| db → Internet | Allow | gw forward + masquerade |
| Host → db SSH directly | Block | No host route / network isolation |
| web → db SSH | Block | gw forward policy and db UFW |
| gw → db PostgreSQL | Block | db UFW and PostgreSQL host rules |
| db → web HTTP | Block | gw forward policy |

## Safety notes

- Review `gw/nftables.conf` before loading: it flushes the active nftables ruleset.
- Do not use UFW and the provided raw nftables ruleset together on `gw`.
- Keep an active console or SSH recovery path when changing network or firewall settings.
- Do not commit credentials, private keys, VM disks, or actual personal host details.
- `teardown.sh` powers off the VMs; `teardown.sh --delete` permanently removes the three lab VMs and their disks after an explicit confirmation.
