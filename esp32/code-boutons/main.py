# Module a deux boutons (T6.2) : un code de 10 appuis, verifie par mqtt01.
# Bon code : 1 bip, et le servomoteur deverrouille la porte pour 60 s.
# Mauvais code : 3 bips. Pas de reponse du serveur : 1 bip long.
# Guide : docs/guides/esp32-code-boutons.md
import json
import os
import time

import machine
import network
from umqtt.simple import MQTTClient

import config

try:
    import secrets
except ImportError:
    secrets = None


def secret(nom):
    return getattr(secrets, nom, "") if secrets else ""


class Bouton:
    """Un bouton entre une broche et GND, avec la resistance de tirage interne."""

    def __init__(self, broche, valeur):
        self.pin = machine.Pin(broche, machine.Pin.IN, machine.Pin.PULL_UP)
        self.valeur = valeur
        self.resynchroniser()

    def resynchroniser(self):
        self.stable = self.lu = self.pin.value()
        self.depuis = time.ticks_ms()

    def appui(self):
        """Vrai une seule fois par appui, quand la broche est restee basse 30 ms."""
        v = self.pin.value()
        maintenant = time.ticks_ms()
        if v != self.lu:
            self.lu, self.depuis = v, maintenant
        elif v != self.stable and time.ticks_diff(maintenant, self.depuis) >= config.ANTI_REBOND_MS:
            self.stable = v
            return v == 0
        return False


class Buzzer:
    def __init__(self):
        broche = machine.Pin(config.BUZZER)
        if config.BUZZER_PASSIF:
            self.pwm = machine.PWM(broche, freq=config.BUZZER_FREQUENCE, duty_u16=0)
        else:
            self.pwm = None
            self.son = config.BUZZER_NIVEAU_SON
            self.pin = machine.Pin(config.BUZZER, machine.Pin.OUT, value=1 - self.son)

    def _sonne(self, oui):
        if self.pwm:
            self.pwm.duty_u16(32768 if oui else 0)
        else:
            self.pin.value(self.son if oui else 1 - self.son)

    def bips(self, nombre, duree=150, pause=150):
        for i in range(nombre):
            self._sonne(True)
            time.sleep_ms(duree)
            self._sonne(False)
            if i < nombre - 1:
                time.sleep_ms(pause)


