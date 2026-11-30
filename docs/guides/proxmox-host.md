# Proxmox Host

`pve` is the single physical server. Its own configuration was done by hand, so this guide records it, along with which tool manages each VM.

| Item    | Value                                                                   |
| ------- | ----------------------------------------------------------------------- |
| Node    | `pve`, Proxmox VE 9.2 (`pve-manager` 9.2.21, kernel 7.0.14-20-pve)       |
| Address | `10.85.2.127` on the cégep network (`vmbr0`), and `10.10.10.10` in VLAN 10 (`vmbr1.10`) |
| Web     | `https://10.85.2.127:8006` (cégep network and VPN), or `https://proxmox.divertissementestrie.ca` from VLANs 10 and 20 |
| SSH     | `root@10.85.2.127`, with a key or root's password                        |

## Network

| Bridge  | Port             | Use                                                                 |
| ------- | ---------------- | ------------------------------------------------------------------- |
| `vmbr0` | `nic3`           | Cégep network: the host itself (gateway `10.85.2.1`) and the WAN of `fw01` |
| `vmbr1` | `nic0`, `nic1`, `nic2` | The centre's VLANs, VLAN-aware. VLAN 20 is untagged. `nic0` is for the reception's IP phone (TEL-02), plugged in directly; `nic1` goes to port 12 of the [switch](switch.md) and only carries VLAN 10, tagged (`bridge-vids 10`, `bridge-allow-untagged no`); `nic2` goes to the Raspberry Pi that is the Wi-Fi access point of the connected devices, VLAN 60 untagged (`bridge-vids 60`, `bridge-pvid 60`) |

VLAN 20 is the bridge's native VLAN: `bridge vlan show` lists it as VLAN 1 (`PVID Egress Untagged`), and the VMs of VLAN 20 have no tag. The VMs of the other VLANs carry their tag (10, 60 or 80) on their network card.

On November 30, 2026, `nic1`, `nic2` and `nic3` had a link, and `nic0` didn't: the reception's phone was unplugged or off, so it can't register with FreePBX until its cable is back. `ip -br link` shows each port's state.

`pve` itself is in VLAN 10 through `vmbr1.10` (`10.10.10.10/24`), with a route to `10.10.0.0/16` through fw01 (`10.10.10.1`); its default route stays on the cégep network. `pve` doesn't forward traffic between networks (`net.ipv4.ip_forward = 0`): keep it that way, or the cégep network could reach VLAN 10 without going through fw01. The interface was added without `ifreload -a`, whose dry run restarted `vmbr0` too; a copy of the file from before is in `/root/interfaces.avant-vlan10`.

`nic4` to `nic7` are free. `nic3` (`vmbr0`) also goes through the switch, on its port 11. The file from before `nic1` was added is in `/root/interfaces.avant-nic1`. **Never connect `vmbr1` to the cégep network**: it would bypass the firewall, and `dc01` would serve DHCP to the cégep's machines.

