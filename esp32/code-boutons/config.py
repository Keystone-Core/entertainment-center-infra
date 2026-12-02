# Reglages du module a deux boutons (T6.2). Les mots de passe sont dans
# secrets.py (voir secrets.exemple.py), jamais dans le depot.

# Wi-Fi des objets connectes (Raspberry Pi lilguy, VLAN 60)
WIFI_SSID = "CDE-IoT"

# Adresse fixe du module dans le journal reseau (ESP32-AD). Mettre None
# pour une adresse DHCP de dc01 (10.10.60.100 a .199).
# (adresse, masque, passerelle, DNS) : le VLAN 60 n'a ni DNS ni NTP.
ADRESSE = ("10.10.60.12", "255.255.255.0", "10.10.60.1", "10.10.60.1")

# Courtier MQTT sur mqtt01, par son adresse
COURTIER = "10.10.60.10"
PORT = 1883

# Compte MQTT du module = numero du poste telephonique (104 -> esp32-04).
# Les regles du courtier limitent chaque compte a ses propres sujets.
COMPTE = "esp32-04"
SUJET_CODE = "cde/capteurs/" + COMPTE + "/code"
SUJET_RESULTAT = "cde/commandes/" + COMPTE + "/resultat"
SUJET_ETAT = "cde/etat/" + COMPTE
SUJET_VERROU = "cde/capteurs/" + COMPTE + "/verrou"   # "ouvert" ou "ferme", retenu

# Broches de l'Adafruit Metro ESP32-S3 (D5 = GPIO5, etc.)
BOUTON_1 = 5          # D5, l'autre patte du bouton sur GND
BOUTON_2 = 6          # D6, l'autre patte du bouton sur GND
BUZZER = 9            # D9 vers le + du buzzer, le - sur GND
LED = 13              # D13, DEL rouge de la carte : clignote a chaque appui
NEOPIXEL = 46         # DEL RGB de la carte : bleu = connexion, vert = en ligne, rouge = hors ligne
SERVO = 10            # D10 vers le fil orange (signal) du SG90 ; rouge sur 5V, marron sur GND

# Servomoteur SG90 qui joue le verrou de la porte : ferme au demarrage,
# ouvert apres un bon code, refermee seul apres DUREE_OUVERTURE_S.
SERVO_FERME = 0       # angle verrouille, en degres
SERVO_OUVERT = 90     # angle deverrouille
DUREE_OUVERTURE_S = 60

# Buzzer passif (il lui faut une frequence) ou actif (il sonne seul sous
# tension). Le mode passif fait aussi sonner un buzzer actif.
BUZZER_PASSIF = True
BUZZER_FREQUENCE = 2700

LONGUEUR_CODE = 10
ANTI_REBOND_MS = 30
DELAI_SAISIE_MS = 5000      # saisie abandonnee apres 5 s sans appui
DELAI_REPONSE_MS = 5000     # attente de la reponse de mqtt01
