# ESP32 Button Code Module

Alexy's connected module (task T6.2): you press two buttons 10 times in a given order, the ESP32 sends the sequence to `mqtt01` over MQTT, and a service there checks it against the stored code. The buzzer answers: **1 beep** if the code is right, **3 beeps** if it's wrong. A right code also turns a servo (SG90 360°) that plays the door lock: it unlocks the door for 60 seconds, then locks it again.

| Item | Value |
| ---- | ----- |
| Board | Adafruit Metro ESP32-S3, chip ESP32-S3 N16R8 (16 MB flash, 8 MB PSRAM), powered and programmed over USB-C |
| Firmware | MicroPython 1.29.0, build `ESP32_GENERIC_S3-SPIRAM_OCT` (the board's PSRAM is octal) |
| Code | [`esp32/code-boutons/`](../../esp32/code-boutons/): `main.py`, `config.py` (pins, broker, topics), `secrets.exemple.py` |
| MQTT account | `esp32-04`: the module's number is its owner's phone extension (104) |
| Network | Wi-Fi `CDE-IoT` (VLAN 60), fixed address `10.10.60.12` (ESP32-AD in the [network log](../10-network-log.md)) |
| Broker | `mqtt01`, `10.10.60.10:1883`, by its address: VLAN 60 has no DNS ([Mosquitto guide](mosquitto.md)) |
| Verifier | Service `code-boutons` on `mqtt01`, installed by the `code_boutons` role ([`ansible/code-boutons.yml`](../../ansible/code-boutons.yml)) |
| Stored code | `/root/.cde-secrets/mqtt01/code-esp32-04` on `ctrl-iac`, never in the repository |

## How It Works

```
buttons ─> ESP32 (10 presses) ─Wi-Fi CDE-IoT─> mqtt01: Mosquitto ─> code-boutons service
                                                           <─ answer ─┘
buzzer: 1 beep = right, 3 beeps = wrong, 1 long beep = no answer
servo:  right code = turn to unlock, 60 s later turn back to lock
```

| Topic | Sent by | Message |
| ----- | ------- | ------- |
| `cde/capteurs/esp32-04/code` | The module | `{"id": 17, "code": "1221112122"}`: `1` for button 1, `2` for button 2 |
| `cde/commandes/esp32-04/resultat` | The verifier | `{"id": 17, "ok": true}`, with the same `id`, so the module only accepts the answer to its own attempt |
| `cde/etat/esp32-04` | The module | `en ligne` when it connects, `hors ligne` (MQTT last will) when it drops; kept by the broker (retained) |
| `cde/capteurs/esp32-04/verrou` | The module | `ouvert` or `ferme` whenever the lock moves, and again at each connection; retained, for a future dashboard |

- **On the module:** the red LED (D13) blinks at each press. A sequence left unfinished for 5 seconds is dropped. After the 10th press, the module waits up to 5 seconds for the answer; presses during the wait and the beeps don't count. The RGB LED shows the connection: blue while connecting, green when online, red when the broker can't be reached.
- **On `mqtt01`:** the verifier only answers modules that have a code, compares in constant time, and never writes the codes to its log. There are only 2¹⁰ = 1,024 possible codes, so **after 5 wrong codes in a row, the module is blocked for 60 seconds**: every attempt gets "wrong" (3 beeps), even the right code.
- **The lock:** the servo is an SG90 **360°**, a continuous-rotation servo: its signal sets a direction and a speed (1.5 ms = stop), not an angle. A right code turns it one way for 0.3 seconds (unlocked), and 60 seconds later the other way for 0.3 seconds (locked); in between, the module sends no signal, so it stays still. Another right code while the door is open restarts the 60 seconds without turning it again. The module assumes the door is locked when it starts, and only opens it on an answer from `mqtt01`, never on its own. The settings are in `config.py`: `SERVO_ROTATION_MS`, the two pulses `SERVO_IMPULSION_OUVRIR_US` and `SERVO_IMPULSION_FERMER_US`, and `DUREE_OUVERTURE_S`. A regular SG90 (180°) works too with `SERVO_CONTINU = False`: it then holds the angles `SERVO_FERME` and `SERVO_OUVERT`.
- The module reconnects on its own: it retries Wi-Fi then MQTT every 10 seconds, and keeps reading the buttons meanwhile.

## Wiring

The buttons go between a pin of the digital header and a GND pin; the buzzer module and the servo also need power. No resistor is needed for the buttons: the ESP32's internal pull-ups hold the pins high, and a press pulls them to GND.

| Part | One leg | Other leg |
| ---- | ------- | --------- |
| Button 1 | D5 (GPIO5) | GND |
| Button 2 | D6 (GPIO6) | GND |
| Buzzer module (Adeept, active, pins S, + and −) | **S** to D9 (GPIO9), **+** to 3V3 | **−** to GND |
| Servo SG90 360° | **Orange** (signal) to D10 (GPIO10), **red** to 5V | **Brown** to GND |

- On a four-leg push button, use two legs that are diagonally opposite: two legs on the same side may be connected inside.
- The buzzer module has its own transistor: **S** only switches it, **+** powers it. With + on D9 instead of 3V3, only the module's LED blinks, without sound. If 3V3 is too quiet, try + on 5V.
- `BUZZER_PASSIF = False` (in `config.py`) switches the active buzzer on and off; `True` sends a 2.7 kHz tone, for a passive buzzer. `BUZZER_NIVEAU_SON = 1` means the module sounds when S is high (the Adeept module, whose LED lights then); set it to 0 for a module that sounds when S is at GND.
- The SG90 runs on 5 V (the Metro's **5V** pin, fed by USB) and takes the 3.3 V signal as is. It draws up to about 0.7 A for an instant when it starts moving: if the board restarts when the servo moves, power the servo from a separate 5 V supply, with its GND joined to the board's GND.
- Don't use D0 and D1 (serial port), D13 (the red LED) or GPIO0, 45 and 46 (they decide how the chip starts).

## Installing MicroPython

From a laptop, with `esptool` and `mpremote` (on NixOS: `nix shell nixpkgs#esptool nixpkgs#mpremote`). The serial port `/dev/ttyACM0` belongs to the `dialout` group: run the commands with `sudo`, or add yourself to that group.

1. Download `ESP32_GENERIC_S3-SPIRAM_OCT-<date>-v<version>.bin` from [micropython.org](https://micropython.org/download/ESP32_GENERIC_S3/).
2. Put the board in download mode: hold **BOOT**, press and release **RESET**, then release **BOOT**.
3. Erase the flash and write the firmware at address 0:
   ```bash
   esptool --chip esp32s3 --port /dev/ttyACM0 erase-flash
   esptool --chip esp32s3 --port /dev/ttyACM0 write-flash 0 ESP32_GENERIC_S3-SPIRAM_OCT-20260824-v1.29.0.bin
   ```
4. Press **RESET**. `mpremote connect /dev/ttyACM0 repl` then shows the MicroPython prompt (Ctrl-] to leave).

This replaces CircuitPython, which the board came with. The files of its `CIRCUITPY` drive were saved on Alexy's laptop before the first flash, on December 1, 2026.

## Loading the Code

1. In `esp32/code-boutons/`, copy `secrets.exemple.py` to `secrets.py` and fill in the two passwords. `secrets.py` is ignored by git.
   - **Wi-Fi `CDE-IoT`:** ask N.-A. Anillo; it isn't in the repository.
   - **MQTT:** `vault_mqtt_esp32_04` in the Mosquitto vault on `ctrl-iac`. On December 1, 2026, the per-module accounts were only in commit `a3ca103` (local branch `esp32` of the `ctrl-iac` clone, not pushed): `git show esp32:ansible/inventory/group_vars/mqtt/vault.yml > /tmp/v.yml && ansible-vault view /tmp/v.yml; shred -u /tmp/v.yml`.
2. Copy the three files to the board and restart it:
   ```bash
   cd esp32/code-boutons
   mpremote connect /dev/ttyACM0 cp config.py main.py secrets.py : + reset
   ```
3. Watch what it does: `mpremote connect /dev/ttyACM0 repl` shows the presses, the connection and each answer. Connecting interrupts the program (`arrete (Ctrl-C)`); press **RESET** or Ctrl-D to start it again.

`main.py` starts by itself whenever the board is powered, from USB or any 5 V supply.

## The Verifier on mqtt01

```bash
cd /root/entertainment-center-infra/ansible
ansible-playbook code-boutons.yml --check --diff    # shows what would change
ansible-playbook code-boutons.yml
```

The role installs `python3-paho-mqtt`, creates the `code-boutons` system user, and writes:

| File on `mqtt01` | Contents |
| ---------------- | -------- |
| `/usr/local/bin/verifier-code` | The service ([source](../../ansible/roles/code_boutons/files/verifier-code)) |
| `/etc/code-boutons/config.json` | MQTT account and the codes, mode 640, readable by the service only |
| `/etc/systemd/system/code-boutons.service` | Runs as `code-boutons`, restarted if it stops |

It logs in with the `tableau` account, which already reads `cde/capteurs/#` and writes `cde/commandes/#`, so the broker needed no change. Its settings are in [`roles/code_boutons/defaults/main.yml`](../../ansible/roles/code_boutons/defaults/main.yml): the modules that have a code (`code_boutons_modules`), the number of failures before blocking, and how long.

**Reading or choosing the code**, on `ctrl-iac`:

```bash
cat /root/.cde-secrets/mqtt01/code-esp32-04                   # the current code
printf '%s\n' 1221112122 > /root/.cde-secrets/mqtt01/code-esp32-04   # choose another one (10 digits, 1 or 2)
```

After a change, run `ansible-playbook code-boutons.yml` again. The role generates a random code the first time; it never overwrites the file.

**Adding a module:** add its account (`esp32-01` for extension 101, and so on) to `code_boutons_modules`, then run the playbook: the module gets its own code file. The module uses the same `main.py`, with its account and fixed address in `config.py`.

**Logs:** `sudo journalctl -u code-boutons -f` on `mqtt01` shows each attempt (`esp32-04 : essai 17, bon code`), never the code itself.

## Testing

Without the module, from `ctrl-iac`, as the module's account. In one terminal:

```bash
mosquitto_sub -h 10.10.60.10 -u esp32-04 -P '<password>' -t 'cde/commandes/esp32-04/resultat' -v
```

In another:

```bash
mosquitto_pub -h 10.10.60.10 -u esp32-04 -P '<password>' -q 1 -t cde/capteurs/esp32-04/code -m '{"id": 1, "code": "<the code>"}'
```

The first terminal shows `{"id": 1, "ok": true}`; with any other code, `"ok": false`. Watch everything the module sends with the `admin` account: `mosquitto_sub -h 10.10.60.10 -u admin -P '<password>' -t 'cde/#' -v`.

## Troubleshooting

| Symptom | Likely cause and check |
| ------- | ---------------------- |
| The RGB LED stays blue | No Wi-Fi. The serial output (`mpremote connect /dev/ttyACM0 repl`) says why every 10 seconds: `no ap found` means `CDE-IoT` isn't in range (it's the Pi in the lab, next to `pve`), `wrong password` means `WIFI_MOT_DE_PASSE` in `secrets.py` is wrong |
| The RGB LED is red | Wi-Fi works, MQTT doesn't: wrong MQTT password, or `mqtt01` is down. The broker's log (`/var/log/mosquitto/mosquitto.log`) shows refused logins |
| 1 long beep after the 10th press | No answer within 5 s: the `code-boutons` service is stopped (`systemctl status code-boutons` on `mqtt01`), or the module just lost its connection |
| Always 3 beeps, even with the right code | The module is blocked for 60 s after 5 failures: wait. Otherwise, check the code on `ctrl-iac`, then that the verifier's log shows `bon code` |
| A press counts twice, or not at all | A loose wire, or a button between two legs that are connected inside: use diagonal legs |
| The buzzer module's LED blinks, but nothing sounds | **+** isn't powered: S goes to D9, + to 3V3 (or 5V), − to GND |
| The buzzer sounds all the time and stops when it should beep | The module sounds when S is low: `BUZZER_NIVEAU_SON = 0` in `config.py` |
| The servo doesn't move | Its wires: orange on D10, red on 5V (not 3V3), brown on GND. It only moves when the lock opens or closes |
| The servo keeps spinning | A 360° servo with `SERVO_CONTINU = False`: the angles are read as speeds. Set `SERVO_CONTINU = True` |
| The board restarts when the servo moves | The servo's current spike drops the supply: power it from a separate 5 V source, GNDs joined |
| The lock turns too far, not enough, or the wrong way | 360° servo: change `SERVO_ROTATION_MS`, or swap the two `SERVO_IMPULSION_*_US` values. Regular servo: `SERVO_FERME` and `SERVO_OUVERT` (0 to 180). Then copy `config.py` to the board |
| `mpremote` can't open `/dev/ttyACM0` | Permissions: `sudo`, or the `dialout` group |

## Status

As of December 1, 2026:

- The verifier runs on `mqtt01`. Tested from `ctrl-iac` as `esp32-04`: the right code got `"ok": true` and a wrong one `"ok": false`. A second run of the playbook changes nothing.
- The board (ESP32-S3 N16R8: 16 MB flash, 8 MB octal PSRAM) runs MicroPython 1.29.0 with the module's code. Its `secrets.py` holds both passwords. Away from the lab it reports `no ap found` every 10 seconds and keeps trying.
- **Tested at home on December 1**, the module on a phone hotspot and the laptop relaying to the broker through `ctrl-iac` (`ssh -L <laptop address>:1883:10.10.60.10:1883 ctrl-iac`, with port 1883 opened for a moment in the laptop's firewall): the module connected as `esp32-04`, the right code and a wrong one got the right answers with the real buttons: 1 beep and the 360° servo unlocking then locking, or 3 beeps. Afterwards, the board got its `CDE-IoT` configuration back. The test on `CDE-IoT`, in the lab, is still to do.
- The `esp32-04` account comes from commit `a3ca103` on `ctrl-iac`, which isn't pushed yet.
