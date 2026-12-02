# Mosquitto MQTT Broker

`mqtt01` runs Mosquitto, the broker the ESP32 modules talk to (task T6.1; each team member's module is task T6.2). The `mosquitto` Ansible role, called from [`ansible/site.yml`](../../ansible/site.yml) for the `mqtt` group, installs and configures it.

| Item      | Value                                                                       |
| --------- | --------------------------------------------------------------------------- |
| Host      | `mqtt01` (VM 6010), `10.10.60.10`, VLAN 60, Debian 13, 1 vCPU, 512 MB RAM, 4 GB disk |
| Version   | Mosquitto 2.0.21 (Debian packages `mosquitto` and `mosquitto-clients`)      |
| Listener  | `1883/TCP`, **without TLS** for now (see [Status](#status))                 |
| Clients   | The ESP32 modules in VLAN 60; `ctrl-iac` on 1883 and 8883 for tests (alias `PORTS_MQTT`) |
| Accounts  | Anonymous access is refused; see below                                      |
| Passwords | `ansible/inventory/group_vars/mqtt/vault.yml`, encrypted with Ansible Vault |
| Files     | `/etc/mosquitto/conf.d/cde.conf` (listener), `/etc/mosquitto/acl`, `/etc/mosquitto/passwd`; messages kept in `/var/lib/mosquitto`, log in `/var/log/mosquitto/mosquitto.log` |

## Accounts and topics

| Account   | Topics                                                      | Use                  |
| --------- | ----------------------------------------------------------- | -------------------- |
| `admin`   | Read and write on everything                                | Administration, tests |
| `esp32`   | Writes `cde/capteurs/#`, reads `cde/commandes/#`            | ESP32 modules        |
| `tableau` | Reads `cde/capteurs/#`, writes `cde/commandes/#`            | Dashboard; the code verifier of the [button modules](esp32-code-boutons.md) |

The accounts are in `ansible/inventory/group_vars/mqtt/main.yml` and the access rules in the role's `acl.j2` template.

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
| Account | `esp32`, password `vault_mqtt_esp32` in the vault |
| Topics | Publish under `cde/capteurs/…` and subscribe to `cde/commandes/…` (the `esp32` account's rules). Give each module its own sub-topic, so the modules' messages don't mix |

The modules can't leave VLAN 60 (rule 15): they only reach the broker, in the same VLAN, without going through the firewall.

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

As of November 30, 2026:

- **No TLS yet.** The broker listens on 1883 without encryption. The plan is TLS on 8883 with 1883 disabled (network log, section 10.2). It takes a certificate on `mqtt01` and a `listener 8883` block in `cde.conf.j2`, and `mosquitto_port` is the variable to change.
- **VLAN 20 can't reach the broker.** The firewall only allows 8883 from VLAN 20 (rule 3), and nothing listens on that port.
- **No ESP32 module is connected yet.** The broker's log only shows tests from `ctrl-iac` and from `mqtt01` itself. Since November 27, the modules can join `CDE-IoT`, the Wi-Fi of the Raspberry Pi at `10.10.60.2` (pve's `nic2`), which is bridged into VLAN 60. dc01 gives them an address from `10.10.60.100` to `.199`, relayed by fw01; the plan's fixed addresses (`.11` to `.14`) still work.
- **Work in progress, not in the repository yet.** On November 30, the role was run from a local `esp32` branch of the `ctrl-iac` clone, committed there (`a3ca103`) but not pushed. `mqtt01` therefore also has one account per module, `esp32-01` to `esp32-04`, and access rules based on the account name: each one writes `cde/capteurs/<account>/#` and `cde/etat/<account>`, and reads `cde/commandes/<account>/#`. `tableau` can also read `cde/etat/#`. A module's number is its owner's phone extension (`esp32-04` for extension 104). Since December 1, Alexy's module uses `esp32-04` ([guide](esp32-code-boutons.md)). Once these changes are pushed, the tables above must follow.
