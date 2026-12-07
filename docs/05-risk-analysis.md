# 5. Risk Analysis — FMECA (AMDEC)

The failure mode, effects and criticality analysis (FMECA, *AMDEC* in French) preventively identifies the project's risks. For each risk, the severity (G), the probability of occurrence (F) and the probability of non-detection (ND) are assessed on a scale of 1 to 4; the criticality is the product of these three indices (C = G × F × ND). A criticality threshold of 15 has been adopted: from this threshold upward, a preventive or corrective action takes priority. This table constitutes the initial version and will be updated every week during the implementation.

The complete FMECA table (eleven risks, with their severity, frequency, non-detection, criticality, planned action, owner, status and criticality after action) is found in the “AMDEC” tab of the Planification_calculs.xlsx workbook, submitted with this report; the criticality is calculated there automatically.

**Priority risks (criticality ≥ 15):** the firewall/VPN and the backups, the planning, and the physical server. These are the risks that will be monitored most closely during the implementation. In the workbook, these risks are automatically highlighted as soon as their criticality reaches the threshold. Once the planned actions are implemented, the criticality of each one drops below the threshold (from 8 to 12), as shown in the “Criticité après action” (criticality after action) column of the workbook.

## Revisions During Implementation

The team reviewed the FMECA during the implementation, on October 16, November 2, November 9 and November 30, 2026. Each review adds a block below the previous ones in the workbook's "AMDEC" tab, so the earlier ratings stay visible. The scale (1 to 4) and the threshold (15) don't change. The workbook submitted in September is in `docs/originals/`; the team's current workbook, with every revision block, is [`docs/Planification_calculs.xlsx`](Planification_calculs.xlsx).

### Revision of November 30, 2026 (testing and integration)

New incidents and risks since November 9: the power outage of November 27, the MQTT broker that didn't restart, the cégep's TLS inspection, the water sensor and AMP. Revised risks: storage, `ctrl-iac` and the ESP32 modules. Closed risks: Caddy and k3s. The ratings are to be confirmed at the team meeting.

| Function | Failure mode | G | F | ND | C | Action | Owner | Status | C after |
| -------- | ------------ | - | - | -- | - | ------ | ----- | ------ | ------- |
| Power supply | Incomplete restart after the outage of November 27: `bkp01` (Veeam), `tick01` (osTicket) and `ctrl-iac` stayed off, no backup from November 27 to 30 | 4 | 3 | 3 | **36** | Autostart enabled on all three (November 30) and full check after the restart; a UPS is still to plan | L. Viens | In progress | 8 |
| T6.1 Mosquitto (`mqtt01`) | Broker down after a restart: password file owned by `root`, which Mosquitto 2.0.21 can't read; unnoticed for three days | 3 | 3 | 3 | **27** | Owner fixed, publish and subscribe tested (November 30); have the Ansible role enforce the owner; Netdata alert on the service | N.-A. Anillo | In progress | 6 |
| `ctrl-iac` and code | Work done directly on `ctrl-iac`, outside the repository (Jellyfin role on a local branch for two weeks, `esp32` branch and `scripts/pfbackup.py` not pushed) | 3 | 3 | 2 | **18** | Jellyfin role merged (#49); any work on `ctrl-iac` goes to a branch pushed the same day; `ctrl-iac` autostart enabled | Acting project manager | In progress | 6 |
| Lot 6 ESP32 (T6.2) | No module connected before the demo (Fp10): Wi-Fi access point ready on November 27, broker fixed on November 30, no ESP32 has published yet | 3 | 3 | 2 | **18** | Connect at least one ESP32 per team member to `CDE-IoT` this week | N.-A. Anillo | Open | 6 |
| Internet access (cégep firewall) | TLS inspection by the lab's FortiGate (`10.85.2.1`) on November 30: Xray VPN lost on reconnection, Caddy renewals and updates failing; stopped the same day, cause unknown | 4 | 2 | 2 | **16** | Ask the cégep to exempt `10.85.2.16` (fw01) and `10.85.2.127` (pve); don't restart `pve` or the Xray bridge during an inspection; certificates valid until February 2, 2027 | L. Viens | Open | 8 |
| Storage (thin pool `vm-data`) | Pool saturation: 52% used on November 30, but about 2,450 GiB promised to the virtual disks and their snapshots for 1,093 GiB | 4 | 2 | 2 | **16** | Weekly `Data%`/`Meta%` check, Netdata alert before 80%, check the space before adding a source to the *arr suite | A. Després | In progress | 4 |
| Raspberry Pi `lilguy` (IoT access point) | Clock not synchronized: VLAN 60 only lets `mqtt01` reach fw01's NTP | 2 | 4 | 2 | **16** | Allow `10.10.60.2` to fw01's NTP, like `mqtt01` | N.-A. Anillo | Open | 2 |
| Server rack | Water leak near `pve`, undetected before November 30 | 4 | 1 | 3 | 12 | Water sensor on the Pi: `pve` shuts down cleanly after 30 s of water ([`proxmox/capteur-eau`](../proxmox/capteur-eau/README.md)); test with real water still to do | L. Viens | In progress | 4 |
| *arr services and AMP | Temporary admin password shared by five services | 3 | 2 | 2 | 12 | Replace it with a distinct password per service before the demo | L. Viens | Open | 3 |
| Water sensor | `pve` shut down without real water (wet fingers on the plate, faulty module) | 4 | 2 | 1 | 8 | Wires checked before each detection, self-test every minute, no shutdown if the Pi doesn't answer; `/etc/cde/arret-eau.desactive` during maintenance | L. Viens | In progress | 4 |
| T7.4 AMP (`game01`) | Game server can't be demonstrated: the cégep's DNS filter blocks the games category | 2 | 4 | 1 | 8 | Team decision (November 20): AMP kept without a game server; compatible games listed for later | L. Viens | Closed (accepted) | 8 |
| T2.4 Caddy (`proxy01`) | HTTPS routes or certificates not working | 3 | 1 | 1 | 3 | Closed: 14 HTTPS sites with Let's Encrypt certificates (Cloudflare DNS challenge) | L. Viens | Closed | 3 |
| T1.5 Kubernetes (`k3s01`) | Cluster not working | 3 | 1 | 1 | 3 | Closed: the website and phpMyAdmin run on k3s (8 pods) | A. Després | Closed | 3 |

**Priority risks on November 30 (criticality ≥ 15):** the incomplete restart after a power outage (36) and the MQTT broker (27), both fixed on November 30 but still to make permanent; work kept on `ctrl-iac` and the ESP32 modules (18); the cégep's TLS inspection, the storage pool and the Pi's clock (16).
