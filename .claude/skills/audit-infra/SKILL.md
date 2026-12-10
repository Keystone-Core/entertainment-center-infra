---
name: audit-infra
description: Read-only audit that compares the documentation with the live infrastructure (Proxmox inventory, firewall configuration, Linux services, Windows ports, HTTPS sites, Netdata, MQTT, k3s) and lists every gap. Use before a demo or a report, or when someone asks whether the docs still match the infrastructure. It changes nothing.
---

# Audit the documentation against the live infrastructure

The live infrastructure is the source of truth. This audit only reads: no command below changes anything, and none prints a secret. If a check would need a change (a restart, a login to a device you don't own), write it down as a finding and don't do it.

Record, for each element, what you found, the command that showed it and the date.

## 1. Proxmox (on pve, `ssh root@10.85.2.127`)

```sh
pvesh get /cluster/resources --type vm --output-format json   # every VM and container, with its state
pvesh get /nodes/pve/storage/vm-data/status --output-format json
qm config <vmid> | grep -E '^(onboot|memory|cores|net0)'   # one VM
```

Compare with the hosts table in `README.md`, `terraform/hosts.tf` and `docs/guides/proxmox-host.md`: names, VM IDs, which ones run, which ones start with the host, storage use.

## 2. Firewall (on ctrl-iac)

The nightly copies of `fw01`'s configuration are in `/root/sauvegardes-pfsense/` (script T5.1, `docs/guides/pfsense-backup.md`). Read the newest one: the interfaces, the number of `<rule>` entries and the port forwards. The log `/root/.local/state/cde-pfbackup/journal.log` says when the rules last changed. Compare with `docs/10-network-log.md`.

## 3. Linux servers (from ctrl-iac, in `ansible/`)

```sh
ansible all -o -m ansible.builtin.shell -a 'systemctl is-system-running; systemctl --failed --no-legend; test -f /var/run/reboot-required && echo reboot-required'
```

Then the service of each guide in `docs/guides/` with `systemctl is-active <service>`.

## 4. Windows servers (from a Linux VM in VLAN 20)

Test the ports that the Windows guides list (`active-directory.md`, `email-and-tickets.md`, `veeam-backups.md`) with `nc -zv <address> <port>`. Don't log in.

## 5. HTTPS sites

The list is `caddy_sites` in `ansible/inventory/host_vars/proxy01.yml`; each site is `https://<nom>.divertissementestrie.ca`. For each one, record the HTTP status and the certificate's end date:

```sh
curl -sS -o /dev/null -w '%{http_code}\n' https://<nom>.divertissementestrie.ca
echo | openssl s_client -connect <nom>.divertissementestrie.ca:443 -servername <nom>.divertissementestrie.ca 2>/dev/null | openssl x509 -noout -enddate
```

## 6. Supervision, MQTT and k3s

- Netdata on `mon01`: `curl -s http://10.10.20.22:19999/api/v1/info` (the hosts streaming to it) and `/api/v1/alarms` (alerts in progress).
- MQTT on `mqtt01`: `systemctl is-active mosquitto code-boutons` and `journalctl -u code-boutons --since '7 days ago'` for the ESP32 modules that checked a code.
- k3s, from ctrl-iac: `kubectl get pods -A`.

## 7. Report

A table, one row per element:

| Element | Found on the infrastructure (date) | What the docs say | Docs to update |
| ------- | ---------------------------------- | ----------------- | -------------- |

End with the list of files to change. Fix the documentation in a separate pull request, and leave the infrastructure as it is: a gap in the infrastructure is a decision for a person.
