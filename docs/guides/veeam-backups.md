# Veeam Backups

`bkp01` runs Veeam Backup & Replication and backs up the critical servers from Proxmox. Veeam was installed and configured by hand; its configuration lives in its own database. The monitoring script, [`windows/Surveiller-SauvegardeVeeam.ps1`](../../windows/Surveiller-SauvegardeVeeam.ps1), is in this repository.

| Item          | Value                                                                                       |
| ------------- | ------------------------------------------------------------------------------------------- |
| Server        | `bkp01` (VM 2013), `10.10.20.13`, Windows Server 2025 evaluation, 8 vCPU, 24 GB RAM, workgroup |
| Version       | Veeam Backup & Replication 13.1.2 (13.1.2.57), PostgreSQL 17, PowerShell 7.6.6              |
| Disks         | `C:` 100 GB, `R:` 200 GB named `Sauvegardes` (backups, catalog and reports)                 |
| Web           | `https://veeam.divertissementestrie.ca` from VLANs 10 and 20; `https://10.10.20.13` directly     |
| Worker        | `veeam-worker` (VM 102), `10.10.20.14`, 6 vCPU, 6 GB RAM, 100 GB disk, off unless Veeam starts it (every night at 22:00, for a few minutes) |
| Proxmox       | `10.85.2.127`, added to Veeam as a managed server                                           |
| Firewall      | LAN rule "Veeam -> API/SSH Proxmox": `bkp01` and `veeam-worker` to Proxmox, TCP 22 and 8006  |

## Backup job

| Item         | Value                                                     |
| ------------ | --------------------------------------------------------- |
| Name         | `Sauvegarde-serveurs-critiques`                           |
| VMs          | `Windows-Server` (`dc01`), `mail01`, `tick01`             |
| Schedule     | Every day at 22:00, 7 restore points                      |
| Repository   | `Default Backup Repository`, on `R:`                      |

**Everything else isn't backed up by this job**, and Proxmox has no backup job of its own. That includes `ctrl-iac`, which holds what can't be rebuilt from this repository: `terraform.tfstate`, the Ansible Vault key and the generated passwords.

## Monitoring script

`Surveiller-SauvegardeVeeam.ps1` (task T5.3) runs every day at 07:00 on `bkp01`, as `SYSTEM`, through the scheduled task "CDE - Surveillance des sauvegardes Veeam". It reads the last session of the job and writes an HTML report, and its log lines in `surveillance.log`, both in `R:\Rapports`. If the backup failed, ended with a warning or didn't run in the last 26 hours, it emails `support@cde.lan` through `mail01`, and osTicket turns that email into a ticket. The same problem only raises one alert. Each run also logs a warning, "Points de restauration indisponibles": Veeam's module can't list the restore points of a Proxmox backup (made by a plug-in), so the verdict only relies on the last session.

The script needs PowerShell 7.6 (Veeam 13's module requires it) and relaunches itself with `pwsh.exe` if needed. On `bkp01`, it is in `C:\Scripts`. To set it up again, from that folder:

```powershell
.\Surveiller-SauvegardeVeeam.ps1 -Setup     # stores the password of alertes@cde.lan, encrypted with DPAPI
.\Surveiller-SauvegardeVeeam.ps1 -Test      # simulates a failure and sends a test alert
.\Surveiller-SauvegardeVeeam.ps1 -Install   # creates the scheduled task
```

| Exit code | Meaning            |
| --------- | ------------------ |
| 0         | Backup OK          |
| 1         | Alert              |
| 2         | Script error       |

The SMTP password is in `C:\ProgramData\CDE\SurveillanceVeeam\smtp.bin`, readable only on `bkp01`. It is never in the repository.

## Status

As of November 30, 2026:

- The job ran every night at 22:00 until November 26: `pve`'s task log shows the worker starting then, and the 07:00 checks of November 24 to 26 reported a successful backup.
- `pve` went down without a clean shutdown during the night of November 26 to 27 and restarted at 01:27. `bkp01` wasn't set to start with `pve` at the time, so it stayed off until it was started by hand on November 30 at 12:15; its autostart was turned on at 12:29 the same day. So the job didn't run on November 27, 28 and 29, and no report or alert was produced: the monitoring runs on `bkp01` itself, so nothing warns when `bkp01` is off.
- `pve` was restarted again on November 30 at 13:13; the 07:00 task's catch-up run, started at 12:22, was cut short (result `0x800710E0`). Its next run is on December 1 at 07:00.
- `bkp01`'s Windows Server evaluation had about 157 days left, until early May 2027.