class Servo:
    """SG90 : une impulsion toutes les 20 ms. Classique : de 0,5 ms (0 degre) a
    2,4 ms (180 degres). 360 degres : 1,5 ms = arret, l'ecart donne sens et vitesse."""

    def __init__(self, broche):
        # duty_ns dans le constructeur donne "PWM is inactive" (MicroPython 1.29) :
        # demarrer a duty_u16=0, puis regler l'impulsion avec duty_ns().
        self.pwm = machine.PWM(machine.Pin(broche), freq=50, duty_u16=0)

    def arret(self):
        """Plus d'impulsion : le servo ne bouge plus."""
        self.pwm.duty_u16(0)

    def angle(self, degres):
        degres = max(0, min(180, degres))
        self.pwm.duty_ns(500000 + degres * (2400000 - 500000) // 180)

    def depart(self):
        """Au demarrage : verrouille (classique) ou immobile (360 degres)."""
        if config.SERVO_CONTINU:
            self.arret()
        else:
            self.angle(config.SERVO_FERME)

    def mouvement(self, ouvrir):
        if config.SERVO_CONTINU:
            self.pwm.duty_ns(1000 * (config.SERVO_IMPULSION_OUVRIR_US if ouvrir else config.SERVO_IMPULSION_FERMER_US))
            time.sleep_ms(config.SERVO_ROTATION_MS)
            self.arret()
        else:
            self.angle(config.SERVO_OUVERT if ouvrir else config.SERVO_FERME)


class Voyant:
    """DEL RGB de la carte, si elle repond."""

    COULEURS = {"connexion": (0, 0, 10), "en_ligne": (0, 10, 0), "hors_ligne": (10, 0, 0)}

    def __init__(self):
        try:
            import neopixel
            self.pixel = neopixel.NeoPixel(machine.Pin(config.NEOPIXEL), 1)
        except Exception:
            self.pixel = None

    def etat(self, nom):
        if self.pixel:
            self.pixel[0] = self.COULEURS[nom]
            self.pixel.write()


boutons = [Bouton(config.BOUTON_1, "1"), Bouton(config.BOUTON_2, "2")]
buzzer = Buzzer()
led = machine.Pin(config.LED, machine.Pin.OUT, value=0)
voyant = Voyant()
servo = Servo(config.SERVO)
porte_ouverte = False
fermeture = 0
wlan = network.WLAN(network.STA_IF)
client = None
reponse = None
prochain_essai = 0
# Numero de chaque essai, pour reconnaitre sa reponse ; aleatoire au demarrage
compteur = int.from_bytes(os.urandom(2), "big")


# Etats du Wi-Fi, pour dire pourquoi la connexion n'aboutit pas
ETATS_WIFI = {getattr(network, n): n[5:].lower().replace("_", " ")
              for n in ("STAT_NO_AP_FOUND", "STAT_WRONG_PASSWORD", "STAT_ASSOC_FAIL",
                        "STAT_HANDSHAKE_TIMEOUT", "STAT_BEACON_TIMEOUT", "STAT_IDLE")
              if hasattr(network, n)}


def demarrer_wifi():
    if not secret("WIFI_MOT_DE_PASSE"):
        print("Wi-Fi : WIFI_MOT_DE_PASSE manque dans secrets.py")
        return
    if not wlan.active():
        wlan.active(True)
        try:
            network.hostname(config.COMPTE)
        except Exception:
            pass
        if config.ADRESSE:
            wlan.ifconfig(config.ADRESSE)
    etat = wlan.status()
    if etat == network.STAT_CONNECTING:
        return
    if etat in ETATS_WIFI:
        print("Wi-Fi :", config.WIFI_SSID, "-", ETATS_WIFI[etat])
    # La puce relance la connexion seule ; l'arreter avant d'en demander une
    # autre, sinon elle repond "Wifi Internal State Error".
    try:
        wlan.disconnect()
    except OSError:
        pass
    try:
        print("Wi-Fi : connexion a", config.WIFI_SSID)
        wlan.connect(config.WIFI_SSID, secret("WIFI_MOT_DE_PASSE"))
    except OSError as e:
        print("Wi-Fi : echec,", e)


def recevoir(sujet, message):
    global reponse
    try:
        reponse = json.loads(message)
    except ValueError:
        pass


def perdre_connexion(erreur):
    global client
    print("MQTT : connexion perdue,", erreur)
    try:
        client.sock.close()
    except Exception:
        pass
    client = None
    voyant.etat("hors_ligne")


def publier_verrou():
    """Etat du verrou sur MQTT, retenu par le courtier pour un futur tableau de bord."""
    if client is None:
        return
    try:
        client.publish(config.SUJET_VERROU, b"ouvert" if porte_ouverte else b"ferme", retain=True)
    except Exception as e:
        perdre_connexion(e)


def verrou(ouvrir):
    """Ouvre ou ferme ; une ouverture (re)lance le compte a rebours. Le servo ne
    bouge qu'au changement d'etat : un servo 360 degres tournerait trop loin."""
    global porte_ouverte, fermeture
    if ouvrir:
        fermeture = time.ticks_add(time.ticks_ms(), config.DUREE_OUVERTURE_S * 1000)
    if ouvrir == porte_ouverte:
        return
    servo.mouvement(ouvrir)
    porte_ouverte = ouvrir
    if ouvrir:
        print("porte deverrouillee pour", config.DUREE_OUVERTURE_S, "s")
    else:
        print("porte verrouillee")
    publier_verrou()


def maintenir_connexion():
    """Relance le Wi-Fi puis MQTT toutes les 10 s, sans bloquer les boutons longtemps."""
    global client, prochain_essai
    if client is not None or time.ticks_diff(time.ticks_ms(), prochain_essai) < 0:
        return
    prochain_essai = time.ticks_add(time.ticks_ms(), 10000)
    if not wlan.isconnected():
        voyant.etat("connexion")
        demarrer_wifi()
        return
    try:
        c = MQTTClient(config.COMPTE, config.COURTIER, config.PORT,
                       config.COMPTE, secret("MQTT_MOT_DE_PASSE"), keepalive=60)
        c.set_last_will(config.SUJET_ETAT, b"hors ligne", retain=True, qos=1)
        c.set_callback(recevoir)
        c.connect()
        c.subscribe(config.SUJET_RESULTAT, qos=1)
        c.publish(config.SUJET_ETAT, b"en ligne", retain=True, qos=1)
        client = c
        voyant.etat("en_ligne")
        publier_verrou()
        print("MQTT : connecte a", config.COURTIER, "comme", config.COMPTE, "- adresse", wlan.ifconfig()[0])
    except Exception as e:
        print("MQTT : echec,", e)
        voyant.etat("hors_ligne")


def verifier(code):
    """True si mqtt01 accepte le code, False s'il le refuse, None sans reponse."""
    global compteur, reponse
    if client is None:
        return None
    compteur = (compteur + 1) % 65536
    ident = compteur
    reponse = None
    try:
        client.publish(config.SUJET_CODE, json.dumps({"id": ident, "code": code}), qos=1)
        debut = time.ticks_ms()
        while time.ticks_diff(time.ticks_ms(), debut) < config.DELAI_REPONSE_MS:
            client.check_msg()
            if reponse is not None and reponse.get("id") == ident:
                return bool(reponse.get("ok"))
            time.sleep_ms(20)
    except Exception as e:
        perdre_connexion(e)
    return None


def principal():
    code = ""
    dernier_appui = dernier_ping = led_eteinte = time.ticks_ms()
    voyant.etat("connexion")
    servo.depart()
    print("Module", config.COMPTE, "pret : bouton 1 sur GPIO", config.BOUTON_1, ", bouton 2 sur GPIO", config.BOUTON_2)
    while True:
        maintenir_connexion()
        maintenant = time.ticks_ms()

        for b in boutons:
            if b.appui():
                code += b.valeur
                dernier_appui = maintenant
                led.value(1)
                led_eteinte = time.ticks_add(maintenant, 80)
                print("appui", b.valeur, "(" + str(len(code)) + "/" + str(config.LONGUEUR_CODE) + ")")
        if led.value() and time.ticks_diff(maintenant, led_eteinte) >= 0:
            led.value(0)

        if porte_ouverte and time.ticks_diff(maintenant, fermeture) >= 0:
            verrou(False)

        if code and time.ticks_diff(maintenant, dernier_appui) > config.DELAI_SAISIE_MS:
            print("saisie abandonnee apres", len(code), "appuis")
            code = ""

        if len(code) >= config.LONGUEUR_CODE:
            resultat = verifier(code)
            code = ""
            if resultat is True:
                print("code accepte")
                buzzer.bips(1)
                verrou(True)
            elif resultat is False:
                print("code refuse")
                buzzer.bips(3)
            else:
                print("pas de reponse de mqtt01")
                buzzer.bips(1, duree=1000)
            # Les appuis pendant l'attente et les bips ne comptent pas
            for b in boutons:
                b.resynchroniser()

        if client is not None and time.ticks_diff(maintenant, dernier_ping) > 30000:
            dernier_ping = maintenant
            try:
                client.ping()
                client.check_msg()
            except Exception as e:
                perdre_connexion(e)

        time.sleep_ms(5)


try:
    principal()
except KeyboardInterrupt:
    print("arrete (Ctrl-C)")
except Exception as e:
    print("erreur :", e, "- redemarrage dans 5 s")
    time.sleep(5)
    machine.reset()
