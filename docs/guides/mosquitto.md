# Mosquitto MQTT Broker

`mqtt01` runs Mosquitto, the broker the team's connected modules talk to (task T6.1; each team member's module is task T6.2). The `mosquitto` Ansible role, called from [`ansible/site.yml`](../../ansible/site.yml) for the `mqtt` group, installs and configures it.

| Item      | Value                                                                       |
| --------- | --------------------------------------------------------------------------- |
| Host      | `mqtt01` (VM 6010), `10.10.60.10`, VLAN 60, Debian 13, 1 vCPU, 512 MB RAM, 4 GB disk |
| Version   | Mosquitto 2.0.21 (Debian packages `mosquitto` and `mosquitto-clients`)      |
| Listener  | `1883/TCP`, **without TLS** for now (see [Status](#status))                 |
| Clients   | The modules in VLAN 60 (ESP32 boards, and `rpi-01` on the Raspberry Pi `lilguy`); the code verifier on `mqtt01` itself; `ctrl-iac` on 1883 and 8883 for tests (alias `PORTS_MQTT`) |
| Accounts  | Anonymous access is refused; see below                                      |
| Passwords | `ansible/inventory/group_vars/mqtt/vault.yml`, encrypted with Ansible Vault |
| Files     | `/etc/mosquitto/conf.d/cde.conf` (listener), `/etc/mosquitto/acl`, `/etc/mosquitto/passwd`; messages kept in `/var/lib/mosquitto`, log in `/var/log/mosquitto/mosquitto.log` |

## Accounts and topics

| Account | Topics | Use |
| ------- | ------ | --- |
| `admin` | Read and write on everything | Administration, tests |
| `tableau` | Reads `cde/capteurs/#` and `cde/etat/#`, writes `cde/commandes/#` | Dashboard; the code verifier of the [button modules](esp32-code-boutons.md) |
| `rpi-01`, `esp32-02`, `esp32-03`, `esp32-04` | Each writes only `cde/capteurs/<account>/#` and `cde/etat/<account>`, and reads only `cde/commandes/<account>/#` | One account per module, numbered after the owner's phone extension (`rpi-01` for N.-A. Anillo's module on the Raspberry Pi, 101; `esp32-04` for Alexy's code lock, 104) |
| `esp32` | Writes `cde/capteurs/#`, reads `cde/commandes/#` | Shared account from before the per-module accounts; the log only shows tests with it, in November |

The accounts are in `ansible/inventory/group_vars/mqtt/main.yml` and the access rules in the role's `acl.j2` template. The per-module rules are three `pattern` lines: Mosquitto replaces `%u` with the name of the connected account, so a module can't publish under another module's name.

## Passwords

`vault.yml` is encrypted, so it can stay in the repository. The key that opens it, `~/.vault_pass_cde`, exists only on `ctrl-iac` and must never be committed. Ansible finds it through `ansible.cfg`.

The role writes the passwords in clear to `/etc/mosquitto/passwd.clear` (root only, mode 600), then copies that file to `/etc/mosquitto/passwd` and hashes it with `mosquitto_passwd -U`. An account added by hand to `passwd` therefore disappears the next time the role changes a password.

To change a password, on `ctrl-iac`:

```bash
cd /root/entertainment-center-infra/ansible
ansible-vault edit inventory/group_vars/mqtt/vault.yml
ansible-playbook site.yml --limit mqtt01
```

## Applying the role

```bash
cd /root/entertainment-center-infra/ansible
ansible-playbook site.yml --limit mqtt01 --check --diff    # shows what would change
ansible-playbook site.yml --limit mqtt01
```

## Connecting a Module

| Setting | Value |
| ------- | ----- |
| Wi-Fi | `CDE-IoT`, WPA2, 2.4 GHz, from the Raspberry Pi `lilguy` (`10.10.60.2`). Its password isn't in the repository: ask N.-A. Anillo |
| Address | By DHCP from dc01 (`10.10.60.100` to `.199`), or the module's fixed address from the network log (`10.10.60.11` to `.14`) |
| Broker | `10.10.60.10`, port 1883, **by its address**: VLAN 60 has no DNS server (only `mqtt01` may use fw01's), and no NTP either |
| Account | The module's own account (`esp32-02`, for example), password `vault_mqtt_esp32_02` in the vault |
| Topics | Publish under `cde/capteurs/<account>/…`, its state on `cde/etat/<account>`, and subscribe to `cde/commandes/<account>/…`. Anything else is refused by the access rules |

The modules can't leave VLAN 60 (rule 15): they only reach the broker, in the same VLAN, without going through the firewall.

## The rpi-01 Module

N.-A. Anillo's module runs on the Raspberry Pi `lilguy` (`10.10.60.2`), the same Pi that broadcasts `CDE-IoT`. Its code is in [`iot/rpi-01/`](../../iot/rpi-01/): `capteurs.py` publishes the MQ-2 gas sensor on `gaz` (`normal` or `detecte`), a button on `bouton` (`appuye` or `relache`), the CPU temperature and the number of Wi-Fi clients every 10 seconds, under `cde/capteurs/rpi-01/`. It also publishes `en ligne` or `hors ligne` on `cde/etat/rpi-01`.

According to `cde-capteurs.service`, the script runs as the `cde-capteurs` service from `/opt/cde-capteurs/`, and reads the account, its password and the GPIO numbers from `/etc/cde-capteurs.env` on the Pi. Neither file holds a password in the repository. The Pi belongs to N.-A. Anillo, so changes on it go through him.

## Testing

From `ctrl-iac`, with the `admin` password:

```bash
mosquitto_sub -h 10.10.60.10 -p 1883 -u admin -P '<password>' -t 'cde/#' -v
```

In a second terminal, a message published with the `esp32` account appears in the first one:

```bash
mosquitto_pub -h 10.10.60.10 -p 1883 -u esp32 -P '<password>' -t 'cde/capteurs/test' -m 'bonjour'
```

On `mqtt01`, `sudo tail -f /var/log/mosquitto/mosquitto.log` shows every connection, with the account and the address it comes from.

## Status

As of December 10, 2026:

- **No TLS yet.** The broker listens on 1883 without encryption. The plan is TLS on 8883 with 1883 disabled (network log, section 10.2). It takes a certificate on `mqtt01` and a `listener 8883` block in `cde.conf.j2`, and `mosquitto_port` is the variable to change.
- **VLAN 20 can't reach the broker.** The firewall only allows 8883 from VLAN 20 (rule 3), and nothing listens on that port.
- **In the repository since December 10.** The per-module accounts (run on `mqtt01` since November 30) and the `rpi-01` module (December 7) were only on a local branch of `ctrl-iac`. A dry run of the role from `main` now changes nothing on `mqtt01`; before, it would have gone back to the shared `esp32` account.
- **Which modules connect.** According to the broker's log, Alexy's code lock (`esp32-04`, `10.10.60.12`) has connected since December 4, last on December 9 from 09:18 to 09:37. `rpi-01` published from the Pi on December 7 and hasn't been connected since 15:48 that day; its last gas value stays on the broker as a retained message. `esp32-02` and `esp32-03` have never connected. On the evening of December 10, only the code verifier was connected.
