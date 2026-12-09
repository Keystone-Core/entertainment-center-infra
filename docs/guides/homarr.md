# Homarr Dashboard

`dash01` runs Homarr, the centre's dashboard, in a Docker container (task T7.3). The `homarr` Ansible role ([`ansible/homarr.yml`](../../ansible/homarr.yml)) installs Docker, deploys the Compose file and starts the container.

| Item      | Value                                                                             |
| --------- | --------------------------------------------------------------------------------- |
| Host      | `dash01` (VM 2041), `10.10.20.41`, VLAN 20, Debian 13, 2 vCPU, 2 GB RAM, 8 GB disk |
| Address   | `https://homarr.divertissementestrie.ca` from VLANs 10 and 20; `http://10.10.20.41:7575` from VLAN 20 |
| Docker    | Docker 26.1.5 and Docker Compose 2.26.1, Debian packages `docker.io` and `docker-compose` |
| Folder    | `/opt/homarr`: `docker-compose.yml`, `.env` and `appdata/` (`db`, `redis`, `trusted-certificates`) |
| Image     | `ghcr.io/homarr-labs/homarr:latest`; the copy on `dash01` was built on November 6, 2026 |
| Secret    | `SECRET_ENCRYPTION_KEY` in `/opt/homarr/.env` (mode 600), never in the repository; the same file sets `TZ` (`America/Toronto`) |
| Accounts  | Homarr's own users, in `appdata/db`; the site opens on its login page (`/auth/login`) |

## The Board

The `divertissement-estrie` board is private: users sign in first. It has one tile for each web interface of the centre, 14 in all. A tile opens its interface in a new tab. The dot in its corner is Homarr's status check: `dash01` requests the address, and the dot turns green when it answers and red when it doesn't.

| Tile         | Address                                           |
| ------------ | ------------------------------------------------- |
| Proxmox VE   | `https://proxmox.divertissementestrie.ca/`        |
| pfSense      | `https://pfsense.divertissementestrie.ca/`        |
| osTicket     | `https://osticket.divertissementestrie.ca/`       |
| Veeam Backup | `https://veeam.divertissementestrie.ca/`          |
| FreePBX      | `https://freepbx.divertissementestrie.ca/admin/`  |
| Site public  | `https://www.divertissementestrie.ca/`            |
| phpMyAdmin   | `https://phpmyadmin.divertissementestrie.ca/`     |
| Netdata      | `http://10.10.20.22:19999/`                       |
| Jellyfin     | `https://jellyfin.divertissementestrie.ca/`       |
| Sonarr       | `https://sonarr.divertissementestrie.ca/`         |
| Radarr       | `https://radarr.divertissementestrie.ca/`         |
| Prowlarr     | `https://prowlarr.divertissementestrie.ca/`       |
| qBittorrent  | `https://qbittorrent.divertissementestrie.ca/`    |
| AMP          | `https://amp.divertissementestrie.ca/`            |

- **The tiles live in Homarr's database** (`appdata/db`), not in the repository: the `homarr` role doesn't create them. Change them in Homarr itself, and back up `appdata/` first (below).
- **The icons** come from the [dashboard-icons](https://github.com/homarr-labs/dashboard-icons) collection on `cdn.jsdelivr.net`, so the user's browser needs Internet access to show them. The public site's tile uses the site's own `favicon.svg`.
- **Netdata isn't published by `proxy01`:** its tile only works from VLANs 10 and 20 (see the [Netdata guide](netdata.md)).
- **FreePBX's address must end with `/admin/`.** Without the final slash, FreePBX redirects to `https://10.10.20.20/admin/`, which `dash01` and VLAN 20 can't reach: the link fails and the dot turns red.

## Applying the role

On `ctrl-iac`:

```bash
cd /root/entertainment-center-infra/ansible
ansible-playbook homarr.yml --check --diff    # shows what would change
ansible-playbook homarr.yml
```

The role only creates `.env` if it doesn't exist, so running it again never changes the encryption key. Compose recreates the container only when `docker-compose.yml` has changed.

## Updating

The role never downloads a new image. To update Homarr, on `dash01`:

```bash
cd /opt/homarr
sudo docker-compose pull
sudo docker-compose up -d
```

Back up `appdata/` and `.env` first (below).

## Checking

```bash
ssh -i ~/.ssh/ansible_cde ansible@10.10.20.41      # from ctrl-iac
sudo docker ps                                     # homarr, "Up … (healthy)", port 7575
sudo docker logs --tail 50 homarr
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:7575/    # 307, towards the login page
```

## Backing up

`appdata/` holds the dashboard and its users, and `.env` holds the key that decrypts them: keep both together. Without the key, the data can't be read.

## Status

As of November 30, 2026:

- **The image follows `latest`,** so a `docker-compose pull` can bring a new version. Pin a version before relying on it for the final demonstration.
- The container is healthy, and `ansible-playbook homarr.yml --check` changes nothing.
- A local `admin` account with `sudo` was created by hand on `dash01`. It isn't managed by Ansible.

On December 9, 2026, seven tiles were added (Netdata, Jellyfin, Sonarr, Radarr, Prowlarr, qBittorrent and AMP), and two were fixed: FreePBX's address gained its final slash, and the public site's icon now points to `favicon.svg` (`favicon.ico` doesn't exist). All 14 dots were green afterwards. A copy of the database from before these changes is in `/opt/homarr/db.sqlite.avant-apps-2026-12-09` on `dash01` (mode 600).
