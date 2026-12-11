#import "commun.typ": *

#let d = json("donnees/classeur.json")
#let ind = d.indicateurs
#let sem = d.semaines

#set document(title: "Rapport final, équipe 004", author: ("Nicolas-André Anillo", "Alexy Després", "Joshua Leclerc", "Loucas Viens"))
#set text(font: "IBM Plex Sans", size: 10pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: true, leading: 0.62em, spacing: 0.95em)
#set page(paper: "us-letter", margin: (x: 2.2cm, top: 2.3cm, bottom: 2.2cm))
#show raw: set text(font: "IBM Plex Mono", size: 0.94em)
#set heading(numbering: "1.1")
#show heading: set text(fill: sarcelle, weight: "semibold")
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  v(0.4em)
  block(below: 1em, text(size: 17pt, it))
}
#show heading.where(level: 2): set block(above: 1.5em, below: 0.75em)
#show heading.where(level: 2): set text(size: 12.5pt)
#show heading.where(level: 3): set text(size: 10.5pt)
#set figure(gap: 0.7em)
#show figure.where(kind: image): set figure(supplement: [Figure])
#set figure.caption(separator: [ – ])
#show figure.caption: set text(size: 8.6pt, fill: gris)
#show figure.where(kind: table): set figure.caption(position: top)
#set list(indent: 0.6em, spacing: 0.7em)
#set enum(indent: 0.6em, spacing: 0.7em)
#show link: set text(fill: sarcelle)

// ---------------------------------------------------------------- Page titre
#page(margin: (x: 2.4cm, y: 2.4cm), header: none, footer: none)[
  #set par(justify: false)
  #text(size: 10pt, fill: gris)[Cégep de Sherbrooke, Département d'informatique \ Techniques de l'informatique, Projet d'implantation de réseaux]
  #v(1fr)
  #text(size: 11pt, weight: "semibold", fill: ambre)[Étape 3 : rapport final de travail d'équipe]
  #v(0.4em)
  #text(size: 26pt, weight: "semibold", fill: sarcelle)[Implantation d'une infrastructure réseau et de services]
  #v(0.2em)
  #text(size: 15pt, fill: encre)[pour le Centre de divertissement de l'Estrie]
  #v(2.2em)
  #grid(columns: (auto, 1fr), column-gutter: 1.4em, row-gutter: 0.7em,
    text(fill: gris)[Équipe], text(weight: "semibold")[004, groupe 04320],
    text(fill: gris)[Équipiers], [Nicolas-André Anillo \ Alexy Després \ Joshua Leclerc \ Loucas Viens],
    text(fill: gris)[Présenté à], [Domingo Palao-Munoz],
    text(fill: gris)[Date], [11 décembre 2026],
  )
  #v(1fr)
  #text(size: 8.8pt, fill: gris)[Code et documentation : #link("https://github.com/Keystone-Core/entertainment-center-infra")[`github.com/Keystone-Core/entertainment-center-infra`]]
]

#set page(
  header: context {
    if counter(page).get().first() > 2 {
      set text(size: 8pt, fill: gris)
      grid(columns: (1fr, auto), [Équipe 004, rapport final], [Centre de divertissement de l'Estrie])
    }
  },
  footer: context {
    set text(size: 8pt, fill: gris)
    align(right, counter(page).display())
  },
)
#counter(page).update(1)

// ---------------------------------------------------------------- Table des matieres
#page(header: none)[
  #text(size: 17pt, weight: "semibold", fill: sarcelle)[Table des matières]
  #v(0.8em)
  #show outline.entry.where(level: 1): set block(above: 0.9em)
  #show outline.entry.where(level: 1): set text(weight: "semibold")
  #outline(title: none, indent: 1.4em, depth: 2)
]

// ================================================================ Introduction
#heading(numbering: none)[Introduction]

Ce rapport clôt le projet d'implantation réalisé par l'équipe 004 pour le Centre de divertissement de l'Estrie (CDE), une organisation fictive de quatre employés qui diffuse des films, héberge des serveurs de jeux et offre des postes publics. La planification remise en septembre fixait les fonctions à livrer, les risques, les tâches, le budget et l'échéancier. L'implantation a suivi, de la semaine 6 (28 septembre 2026) au 11 décembre 2026.

La première partie reprend chaque outil de planification (contexte, définition, cahier des charges fonctionnel, AMDEC, plan de management, OTP, budgets, Gantt et courbe en S) dans son état final, avec les modifications apportées en cours de route et l'appréciation de l'équipe. Les parties suivantes présentent le réseau tel qu'il a été implanté, les solutions matérielles et logicielles retenues, la conclusion sur le travail d'équipe et l'usage de l'intelligence artificielle générative (IAG).

Les chiffres de gestion viennent du classeur de l'équipe, un fichier Excel partagé dans Teams et rempli chaque semaine, dans sa version du 10 décembre (semaines 6 à 15). L'état technique a été vérifié le 9 décembre sur le serveur Proxmox, dans la configuration du pare-feu et sur chaque service. Quand la documentation dit autre chose que l'infrastructure, ce rapport suit l'infrastructure, et l'annexe A liste ces vérifications.

// ================================================================ 1. Planification
= Planification du projet

== Contexte du projet (révision)

L'organisation est la même qu'en septembre (mêmes activités, quatre employés, un établissement à Sherbrooke). Les conditions d'implantation ont toutefois imposé quatre changements que la planification n'avait pas prévus.

- Le serveur est dans le laboratoire du cégep, sans adresse publique. Son interface d'administration et l'interface WAN du pare-feu sont sur le réseau du cégep (10.85.2.0/24), derrière un FortiGate qui bloque la catégorie DNS « jeux » et qui a inspecté le trafic TLS le 30 novembre.
- L'accès à distance passe donc par un tunnel sortant. Un pont Xray installé sur le serveur Proxmox se connecte à un serveur Xray hors du centre, et le serveur VPN prévu dans le VLAN 20 n'a pas été déployé.
- Les réseaux du personnel (30), des salles (50) et de la téléphonie (70) ont été fusionnés dans le VLAN 20 (version 1.1 du journal réseau). Il reste cinq VLAN, et les postes publics, les objets connectés et la DMZ sont toujours isolés.
- Les quatre postes du personnel (Windows 11) et les deux postes de salle (kiosques Jellyfin) sont des machines virtuelles sur le même serveur. Les douze postes publics ont leur réseau, mais aucun PC n'y a été installé.

