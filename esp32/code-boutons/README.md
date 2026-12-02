# Button Code Module (T6.2)

MicroPython code of Alexy's ESP32 module: two buttons, 10 presses, checked by the `code-boutons` service on `mqtt01`; the buzzer gives 1 beep for a right code, 3 for a wrong one, and a right code turns the SG90 servo to unlock the door for 60 seconds.

| File | Contents |
| ---- | -------- |
| `main.py` | The program, started by the board at power-up |
| `config.py` | Wi-Fi network, fixed address, broker, MQTT account and topics, pins |
| `secrets.exemple.py` | Template of `secrets.py` (Wi-Fi and MQTT passwords), which git ignores |

Wiring, flashing, loading and testing: [ESP32 Button Code Module](../../docs/guides/esp32-code-boutons.md).

```bash
mpremote connect /dev/ttyACM0 cp config.py main.py secrets.py : + reset
```
