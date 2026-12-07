# Jellyfin Media Server

`media01` runs Jellyfin, the centre's media server (task T7.1): the projection rooms' PCs play the films and series stored on its media disk. The `jellyfin` Ansible role, called from [`ansible/site.yml`](../../ansible/site.yml) for the `media` group, installs it and mounts the media disk. The [\*arr suite](arr.md) runs on the same machine and files what it downloads where Jellyfin reads it.

| Item         | Value                                                                                          |
| ------------ | ---------------------------------------------------------------------------------------------- |
| Host         | `media01` (VM 2040), `10.10.20.40`, VLAN 20, Debian 13, 4 vCPU, 4 GB RAM, 32 GB system disk     |
| Version      | Jellyfin 12.4.0 (packages `jellyfin`, `jellyfin-server` and `jellyfin-web`), from Jellyfin's apt repository |
| Address      | `https://jellyfin.divertissementestrie.ca` from VLANs 10 and 20 (Caddy on `proxy01`); `http://10.10.20.40:8096` from VLAN 20, for the room workstations |
| Media disk   | 250 GB (`/dev/sdb`, ext4, label `medias`), mounted on `/srv/media`                               |
| Libraries    | **Films** (`/srv/media/films`) and **Séries** (`/srv/media/series`)                               |
| Accounts     | `jellyfin` (administrator) and `salle` (not an administrator), created in the web interface     |
| Language     | Interface in French; metadata in English (United States)                                        |
| Transcoding  | By the processor (`jellyfin-ffmpeg`): no hardware acceleration                                  |
| Files        | Settings in `/etc/jellyfin`, database and metadata in `/var/lib/jellyfin`, logs in `/var/log/jellyfin` |

The Ansible Vault of the `media` group ([`inventory/group_vars/media/vault.yml`](../../ansible/inventory/group_vars/media/vault.yml)) holds `vault_jellyfin_admin`, but no task uses it: the first-run wizard, the accounts and the libraries were set up in the web interface, not by the role.

## The `jellyfin` Role

```bash
cd /root/entertainment-center-infra/ansible
ansible-playbook site.yml --limit media01 --check --diff    # shows what would change
ansible-playbook site.yml --limit media01
```

`site.yml` runs the base role first. The role:

1. Adds Jellyfin's apt repository (`https://repo.jellyfin.org/debian`, key in `/etc/apt/keyrings/jellyfin.asc`) and installs the `jellyfin` package. It only installs it once: upgrades come from `apt upgrade` on `media01`.
2. Creates an ext4 file system labelled `medias` on the media disk, only if the disk has none, and mounts it on `/srv/media` by its label (`defaults,nofail,discard`). `nofail` lets the machine start even without the disk.
3. Creates the `media` group (GID 2000), shared with the \*arr suite, and adds the `jellyfin` user to it.
4. Creates `/srv/media`, `films` and `series`, owned by `root:media`, mode `2775`: new files take the `media` group, so Jellyfin and the \*arr suite can all use them. The `arr` role adds `/srv/media/telechargements`.
5. Starts Jellyfin and waits until `http://127.0.0.1:8096/health` answers `Healthy`.

| Variable (`roles/jellyfin/defaults/main.yml`) | Value | Use |
| --- | --- | --- |
| `jellyfin_port` | `8096` | Port checked at the end |
| `jellyfin_groupe_media`, `jellyfin_gid_media` | `media`, `2000` | Group shared with the \*arr suite |
| `jellyfin_dossier_medias` | `/srv/media` | Where the media disk is mounted |
| `jellyfin_sous_dossiers` | `films`, `series` | The libraries' folders |
| `jellyfin_disque_medias` | `/dev/sdb` | The media disk; `""` on a machine without one |

A dry run (`--check`) always shows the repository key task as changed: it can't compare the key without downloading it.

## Network

