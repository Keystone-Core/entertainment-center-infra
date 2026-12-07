# entertainment-center-infra

Network and services infrastructure for a small entertainment center.

This project designs, builds and automates the whole IT infrastructure of the **Centre de divertissement de l'Estrie**, an entertainment centre in Sherbrooke that screens films, hosts networked game servers and offers public gaming and browsing workstations. It is the team project for the Network Implementation Project course in the *Techniques de l'informatique* (Computer Science Technology) program.

The centre has four employees and a single site, so the infrastructure has to stay simple to run while still providing what a larger organization would have: a directory, email, telephony, backups, monitoring, remote access and segmented networks.

## Highlights

- **One physical server, everything virtualized.** A single Proxmox VE host runs every service as a VM, including the firewall. The only exception is the Terraform control station, which lives in an LXC container.
- **Infrastructure as code.** Terraform provisions the VMs, and Ansible configures them. Both run from a dedicated control station (`ctl01`).
- **Five segmented VLANs** behind a pfSense/OPNsense firewall with a default-deny policy. The public workstations are fully isolated from the internal network.
- **Secure remote access** through an Xray VPN: a bridge on the Proxmox host opens an outgoing tunnel to an Xray server outside the centre, so no incoming port is needed at the cégep. Web interfaces are published over HTTPS by a Caddy reverse proxy.
- **Linux or Windows per service.** Windows Server handles the directory, email and backups. Debian handles everything else.
- **Connected devices.** Each team member builds an ESP32 module that talks to a Mosquitto MQTT broker.

## Architecture

```mermaid
flowchart TB
    internet((Internet))
    admins[Remote admins]
    portal[Xray server<br>outside the centre]

    subgraph pve01["pve01 — Proxmox VE host"]
        bridge[xray-bridge<br>on the host]
        fw01["fw01<br>pfSense / OPNsense"]
        subgraph mgmt["VLAN 10 · Management"]
            ctl01[ctl01<br>Terraform + Ansible]
        end
        subgraph srv["VLAN 20 · Internal"]
            win["dc01 · mail01 · bkp01<br>(Windows Server)"]
            lin["tick01 · voip01 · web01 · mon01<br>k3s01 · media01 · dash01 (Debian)"]
        end
        subgraph iot["VLAN 60 · Connected devices"]
            mqtt01[mqtt01<br>Mosquitto]
        end
        subgraph dmz["VLAN 80 · DMZ"]
            proxy01[proxy01<br>Caddy HTTPS]
            game01[game01<br>AMP game panel]
        end
    end

    subgraph lan["Physical devices (via sw01)"]
        staff[VLAN 20 · 4 staff PCs]
        pub[VLAN 40 · 12 public PCs]
        rooms[VLAN 20 · 2 projection PCs]
        phones[VLAN 20 · 4 IP phones]
        esp[VLAN 60 · ESP32 modules]
    end

    internet <--> fw01
    admins -. VPN .-> portal
    bridge -. "outgoing tunnel (TCP 443)" .-> portal
    bridge -- "VLAN 10" --- fw01
    fw01 --- mgmt & srv & iot & dmz
    fw01 --- lan
```

### Network

The internal network uses `10.10.0.0/16`. Each VLAN gets its own `/24` whose third octet is the VLAN number, and the firewall holds the `.1` gateway address in every subnet.

| VLAN | Name                | Subnet          | Purpose                                    |
| ---- | ------------------- | --------------- | ------------------------------------------ |
| 10   | Management          | `10.10.10.0/24` | Proxmox, switch, firewall, control station |
| 20   | Internal            | `10.10.20.0/24` | Servers, staff and room workstations, IP phones |
| 40   | Public workstations | `10.10.40.0/24` | Twelve self-service gaming PCs (isolated)  |
| 60   | Connected devices   | `10.10.60.0/24` | MQTT broker and ESP32 modules              |
| 80   | DMZ                 | `10.10.80.0/24` | Reverse proxy and game servers             |

### Hosts and services

