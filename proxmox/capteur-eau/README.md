# Water Sensor in the Rack

A water sensor sits in the rack. If it detects water for 30 seconds in a row, `pve` shuts itself down cleanly, VMs first.

| File                     | Where                                                                  |
| ------------------------ | ---------------------------------------------------------------------- |
| `capteur-eau`            | Raspberry Pi `lilguy` (`10.10.60.2`): `/usr/local/bin/capteur-eau`      |
| `surveiller-eau`         | `pve`: `/usr/local/sbin/surveiller-eau`                                 |
| `surveiller-eau.service` | `pve`: `/etc/systemd/system/surveiller-eau.service`                     |
| `capteur-eau.conf`       | `pve`: `/etc/cde/capteur-eau.conf` (mode and delay)                     |

## Wiring

The sensor is a probe plate on a comparator module (LM393) with four pins: `A`, `S`, `+` and `-`.

| Module pin | Pi pin        | Use                                                              |
| ---------- | ------------- | ---------------------------------------------------------------- |
| `+`        | 35 (GPIO19)   | Power, switched by the Pi for the self-test (3.3 V)              |
| `S`        | 37 (GPIO26)   | Signal: 1 when dry, 0 when wet                                   |
| `-`        | 25 (GND)      | Ground                                                           |
| `A`        | None          | Analog output; the Pi has no analog input                         |

Never power the module from 5 V: its `S` output would then bring 5 V to a GPIO pin. The plate plugs into the module's two-pin connector, either way round.

## How It Works

1. Every 5 seconds, `pve` runs `ssh nicolas_anillo@10.10.60.2 lire` with the key `/root/.ssh/capteur_eau`. On the Pi, that key only runs the script: `restrict,command="/usr/local/bin/capteur-eau",from="10.10.10.10"` in `authorized_keys`. The Pi's host key is pinned in `/etc/cde/capteur-eau.known_hosts`. The Pi never connects to `pve`: VLAN 10 may open SSH to VLAN 60 (rule 1), not the other way round (rule 15).
2. The Pi answers one word:

   | Answer            | Meaning                                                                                       |
   | ----------------- | --------------------------------------------------------------------------------------------- |
   | `sec`             | Dry                                                                                           |
   | `eau`             | Water: `S` is held at 0 while the `+` and `-` wires are connected                              |
   | `s-debranche`     | The `S` wire is loose: pin 37 follows the Pi's internal pull resistor                          |
   | `alim-debranchee` | The `+` or `-` wire is loose. The module's potentiometer, between `+` and `-`, normally pulls pin 35 to 0 when the Pi stops powering it; a loose wire leaves it at 1 |

   An unpowered module also holds `S` at 0, like water. The wire check above is what tells them apart.
3. Every 60 seconds while dry, `pve` runs `autotest`: the Pi cuts the module's power (`S` must drop to 0), restores it (`S` must come back to 1) and checks the `+` and `-` wires.
4. `pve` shuts down (`shutdown -h now`; Proxmox stops the VMs first) only if all of these hold:
   - the answer is `eau` for 30 seconds in a row;
   - a self-test has passed since the service started;
   - `/etc/cde/arret-eau.desactive` doesn't exist;
   - `MODE=reel` in `/etc/cde/capteur-eau.conf`. With `MODE=simulation`, it only logs that `pve` would have been shut down.

   Any other answer, or a Pi that doesn't answer, only logs a warning: a broken sensor or Pi never shuts `pve` down.

## Status (November 30, 2026)

Running on `pve` in **real** mode (`MODE=reel`): water for 30 seconds shuts `pve` down. The configuration used for the tests is kept in `/etc/cde/capteur-eau.conf.simulation`. Checked:

- Self-test on the module: 3 out of 3 (power cut: `S` = 0; power back: `S` = 1); wire check: pin 35 held at 0 by the module.
- From `pve`: `lire` answers `sec`, `autotest` answers `autotest-ok`, and any other command (`id`, `cat /etc/shadow`) is refused.
- Test mode, five cases: water for the full delay (would shut down), a sensor never verified (no shutdown), loose wire and Pi unreachable (warnings only), short water (nothing), shutdown disabled (no shutdown).
- The service in simulation, then in real mode: "capteur : sec" and "autotest reussi".

Not tested yet: real water, and an actually loose `+` or `-` wire.

## Using It

On `pve`:

```bash
journalctl -u surveiller-eau -f          # live log
touch /etc/cde/arret-eau.desactive        # disable the shutdown (maintenance, tests)
rm /etc/cde/arret-eau.desactive           # enable it again
```

`MODE=simulation` in `/etc/cde/capteur-eau.conf` only logs that `pve` would have been shut down; `MODE=reel` (the current setting) shuts it down. Run `systemctl restart surveiller-eau` after a change. After a shutdown, someone has to power `pve` on again on site.

Test the logic without hardware (it never shuts anything down):

```bash
TEST_LECTURES="sec sec eau eau eau eau eau sec" /usr/local/sbin/surveiller-eau
TEST_AUTOTEST="autotest-echec" TEST_LECTURES="sec eau eau eau eau eau" /usr/local/sbin/surveiller-eau
```

## Installing It Again

1. On the Pi: `sudo install -m 755 capteur-eau /usr/local/bin/capteur-eau`.
2. On `pve`: copy `surveiller-eau` to `/usr/local/sbin/`, the unit to `/etc/systemd/system/` and `capteur-eau.conf` to `/etc/cde/`.
3. On `pve`: `ssh-keygen -t ed25519 -N "" -C capteur-eau@pve -f /root/.ssh/capteur_eau`, then add the public key to the Pi's `~nicolas_anillo/.ssh/authorized_keys` with the `restrict,command=...,from=...` prefix shown above.
4. Pin the Pi's host key in `/etc/cde/capteur-eau.known_hosts` (from a host that already trusts it, like `ctrl-iac`), then `systemctl enable --now surveiller-eau`.

## Limits

- No MQTT message: `pve` can't reach `mqtt01` on 1883 (only `ctrl-iac` may). Alarms go to `pve`'s journal and to `wall`.
- `lilguy` is Nicolas-André Anillo's Pi. The key was added to `nicolas_anillo`'s `authorized_keys`; the file from before is `authorized_keys.avant-capteur-eau`.
- The Pi's clock isn't synchronized; it doesn't matter, since `pve` times the delay.