#figure(caption: [Organisation et infrastructure, prévu et réalisé])[
  #tableau(colonnes: (auto, 1fr, 1fr),
    th[Élément], th[Planification (septembre)], th[Réalisé (décembre)],
    [Organisation], [Centre de divertissement, 4 employés, Sherbrooke], [Inchangée],
    [Serveur], [Un serveur physique sous Proxmox VE], [`pve` : Proxmox VE 9.2, 40 fils, 251 Go de RAM, 1,1 To de stockage pour les VM],
    [Machines], [18 serveurs et équipements prévus], [21 VM et 1 conteneur, dont 19 en marche; 9 serveurs Linux et les 2 postes de salle créés par Terraform],
    [Pare-feu], [pfSense ou OPNsense, en VM], [pfSense 2.9 (`fw01`), 38 règles, refus par défaut],
    [VPN], [Tailscale, puis serveur Xray dans le VLAN 20], [Pont Xray sortant sur `pve`],
    [Réseau], [8 VLAN], [5 VLAN (10, 20, 40, 60, 80)],
    [Postes du personnel], [4 PC physiques (VLAN 30)], [4 VM Windows 11 jointes au domaine (VLAN 20)],
    [Postes de salle], [2 PC (VLAN 50)], [2 VM Debian en kiosque Jellyfin (VLAN 20), depuis début décembre],
    [Postes publics], [12 PC (VLAN 40)], [VLAN 40 et ses règles prêts; aucun PC],
  )
]

== Définition du projet (révision)

*But.* Doter le CDE d'un réseau segmenté et des services d'une entreprise (annuaire, courriel, téléphonie, sauvegardes, supervision), hébergés sur un seul serveur et assez documentés pour qu'une petite équipe les administre.

*Objectifs.* Livrer les quatorze fonctions principales du cahier des charges (section 1.3) d'ici le 11 décembre 2026, dans le budget à ± 10 %, avec au moins un script d'automatisation et un module connecté par équipier.

