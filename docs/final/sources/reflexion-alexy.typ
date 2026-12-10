#import "commun.typ": *

#set document(title: "Réflexion individuelle, Alexy Després", author: "Alexy Després")
#set text(font: "IBM Plex Sans", size: 10.2pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: true, leading: 0.6em, spacing: 0.9em)
#set page(paper: "us-letter", margin: (x: 2cm, top: 1.7cm, bottom: 1.6cm))
#show raw: set text(font: "IBM Plex Mono", size: 0.94em)
#set list(indent: 0.5em, spacing: 0.6em)

#grid(columns: (1fr, auto),
  [#text(size: 15pt, weight: "semibold", fill: sarcelle)[Réflexion individuelle sur le travail d'équipe] \
   #text(fill: gris)[Alexy Després, équipe 004, projet d'implantation de réseaux, 11 décembre 2026]],
  align(right + bottom, text(size: 8.5pt, fill: gris)[Chef de projet en S8–S9 \ Lots 1, 3, 5 et 6])
)
#v(0.3em)
#line(length: 100%, stroke: 0.6pt + trame)

*Mon rôle.* J'ai créé les serveurs Linux avec Terraform (T1.3), monté le cluster Kubernetes qui sert le site du centre (T1.5), installé la téléphonie FreePBX (T3.1), le serveur web (T3.2) et la supervision Netdata (T3.3), écrit le script de sauvegarde vérifiée du site (T5.2) et construit la serrure à code ESP32 (T6.2). J'ai aussi été chef de projet aux semaines 8 et 9, et j'ai comparé la documentation à l'infrastructure réelle le 30 novembre.

*Points forts, gestion collective.* Chaque service avait une personne responsable de le livrer et de le démontrer, et ça a bien fonctionné. Quand un équipier a été indisponible en semaine 10, le risque est apparu dans l'AMDEC, on s'est partagé ses tâches et les services Windows ont été livrés à temps. Les demandes de fusion sur GitHub sont devenues notre revue entre équipiers, et on y retrouve encore pourquoi chaque décision a été prise.

*Points forts, gestion individuelle.* Mes serveurs sont décrits en code, donc je peux les reconstruire sans crainte. `voip01` a été recréé deux fois le 9 novembre, lors d'un changement d'image Debian, sans rien perdre. J'ai aussi pris l'habitude de vérifier sur la machine avant d'écrire quoi que ce soit dans un document, et c'est la méthode que j'ai suivie pour la revue du 30 novembre.

*Axes d'amélioration.*
- Mes estimations étaient trop optimistes. Le lot 3 est le seul qui dépasse son budget (22 heures pour 17), surtout à cause de FreePBX (9 h pour 5) et du site web (8 h pour 4). Le serveur web est devenu le site complet du centre, ce qui était un bon résultat, mais j'aurais dû faire réviser l'estimation quand le travail a grossi.
- Comme chef de projet, j'ai rempli les outils sans assez les lire. L'erreur dans le calcul de la valeur acquise existait déjà pendant mon mandat et je ne l'ai pas vue, parce que je saisissais les heures sans regarder la courbe.
- J'ai commencé l'ESP32 trop tard. J'attendais que le point d'accès Wi-Fi soit prêt alors que j'aurais pu tester la carte sur un autre réseau, et le problème de WPA1 n'a été réglé que le 4 décembre.

*Pistes pour de futurs travaux d'équipe.*
- Revoir les estimations à mi-parcours avec la courbe en S, et faire vérifier les formules du suivi par un second équipier dès la première semaine.
- Tester chaque dépendance externe (réseau du cégep, Wi-Fi, matériel) dès le début, même avec une maquette.
- Pousser mon travail dans le dépôt le jour même, pour que l'équipe le voie.

*Impact de l'IAG.* J'ai beaucoup utilisé Claude Code : sur mes 53 contributions au dépôt, 35 ont été faites avec lui. Je m'en servais surtout pour les rôles Ansible, la documentation et le diagnostic de pannes, et mes tâches d'automatisation ont été plus courtes que prévu en partie grâce à lui. Ses réponses sont souvent plausibles et parfois fausses, donc je n'accepte plus un résultat avant de l'avoir vérifié sur la machine. Une fois, je lui ai demandé de corriger le Raspberry Pi d'un coéquipier, et il a refusé de s'y connecter sans l'accord du propriétaire. Sur le moment, ça m'a frustré. Mon coéquipier a fait la correction lui-même, et avec du recul je pense que c'était la bonne règle.