| Host      | Service                                        | Type     | OS             | VLAN | Address       |
| --------- | ---------------------------------------------- | -------- | -------------- | ---- | ------------- |
| `sw01`    | Managed core switch                            | Hardware | —              | 10   | `10.10.10.2`  |
| `pve01`   | Proxmox VE virtualization host                 | Server   | Proxmox        | 10   | `10.10.10.10` |
| `fw01`    | pfSense/OPNsense firewall and router           | VM       | FreeBSD        | 10   | `10.10.10.1`  |
| `ctl01`   | Terraform and Ansible control station          | LXC      | Debian         | 10   | `10.10.10.20` |
| `dc01`    | Active Directory, DNS, DHCP                    | VM       | Windows Server | 20   | `10.10.20.10` |
| —         | Xray VPN server (planned; the VPN uses the bridge on `pve01` for now) | — | — | 20 | `10.10.20.200` |
| `mail01`  | hMailServer email                              | VM       | Windows Server | 20   | `10.10.20.201` |
| `tick01`  | osTicket help desk                             | VM       | Debian         | 20   | `10.10.20.12` |
| `bkp01`   | Veeam Backup & Replication                     | VM       | Windows Server | 20   | `10.10.20.13` |
| `veeam-worker` | Veeam worker for the Proxmox backups      | VM       | Linux          | 20   | `10.10.20.14` |
| `voip01`  | FreePBX IP telephony (Asterisk)                | VM       | Debian         | 20   | `10.10.20.20` |
| `web01`   | LAMP web development server                    | VM       | Debian         | 20   | `10.10.20.21` |
| `mon01`   | Netdata monitoring                             | VM       | Debian         | 20   | `10.10.20.22` |
| `k3s01`   | Kubernetes (k3s)                               | VM       | Debian         | 20   | `10.10.20.31` |
| `media01` | Jellyfin, Radarr, Sonarr, Prowlarr, qBittorrent | VM       | Debian         | 20   | `10.10.20.40` |
| `dash01`  | Homarr dashboard                               | VM       | Debian         | 20   | `10.10.20.41` |
| `mqtt01`  | Mosquitto MQTT broker                          | VM       | Debian         | 60   | `10.10.60.10` |
| `proxy01` | Caddy reverse proxy (HTTPS)                    | VM       | Debian         | 80   | `10.10.80.10` |
| `game01`  | AMP game server panel                          | VM       | Debian         | 80   | `10.10.80.20` |

Microsoft Defender Antivirus, managed by a domain GPO, protects the staff workstations and the domain controller. The four staff workstations are Windows 11 VMs joined to the domain.

### Security

- The firewall is **default-deny**: any flow not explicitly allowed is blocked and logged.
- **Public workstations** (VLAN 40) can reach only the Internet (web), the firewall's DNS resolver and the game servers. They are blocked from every internal VLAN and don't join the domain.
- **Connected devices** (VLAN 60) can't reach the Internet or other VLANs, except for the Netdata agents reporting to `mon01`. MQTT runs on port 1883 for now; TLS on 8883 is still to be done.
- **Service web interfaces** are published over HTTPS by `proxy01`, and Caddy manages the certificates. The projection PCs can also reach Jellyfin directly inside VLAN 20. The administration interfaces (Proxmox, pfSense, FreePBX, Veeam, phpMyAdmin) are published for VLANs 10 and 20 only.
- **Linux servers** accept SSH keys only. Their `root` and `ansible` accounts share one password, which works only on the Proxmox console.
- **Remote administration** goes through the Xray VPN. A bridge on the Proxmox host ([`proxmox/xray-bridge`](proxmox/xray-bridge/)) opens an outgoing tunnel to an Xray server outside the centre. With the VPN on, a laptop reaches the centre's VLANs with the rights of VLAN 10 and resolves the internal names. The planned VPN server (`10.10.20.200`) isn't deployed; the firewall already forwards TCP 443 on its WAN address to it, and nothing else of the internal network is published.
- **Internet-facing services** (VPN, email and game instances) use port forwarding and dynamic DNS on the firewall's WAN address.

The [network log](docs/10-network-log.md) lists every port, the 16 rules of the firewall policy and the configuration as built.

## Tech stack

| Area                 | Tools                                                             |
| -------------------- | ----------------------------------------------------------------- |
| Virtualization       | Proxmox VE (VMs, plus one LXC container for Terraform)            |
| Provisioning         | Terraform                                                         |
| Configuration        | Ansible playbooks, plus one automation script per team member     |
| Orchestration        | Kubernetes (k3s)                                                  |
| Network and security | pfSense/OPNsense, VLANs, Xray VPN, Caddy, Microsoft Defender      |
| Directory            | Active Directory Domain Services (DNS, DHCP)                      |
| Communication        | hMailServer (email), FreePBX (VoIP)                               |
| Operations           | osTicket, Veeam Backup & Replication, Netdata, Homarr             |
| IoT                  | Mosquitto MQTT, ESP32                                             |
| Entertainment        | Jellyfin, \*arr suite, qBittorrent, AMP game server panel         |