#figure(caption: [Portée du projet, révisée])[
  #tableau(colonnes: (1fr, 1fr),
    th[Inclus], th[Exclu ou reporté],
    [Réseau segmenté en VLAN, pare-feu et accès à distance par VPN], [Courriel externe (aucun enregistrement MX publiable depuis le cégep)],
    [Annuaire Active Directory, DNS et DHCP], [Contenu des serveurs de jeux (bloqué par le filtre DNS du cégep)],
    [Courriel interne, tickets, sauvegardes, protection des postes], [Sources de téléchargement de la suite \*arr (décision d'équipe)],
    [Téléphonie IP, serveur web, supervision, tableau de bord], [Achat des fournitures (onduleur, disque, câblage)],
    [Création et configuration des serveurs Linux en code (Terraform, Ansible)], [Installation des 12 postes publics physiques],
    [Courtier MQTT et modules connectés], [TLS sur le courtier MQTT (port 8883)],
    [*Ajouts :* capteur d'eau qui arrête le serveur, serrure à code ESP32, site web public sur Kubernetes], [],
  )
]

*Livrables.* L'infrastructure en service; le dépôt GitHub (code Terraform et Ansible, scripts, journal réseau, 19 guides techniques, démonstrations); le classeur de suivi; les démonstrations d'avancement; ce rapport, la présentation du 11 décembre et le kiosque du 16 décembre.

*Changements depuis la définition.* Le VPN passe de Tailscale à Xray (2 novembre), la téléphonie d'Asterisk seul à FreePBX (interface web pour le personnel), osTicket passe de Windows à Debian (application PHP), et les huit VLAN deviennent cinq. Trois éléments ont été ajoutés à la suite de l'AMDEC ou des démonstrations : le capteur d'eau, la serrure à code ESP32 et la sauvegarde vérifiée du site web.

== Cahier des charges fonctionnel final

Le cahier des charges garde le format de la planification. Chaque fonction a un critère d'appréciation, un niveau et une classe de flexibilité, de F0 (impératif) à F3 (très négociable). Deux colonnes ont été ajoutées pour le résultat vérifié le 9 décembre et le statut. Dix des quatorze fonctions principales sont atteintes et quatre le sont en partie. Les trois fonctions secondaires sont atteintes, et deux des sept contraintes (Fc1 et Fc4) sont partielles.

#figure(caption: [Fonctions principales : critère, niveau, classe et résultat])[
  #tableau(colonnes: (auto, 1.55fr, 0.95fr, 0.9fr, auto, 2.1fr, auto), alignements: (left, left, left, left, center, left, left), taille: 7.9pt,
    th[No], th[Désignation], th[Critère], th[Niveau], th[Cl.], th[Résultat au 9 décembre], th[Statut],
    [Fp1], [Accès à distance sécurisé], [Disponibilité], [99 % ± 1 %], [F1], [VPN Xray en service par le pont sur `pve`; mène aux VLAN avec les droits du VLAN 10], atteint,
    [Fp2], [Courriel interne et externe], [Comptes desservis], [4 employés], [F0], [hMailServer sert les 4 employés à l'interne (SMTP, IMAP vérifiés); pas de courriel externe], partiel,
    [Fp3], [Protection contre les menaces], [Postes protégés], [100 %], [F0], [Pare-feu à refus par défaut (38 règles); Defender géré par GPO sur les postes et `dc01`], atteint,
    [Fp4], [Téléphonie IP], [Postes], [4 ± 1], [F2], [FreePBX 17 : 4 postes avec messagerie, groupe d'appel 600, téléphone de bureau et logiciels sur les PC], atteint,
    [Fp5], [Serveur de développement web], [Pile LAMP], [Oui], [F1], [`web01` : Apache, PHP 8.4, MariaDB 11.8], atteint,
    [Fp6], [Tickets de support], [Suivi des demandes], [Interface web], [F1], [osTicket 1.18 sur `tick01`, alimenté par la boîte de support], atteint,
    [Fp7], [Suivi des ressources], [Données par hôte], [CPU, RAM, disque], [F1], [Netdata : les 9 serveurs Linux envoient leurs mesures à `mon01` (vérifié : 9 hôtes)], atteint,
    [Fp8], [Automatisation], [Scripts], [1 par équipier], [F0], [Terraform et Ansible; 4 scripts individuels T5.1 à T5.4 en service], atteint,
    [Fp9], [Sauvegardes], [Type de copie], [Totale et incrémentale], [F0], [Veeam chaque nuit (`dc01`, `mail01`, `tick01`); copie vérifiée du site (T5.2) et du pare-feu (T5.1)], atteint,
    [Fp10], [Objets connectés (MQTT)], [Modules connectés], [≥ 1 par équipier], [F1], [2 modules sur 4 ont publié : la serrure ESP32 d'Alexy (code vérifié le 4 décembre) et le capteur de gaz du Raspberry Pi], partiel,
    [Fp11], [Annuaire centralisé], [Comptes gérés], [Centralisé], [F0], [Active Directory `cde.lan`, DNS et DHCP; employés importés par T5.4], atteint,
    [Fp12], [Postes publics isolés], [Postes isolés], [12], [F0], [VLAN 40 isolé et relais DHCP prêts; aucun PC installé], partiel,
    [Fp13], [Diffusion dans les salles], [Salles], [2], [F1], [2 postes de salle en kiosque Jellyfin (VM), en marche depuis début décembre], atteint,
    [Fp14], [Serveurs de jeux], [Panneau unique], [Oui], [F1], [Panneau AMP en service, sans serveur de jeu (filtre DNS du cégep)], partiel,
  )
]

#figure(caption: [Fonctions secondaires et contraintes])[
  #tableau(colonnes: (auto, 1.6fr, 1fr, auto, 2.2fr, auto), alignements: (left, left, left, center, left, left), taille: 7.9pt,
    th[No], th[Désignation], th[Niveau], th[Cl.], th[Résultat], th[Statut],
    [Fs1], [Centraliser l'affichage de la supervision], [Services internes], [F2], [Homarr sur `dash01`, 14 tuiles], atteint,
    [Fs2], [Diffuser du multimédia et en automatiser la gestion], [Accès du personnel], [F3], [Jellyfin, Sonarr, Radarr, Prowlarr, qBittorrent (sans source, par décision)], atteint,
    [Fs3], [Orchestrer des conteneurs], [Cluster fonctionnel], [F3], [k3s 1.36 sur `k3s01` : site public, MariaDB et phpMyAdmin], atteint,
    [Fc1], [Répartir Linux et Windows selon le mérite technique], [Windows : annuaire, courriel, tickets, sauvegardes], [F2], [osTicket sur Debian (application PHP) : écart toléré], partiel,
    [Fc2], [Un serveur physique unique], [1 serveur], [F0], [Tout tient sur `pve`], atteint,
    [Fc3], [Administrable par une petite équipe], [4 personnes], [F1], [Serveurs décrits en code, 19 guides techniques], atteint,
    [Fc4], [Sécurité et confidentialité], [Chiffrement, droits], [F1], [HTTPS partout, mots de passe générés; MQTT encore sans TLS], partiel,
    [Fc5], [Respecter le budget], [± 10 %], [F1], [Prévision à +2,9 % des lots, couverte par la provision], atteint,
    [Fc6], [Livrer dans les délais], [11 décembre 2026], [F0], [Infrastructure, rapport et présentation livrés], atteint,
    [Fc7], [HTTPS sur les services web], [100 %], [F1], [14 sites avec certificats Let's Encrypt valides jusqu'en février 2027 (vérifié)], atteint,
  )
]

=== Modifications

- *Fp1* : Xray remplace Tailscale (2 novembre). Le serveur VPN prévu (`10.10.20.200`) n'existe pas; le pont sortant sur `pve` le remplace.
- *Fp4* : FreePBX remplace Asterisk seul. Le niveau (4 postes ± 1) est tenu.
- *Fp10* : le niveau « un module par équipier » n'est atteint qu'à moitié. Le point d'accès `CDE-IoT` diffusait en WPA1, que le micrologiciel des ESP32 refuse; il est passé en WPA2 le 4 décembre, et la serrure d'Alexy a vérifié un mauvais puis un bon code dans l'heure (journal du vérificateur sur `mqtt01`).
- *Fp13* : la planification prévoyait deux PC, et les postes de salle sont des machines virtuelles. Les deux salles sont desservies. Passer à du matériel demanderait de brancher deux PC au VLAN 20 et de leur appliquer le même rôle Ansible.
- *Fc1* : osTicket est passé sur Debian, puisque c'est une application PHP.

=== Appréciation de l'outil

Le cahier des charges a surtout servi à la fin. Comme chaque fonction a un critère mesurable, chaque résultat du tableau a été vérifié sur l'infrastructure. Pendant l'implantation, les classes de flexibilité ont fixé l'ordre de travail : les fonctions F0 (courriel, annuaire, sauvegardes, automatisation) sont passées en premier, et les changements acceptés en cours de route (VPN, téléphonie, osTicket, postes de salle) touchent des fonctions F1 ou F2.

Le cahier a été écrit avant que l'équipe connaisse le réseau du cégep. Le courriel externe (Fp2) et les serveurs de jeux (Fp14) dépendent de ce réseau, et une contrainte comme « fonctionner derrière le pare-feu du cégep, sans adresse publique » aurait signalé ces deux risques dès septembre.

== AMDEC

L'AMDEC évalue chaque risque selon sa gravité (G), sa fréquence (F) et sa non-détection (ND), de 1 à 4; la criticité est leur produit, et une action est prioritaire à partir de 15. La version initiale (21 septembre) comptait onze risques. L'équipe l'a révisée quatre fois pendant l'implantation : le 16 octobre, le 2 novembre, le 9 novembre et le 30 novembre. Chaque révision ajoute un bloc sous les précédents dans le classeur, de sorte que l'historique reste lisible.

#figure(image("figures/amdec-revisions.svg", width: 92%), caption: [Risques évalués et risques prioritaires à chaque révision de l'AMDEC])

La révision du 2 novembre, au plus fort des travaux, compte seize risques, dont douze prioritaires. Parmi eux figuraient l'indisponibilité temporaire de Joshua Leclerc (lot 4) et la surcharge des équipiers qui reprenaient ses tâches. Le 9 novembre, la plupart étaient fermés. La révision du 30 novembre suit la coupure de courant du 27 novembre, après laquelle trois VM sont restées arrêtées et le courtier MQTT n'a pas redémarré.

#figure(caption: [Révision finale de l'AMDEC (30 novembre) et constat au 9 décembre])[
  #tableau(colonnes: (1.25fr, 1.9fr, auto, auto, 2.2fr), alignements: (left, left, center, center, left), taille: 7.8pt,
    th[Fonction], th[Mode de défaillance], th[C], th[Après], th[Constat sur l'infrastructure, 9 décembre],
    [Alimentation électrique], [Redémarrage incomplet après la coupure du 27 novembre], [*36*], [8], [Les 16 VM de service et `ctrl-iac` démarrent avec l'hôte; seuls `veeam-worker` et les postes du personnel ne le font pas. L'onduleur n'a pas été acheté.],
    [T6.1 Mosquitto], [Courtier arrêté après un redémarrage], [*27*], [6], [Courtier et vérificateur de codes actifs.],
    [`ctrl-iac` et code], [Travail fait sur `ctrl-iac` hors du dépôt], [*18*], [6], [Corrigé le 10 décembre : les postes de salle et les comptes MQTT par module, restés dans des commits locaux, sont maintenant dans le dépôt (PR \#80 et \#81).],
    [Lot 6 ESP32], [Aucun module connecté avant la démo], [*18*], [6], [Deux modules ont publié (serrure ESP32 et capteur de gaz).],
    [Accès Internet], [Inspection TLS par le FortiGate du cégep], [*16*], [8], [Certificats HTTPS valides jusqu'au 2 février 2027 au moins.],
    [Stockage (`vm-data`)], [Saturation du pool], [*16*], [4], [54,6 % utilisé (52 % le 30 novembre).],
    [Raspberry Pi `lilguy`], [Horloge non synchronisée], [*16*], [2], [Non vérifié.],
    [Baie du serveur], [Infiltration d'eau près de `pve`], [12], [4], [Surveillance active; capteur « sec ».],
    [\*arr et AMP], [Mot de passe administrateur commun à cinq services], [12], [3], [Non vérifié.],
    [Capteur d'eau], [Arrêt de `pve` sans eau réelle], [8], [4], [Aucun arrêt intempestif depuis le 30 novembre.],
    [T7.4 AMP], [Serveur de jeux non démontrable], [8], [8], [Risque accepté (décision du 20 novembre).],
    [T2.4 Caddy], [Routes ou certificats HTTPS en échec], [3], [3], [Fermé : 14 sites répondent.],
    [T1.5 Kubernetes], [Cluster non fonctionnel], [3], [3], [Fermé : 8 pods en marche.],
  )
]

=== Utilité de l'outil pendant le projet

Deux révisions ont mené directement à du travail technique. Après celle du 9 novembre, l'équipe a étendu les sauvegardes Veeam et testé une restauration. Après celle du 30 novembre, les VM de service démarrent avec l'hôte, et un capteur d'eau arrête proprement le serveur après 30 secondes d'eau. L'AMDEC a aussi donné un nom à des risques que personne ne surveillait, comme le travail laissé sur `ctrl-iac` hors du dépôt.

Les révisions ont toutefois suivi les incidents plus qu'elles ne les ont prévus. La saturation du stockage, cotée 36 le 9 novembre, est restée « à discuter » pendant plusieurs semaines.

== Plan de management

Le plan prévoyait quatre membres responsables chacun d'une portion du projet, une rencontre de suivi hebdomadaire et un chef de projet en rotation aux deux semaines, chargé de la rencontre, de l'AMDEC et du budget à jour. Les documents vivaient dans Teams et, pour la version technique, dans GitHub.

#figure(caption: [Rotation du chef de projet et responsabilités principales])[
  #tableau(colonnes: (auto, auto, 1fr), taille: 8.4pt,
    th[Semaines], th[Chef de projet], th[Responsabilités techniques principales de l'équipe],
    [S6–S7], [Nicolas-André Anillo], [Nicolas-André : Ansible, adressage, pare-feu, MQTT, Jellyfin],
    [S8–S9], [Alexy Després], [Alexy : Terraform, k3s, téléphonie, site web, Netdata],
    [S10–S11], [Joshua Leclerc], [Joshua : courriel, tickets, Veeam, Defender, Homarr],
    [S12–S13], [Loucas Viens], [Loucas : Proxmox, réseau, Active Directory, VPN, Caddy, \*arr, AMP],
    [S14–S15], [Nicolas-André Anillo], [Équipe : tests, documentation, présentation],
  )
]

=== Expérience tirée de son application

La rotation a fait passer chaque équipier par la gestion, mais elle a coupé la continuité. Une erreur dans le calcul de la valeur acquise a traversé plusieurs mandats avant d'être corrigée le 7 décembre : chaque chef de projet remplissait le classeur, mais aucun ne relisait les courbes des mandats précédents.

La rencontre hebdomadaire a été maintenue et durait environ une heure. Cette durée a justifié de ramener le lot 0 de 70 à 32 heures (section 1.7).

Quand Joshua Leclerc a été indisponible en semaine 10, l'AMDEC a rendu le risque visible et l'équipe s'est partagé ses tâches. Le 9 novembre, le risque était fermé et les services Windows étaient livrés dans leur fenêtre.

Dans les faits, l'équipe s'est coordonnée dans GitHub. Près de 70 demandes de fusion (*pull requests*) acceptées gardent la trace de chaque changement et de sa raison, et le journal réseau en est à sa version 1.25. Presque toutes ont toutefois été fusionnées par leur auteur, sans relecture d'un autre équipier. Ce qui restait hors du dépôt (le rôle Jellyfin pendant deux semaines, le script T5.1, les postes de salle, les comptes MQTT par module) était invisible pour les autres. Les deux derniers n'ont été poussés que le 10 décembre.

La charge saisie est inégale. À la semaine 15, hors gestion et tâches d'équipe, Alexy Després a saisi 60 heures pour 60 prévues, Loucas Viens 57 pour 60, Joshua Leclerc 40 pour 50 et Nicolas-André Anillo 28 pour 48, en partie parce que plusieurs de ses tâches (adressage, pfSense, Mosquitto) ont été bien plus courtes que prévu. Un suivi des heures par personne aurait montré l'écart plus tôt.

== Liste des tâches finale (OTP)

Les 36 tâches de l'OTP sont restées les mêmes du début à la fin; seules deux ont été renommées (T2.2 « VPN avec Xray », T3.1 « VoIP avec FreePBX ») et les heures du lot 0 ont été révisées. Le tableau donne, pour chaque tâche, les heures prévues, les heures réelles saisies jusqu'à la semaine 15 et l'avancement inscrit au classeur. La colonne « Constat » ajoute ce que la vérification du 9 décembre a confirmé.

#let statut-tache(t) = {
  if t.avancement >= 1 { pastille("Terminée", vert) }
  else if t.avancement > 0 { pastille(str(int(t.avancement * 100)) + " %", ambre) }
  else { pastille("Non saisie", gris) }
}
#let constats = (
  "T1.5": [Terminée sur l'infrastructure : site, MariaDB et phpMyAdmin en marche],
  "T6.2": [Serrure d'Alexy vérifiée le 4 décembre; 1 module sur 4],
  "T8.1": [Tests faits au fil des semaines],
  "T8.2": [Journal réseau 1.25 et 19 guides],
  "T8.4": [Présentation le 11 décembre, kiosque le 16],
  "T3.1": [Correctif de l'installateur, audio par le VPN],
  "T3.2": [Site complet sur `web01` et k3s],
  "T2.2": [Xray remplace Tailscale],
  "T1.2": [Bascule des VM vers les VLAN],
)
#figure(caption: [Tâches de l'OTP : prévu, réel à la semaine 15 et avancement])[
  #tableau(colonnes: (auto, 2.3fr, auto, auto, auto, auto, 1.7fr), alignements: (left, left, left, right, right, left, left), taille: 7.4pt,
    th[No], th[Tâche], th[Ressource], th[Prévu], th[Réel], th[Avanc.], th[Constat ou modification],
    ..d.taches.map(t => (
      t.no, t.nom, t.ressource, hr(t.prevu),
      if t.reel > t.prevu { text(fill: brique, weight: "semibold", hr(t.reel)) } else { hr(t.reel) },
      statut-tache(t), constats.at(t.no, default: ""),
    )).flatten(),
    [], text(weight: "semibold")[Total], [], text(weight: "semibold", hr(308)), text(weight: "semibold", hr(274)), [], [],
  )
]

À la semaine 15, les 36 tâches sont inscrites comme terminées au classeur. Neuf l'ont été pendant les semaines 14 et 15 : les quatre tâches de gestion (T0.1 à T0.4), Kubernetes (T1.5), l'ESP32 (T6.2), les tests (T8.1), la documentation (T8.2) et la préparation de la présentation (T8.4). Les heures en rouge dépassent l'estimation. Les plus gros écarts sont les tests (22 h pour 12), faits au fil des semaines, le VPN (14 h pour 8), à cause du passage de Tailscale à Xray, puis FreePBX (9 h pour 5) et le serveur web (8 h pour 4), expliqués à la section 1.8.

=== Appréciation de l'outil

Aucune tâche n'a été ajoutée ou retirée en cours de route, et chaque heure saisie se rattache à une tâche de l'OTP. Le découpage par lot rendait le budget simple à suivre, mais il ne montrait pas les dépendances. T6.2 attendait un point d'accès Wi-Fi qui n'était dans aucune tâche, et T1.5 a duré six semaines sous une seule ligne, avec un pourcentage estimé à l'œil. Des sous-tâches pour k3s et pour l'ESP32 auraient donné un avancement plus fiable.

== Budget détaillé, modifications et justifications

Le budget repose sur des taux de 25~\$/h (réalisation) et 30~\$/h (gestion) pour le coût interne, 45~\$/h pour le client, plus 500~\$ de fournitures et une provision pour aléas de 10~%. Une seule révision a changé les montants : les heures du lot 0 (gestion) sont passées de 70 à 32, ce qui ramène le projet de 346 à 308 heures.

#figure(caption: [Budget détaillé par lot, planification de septembre et budget révisé])[
  #tableau(colonnes: (auto, 2fr, auto, auto, auto, auto, auto), alignements: (left, left, right, right, right, right, right), taille: 8.2pt,
    th[Lot], th[Description], th[Heures sept.], th[Total sept.], th[Heures], th[Fournitures], th[Total révisé],
    ..d.lots.zip(("Gestion de projet", "Infrastructure de base", "Sécurité", "Services Linux", "Services Windows", "Automatisation", "MQTT et objets connectés", "Éléments de nouveauté", "Tests, intégration, documentation")).map(((l, n)) => (
      l.lot, n, hr(l.heures_sept), dol(l.total_sept),
      if l.heures != l.heures_sept { text(fill: sarcelle, weight: "semibold", hr(l.heures)) } else { hr(l.heures) },
      dol(l.fournitures), dol(l.total),
    )).flatten(),
    [], [Sous-total des lots], hr(346), dol(d.cout_interne_sept - d.provision_sept), hr(308), dol(500), dol(d.cout_interne - d.provision),
    [], [Provision pour aléas (10 %)], [], dol(d.provision_sept), [], [], dol(d.provision),
    [], text(weight: "semibold")[Coût interne total], [], text(weight: "semibold", dol(d.cout_interne_sept)), [], [], text(weight: "semibold", dol(d.cout_interne)),
    [], text(weight: "semibold")[Prix offert au client], [], text(weight: "semibold", dol(d.prix_client_sept)), [], [], text(weight: "semibold", dol(d.prix_client)),
  )
]

#figure(caption: [Modifications du budget et leurs justifications])[
  #tableau(colonnes: (1.3fr, auto, auto, 2.4fr), alignements: (left, right, right, left), taille: 8.2pt,
    th[Modification], th[Coût interne], th[Prix client], th[Justification],
    [Lot 0 : T0.1 de 20 à 8 h, T0.2 et T0.3 de 10 à 8 h, T0.4 de 30 à 8 h], [−1 133 \$], [−1 881 \$], [La rencontre hebdomadaire dure environ une heure; les saisies réelles l'ont confirmé jusqu'à la semaine 13 (28 h), mais la gestion a fini à 36 h pour 32 prévues. L'estimation initiale comptait deux à trois heures par semaine.],
    [T2.2 : Tailscale remplacé par Xray], [0 \$], [0 \$], [Tailscale exige un compte externe et un nœud dans le réseau, alors que Xray passe le pare-feu du cégep. La durée prévue ne change pas.],
    [T3.1 : Asterisk remplacé par FreePBX], [0 \$], [0 \$], [Interface web pour que le personnel gère les postes sans fichier de configuration.],
    [Calendrier décalé d'une semaine après S9], [0 \$], [0 \$], [Semaine de lecture (26 octobre) : S10 commence le 2 novembre.],
  )
]

La marge brute prévue reste à 42~% (6~644~\$), puisque la réduction touche autant le coût interne que le prix. Les fournitures (onduleur 150~\$, disque de sauvegarde 120~\$, ESP32 et capteurs 140~\$, câblage 90~\$) restent au budget, mais aucune n'a été saisie comme achetée : le serveur, le *switch* et le câblage étaient ceux du laboratoire, et les modules utilisés appartenaient aux équipiers.

== Budget à jour final

À la semaine 15, l'équipe a travaillé 274 heures et dépensé 6~985~\$. La prévision à terminaison est de 8~560~\$, soit 240~\$ de plus que le budget des lots, à cause des lots 0 et 3.

#figure(image("figures/budget-lots.svg", width: 92%), caption: [Budget à jour, coût réel à la semaine 15 et prévision à terminaison, par lot])

#figure(caption: [Synthèse du budget à jour à la semaine 15])[
  #tableau(colonnes: (2fr, auto, auto), alignements: (left, right, right), taille: 8.4pt,
    th[Indicateur], th[Prévu], th[À la semaine 15],
    [Coût des lots (avant provision)], dol(8320), dol(ind.at("Prévision à terminaison (avant provision)")),
    [Coût réel à ce jour], [], dol(ind.at("Coût réel à ce jour")),
    [Provision pour aléas utilisée], [], [0 \$ sur #dol(832)],
    [Prix offert au client], dol(15796), dol(15796),
    [Marge brute], [#dol(6644) (42,1 %)], [#dol(6404) (40,5 %)],
    [Heures cumulées], [#hr(308) prévues à S15], [#hr(274) réelles (indice 0,89)],
  )
]

=== Écarts expliqués

- *Lot 3, services Linux* : 22 heures pour 17, soit 125~\$ de plus. FreePBX a pris 9 heures pour 5. L'installateur officiel s'arrêtait à mi-chemin à cause d'un module commercial, `fwconsole restart` laissait Asterisk arrêté, et l'audio des logiciels de téléphonie à travers le VPN a demandé des captures de paquets sur le pare-feu. Le serveur web a pris 8 heures pour 4, parce qu'il est devenu le site complet du centre (comptes, réservations, affiches) en plus de la pile LAMP prévue. Netdata (5 h pour 8) compense en partie.
- *Lot 0, gestion* : 36 heures pour 32, soit 115~\$ de plus. Les rencontres et le suivi des semaines 14 et 15 ont dépassé l'estimation révisée en octobre.
- Avec les deux lots, l'écart représente 2,9~% du budget des lots, loin des ±~10~% de la contrainte Fc5, et la provision le couvre.
- *Lot 2, sécurité* : 600~\$ dépensés sur 850~\$. Le VPN a pris 14 heures pour 8 avec le passage à Xray, mais pfSense (3 h pour 8) et Caddy (2 h pour 6) sont allés plus vite. Caddy est entièrement installé par un rôle Ansible.
- *Lot 6, MQTT et objets connectés* : 21 heures sur 26. Les 18 heures de l'ESP32 (T6.2) vont de la semaine 13 à la semaine 15, puisque le point d'accès Wi-Fi n'existait que depuis le 27 novembre, et la tâche est inscrite comme terminée à la semaine 15.
- *Fournitures* : rien n'a été acheté sur les 500~\$ prévus. L'onduleur, dont la coupure du 27 novembre a montré le besoin, reste à acheter.

=== Observations sur l'outil

Le classeur recalcule tout à partir des heures saisies, ce qui rendait le suivi hebdomadaire rapide. Mais l'avancement y était saisi semaine par semaine alors que les formules l'attendaient cumulatif, si bien que la valeur acquise retombait chaque fois qu'une tâche se terminait (jusqu'à 1~785~\$ en semaine 13). Les indicateurs sont restés faux plusieurs semaines sans que personne s'en aperçoive, parce qu'on remplissait le classeur sans relire les courbes. L'erreur a été corrigée le 7 décembre en passant à un avancement cumulatif, avec la gestion à 10~% par semaine et T0.4 ramenée à 200~\$ comme dans l'OTP.

== Planification

=== Diagramme de Gantt à jour

Le diagramme superpose la période prévue de chaque tâche (OTP) et les semaines où des heures ont réellement été saisies, avec leur nombre.

#figure(image("figures/gantt-a-jour.svg", width: 100%), caption: [Diagramme de Gantt à jour : prévu et réalisé par semaine (heures saisies jusqu'à S15)])

Ce que le diagramme montre :
- L'infrastructure de base et la sécurité ont suivi le plan, de S6 à S9. Le réseau physique (T1.2) a demandé deux retours, en S10 et S12, pour faire passer les VM dans leurs VLAN.
- Kubernetes (T1.5) a occupé toute sa plage prévue, S7 à S13, par petits blocs entre les autres tâches, et a continué jusqu'en S15.
- Les services Linux et Windows ont été livrés dans leur fenêtre S10–S11. La téléphonie a débordé jusqu'en S13 pour le téléphone de bureau et l'audio à travers le VPN.
- Trois des quatre scripts d'automatisation sont arrivés en S11, une semaine avant la date prévue.
- L'ESP32 (T6.2), prévu en S10–S11, n'a avancé qu'à partir de S13, faute de point d'accès Wi-Fi.
- Les tests (T8.1), prévus en S14, ont été faits au fil des semaines, d'où 16 de leurs 22 heures saisies avant la période prévue.

=== Courbe en S initiale, CBTP et CRTE finales

#figure(image("figures/courbe-s-heures.svg", width: 92%), caption: [Courbe en S en heures : planification initiale (346 h), révisée (308 h) et heures réelles])

#figure(image("figures/cbtp-crte-cbte.svg", width: 92%), caption: [CBTP, CRTE et CBTE cumulés, semaines 6 à 15])

#figure(caption: [Valeur acquise, semaine par semaine])[
  #tableau(colonnes: (auto,) + (1fr,) * 10, alignements: (left,) + (right,) * 10, taille: 7.6pt,
    th[\$], ..range(10).map(i => th[S#(i + 6)]),
    [CBTP], ..sem.cbtp.slice(0, 10).map(milliers),
    [CRTE], ..sem.crte.slice(0, 10).map(milliers),
    [CBTE], ..sem.cbte.slice(0, 10).map(milliers),
  )
]

De S6 à S11, les heures réelles dépassent le plan, avec jusqu'à 17 heures d'avance en S9. L'infrastructure de base et la sécurité, sur le chemin critique, ont été commencées tôt et en parallèle.

À partir de S12, la tendance s'inverse (34 heures sous le plan à S15), et pourtant la valeur acquise reste au niveau du CBTP. Moins d'heures ont donc produit autant de travail. Caddy, pfSense et les scripts ont pris moins de temps que prévu, et l'ESP32 n'a commencé qu'en S13. À la semaine 15, l'indice de performance des délais (CBTE ÷ CBTP) est de 1,00 et celui des coûts (CBTE ÷ CRTE) de 1,12 : le travail prévu est fait, pour moins que son coût budgété.

La courbe initiale (346 h) reste au-dessus des deux autres, et tout l'écart avec la courbe révisée vient du lot 0, surestimé en septembre.

=== Appréciation de l'outil

Ces deux outils ont servi à expliquer le projet après coup plus qu'à décider en cours de route. Le Gantt, une barre par tâche, n'affichait pas la dépendance qui a le plus retardé le projet, le point d'accès Wi-Fi de l'ESP32. La courbe en S résume bien le projet pour quelqu'un de l'extérieur, avec l'avance du début, le ralentissement de la fin et le travail produit par heure. Elle n'est fiable que si la valeur acquise est bien calculée, ce qui n'est le cas que depuis le 7 décembre.

// ================================================================ 2. Schema
= Schéma conceptuel final du réseau implanté

Le schéma ci-dessous est tiré de la configuration réelle : les réseaux et les ponts de `pve`, la copie nocturne de la configuration de `fw01` (inchangée depuis le 28 novembre) et l'adresse de chaque machine en marche.

#figure(image("figures/reseau.svg", width: 90%), caption: [Réseau du Centre de divertissement de l'Estrie tel qu'implanté (vérifié le 9 décembre 2026)])

Le serveur physique a deux ponts. `vmbr0` relie `pve` et l'interface WAN de `fw01` au réseau du cégep. `vmbr1`, sensible aux VLAN, porte les cinq VLAN vers les VM et vers trois ports physiques : le téléphone de l'accueil (nic0), le *switch* Aruba 2930F (nic1) et le Raspberry Pi `lilguy` (nic2).

`fw01` route entre les VLAN et refuse tout ce qu'une règle n'autorise pas. Le VLAN 10 administre tout. Les postes publics (VLAN 40) n'atteignent que le web et les serveurs de jeux, les objets connectés (VLAN 60) n'ont pas accès à Internet, et la DMZ (VLAN 80) n'atteint que les services qu'elle publie. Le DHCP vient de `dc01`, directement pour le VLAN 20 et par le relais de `fw01` pour les VLAN 10, 40 et 60.

À distance, les PC de l'équipe passent par le pont Xray de `pve` et reçoivent les droits du VLAN 10. Les logiciels de téléphonie arrivent sur le WAN de `fw01`, qui ne transfère le SIP et l'audio que s'ils viennent de l'adresse de `pve`. Les services web passent tous par `proxy01` (Caddy), qui publie 14 sites en HTTPS avec des certificats Let's Encrypt obtenus par le DNS de Cloudflare.

// ================================================================ 3. Solutions
= Solutions matérielles et logicielles implantées

== Matériel

#figure(caption: [Matériel utilisé])[
  #tableau(colonnes: (1fr, 2.4fr), taille: 8.4pt,
    th[Équipement], th[Rôle et détails],
    [Serveur `pve`], [Hôte de virtualisation Proxmox VE 9.2 : 40 fils d'exécution, 251 Go de RAM, pool de stockage `vm-data` de 1,1 To (54,6 % utilisé), fourni par le cégep.],
    [*Switch* Aruba 2930F], [Commutateur administrable relié au port nic1 de `pve`; donne le VLAN 10 aux portables de l'équipe.],
    [Téléphone Cisco SPA303], [Poste 102 (accueil), branché directement sur nic0, configuré à distance par un fichier de provisionnement.],
    [Raspberry Pi 5 `lilguy`], [Point d'accès Wi-Fi `CDE-IoT` (WPA2 depuis le 4 décembre) relié au VLAN 60; capteur d'eau de la baie et capteur de gaz (`rpi-01`).],
    [Adafruit Metro ESP32-S3], [Serrure à code : deux boutons, un *buzzer* actif et un servomoteur SG90, sous MicroPython 1.29.],
  )
]

== Logiciels et services

#figure(caption: [Services en marche, vérifiés le 9 décembre 2026])[
  #tableau(colonnes: (auto, auto, 1.5fr, 1.7fr, auto), alignements: (left, left, left, left, left), taille: 7.8pt,
    th[Machine], th[VLAN], th[Logiciel (version)], th[Rôle], th[Responsable],
    [`fw01`], [tous], [pfSense 2.9], [Pare-feu, routage inter-VLAN, relais DHCP], [L. Viens, N.-A. Anillo],
    [`pve`], [10], [Proxmox VE 9.2.21, Xray], [Hyperviseur, pont VPN, capteur d'eau], [L. Viens],
    [`ctrl-iac`], [10], [Terraform 1.16, Ansible 2.19 (LXC Debian 13)], [Poste de contrôle : création et configuration des serveurs, scripts T5.1 et T5.2], [A. Després, N.-A. Anillo],
    [`dc01`], [20], [Windows Server 2025, AD DS], [Annuaire `cde.lan`, DNS, DHCP, GPO Defender], [L. Viens],
    [`mail01`], [20], [Windows Server 2025, hMailServer], [Courriel interne (SMTP, IMAP)], [J. Leclerc],
    [`tick01`], [20], [Debian, osTicket 1.18], [Tickets de support], [J. Leclerc],
    [`bkp01`], [20], [Windows Server 2025, Veeam B&R 13], [Sauvegardes nocturnes], [J. Leclerc],
    [`voip01`], [20], [Debian 12, FreePBX 17.0.33, Asterisk 22.11, fail2ban], [Téléphonie IP], [A. Després],
    [`web01`], [20], [Debian 13, Apache, PHP 8.4, MariaDB 11.8], [Serveur de développement web], [A. Després],
    [`k3s01`], [20], [k3s 1.36.5, Traefik], [Site public, MariaDB et phpMyAdmin en conteneurs], [A. Després],
    [`mon01`], [20], [Netdata 2.12.3], [Supervision des 9 serveurs Linux], [A. Després],
    [`media01`], [20], [Jellyfin, Sonarr, Radarr, Prowlarr, qBittorrent], [Multimédia], [N.-A. Anillo, L. Viens],
    [`dash01`], [20], [Homarr (Docker)], [Tableau de bord des services], [J. Leclerc],
    [`pc-salle-01/02`], [20], [Debian 13, Xorg, client Jellyfin], [Postes de projection en kiosque], [Équipe],
    [`mqtt01`], [60], [Mosquitto 2.0.21, vérificateur de codes (Python)], [Courtier MQTT, serrure à code], [N.-A. Anillo, A. Després],
    [`proxy01`], [80], [Caddy 2.11.7], [Proxy inverse HTTPS (14 sites)], [L. Viens],
    [`game01`], [80], [AMP (CubeCoders)], [Panneau de serveurs de jeux], [L. Viens],
  )
]

== Scripts d'automatisation individuels

#figure(caption: [Scripts d'automatisation individuels (T5.1 à T5.4)])[#tableau(colonnes: (auto, auto, 2.6fr), taille: 8.4pt,
  th[Tâche], th[Auteur], th[Script],
  [T5.1], [Nicolas-André Anillo], [`pfbackup.py` copie chaque nuit la configuration de `fw01`, ne garde que les versions qui changent et journalise les règles ajoutées ou retirées (dernière exécution : 9 décembre, 2 h).],
  [T5.2], [Alexy Després], [`sauvegarde-site` sauvegarde chaque nuit la base et les affiches du site, et ne garde une copie que si elle se recharge dans une base de test (dernière : 9 décembre, OK).],
  [T5.3], [Joshua Leclerc], [Vérifie chaque matin le résultat des sauvegardes Veeam.],
  [T5.4], [Loucas Viens], [Importe les employés dans Active Directory à partir d'un fichier.],
)]

