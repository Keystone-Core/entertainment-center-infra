# Demo: Loucas Viens

My part of the project is the base everything else runs on: the physical server, the network and its VLANs, remote access through the VPN, HTTPS for every web interface and the domain. Then the \*arr suite, the game server panel, an automation script and a water sensor in the rack. This document is the full demo, about 30 minutes, with what to say and what to show in each part. The employee import script also has its own 10-minute demo, [loucas-viens-t54.md](loucas-viens-t54.md).

## What I built

| Task | What it is | Where it lives | State |
| ---- | ---------- | -------------- | ----- |
| T1.1 Proxmox | `pve`, the single physical server: Proxmox VE 9.2, every VM of the centre and the control station `ctrl-iac` | [Proxmox host guide](../guides/proxmox-host.md) | Done |
| T1.2 Physical network and VLANs | The managed switch, `pve`'s bridges and the five VLANs `10.10.<VLAN>.0/24` | [switch guide](../guides/switch.md), [network log](../10-network-log.md) | Done |
| T2.2 Xray VPN | A bridge on `pve` opens an outgoing tunnel to an Xray server outside the centre; the team reaches every VLAN through it | [`proxmox/xray-bridge/`](../../proxmox/xray-bridge/), [guide](../guides/proxmox-host.md#xray-bridge) | Done |
| T2.4 Caddy | `proxy01` publishes 14 web interfaces over HTTPS, with Let's Encrypt certificates | [`ansible/roles/caddy`](../../ansible/roles/caddy), [guide](../guides/publishing-services-with-caddy.md) | Done |
| T4.1 Active Directory | `dc01`, domain `cde.lan`: OUs, groups, accounts, password policy, session lock, DNS and DHCP | [`windows/structure-ad.ps1`](../../windows/structure-ad.ps1), [guide](../guides/active-directory.md) | Done |
| T5.4 Automation script | Creates and disables employee accounts from a CSV file dropped by management | [`windows/Importer-Employes.ps1`](../../windows/Importer-Employes.ps1), [demo](loucas-viens-t54.md) | Done |
| T7.2 \*arr suite | Sonarr, Radarr, Prowlarr and qBittorrent on `media01`, linked together and to Jellyfin's folders | [`ansible/roles/arr`](../../ansible/roles/arr), [guide](../guides/arr.md) | Done, no indexer (team decision) |
| T7.4 AMP | The game server panel on `game01` | [`ansible/roles/amp`](../../ansible/roles/amp), [guide](../guides/amp.md) | Done, no game server (team decision) |
| Water sensor (added) | `pve` shuts down cleanly after 30 s of water in the rack | [`proxmox/capteur-eau/`](../../proxmox/capteur-eau/README.md) | Done |
| T6.2 ESP32 module | My connected module | — | To do |

The passwords stay on `ctrl-iac` (`/root/.cde-secrets/`) or in the applications, never in the repository, which is public.

## Before the demo

**The day before:**

1. **`structure-ad.ps1` on `dc01`:** it isn't there, only the import script is. From a clone of the repository, VPN on:
   ```bash
   scp windows/structure-ad.ps1 <administrator>@dc01.cde.lan:C:/Scripts/
   ```
2. **The T5.4 demo:** follow its [Before the demo](loucas-viens-t54.md#before-the-demo) section; `Nettoyer-Demo.ps1 -Simulation` must end with `total : 0 compte(s), 0 fichier(s)`.
3. **The passwords of the \*arr suite and AMP:** the five services still share a temporary password. Give each one its own before the demo.
4. **For the water sensor (optional):** a glass of water and a paper towel.

**Just before:**

1. VPN on: Hiddify in VPN mode, **Tailscale off** (it takes over the DNS). A laptop plugged into ports 2 to 5 of the switch (VLAN 10) works too, with Hiddify off.
2. Open these tabs and log in:

   | Tab | Address | Login |
   | --- | ------- | ----- |
   | Proxmox | `https://proxmox.divertissementestrie.ca` | `root`, realm Linux PAM |
   | Prowlarr | `https://prowlarr.divertissementestrie.ca` | `admin` |
   | Sonarr | `https://sonarr.divertissementestrie.ca` | `admin` |
   | qBittorrent | `https://qbittorrent.divertissementestrie.ca` | `admin` |
   | AMP | `https://amp.divertissementestrie.ca` | `admin` |

3. Three terminals:
   - `pve`: `ssh root@10.85.2.127`
   - `ctrl-iac`: `ssh ctrl-iac`, then `cd /root/entertainment-center-infra`
   - `dc01`: `ssh <administrator>@dc01.cde.lan`, then `powershell`

   The clone on `ctrl-iac` is on a teammate's working branch: don't switch it. The demo reads the code from `main` with `git show main:<file>`, after `git fetch origin main:main`.

## Demo script

### 1. The Proxmox server (T1.1), 3 min

**What to say**

- The centre has one physical server (Fc2). Proxmox VE runs every service on it as a VM, the firewall included. The only container is `ctrl-iac`, the control station from which Terraform and Ansible run.
- The VMs live in `vm-data`, a 1,093 GiB thin pool. Their disks are promised more space than the pool holds, so its real use is watched (52 % on November 30).
- **Startup order:** `fw01` starts first, then Proxmox waits 30 seconds so the network is ready before the other VMs. Since November 30, every server VM starts with `pve`: after the power outage of November 27 and the restart of November 30, some stayed off.
- The Proxmox firewall is off: `fw01` is the only firewall between the networks.

**What to show** (terminal on `pve`)

```bash
pveversion                                       # pve-manager/9.2.21
qm list                                          # every VM and its state
pct list                                         # ctrl-iac, the only container
qm config 101 | grep -E '^(onboot|startup)'      # fw01: onboot 1, startup order=1,up=30
lvs vm-data                                      # Data% and Meta% of the pool
```

Then in the Proxmox tab: the VMs and their tags (`linux;terraform` for the Terraform VMs, `poste;windows` for the workstations, `manuel` for the hand-made ones).

### 2. The physical network and the VLANs (T1.2), 4 min

**What to say**

- Five VLANs, each with its own `/24` whose third octet is the VLAN number, and `fw01` as gateway (`.1`) in each:

  | VLAN | Name | Holds |
  | ---- | ---- | ----- |
  | 10 | Management | Proxmox, the control station, the team's laptops |
  | 20 | Internal | Servers, staff and room workstations, IP phones |
  | 40 | Public workstations | Twelve self-service PCs, isolated |
  | 60 | Connected devices | MQTT broker, Wi-Fi access point, ESP32 modules |
  | 80 | DMZ | Reverse proxy and game servers |

- The plan had eight. The staff, room and phone networks only held trusted devices, so they were merged into VLAN 20: three VLANs and four firewall rules fewer, with the same isolation for what matters (network log version 1.1).
- **On `pve`:**
  - `vmbr0` (`nic3`) is the cégep network: `pve` itself and `fw01`'s WAN.
  - `vmbr1` carries the centre's VLANs:
    - `nic0` is for the reception's phone, in VLAN 20;
    - `nic1` goes to the switch and only carries VLAN 10, tagged;
    - `nic2` goes to the Raspberry Pi of the connected devices, in VLAN 60.
- **The switch** (Aruba 2930F): ports 2 to 5 put the team's laptops in VLAN 10, and port 12 carries VLAN 10 to `pve`. Ports 1 and 11 are the cégep network, for `pve` and the VPN. Neither side lets VLAN 1 reach the centre's VLANs, even with a mistake on the other.
- `pve` is in VLAN 10 (`10.10.10.10`) but never routes between networks: everything goes through `fw01`, which blocks any flow its 16 rules don't allow.

**What to show** (terminal on `pve`)

```bash
ip -br link | grep -E '^nic[0-3]'      # nic1, nic2, nic3 UP; nic0 is the reception phone (DOWN when unplugged)
bridge vlan show dev nic1              # 10 only: the switch's port 12
bridge vlan show dev nic2              # 60 PVID Egress Untagged: the Raspberry Pi
sysctl net.ipv4.ip_forward             # 0: pve doesn't route
```

Then the isolation, from `ctrl-iac`: a DMZ server tries to reach the domain controller.

```bash
ssh -i ~/.ssh/ansible_cde ansible@10.10.80.20 'timeout 4 bash -c "</dev/tcp/10.10.20.10/389" && echo open || echo blocked'
```

**Expected:** `blocked`. `game01` is in the DMZ, and nothing allows the DMZ to reach VLAN 20 except `proxy01` towards the web interfaces.

### 3. The Xray VPN (T2.2), 3 min

**What to say**

- `fw01`'s WAN address (`10.85.2.16`) is on the cégep's private network: nobody on the Internet can reach it, so a classic VPN server inside the centre wouldn't work.
- The VPN goes the other way:
  ```
  bridge on pve ─outgoing, TCP 443─> Xray server outside the centre <─ the team's PCs (Hiddify)
  ```
  1. The bridge on `pve` opens an outgoing connection to an Xray server outside the centre (VLESS with REALITY, TCP 443).
  2. The team's PCs connect to that same server, which sends their traffic back through the bridge's connection.
  3. The traffic comes out of `pve` with the rights of VLAN 10 (`10.10.10.10`). The bridge resolves `cde.lan` and `divertissementestrie.ca` through `fw01`, so internal names work as is.
- The bridge's configuration holds its keys: the repository only has it encrypted with Ansible Vault.

**What to show**

On `pve`:

```bash
systemctl is-active xray-bridge
ss -tnp | grep 184.163.50.238          # the bridge's outgoing connection
```

On the laptop, VPN on (PowerShell):

```powershell
Test-NetConnection dc01.cde.lan -Port 22                          # TcpTestSucceeded : True
(Invoke-WebRequest https://proxmox.divertissementestrie.ca -UseBasicParsing).StatusCode    # 200
```

Internal names work from the laptop. `Resolve-DnsName` shows an address in `198.18.x.x`: Hiddify answers with a placeholder address and resolves the real one inside the tunnel.

### 4. HTTPS with Caddy (T2.4), 3 min

**What to say**

- `proxy01`, in the DMZ, publishes every web interface as `https://<name>.divertissementestrie.ca`: 14 sites, from Proxmox and pfSense to the website and the \*arr suite.
- **Certificates:** Let's Encrypt, validated through DNS on Cloudflare. Nothing has to reach the centre from the Internet. Caddy renews them by itself.
- **Access:** VLANs 10 and 20 only. The firewall enforces it (rule 2), and Caddy checks the client's network too: anything else gets `403`.
- **One list, one playbook:** each site is a few lines in [`host_vars/proxy01.yml`](../../ansible/inventory/host_vars/proxy01.yml), and `ansible-playbook caddy.yml` generates the configuration. The Cloudflare token is on `proxy01` and `ctrl-iac` only.

**What to show** (terminal on `ctrl-iac`)

```bash
git show main:ansible/inventory/host_vars/proxy01.yml | grep -A4 'nom: sonarr'      # one site: name, upstream, networks
echo | openssl s_client -connect 10.10.80.10:443 -servername sonarr.divertissementestrie.ca 2>/dev/null | openssl x509 -noout -issuer -enddate
ssh -i ~/.ssh/ansible_cde ansible@10.10.80.20 'curl -sk -o /dev/null -w "%{http_code}\n" --resolve proxmox.divertissementestrie.ca:443:10.10.80.10 https://proxmox.divertissementestrie.ca/'
```

**Expected:** issuer `Let's Encrypt`, an expiry date about three months away, then `403`: `game01` is in the DMZ, so Caddy refuses it even though it can reach `proxy01`. In the browser, the padlock on the Proxmox tab.

### 5. Active Directory (T4.1), 4 min

**What to say**

- `dc01` (Windows Server 2025) is the domain controller of `cde.lan`: directory, DNS and DHCP.
- [`structure-ad.ps1`](../../windows/structure-ad.ps1) builds the domain from data at the top of the script:
  - the OUs under `CDE`: `Employes`, `Anciens`, `Groupes`, `Serveurs`, `Postes/Personnel` and `Postes/Salles`;
  - one group per department (`GG-Gerance`, `GG-Reception`, `GG-Soutien`, `GG-Polyvalent`) and `GG-Employes`;
  - one account per staff workstation;
  - the password policy: 12 characters, complexity, 10 remembered, 180 days, locked 15 minutes after 5 failures;
  - the GPO "CDE - Verrouillage de session": the screen locks after 10 minutes.
- The script only creates what is missing, and puts back the policy if someone changed it by hand. Running it again changes nothing.
- **DNS:** the `cde.lan` zone, and one zone per published site pointing to `proxy01`, so the Windows workstations find the HTTPS sites. **DHCP:** `dc01` hands out the addresses of VLAN 20 itself, and `fw01` relays the requests of VLANs 10, 40 and 60 to it.
- The four staff workstations (Windows 11) are joined to the domain.

**What to show** (terminal on `dc01`)

```powershell
Get-ADOrganizationalUnit -Filter * -SearchBase 'OU=CDE,DC=cde,DC=lan' | Select-Object Name
Get-ADUser -Filter * -SearchBase 'OU=Employes,OU=CDE,DC=cde,DC=lan' | Select-Object SamAccountName, Enabled
Get-ADDefaultDomainPasswordPolicy | Select-Object MinPasswordLength, PasswordHistoryCount, LockoutThreshold
Get-ADComputer -Filter * | Select-Object Name
C:\Scripts\structure-ad.ps1 -Simulation
```

**Expected:** the four accounts enabled, `12`, `10` and `5`, `DC01` and the four `PC-` workstations, then a simulation that has nothing to create.

### 6. The employee import script (T5.4), 5 min

Short version of the [T5.4 demo](loucas-viens-t54.md): its parts 1 (the problem and the file), 3 (arrivals), 4 (the result) and 6 (a departure). If there's time, add part 7 (the interactive menu). Run its [After the demo](loucas-viens-t54.md#after-the-demo) section at the end.

### 7. The \*arr suite (T7.2), 3 min

**What to say**

- On `media01`:
  - **Prowlarr** manages the indexers, the sites that are searched;
  - **Sonarr** (series) and **Radarr** (films) find the releases and file them where Jellyfin reads;
  - **qBittorrent** downloads them.
- The `arr` role installs the three from their official GitHub archives, each checked against its published SHA-256 checksum, and qBittorrent from Debian.
- Each application runs as its own user in the `media` group, like Jellyfin. Sonarr and Radarr import with hard links: no copy, no extra space.
- The role links them through their APIs, and a second run changes nothing:
  - the root folders `/srv/media/series` and `/srv/media/films`;
  - qBittorrent as download client, with one category per application;
  - Sonarr and Radarr as Prowlarr applications: an indexer added in Prowlarr appears in both.
- **No indexer, by team decision:** only sources the centre has the right to use, and `media01` only reaches the Internet on the web ports.
- Behind Caddy, these applications redirected the browser to `http://`: the `corriger_http` option rewrites those redirects to `https://`.

**What to show**

1. Prowlarr, **Settings > Apps**: Sonarr and Radarr, in full sync.
2. Sonarr, **Settings > Download Clients**: qBittorrent, category `series`. **Settings > Media Management**: the root folder `/srv/media/series`.
3. qBittorrent: the categories `series`, `films` and `prowlarr`.
4. On `ctrl-iac`, the services and the shared folders:
   ```bash
   ssh -i ~/.ssh/ansible_cde ansible@10.10.20.40 'systemctl is-active sonarr radarr prowlarr qbittorrent; ls -ld /srv/media/*'
   ```

**Expected:** four times `active`, and the folders owned by the `media` group (`drwxrwsr-x root media`): what one application writes, the others and Jellyfin can read.

### 8. The AMP game panel (T7.4), 2 min

**What to say**

- AMP (CubeCoders) on `game01`, in the DMZ, installed by the `amp` role with the official installer, checked by SHA-256 and run without any prompt. `ADS01` is the panel itself. The licence is entered in the panel, never stored in the repository.
- **No game server, by team decision (November 20):** the cégep's DNS filter blocks Minecraft's whole category, so the server can't download its files or check players' accounts. Four other games were tested and get through the filter (Luanti, Mindustry, Teeworlds and Cube 2: Sauerbraten).
- Adding one later takes two steps: **Create Instance** in AMP, then its port in the firewall alias `PORTS_JEUX` (rule 9, public workstations → `game01`).

**What to show**

1. AMP: `ADS01` and the Minecraft test instance, without its server files.
2. The filter, from `ctrl-iac`:
   ```bash
   ssh -i ~/.ssh/ansible_cde ansible@10.10.80.20 'getent ahostsv4 piston-meta.mojang.com | head -1; getent ahostsv4 github.com | head -1'
   ```

**Expected:** `208.91.112.55` for Mojang (Fortinet's block page) and a real address for GitHub.

### 9. The water sensor, 3 min

**What to say**

- Not in the plan: a water leak near the rack was identified as a risk on November 30.
- A probe plate on a comparator module is wired to the Raspberry Pi `lilguy` (pins 35, 37 and 25). Every 5 seconds, `pve` asks the Pi over SSH. The Pi's key only runs the sensor script, and only from `pve`.
- If the Pi answers "water" for 30 seconds in a row, `pve` shuts down cleanly, VMs first.
- **No false shutdown:**
  - an unpowered module looks like water, so the Pi checks its wires on every reading;
  - a self-test every minute cuts the module's power and checks that the signal follows;
  - a Pi that doesn't answer only logs a warning;
  - the file `/etc/cde/arret-eau.desactive` blocks the shutdown during maintenance.

**What to show** (terminal on `pve`)

```bash
systemctl is-active surveiller-eau
journalctl -u surveiller-eau -n 5 -o cat                                 # "capteur : sec", "autotest reussi"
grep MODE /etc/cde/capteur-eau.conf                                      # MODE=reel
TEST_LECTURES="sec sec eau eau eau eau eau sec" /usr/local/sbin/surveiller-eau
```

**Expected:** the test mode never shuts anything down. It prints "EAU detectee", then "SIMULATION : eau depuis 3 s, pve aurait ete arrete", then "plus d'eau : episode termine".

**Optional, with real water.** Never wet the plate without the file first: in real mode, 30 seconds of water shuts `pve` down, and the whole demo with it.

```bash
touch /etc/cde/arret-eau.desactive
journalctl -u surveiller-eau -f
```

Wet the plate for more than 30 seconds: "EAU detectee", then "eau depuis 30 s, mais l'arret est desactive". Dry it and wait for "capteur : sec" before `rm /etc/cde/arret-eau.desactive`.

## Questions to expect

**Why one server for everything?** The specification asks for it (Fc2), and it keeps the cost and the administration within reach of four people. The price is a single point of failure: the backups, the automatic restart and a UPS (still to buy) are what limit it.

**Why is the firewall a VM?** It saves a machine, and Proxmox starts it first. The cégep network only reaches `vmbr0`, where `fw01` has its WAN. `pve` doesn't route, so the only path between the networks goes through `fw01`.

**Why Xray rather than OpenVPN or WireGuard?** Both need an incoming port on the centre's side, and the cégep's network gives none. The Xray bridge only makes an outgoing connection.

**Can someone on the Internet reach the web interfaces?** No: Caddy and the firewall only accept VLANs 10 and 20, and a PC on the VPN counts as VLAN 10.

**What happens if `dc01` dies?** Veeam backs it up every night and can restore it. `structure-ad.ps1` rebuilds the structure on a new domain controller.

**What if the water sensor breaks?** A broken sensor, a loose wire or a Pi that doesn't answer only produces warnings. Only a verified sensor that sees water for 30 seconds shuts `pve` down.

## Problems solved along the way

| Problem | Cause found | Fix |
| ------- | ----------- | --- |
| Adding `pve` to VLAN 10 could cut the VPN | The dry run of `ifreload -a` also restarted `vmbr0`, the cégep link the VPN uses | The interface added on its own, without reloading the others |
| Sonarr, Radarr and Prowlarr sent the browser to `http://…/login` | They only trust the `X-Forwarded-Proto` header from their own machine | `corriger_http` in Caddy rewrites their redirects to `https://` |
| No Minecraft server could start | The cégep's DNS filter blocks Minecraft's domains | Games tested against the filter; no game server for now (team decision) |
| Browsing and the VPN failed on November 30 | The lab's FortiGate (`10.85.2.1`) inspected TLS and replaced the certificates | Identified from its certificate; the inspection stopped the same day. It isn't the centre's equipment |
| VMs stayed off after the outage of November 27 and the restart of November 30 | `bkp01`, `tick01` and `ctrl-iac` didn't start with `pve` | Every server VM starts with `pve`, `fw01` first |
| An unpowered sensor reads like water | The module holds its signal at 0 without power | The Pi checks the wires on every reading, and a self-test runs every minute |

## Limits and what's left

- **T6.2:** my ESP32 module is still to build.
- **The five services' temporary password** (the \*arr suite, qBittorrent and AMP) is to replace with a distinct password per service.
- **No indexer and no game server**, by team decision.
- **The water sensor** hasn't been tested with real water in real mode, and it sends no MQTT alert: `pve` can't reach `mqtt01`.
- **The switch** is only reachable from its serial console: its planned address in VLAN 10 (`10.10.10.2`) isn't set.
- **`dc01`** still has the DHCP scopes of the three VLANs merged in version 1.1 (30, 50 and 70). Nothing relays requests to them, but they should be deleted.
- **`ctrl-iac` isn't backed up:** the Terraform state, the Vault key and the generated passwords all live there.
- **The planned VPN server** (`10.10.20.200`) isn't deployed: the VPN depends on the Xray server outside the centre.