## Roadmap

The project is in the **implementation phase**, which runs from week 6 to week 15 (September 28 to December 4, 2026). The final deadline is December 11, 2026.

| Weeks     | Work package                                                     |
| --------- | ---------------------------------------------------------------- |
| W6 – W7   | Base infrastructure: Proxmox, network, VLANs, Terraform, Ansible (k3s continues until W12) |
| W8 – W9   | Security: firewall, Xray VPN, firewall rules, Caddy              |
| W10 – W11 | Linux services, Windows services, MQTT and ESP32 modules         |
| W12       | Individual automation scripts                                    |
| W12 – W13 | Media stack, Homarr, AMP game servers                            |
| W14 – W15 | Testing, integration and documentation                           |

The critical path is infrastructure, then security, then services, then the media stack/Homarr/AMP, then testing: 10 weeks with no slack.

### Status (December 7, 2026)

| Work package          | State                                                                                       |
| --------------------- | ------------------------------------------------------------------------------------------- |
| Base infrastructure   | Done: Proxmox, VLANs, Terraform, Ansible and k3s. The team's laptops join VLAN 10 through the managed switch |
| Security              | Firewall, rules, Caddy and the Xray VPN in service. The VPN leads to the centre's VLANs with the rights of VLAN 10 |
| Linux services        | FreePBX, the centre's website on k3s, the development server on web01 and Netdata in service |
| Windows services      | Active Directory, DNS, DHCP, hMailServer (internal email only), Veeam (nightly backup of dc01, mail01 and tick01) and Microsoft Defender Antivirus (domain GPO) in service; osTicket runs on Debian |
| MQTT and ESP32        | Broker in service without TLS, and the `CDE-IoT` Wi-Fi access point (Raspberry Pi, VLAN 60) since November 27. One module connected so far: Alexy's button code module (December 4) |
| Automation scripts    | The website backup (T5.2), Veeam monitoring (T5.3) and the employee import (T5.4) in service and in the repository. T5.1 (fw01's configuration backup) runs every night from `ctrl-iac`, but isn't in the repository yet |
| Media, Homarr and AMP | Homarr, Jellyfin, the \*arr suite with qBittorrent, and AMP in service. No indexer configured (team decision) and no game server for now (the cégep's DNS filter blocks Minecraft)                      |
| Water sensor          | In service since November 30: `pve` shuts down cleanly if the rack's sensor sees water for 30 s ([details](proxmox/capteur-eau/README.md)) |
| Testing               | Done: full check after the November 30 restart, review of every document against the live infrastructure (November 30), new check on December 7 |
| Demos and presentation | Alexy's demos ready. L. Viens's full demo, N.-A. Anillo's and J. Leclerc's demos and the final presentation in progress |

## Documentation

The project planning is in [`docs/`](docs/README.md). It covers the management plan, functional specification, risk analysis (FMECA), work breakdown, budgets, schedule (with the PERT chart), the [network log](docs/10-network-log.md) and the [conclusion](docs/11-conclusion.md). The detailed figures (FMECA table, task table, budgets, Gantt chart and S-curve) are in the [`Planification_calculs.xlsx`](docs/Planification_calculs.xlsx) workbook. The network log is the reference for the network's configuration and is updated with every change.

Operating guides are in [`docs/guides/`](docs/guides/), listed in the [documentation index](docs/README.md#guides).

## Team

| Member               | Main responsibilities                                                                  |
| -------------------- | -------------------------------------------------------------------------------------- |
| Nicolas-André Anillo | Ansible automation, IP addressing and VLANs, firewall rules, MQTT, Jellyfin            |
| Alexy Després        | Terraform, Kubernetes (k3s), FreePBX VoIP, LAMP web server, Netdata                    |
| Joshua Leclerc       | hMailServer, osTicket, Veeam, Defender for Endpoint, Homarr                            |
| Loucas Viens         | Proxmox VE, physical network and VLANs, Active Directory, Xray VPN, Caddy, \*arr, AMP  |

## Contributing

Commit messages follow the [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) specification. See [`CONTRIBUTING.md`](CONTRIBUTING.md) for the types, scopes and examples used in this project.

## License

Released under the [MIT License](LICENSE).