== Infrastructure en code

Les neuf serveurs Linux, les postes de salle et la VM du pare-feu sont décrits dans Terraform; leur configuration est appliquée par des rôles Ansible (`base`, `k3s`, `freepbx`, `lamp`, `netdata`, `caddy`, `homarr`, `jellyfin`, `poste_salle`, `mosquitto`, `code_boutons`, `sauvegarde_site`…). Un serveur détruit se recrée par une commande, et un essai à blanc (`--check`) montre ce qu'une exécution changerait avant de toucher quoi que ce soit. Les secrets sont générés par Ansible sur `ctrl-iac` et ne sont jamais dans le dépôt, qui est public.

// ================================================================ 4. Conclusion
= Conclusion générale sur le travail d'équipe

L'équipe a livré, sur un seul serveur, un réseau segmenté, un annuaire, le courriel interne, la téléphonie, les sauvegardes, la supervision, l'accès à distance et un site web public. Les serveurs Linux sont décrits en code et chaque service a son guide, de sorte qu'une autre équipe pourrait reprendre l'infrastructure. Dix fonctions principales sur quatorze sont atteintes et les quatre autres le sont en partie, surtout à cause du réseau du cégep (pas d'adresse publique, filtre DNS) et de matériel qui n'a pas été acheté. À la semaine 15, l'indice des délais est de 1,00 et celui des coûts de 1,12, et le dépassement des lots 0 et 3 (240 \$) reste couvert par la provision.

Le découpage par portion a bien fonctionné. Chacun savait ce qu'il devait livrer et démontrer, et les services sont arrivés dans leur fenêtre, même pendant l'absence d'un équipier. GitHub est devenu l'outil de coordination de l'équipe : les demandes de fusion ont servi de mémoire commune, et des serveurs ont été reconstruits à partir du code sans rien perdre. L'AMDEC a été relue après chaque incident, et la révision du 30 novembre a mené à deux changements concrets, le démarrage automatique des VM et le capteur d'eau.

Les difficultés venaient surtout de ce qu'aucune tâche ne prévoyait. Le pare-feu du cégep, son inspection TLS et son filtre DNS ont coûté des heures. Le travail fait hors du dépôt, sur `ctrl-iac` ou sur des appareils personnels, restait invisible pour les autres jusqu'à ce qu'il cause un problème. Enfin, une erreur de formule a faussé la valeur acquise du classeur pendant plusieurs semaines, jusqu'au 7 décembre.

Pour un projet semblable, l'équipe recommande de :
1. inventorier les contraintes de l'environnement (réseau du cégep, adresses, filtres) dès la définition, et en faire des fonctions contraintes;
2. pousser son travail dans le dépôt le jour même, y compris ce qui est fait sur le poste de contrôle;
3. redémarrer tout le serveur avant la fin et vérifier que chaque service revient seul;
4. faire valider les formules du suivi budgétaire par un second équipier dès la première semaine;
5. garder la même personne responsable du classeur, même quand la direction du projet tourne.

// ================================================================ 5. IAG
= Utilisation de l'IAG dans le projet

L'équipe a utilisé l'IAG surtout sous la forme de Claude Code, l'assistant de programmation d'Anthropic, pour écrire le code de l'infrastructure et sa documentation. Le dépôt permet de mesurer cet usage, puisque chaque contribution faite avec l'assistant porte la mention « Co-Authored-By: Claude ».

#figure(caption: [Contributions au dépôt GitHub (hors fusions), du 16 septembre au 10 décembre 2026])[
  #tableau(colonnes: (1.4fr, auto, auto, 1.8fr), alignements: (left, right, right, left), taille: 8.4pt,
    th[Équipier], th[Contributions], th[Avec l'IAG], th[Remarque],
    [Loucas Viens], [63], [63], [Toutes ses contributions],
    [Alexy Després], [62], [44], [71 % de ses contributions],
    [Nicolas-André Anillo], [8], [7], [Rôle Jellyfin, fait sous `root`; postes de salle et comptes MQTT, faits sur `ctrl-iac` et repris dans le dépôt le 10 décembre; réflexion et diapositives],
    [Joshua Leclerc], [0], [s.~o.], [Services Windows configurés dans leurs interfaces],
    [*Total*], [*133*], [*114*], [86 % des contributions; 69 demandes de fusion],
  )
]

