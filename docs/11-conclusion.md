# 11. Conclusion

The project set out to give the Centre de divertissement de l'Estrie a complete network and services infrastructure on a single server, simple enough for a team of four to run. The planning, submitted in September (the original document is in [`originals/`](originals/)), set the functions, risks, tasks, budget and schedule. This conclusion reviews the implementation, from week 6 (September 28, 2026) to December 7, 2026, four days before the final deadline. The figures come from the team's workbook, [`Planification_calculs.xlsx`](Planification_calculs.xlsx), whose last week entered is week 13.

## 11.1 Results Against the Functional Specification

Of the fourteen main functions, eight are met and six are partly met. Three of the partly met functions are F0 (mandatory): external email (Fp2), the fourth automation script, which runs but isn't in the repository yet (Fp8), and the public workstations, whose network is ready but whose PCs aren't installed (Fp12).

| No.  | Function                     | Result on December 7, 2026                                                                              | Status       |
| ---- | ---------------------------- | -------------------------------------------------------------------------------------------------------- | ------------ |
| Fp1  | Secure remote access         | Xray VPN in service through the bridge on `pve`; it leads to the centre's VLANs with the rights of VLAN 10 | Met          |
| Fp2  | Internal and external email  | hMailServer serves the four employees inside the centre; external email isn't set up                    | Partly met   |
| Fp3  | Protection against threats   | Default-deny firewall (16 rules) and Microsoft Defender, managed by a domain GPO, on the staff workstations and `dc01` | Met          |
| Fp4  | IP telephony                 | FreePBX on `voip01`: four extensions with voicemail and a ring group                                     | Met          |
| Fp5  | Web development server       | LAMP stack on `web01`                                                                                    | Met          |
| Fp6  | Ticketing                    | osTicket on `tick01`, which fetches the support mailbox every 5 minutes                                  | Met          |
| Fp7  | Resource monitoring          | Netdata: nine Linux servers stream their CPU, RAM and disk data to `mon01`                               | Met          |
| Fp8  | Automation                   | Terraform and Ansible roles run from `ctrl-iac`; three of the four individual scripts (T5.2, T5.3, T5.4) are in the repository, and T5.1 runs every night but isn't | Partly met   |
| Fp9  | Backups                      | Veeam backs up `dc01`, `mail01` and `tick01` every night (seven restore points); T5.3 checks the result every morning | Met          |
| Fp10 | Connected devices (MQTT)     | Broker and `CDE-IoT` Wi-Fi access point in service; one module of four connected (December 4)            | Partly met   |
| Fp11 | Account directory            | Active Directory `cde.lan` with DNS and DHCP; the employees are imported by T5.4                         | Met          |
| Fp12 | Isolated public workstations | VLAN 40 and its firewall rules ready; the twelve PCs aren't installed                                     | Partly met   |
| Fp13 | Film screening               | Jellyfin in service; the two room PCs aren't installed                                                   | Partly met   |
| Fp14 | Game servers                 | AMP panel in service, without a game server: the cégep's DNS filter blocks the games category (team decision, November 20) | Partly met   |

The three secondary functions are met: the Homarr dashboard (Fs1), Jellyfin with the \*arr suite and qBittorrent (Fs2, without an indexer by team decision) and the k3s cluster, which runs the centre's website and phpMyAdmin (Fs3).

Among the constraints, the infrastructure runs on a single Proxmox server (Fc2), every web service is published over HTTPS with Let's Encrypt certificates (Fc7, 14 sites) and the budget stays within its margin (Fc5, section 11.2). Two constraints are only partly met. Fc1 had osTicket on Windows; it runs on Debian, since it is a PHP application. Fc4 asks for encryption, but MQTT still runs without TLS and five services (the \*arr suite, qBittorrent and AMP) share a temporary administrator password. The final deadline (Fc6) depends on the work listed in section 11.5.

## 11.2 Schedule and Budget

At week 13, the team had worked 244 of the 308 planned hours (79 %), for an actual cost of $6,205. The schedule performance index is 1.00 and the cost performance index is 1.08: the project is on schedule and slightly under budget ([section 8](08-updated-budget.md)).

