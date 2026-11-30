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