Ce décompte ne voit que le dépôt. L'usage de l'IAG pour la recherche ou dans les interfaces graphiques des services n'y apparaît pas.

== Tâches pour lesquelles l'IAG a aidé

- Écrire les fichiers Terraform, les rôles Ansible (FreePBX, k3s, Netdata, Caddy, Homarr, Jellyfin, vérificateur de codes) et les manifestes Kubernetes du site web.
- Diagnostiquer des pannes : l'installateur de FreePBX qui s'arrêtait, le journal que fail2ban ne lisait plus, l'audio des logiciels de téléphonie à travers le VPN. Pour le point d'accès `CDE-IoT`, comparer le balayage Wi-Fi du portable à celui de la carte a montré en quelques minutes qu'il diffusait en WPA1.
- Programmer la serrure ESP32 en MicroPython, avec les particularités de la carte (PWM, servomoteur à rotation continue).
- Garder la documentation conforme à l'infrastructure : revue complète le 30 novembre, journal réseau, 19 guides, démonstrations.
- Préparer ce rapport à partir du classeur de l'équipe et d'une vérification de l'infrastructure le 9 décembre : extraction des chiffres, graphiques, première version du texte et mise en page.

== Impact sur le projet

L'IAG a surtout accéléré le travail long et répétitif, comme écrire des rôles Ansible complets, documenter chaque changement ou relire la configuration réelle avant de l'écrire dans un guide. Elle explique en partie que les tâches d'automatisation aient été plus courtes que prévu et que le journal réseau en soit à sa version 1.25.