| Indicator                                | Planned          | Forecast at week 13 |
| ---------------------------------------- | ---------------- | ------------------- |
| Packages' cost (before reserve)          | $8,320           | $8,445              |
| Contingency reserve used                 | —                | $0 of $832          |
| Price offered to the client              | $15,796          | $15,796             |
| Gross margin                             | $6,644 (42.1 %)  | $6,519 (41.3 %)     |

The only overrun is in Package 3 (Linux services): 22 hours instead of 17, or $125. That is 1.5 % of the packages' budget, well within the ± 10 % of Fc5, and the contingency reserve covers it. The hours of weeks 14 and 15 are still to be entered.

## 11.3 Changes From the Plan

- **Five VLANs instead of eight.** The staff, room and phone networks were merged into VLAN 20 (network log version 1.1), which removed three VLANs and four firewall rules without weakening the isolation of the public workstations, the connected devices or the DMZ.
- **The VPN goes out instead of in.** The firewall's WAN address is on the cégep's private network, out of reach from the Internet, so a bridge on `pve` opens an outgoing tunnel to an Xray server outside the centre. The planned VPN server (`10.10.20.200`) isn't deployed.
- **osTicket on Debian** instead of Windows (Fc1).
- **No game server and no indexer.** AMP and the \*arr suite are installed and linked, but the team chose to add no game server and no download source for now.
- **A water sensor was added.** After a water leak near the rack was identified as a risk on November 30, a sensor on the Raspberry Pi shuts `pve` down cleanly after 30 seconds of water ([`proxmox/capteur-eau`](../proxmox/capteur-eau/README.md)).
- **The earned value was corrected on December 7.** The progress table had been filled week by week instead of cumulatively, so the earned value dropped after every finished task.

## 11.4 Lessons Learned

1. **Test a full restart, not only each service.** After the power outage of November 27, three VMs (`bkp01`, `tick01` and `ctrl-iac`) stayed off and no backup ran for three days; the MQTT broker also failed to restart. Nobody noticed until a full check on November 30. The three VMs now start with the host, and the November 30 check is the model for the next restart.
2. **Everything goes in the repository the same day.** Work kept on `ctrl-iac` (the Jellyfin role for two weeks, the T5.1 script) was invisible to the rest of the team and would have been lost with the container.
3. **Infrastructure as code pays off.** The Terraform files and Ansible roles are both the configuration and its documentation: a service can be redeployed, and a dry run (`--check`) shows what a run would change before it touches anything.
4. **The environment is a risk of its own.** The cégep's DNS filter blocks the game servers, and its TLS inspection cut the VPN and the certificate renewals on November 30. Both are outside the team's control; the team could only plan around them, for example by keeping the certificates valid until February 2, 2027 and by not restarting the VPN bridge during an inspection.
5. **Read the indicators, not only the entries.** The S-curve was filled every week, but its earned value was wrong for several weeks before anyone questioned it.
6. **The FMECA is a working document.** The team reviewed it four times during the implementation; the reviews led to the automatic restart of the VMs and to the water sensor.

## 11.5 Remaining Work and Recommendations

Before the final deadline of December 11, 2026:

- connect the ESP32 modules of the three other team members (Fp10);
- push the T5.1 script to the repository (Fp8);
- give the remaining demos and the final presentation (T8.3 and T8.4);
- replace the temporary password with a distinct password per service;
- enter the hours of weeks 14 and 15 in the workbook.

After the project, the centre should:

- install a UPS for `pve`, the main lesson of the November 27 outage;
- enable TLS on the MQTT broker (port 8883);
- set up external email;
- install the public and room workstations on the networks already prepared for them;
- test the water sensor with real water and give the Raspberry Pi access to the firewall's time server;
- watch the storage pool, whose virtual disks are promised more space than it holds.

On a single server and within its budget, the infrastructure delivers the directory, email, telephony, backups, monitoring, remote access and segmented networks that the centre needed, and it is built and documented as code so the team that inherits it can run and rebuild it.
