#import "commun.typ": *

#set document(title: "Réflexion individuelle, Joshua Leclerc", author: "Joshua Leclerc")
#set text(font: "IBM Plex Sans", size: 10.2pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: true, leading: 0.6em, spacing: 0.9em)
#set page(paper: "us-letter", margin: (x: 2cm, top: 1.7cm, bottom: 1.6cm))
#show raw: set text(font: "IBM Plex Mono", size: 0.94em)
#set list(indent: 0.5em, spacing: 0.6em)

#grid(columns: (1fr, auto), gutter: 1.2em,
  [#text(size: 15pt, weight: "semibold", fill: sarcelle)[Réflexion individuelle sur le travail d'équipe] \
   #text(fill: gris)[Joshua Leclerc, équipe 004, projet d'implantation de réseaux, 11 décembre 2026]],
  align(right + bottom, text(size: 8.5pt, fill: gris)[Chef de projet en S10–S11 \ Lots 4, 5 et 7])
)
#v(0.3em)
#line(length: 100%, stroke: 0.6pt + trame)

*Mon rôle.* J'ai livré les services Windows du centre : le serveur de courriel hMailServer (T4.2), la gestion des billets avec osTicket (T4.3), les sauvegardes avec Veeam Backup & Replication (T4.4) et l'antivirus Microsoft Defender (T4.5). J'ai aussi monté le tableau de bord Homarr, qui réunit les accès à tous les services du centre (T7.3), et écrit mon script individuel, qui vérifie chaque matin la sauvegarde Veeam et ouvre lui-même un billet dans osTicket quand elle échoue (T5.3). J'ai été chef de projet aux semaines 10 et 11, pour le suivi des services Linux et Windows et de MQTT.

*Points forts, gestion collective.* L'AMDEC a guidé nos décisions. Quand un équipier a manqué la semaine 10, pendant mon mandat de chef de projet, le risque est apparu au tableau, on s'est partagé ses tâches et les services Windows ont quand même été livrés à temps. Le système de billets que j'ai monté est devenu le canal de soutien de l'équipe, avec un département par personne, et chaque demande y garde sa trace. GitHub, de son côté, gardait la trace des décisions d'un mandat de chef de projet à l'autre.

*Points forts, gestion individuelle.* J'ai cherché à rendre mon travail reproductible et vérifié, plutôt que bricolé à la main. La configuration d'osTicket (départements, agents, catégories) tient dans un script relançable sans créer de doublon, et la stratégie de groupe de Defender est créée par script, pas cliquée. Surtout, je n'ai pas supposé que mes sauvegardes fonctionnaient : j'ai testé une vraie restauration de `tick01`, et la chaîne compte une sauvegarde complète et des incrémentales, quinze points au total. Pour Defender, un test EICAR sur chaque poste a confirmé la détection.

*Axes d'amélioration.*
- Mes estimations supposaient un travail sans IA. J'ai terminé mes six tâches en 39 heures sur les 50 prévues, surtout parce que la configuration allait plus vite que prévu (Defender : 4 h sur 8, Homarr : 5 sur 8, le script : 4 sur 6). Comme mes coéquipiers, j'aurais dû réviser mes estimations après les premières tâches.
- La tâche Defender était planifiée comme « Defender for Endpoint », qui demande une licence que nous n'avions pas. J'ai livré Microsoft Defender Antivirus par stratégie de groupe à la place. C'était la bonne solution, mais j'aurais dû soulever la question de la licence dès la définition, et non en cours d'implantation, pour faire approuver l'écart plus tôt.
- Au début, j'ai réutilisé le même mot de passe pour la base d'osTicket et des comptes de service. J'aurais dû générer un secret distinct par service dès le départ, comme l'équipe le faisait déjà avec le coffre d'Ansible.

*Pistes pour de futurs travaux d'équipe.*
- Estimer en tenant compte de l'IA, et réviser l'estimation après la première tâche terminée pour ajuster les suivantes.
- Régler les contraintes de licence et d'environnement dès la définition, pour éviter de changer de solution en cours de route.
- Un secret distinct et généré par service dès le premier jour, gardé dans un coffre et jamais réutilisé.

*Impact de l'IAG.* J'ai utilisé Claude pendant tout le projet, et le gain de temps a été réel. Il me guidait étape par étape et diagnostiquait les pannes à partir de mes captures d'écran : la connexion de Veeam à Proxmox échouait à cause d'une faute de frappe dans l'adresse de l'hôte, et le module Veeam 13 exigeait PowerShell 7.6 — deux causes trouvées en lisant la machine, pas en devinant. Le risque, c'est la dépendance : à force de suivre les étapes, j'ai parfois lancé une commande sans savoir où j'étais, et l'IA a supposé un mauvais nom de serveur avant qu'une vérification sur la machine donne le bon. J'ai aussi envoyé à l'IA des captures où un mot de passe était visible, et j'ai dû le changer. Je retiens qu'il faut comprendre ce qu'une commande fait avant de la lancer, vérifier le résultat sur la machine, et ne jamais lui montrer un secret.