| Flow | Rule |
| ---- | ---- |
| VLANs 10 and 20 → `https://jellyfin.divertissementestrie.ca` | Caddy on `proxy01`, which answers 403 to the other networks; `fw01` resolves the name to `proxy01` |
| `proxy01` → `media01:8096` | Rule 4 (`PORTS_HTTP`) |
| VLAN 20 → `http://10.10.20.40:8096` | Same VLAN, no firewall: the room workstations |
| Other VLANs, VLAN 10 included → `media01:8096` | Blocked: only `proxy01` reaches it |
| `media01` → Internet | Web only (rule 10): metadata and updates |

Jellyfin also listens on 7359/UDP, which its apps use to find servers on the local network. UPnP is off.

## Projection PCs

The two rooms' PCs are VMs created by Terraform. The `poste_salle` role (N.-A. Anillo), applied by `site.yml` to the `salles` group, turns them into Jellyfin kiosks.

| Host                   | VM   | Address       | VLAN | System                                  |
| ---------------------- | ---- | ------------- | ---- | --------------------------------------- |
| `pc-salle-01` (room 1) | 2051 | `10.10.20.51` | 20   | Debian 13, 2 vCPU, 4 GB RAM, 16 GB disk |
| `pc-salle-02` (room 2) | 2052 | `10.10.20.52` | 20   | Debian 13, 2 vCPU, 4 GB RAM, 16 GB disk |

What the role does:

- **Kernel:** Debian's cloud image has no graphics drivers, so Xorg can't start. The role installs the standard kernel (`linux-image-amd64`), removes the cloud kernel so GRUB doesn't boot it again, and reboots.
- **Desktop:** Xorg, Xfce, LightDM and Firefox ESR, plus `libavcodec61` for video decoding.
- **Session:** a local `salle` account without admin rights, logged in automatically by LightDM.
- **Kiosk:** at login, Firefox opens `http://10.10.20.40:8096` in kiosk mode (`poste_salle_url`).

Checked on December 10, 2026: on both PCs LightDM is active, the standard kernel runs and Firefox shows Jellyfin in kiosk mode. `terraform plan` shows no changes, and `ansible-playbook site.yml --limit salles --check` changes nothing.

## Adding Media

1. Put the files in `/srv/media/films` or `/srv/media/series`, readable by the `media` group. Radarr and Sonarr do it on their own for what they download ([\*arr guide](arr.md)).
2. In Jellyfin, **Dashboard → Scan All Libraries**, or wait for the next scheduled scan.

A series goes in its own folder (`/srv/media/series/<Series>/Season 01/…`), so Jellyfin can match it with its metadata.

## Checking

```bash
ssh -i ~/.ssh/ansible_cde ansible@10.10.20.40      # from ctrl-iac
systemctl status jellyfin
curl -s http://127.0.0.1:8096/health               # Healthy
curl -s http://127.0.0.1:8096/System/Info/Public   # version and server name
findmnt /srv/media                                 # the media disk is mounted
sudo tail -n 50 /var/log/jellyfin/jellyfin$(date +%Y%m%d).log
```

From VLAN 10 (`ctrl-iac`, or a PC on the VPN), `curl -s https://jellyfin.divertissementestrie.ca/health` also answers `Healthy`.

## Troubleshooting

| Symptom | Likely cause and check |
| ------- | ---------------------- |
| `jellyfin.divertissementestrie.ca` answers 403 | The browser isn't in VLAN 10 or 20: Caddy only serves those |
| `http://10.10.20.40:8096` doesn't answer | Only VLAN 20 reaches it directly; from elsewhere, use the published name |
| A new film doesn't appear | The library hasn't been scanned yet, or the file isn't readable by the `media` group (`ls -l`) |
| The libraries are empty after a restart | The media disk isn't mounted (`nofail` lets the machine start without it): `findmnt /srv/media`, `lsblk` |
| Playback stutters on a large file | Jellyfin converts it with the processor (no hardware acceleration, 4 vCPU): a format the room PCs play directly (H.264) avoids it |

## Status

As of November 30, 2026:

- Jellyfin answers `Healthy`, locally and through `proxy01`.
- **Films** holds one test film (*Big Buck Bunny*, 720p); **Séries** is empty. No indexer is configured in the \*arr suite (team decision), so nothing arrives from there yet.
- 233 GB of the media disk are free.
