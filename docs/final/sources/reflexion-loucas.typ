#import "commun.typ": *

#set document(title: "Réflexion individuelle, Loucas Viens", author: "Loucas Viens")
#set text(font: "IBM Plex Sans", size: 10.2pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: true, leading: 0.6em, spacing: 0.9em)
#set page(paper: "us-letter", margin: (x: 2cm, top: 1.7cm, bottom: 1.6cm))
#set list(indent: 0.5em, spacing: 0.6em)

#grid(columns: (1fr, auto), gutter: 1.2em,
  [#text(size: 15pt, weight: "semibold", fill: sarcelle)[Réflexion individuelle sur le travail d'équipe] \
   #text(fill: gris)[Loucas Viens, équipe 004, projet d'implantation de réseaux, 11 décembre 2026]],
  align(right + bottom, text(size: 8.5pt, fill: gris)[Chef de projet en S12–S13 \ Lots 1, 2, 4, 5 et 7])
)
#v(0.3em)
#line(length: 100%, stroke: 0.6pt + trame)

*Mon rôle.* J'ai installé Proxmox (T1.1), le réseau physique et les VLAN (T1.2), le VPN Xray (T2.2), le proxy Caddy et le HTTPS (T2.4), Active Directory (T4.1), mon script d'automatisation (T5.4), la suite \*arr (T7.2) et le panneau de jeux AMP (T7.4). J'ai été chef de projet aux semaines 12 et 13, et responsable de trois risques ajoutés à l'AMDEC : la coupure de courant, l'inspection TLS du cégep et le dégât d'eau.

*Points forts, gestion collective.* L'OTP donnait à chaque lot un responsable, qui le livrait et le démontrait. La rotation du chef de projet, prévue au plan de management, a fait coordonner l'équipe à chacun de nous. L'AMDEC, révisée quatre fois, a mené au démarrage automatique des VM et au capteur d'eau. Les 65 demandes de fusion sur GitHub gardent la trace de chaque changement.

*Points forts, gestion individuelle.* Mes 62 contributions au dépôt sont toutes passées par une demande de fusion. Quand le réseau du cégep a bloqué les solutions prévues, j'ai adapté la conception : un VPN qui sort au lieu d'entrer, et des certificats obtenus par le DNS, sans port ouvert. Décrit en code, Caddy m'a pris 2 heures au lieu de 6 pour 14 sites. Au total, mes tâches ont pris 57 heures sur les 60 prévues.

*Axes d'amélioration.*
- *Estimer avec l'environnement.* Mes estimations l'ignoraient : 14 heures au lieu de 8 pour le VPN, 12 au lieu de 8 pour le réseau, faute d'avoir testé tôt le réseau du cégep.
- *Tester un redémarrage complet.* Je n'avais pas activé le démarrage automatique de toutes les VM : après la coupure du 27 novembre, celle des sauvegardes est restée éteinte trois jours.
- *Faire relire mon travail.* J'ai fusionné moi-même 45 de mes 46 demandes de fusion, sans relecture d'un équipier.
- *Séparer les mots de passe.* Un mot de passe administrateur temporaire reste commun à cinq services.
- *Lire la courbe en S.* Comme chef de projet, je l'ai remplie sans la lire : l'erreur de valeur acquise n'a été corrigée que le 7 décembre.

*Pistes pour de futurs travaux d'équipe.*
- Tester les dépendances externes (réseau de l'école, filtre DNS, Wi-Fi) dès la première semaine.
- Prévoir dans l'OTP un test de redémarrage complet après chaque lot d'infrastructure.
- Faire relire chaque demande de fusion par un autre équipier : c'est aussi le former sur les pièces centrales (hyperviseur, pare-feu, VPN, proxy).
- Utiliser dès le départ un gestionnaire de mots de passe d'équipe.

*Impact de l'IAG.* J'ai fait mes 62 contributions avec Claude Code : code Ansible, guides, diagnostics et vérifications avant les démonstrations. Il m'a aussi aidé à préparer ma présentation et une première version de cette page, que j'ai relue et adaptée. Le gain de temps est réel. Le risque, c'est de livrer ce que je ne comprends pas : les démonstrations m'obligeaient à tout expliquer sans l'assistant, et je vérifie chaque résultat sur la machine. J'ai aussi appris à lui fixer des limites avant qu'il agisse : ne pas toucher au SSH du pare-feu, à la redirection du VPN ni aux mots de passe des utilisateurs.