The Proxmox firewall is off for the whole datacenter (`pve-firewall status`: `disabled`), so the `firewall=1` option on some network cards (`fw01`'s WAN, `ctrl-iac`) has no effect. The only firewall between the networks is `fw01`.

## Xray Bridge

The team's VPN comes into the cégep network through an Xray bridge running on `pve` itself. It uses Xray's reverse proxy:

1. The bridge opens an outgoing connection to the portal, an Xray server outside the centre (`184.163.50.238`, TCP 443, VLESS with REALITY). No incoming port is needed at the cégep.
2. The VPN clients connect to the same portal, which sends their traffic back through that connection.
3. The bridge lets the traffic out from `pve`: towards the centre's VLANs from `10.10.10.10` (VLAN 10), towards the rest from `10.85.2.127` (cégep network).

From the VPN, you therefore reach `pve`, the cégep network, `fw01`'s WAN address (softphones) and the centre's VLANs, with the rights of VLAN 10 (rule 1: SSH, HTTPS, RDP, Proxmox...). The bridge resolves the names in `divertissementestrie.ca` and `cde.lan` through fw01 (`10.10.10.1`), so `https://proxmox.divertissementestrie.ca` or `ssh dc01.cde.lan` work as is from a connected PC.

The portal only sends the bridge what its routing rules select. On the portal, the rules whose `outboundTag` is `portal` must cover:

| Rule     | Content                                                                                   |
| -------- | ----------------------------------------------------------------------------------------- |
| Tunnel   | `"domain": ["full:reverse.proxmox"]` (the bridge's own connection)                       |
| Networks | `"ip": ["10.85.2.127/32", "10.10.0.0/16"]`                                                |
| Softphones | `"ip": ["10.85.2.16/32", "10.85.2.127/32", "10.10.0.0/16"]`, `"port": "5060,10000-20000"` |
| Names    | `"domain": ["domain:divertissementestrie.ca", "domain:cde.lan"]`                           |

On the PCs, the Xray client (Hiddify) must be in VPN (TUN) mode. **Don't run Tailscale at the same time**: once connected, it takes over Windows' DNS and nothing goes through the VPN's DNS any more.

| Item          | Value                                                                       |
| ------------- | --------------------------------------------------------------------------- |
| Service       | `xray-bridge`, enabled, restarted on failure                                 |
| Binary        | `/usr/local/bin/xray`, Xray 26.3.27 (`Xray-linux-64.zip` from the Xray-core releases) |
| Configuration | `/etc/xray-bridge/config.json`                                               |
| Copy          | [`proxmox/xray-bridge/`](../../proxmox/xray-bridge/): the systemd unit, and the configuration encrypted with Ansible Vault |
| Portal        | Its configuration is on that server, not in this repository (rules above)  |
| Internal DNS  | `dns` section: `10.10.10.1` for `divertissementestrie.ca` and `cde.lan`, `pve`'s own resolver otherwise; the `direct` outbound resolves with it (`UseIPv4`) |

The configuration holds the client ID and the REALITY keys. Its copy is encrypted with the same key as the MQTT passwords, `~/.vault_pass_cde`, which exists only on `ctrl-iac`. To read it, on `ctrl-iac`:

```bash
cd /root/entertainment-center-infra/ansible
ansible-vault view ../proxmox/xray-bridge/config.json.vault
```

### Restoring the Bridge

Install the Xray binary first, then:

1. On `ctrl-iac`, decrypt the configuration:
   ```bash
   cd /root/entertainment-center-infra/ansible
   ansible-vault decrypt --output /root/xray-config.json ../proxmox/xray-bridge/config.json.vault
   ```
2. On `pve`, copy both files from `ctrl-iac`, then delete the decrypted copy:
   ```bash
   mkdir -p /etc/xray-bridge
   pct pull 110 /root/xray-config.json /etc/xray-bridge/config.json --perms 600
   pct exec 110 -- shred -u /root/xray-config.json
   pct pull 110 /root/entertainment-center-infra/proxmox/xray-bridge/xray-bridge.service /etc/systemd/system/xray-bridge.service
   ```
3. On `pve`, start it:
   ```bash
   systemctl daemon-reload
   systemctl enable --now xray-bridge
   ```

`ss -tnp | grep xray` then shows the connection to `184.163.50.238:443`.

### Updating the Copy

After changing `/etc/xray-bridge/config.json` on `pve`:

1. On `pve`:
   ```bash
   pct push 110 /etc/xray-bridge/config.json /root/xray-config.json --perms 600
   ```
2. On `ctrl-iac`:
   ```bash
   cd /root/entertainment-center-infra/ansible
   ansible-vault encrypt --output ../proxmox/xray-bridge/config.json.vault /root/xray-config.json
   shred -u /root/xray-config.json
   ```
3. Commit the new `config.json.vault`.

## Water Sensor

A water sensor in the rack is wired to the Raspberry Pi `lilguy` (`10.10.60.2`). The `surveiller-eau` service on `pve` reads it over SSH every 5 seconds and shuts `pve` down cleanly, VMs first, if it detects water for 30 seconds in a row. The Pi also checks that the sensor's wires are connected, so a loose wire never passes for water. Real shutdowns are on since November 30, 2026; `/etc/cde/arret-eau.desactive` blocks them during maintenance. Wiring, safety checks and commands: [`proxmox/capteur-eau`](../../proxmox/capteur-eau/README.md).

## Storage

| Name         | Type     | Size     | Use                                     |
| ------------ | -------- | -------- | --------------------------------------- |
| `local`      | Directory | 78 GiB (system disk) | ISO images, container templates, the Debian cloud images Terraform imports (`import`), and `vzdump` backups |
| `local-lvm`  | LVM-thin | 171 GiB  | Unused                                  |
| `vm-data`    | LVM-thin | 1,093 GiB | VM and container disks                  |
| `veeam-snap` | Directory | 49 GiB  | A volume of `vm-data` mounted on `/mnt/veeam-snap`, created for Veeam |

`vm-data` is overprovisioned: on November 30, 2026, the 51 virtual disks added up to 1,530 GiB, and their 24 snapshots could claim up to 916 GiB more, about 2,450 GiB promised for a 1,093 GiB pool. The pool was 52% full (metadata 2%). Watch its real usage with `lvs vm-data` (`Data%` and `Meta%`) or `pvesm status`.

The two `vzdump` files in `local` are old copies taken by hand: `fw01` before Terraform imported it (October 8) and a former VM 1021 (November 2).

Some VMs keep Proxmox snapshots, which hold old data in `vm-data`: `dc01` (4, one with its memory), `fw01` (5), `tick01` (5), `bkp01` (1) and `ctrl-iac` (1, `avant-vlan10`). `qm listsnapshot <id>` lists them. Delete one only with the agreement of the VM's owner.

## Accounts

| Account         | Use                                                                    |
| --------------- | ---------------------------------------------------------------------- |
| `root@pam`      | Administration                                                         |
| `terraform@pve` | Terraform, role `TerraformProv` on `/`, API token `provider` (no privilege separation, no expiry) |
| `nico@pve`      | No permissions assigned                                                |

The token's secret is on `ctrl-iac` only (see [provisioning with Terraform and Ansible](terraform-and-ansible.md) and the [Terraform README](../../terraform/README.md)).

## Who manages each VM

| VM          | Name             | System            | Managed by                                                    |
| ----------- | ---------------- | ----------------- | ------------------------------------------------------------- |
| 100         | `Windows-Server` (`dc01`) | Windows Server | By hand; the domain's content by [`windows/`](../../windows/) scripts |
| 101         | `pfSense` (`fw01`) | pfSense         | Terraform for the VM ([`firewall.tf`](../../terraform/firewall.tf)), by hand for its configuration ([network log](../10-network-log.md), section 10.3) |
| 102         | `veeam-worker`   | Linux             | Veeam; stopped, and not started with `pve`                    |
| 103         | `mail01`         | Windows Server    | By hand ([guide](email-and-tickets.md))                       |
| 110         | `ctrl-iac`       | Debian 13 (LXC)   | By hand ([guide](terraform-and-ansible.md))                   |
| 2012        | `tick01`         | Debian            | By hand ([guide](email-and-tickets.md))                       |
| 2013        | `bkp01`          | Windows Server    | By hand ([guide](veeam-backups.md))                           |
| 2020 to 8020 | The nine Linux servers (`voip01`, `web01`, `mon01`, `k3s01`, `media01`, `dash01`, `mqtt01`, `proxy01`, `game01`) | Debian 12 or 13 | Terraform ([`hosts.tf`](../../terraform/hosts.tf)) and Ansible ([guide](terraform-and-ansible.md)) |
| 20101 to 20104 | Staff workstations (`pc-ger-01`, `pc-rec-01`, `pc-sup-01`, `pc-dev-01`) | Windows 11 | [`windows/creer-postes.sh`](../../windows/creer-postes.sh) |

The tags tell them apart: `linux;terraform` on the Terraform VMs, `poste;windows` on the workstations, and `manuel` on `tick01` and `bkp01`, the only hand-made VMs where it was set. VMs created by hand aren't in the Terraform state: `terraform apply` doesn't touch them. A VM's Windows version in Proxmox (`ostype win11` on `dc01`, `mail01` and `bkp01`) is only a hardware profile: they run Windows Server.

## Startup

Every VM starts with `pve` except `veeam-worker` and the four workstations. `fw01` starts first (`order=1`), and Proxmox waits 30 seconds (`up=30`) before starting the rest, so the network is ready; the Terraform VMs come next (`order=10`), and the hand-made VMs and `ctrl-iac` have no order. `bkp01`, `tick01` and `ctrl-iac` only start with `pve` since November 30, 2026: after the unclean restart of November 27, they stayed off until someone started them by hand ([risk analysis](../05-risk-analysis.md)). After the restart of November 30 at 13:20, `ctrl-iac` and `tick01` still had to be started by hand, since their option was set a few minutes later, and so was `pc-ger-01`; the other VMs came back on their own. After a restart, check with `qm list` and `pct list`.

## Backups

Proxmox has no backup job (`pvesh get /cluster/backup` is empty). Only `dc01`, `mail01` and `tick01` are backed up, by Veeam ([guide](veeam-backups.md)). `ctrl-iac`, which holds the Terraform state and every generated password, isn't backed up at all ([details](terraform-and-ansible.md#what-it-holds)).