Elle propose aussi des correctifs plausibles qui sont parfois faux. L'équipe n'acceptait un résultat qu'après l'avoir vérifié sur la machine. L'assistant a lui-même refusé une action : il n'a pas voulu se connecter au Raspberry Pi d'un équipier sans l'accord de son propriétaire, qui a fait la correction lui-même. L'usage varie beaucoup d'un équipier à l'autre (de 0 à 100 % des contributions), et les démonstrations individuelles obligeaient chacun à expliquer sa portion sans l'assistant.

// ================================================================ Annexes
#set heading(numbering: none)
= Annexe A – Vérification de la documentation sur l'infrastructure

Le 9 décembre 2026, chaque élément ci-dessous a été vérifié en lecture seule : inventaire Proxmox (`pvesh`), configuration de `fw01` (dernière copie de T5.1), services de chaque serveur Linux, ports des serveurs Windows depuis le VLAN 20, sites HTTPS à travers `proxy01`, journaux du courtier MQTT. Les machines, les postes de salle et MQTT ont été revérifiés le 10 décembre.

#tableau(colonnes: (1fr, 2.3fr, auto), alignements: (left, left, left), taille: 7.9pt,
  th[Élément], th[Constat], th[Documentation],
  [Machines (Proxmox)], [21 VM et 1 conteneur; 19 en marche; démarrage automatique sur tous les serveurs], [Conforme],
  [Postes de salle], [`pc-salle-01` et `-02` en marche (kiosques Jellyfin). Leur code, resté dans un commit local de `ctrl-iac` du 7 décembre, est dans le dépôt depuis le 10 décembre; `terraform plan` ne prévoit aucun changement], [Conforme depuis le 10 déc.],
  [Stockage], [`vm-data` à 54,6 %], [52 % au 30 nov.],
  [Pare-feu `fw01`], [5 interfaces VLAN, 38 règles, 3 redirections NAT; configuration inchangée depuis le 28 novembre], [Conforme (journal 1.23)],
  [Redirection inutile], [WAN 443 vers `10.10.20.200`, adresse sans machine], [Conforme (documentée)],
  [Sites HTTPS], [14 sites répondent; certificats Let's Encrypt valides du 2 au 18 février 2027], [Conforme],
  [Serveurs Linux], [Tous les services actifs sur les 9 serveurs; Netdata reçoit 9 hôtes], [Conforme],
  [Mises à jour], [Les 9 serveurs attendent un redémarrage après une mise à jour du noyau (alerte Netdata)], [*Nouveau*],
  [Kubernetes], [8 pods en marche, dont `php`, `mariadb` et `phpmyadmin`], [Conforme],
  [Téléphonie], [4 postes définis; aucun téléphone enregistré au moment de la vérification], [À rebrancher avant la démo],
  [Windows], [`dc01` répond en DNS, Kerberos, LDAP et SMB; `mail01` (.201) en SMTP, IMAP et soumission; `bkp01` sur l'API Veeam], [Conforme],
  [MQTT], [Courtier et vérificateur actifs, un compte par module; `esp32-04` connecté depuis 10.10.60.12 du 4 au 9 décembre (mauvais puis bon code); `rpi-01` a publié depuis le Pi le 7 décembre et n'est plus connecté depuis], [Conforme depuis le 10 déc.],
  [Point d'accès `CDE-IoT`], [WPA2 (CCMP); était WPA1 jusqu'au 4 décembre], [Conforme depuis le 4 déc.],
  [Pont Xray, capteur d'eau], [Services actifs sur `pve`; capteur « sec »], [Conforme],
  [Scripts T5.1 et T5.2], [Exécutés le 9 décembre, sans erreur], [Conforme],
)

= Annexe B – Sources

- Dépôt GitHub : #link("https://github.com/Keystone-Core/entertainment-center-infra")[`Keystone-Core/entertainment-center-infra`] (code, journal réseau `docs/10-network-log.md`, guides `docs/guides/`, démonstrations `docs/demos/`).
- Classeur de l'équipe (Excel partagé dans Teams), version du 10 décembre (semaines 6 à 15) : `docs/Planification_calculs.xlsx`; planification de septembre : `docs/originals/`.
- Graphiques et tableaux de ce rapport : produits par `docs/final/sources/graphiques.py` et `donnees.py` directement à partir des classeurs.
