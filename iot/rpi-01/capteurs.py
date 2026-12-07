#!/usr/bin/env python3
"""Module IoT rpi-01 : bouton (+ MQ-2 en option) vers le courtier MQTT."""
import logging
import os
import signal
import subprocess
import time

import paho.mqtt.client as mqtt
from gpiozero import DigitalInputDevice

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("capteurs")

HOTE = os.environ.get("MQTT_HOTE", "10.10.60.10")
PORT = int(os.environ.get("MQTT_PORT", "1883"))
ID = os.environ["MQTT_ID"]
MDP = os.environ["MQTT_MDP"]

BASE = f"cde/capteurs/{ID}"
SUJET_ETAT = f"cde/etat/{ID}"
SUJET_CMD = f"cde/commandes/{ID}/#"


def entree(var_gpio, var_actif_bas, anti_rebond):
    """Entree numerique ; None si sa variable GPIO n'est pas definie."""
    if not os.environ.get(var_gpio):
        return None
    return DigitalInputDevice(
        int(os.environ[var_gpio]),
        pull_up=None,
        active_state=os.environ.get(var_actif_bas, "1") != "1",
        bounce_time=anti_rebond,
    )


BOUTON = entree("BOUTON_GPIO", "BOUTON_ACTIF_BAS", 0.05)
GAZ = entree("GAZ_GPIO", "GAZ_ACTIF_BAS", 0.2)

try:
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=ID)
except AttributeError:
    client = mqtt.Client(client_id=ID)
client.username_pw_set(ID, MDP)
client.will_set(SUJET_ETAT, "hors ligne", qos=1, retain=True)
client.reconnect_delay_set(1, 30)


def publier(sujet, valeur, retain=False):
    client.publish(f"{BASE}/{sujet}", valeur, qos=1, retain=retain)
    log.info("%s/%s = %s", BASE, sujet, valeur)


def sur_connexion(client, userdata, flags, rc, properties=None):
    if getattr(rc, "is_failure", rc != 0):
        log.error("Connexion refusee par le courtier : %s", rc)
        return
    log.info("Connecte a %s:%s en tant que %s", HOTE, PORT, ID)
    client.publish(SUJET_ETAT, "en ligne", qos=1, retain=True)
    client.subscribe(SUJET_CMD)
    if GAZ:
        publier("gaz", "detecte" if GAZ.is_active else "normal", retain=True)


def sur_message(client, userdata, msg):
    log.info("Commande recue : %s = %s", msg.topic, msg.payload.decode(errors="replace"))


def arreter(*_):
    log.info("Arret demande")
    client.publish(SUJET_ETAT, "hors ligne", qos=1, retain=True)
    client.disconnect()


def temperature_cpu():
    with open("/sys/class/thermal/thermal_zone0/temp") as f:
        return round(int(f.read()) / 1000, 1)


def clients_wifi():
    try:
        sortie = subprocess.run(["/usr/sbin/iw", "dev", "wlan0", "station", "dump"],
                                capture_output=True, text=True, timeout=5).stdout
        return sortie.count("Station ")
    except (OSError, subprocess.SubprocessError):
        return None


if BOUTON:
    BOUTON.when_activated = lambda: publier("bouton", "appuye")
    BOUTON.when_deactivated = lambda: publier("bouton", "relache")
if GAZ:
    GAZ.when_activated = lambda: publier("gaz", "detecte", retain=True)
    GAZ.when_deactivated = lambda: publier("gaz", "normal", retain=True)
log.info("Bouton : %s | Gaz : %s", "actif" if BOUTON else "absent", "actif" if GAZ else "absent")

client.on_connect = sur_connexion
client.on_message = sur_message
EN_MARCHE = True


def fin(*_):
    global EN_MARCHE
    EN_MARCHE = False


signal.signal(signal.SIGTERM, fin)
signal.signal(signal.SIGINT, fin)

client.connect_async(HOTE, PORT, keepalive=30)
client.loop_start()
while EN_MARCHE:
    if client.is_connected():
        publier("temperature", str(temperature_cpu()))
        nombre = clients_wifi()
        if nombre is not None:
            publier("clients_wifi", str(nombre))
    for _ in range(10):
        if not EN_MARCHE:
            break
        time.sleep(1)

log.info("Arret demande")
client.publish(SUJET_ETAT, "hors ligne", qos=1, retain=True).wait_for_publish(2)
client.disconnect()
client.loop_stop()
