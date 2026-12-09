# Project Planning

## Implementation of a Network Infrastructure and Services for the Centre de divertissement de l'Estrie

**Team:**

- Nicolas-André Anillo
- Alexy Després
- Joshua Leclerc
- Loucas Viens

Techniques de l'informatique (Computer Science Technology)

---

## Table of Contents

1. [Introduction](01-introduction.md)
2. [Management Plan](02-management-plan.md)
    - 2.1 Team Composition and Responsibilities
    - 2.2 Project Manager Rotation and Duties
    - 2.3 Document Management (Teams / SharePoint / GitHub)
3. [Project Context](03-project-context.md)
    - 3.1 Organization Overview
    - 3.2 Workstations and Distribution
4. [Functional Specification (CdCF)](04-functional-specification.md)
    - 4.1 Main Functions
    - 4.2 Secondary Functions
    - 4.3 Constraint Functions
5. [Risk Analysis — FMECA (AMDEC)](05-risk-analysis.md)
6. [Task List — Work Breakdown Structure (WBS / OTP)](06-task-list.md)
    - 6.1 Breakdown into Work Packages
    - 6.2 Task Table
    - 6.3 Resources and Assignment
7. [Detailed Budget](07-detailed-budget.md)
    - 7.1 Personnel Cost for the Company (Internal Cost)
    - 7.2 Personnel Cost for the Client
    - 7.3 Budget Summary
8. [Updated Budget](08-updated-budget.md)
9. [Initial Planning](09-initial-planning.md)
    - 9.1 Task Schedule
    - 9.2 PERT Chart
    - 9.3 Gantt Chart
    - 9.4 Initial S-Curve
10. [Network Log](10-network-log.md)
    - 10.1 Addressing Plan, Equipment and Assigned Users
    - 10.2 Ports, Services and Firewall Rules
    - 10.3 Configuration as Built on fw01
11. [Conclusion](11-conclusion.md)
    - 11.1 Results Against the Functional Specification
    - 11.2 Schedule and Budget
    - 11.3 Changes From the Plan
    - 11.4 Lessons Learned
    - 11.5 Remaining Work and Recommendations

---

## Workbook

The team's planning workbook, as of December 7, 2026, is [`Planification_calculs.xlsx`](Planification_calculs.xlsx): task list (OTP), budgets, weekly tracking with the S-curve, FMECA with every revision, schedule. The version submitted with the planning in September is in [`originals/`](originals/).

---

## Demos

[Demos](demos/README.md): one file per team member, with a full demo of their part and the explanations to give. [Alexy Després](demos/alexy-despres.md): Terraform, k3s, the website, FreePBX, Netdata and the backup script ([5-minute version](demos/alexy-despres-abr.md)). [Loucas Viens](demos/loucas-viens.md): Proxmox, the network and VLANs, the Xray VPN, Caddy, Active Directory, the \*arr suite, AMP and the water sensor ([employee import script](demos/loucas-viens-t54.md)).

## Guides

- [Provisioning with Terraform and Ansible](guides/terraform-and-ansible.md): creating the Linux VMs with Terraform from `ctrl-iac`, then configuring them with Ansible (the `base` role, the inventory and the playbooks)
- [Deploying Services on k3s](guides/deploying-services-on-k3s.md): running a service on the `k3s01` cluster and publishing it over HTTPS through `proxy01`
- [Website](guides/website.md): the centre's site on `k3s01` (`k8s/web`), its admin commands and smoke test, the development server `web01`, and the nightly backup script (T5.2)
- [Publishing Services with Caddy](guides/publishing-services-with-caddy.md): setting up `proxy01`, its Cloudflare token, and publishing a service over HTTPS
- [Active Directory](guides/active-directory.md): structure of the `cde.lan` domain, the `structure-ad.ps1` script, activating accounts, importing employees (T5.4) and joining machines
- [FreePBX Telephony](guides/freepbx.md): the phone system on `voip01`, its extensions and passwords, setting up a phone, and running the `freepbx` role
- [Softphone on Windows](guides/softphone-windows.md): Hiddify in VPN mode and MicroSIP on a team member's PC, the tests and troubleshooting
- [Netdata Monitoring](guides/netdata.md): the nine Linux servers streaming to `mon01`, opening the dashboard and each server's page, and running the `netdata` role
- [Mosquitto MQTT Broker](guides/mosquitto.md): the broker on `mqtt01`, its accounts and topics, the Ansible Vault passwords and what is left for TLS
- [ESP32 Button Code Module](guides/esp32-code-boutons.md): Alexy's T6.2 module (two buttons, a buzzer, a servo lock, MicroPython), its wiring, and the code verifier on `mqtt01`
- [AMP Game Server Panel](guides/amp.md): AMP on `game01`, the `amp` role, the cégep's DNS filter and the games that get through it
- [Jellyfin Media Server](guides/jellyfin.md): Jellyfin on `media01`, its media disk, the `jellyfin` role and its publication through `proxy01`
- [\*arr Suite and qBittorrent](guides/arr.md): Sonarr, Radarr, Prowlarr and qBittorrent on `media01`, the `arr` role, the links between them and why no indexer is configured
- [Homarr Dashboard](guides/homarr.md): the dashboard on `dash01`, its 14 tiles, its encryption key, the `homarr` role and backing it up
- [Email and Help Desk](guides/email-and-tickets.md): hMailServer on `mail01` and osTicket on `tick01`
- [Veeam Backups](guides/veeam-backups.md): what is backed up, the backup job and the monitoring script
- [pfSense Configuration Backup](guides/pfsense-backup.md): the T5.1 script on `ctrl-iac`, its nightly copies of `fw01`'s configuration, its commands and restoring a copy
- [Physical Switch](guides/switch.md): the Aruba switch's ports, VLAN 10 for the team's laptops, connecting a laptop and console access
- [Proxmox Host](guides/proxmox-host.md): the host's network, the Xray bridge that carries the team's VPN, storage and accounts, which tool manages each VM, and backups
