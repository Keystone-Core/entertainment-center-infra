#import "commun.typ": *

#set document(title: "Réflexion individuelle, Nicolas-André Anillo", author: "Nicolas-André Anillo")
#set text(font: "IBM Plex Sans", size: 10.2pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: true, leading: 0.6em, spacing: 0.9em)
#set page(paper: "us-letter", margin: (x: 2cm, top: 1.7cm, bottom: 1.6cm))
#show raw: set text(font: "IBM Plex Mono", size: 0.94em)
#set list(indent: 0.5em, spacing: 0.6em)

#grid(columns: (1fr, auto), gutter: 1.2em,
  [#text(size: 15pt, weight: "semibold", fill: sarcelle)[Réflexion individuelle sur le travail d'équipe] \
   #text(fill: gris)[Nicolas-André Anillo, équipe 004, projet d'implantation de réseaux, 11 décembre 2026]],
  align(right + bottom, text(size: 8.5pt, fill: gris)[Chef de projet en S6–S7 et S14–S15 \ Lots 1, 2, 5, 6 et 7])
)
#v(0.3em)
#line(length: 100%, stroke: 0.6pt + trame)

*Mon rôle.* J'ai écrit les rôles Ansible (T1.4), le plan d'adressage (T1.6), installé le pare-feu pfSense et ses règles (T2.1, T2.3), le courtier MQTT (T6.1), Jellyfin et les deux postes de projection (T7.1), et le script de sauvegarde du pare-feu `pfbackup.py` (T5.1). Pour le lot 6, j'ai monté le réseau des objets connectés : le Raspberry Pi diffuse le Wi-Fi `CDE-IoT` dans le VLAN 60, chaque module a son compte MQTT, et mon propre module publie un capteur de gaz, un bouton et la température. J'ai été chef de projet au lancement (S6–S7) et à la fin (S14–S15).

*Points forts, gestion collective.* L'AMDEC a vraiment guidé nos décisions. Le risque « connectivité des ESP32 », coté 18 dès le 16 octobre, nous a forcés à trouver une solution : brancher le Pi sur une carte libre du serveur plutôt que de modifier la switch et le lien des autres VLAN. La rotation du chef de projet a aussi bien marché : chacun a tenu le budget et l'AMDEC, et GitHub gardait la trace des décisions d'un mandat à l'autre.

*Points forts, gestion individuelle.* Je n'ai jamais corrigé une panne seulement à la main : chaque correction est entrée dans le rôle Ansible, et j'ai vérifié chaque rôle avec un second passage à `changed=0`. Les quatre pannes des postes de salle (noyau sans pilote graphique, Xorg absent, décodeurs vidéo, film en `.mov`) sont maintenant dans le code, et un poste recréé par Terraform est configuré sans intervention manuelle. J'ai aussi gardé la sécurité en tête : vault, SSH par clé, WPA2 seul, moindre privilège.

*Axes d'amélioration.*
- *Coordonner la fin du projet.* Comme chef de projet en S14–S15, je devais répartir les tests, la documentation, le rapport et la présentation pendant que chacun, moi compris, terminait sa partie technique. Les postes de salle ont fonctionné le 30 novembre et mon module IoT le 7 décembre : la fin de projet s'est faite en même temps que la livraison, et pas après.
- *Estimer en tenant compte de l'IA.* J'ai terminé mes tâches en 28 heures sur les 48 prévues. Avec l'IA, la configuration allait beaucoup plus vite que ce que j'avais estimé (Mosquitto : 3 heures sur 6, pfSense : 3 sur 8, le plan d'adressage : 2 sur 6). Mes estimations supposaient un travail sans IA : elles étaient trop prudentes, et la planification ne reflétait pas ma vraie capacité.
- *Réutiliser le temps gagné.* Les heures économisées n'ont pas été replanifiées. J'aurais pu les mettre plus tôt sur ce qui restait en retard, comme le réseau des ESP32 ou la préparation de la fin du projet.

*Pistes pour de futurs travaux d'équipe.*
- Estimer avec l'IA en tête, et réviser l'estimation après la première tâche terminée pour ajuster les suivantes.
- Quand une tâche finit plus vite, réaffecter le temps gagné à la rencontre suivante, au lieu de le laisser se perdre.
- Planifier la fin du projet dès la semaine 12 : qui teste quoi, qui écrit quelle section, avant que les livraisons s'empilent.

*Impact de l'IAG.* J'ai utilisé Claude pendant tout le projet, et le gain de temps a été majeur. Il me guidait étape par étape, diagnostiquait les pannes à partir de mes captures d'écran (le noyau sans pilote graphique, la bibliothèque `lgpio` du Pi 5) et m'aidait à tenir l'AMDEC, le classeur et la documentation à jour. Le risque, c'est la dépendance : à force de suivre les étapes, j'ai parfois exécuté une commande sans savoir où j'étais. Une commande lancée deux fois a doublé des lignes dans un rôle, et l'IA a supposé un mauvais port de switch et une mauvaise broche avant qu'une mesure sur la machine donne la bonne. J'ai aussi affiché un mot de passe dans une capture que je lui envoyais, et j'ai dû le changer. Je retiens qu'il faut comprendre ce qu'une commande fait avant de la lancer, et toujours vérifier le résultat sur la machine.
