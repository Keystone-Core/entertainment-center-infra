#import "commun.typ": *

// Affiche du kiosque (16 decembre 2026), format 24 x 36 po ; s'imprime aussi reduite (tabloid, 11 x 17 po).
#set document(title: "Affiche du kiosque, équipe 004", author: "Équipe 004")
#set page(width: 24in, height: 36in, margin: (x: 1.1in, top: 1in, bottom: 0.9in), fill: white)
#set text(font: "IBM Plex Sans", size: 23pt, lang: "fr", region: "ca", fill: encre)
#set par(justify: false, leading: 0.55em, spacing: 0.8em)

#let titre-section(t) = block(above: 0pt, below: 0.75em, text(size: 40pt, weight: "semibold", fill: sarcelle, t))

// ---------------------------------------------------------------- Bandeau
#block(width: 100%, fill: sarcelle, inset: (x: 0.85in, y: 0.6in), radius: 0.35in, outset: 0pt)[
  #set text(fill: white)
  #text(size: 26pt, fill: rgb("#F2C77B"))[Projet d'implantation de réseaux, Techniques de l'informatique]
  #v(0.25em)
  #text(size: 84pt, weight: "bold")[Un centre de divertissement entier, sur un seul serveur]
  #v(0.35em)
  #text(size: 32pt, fill: rgb("#D7E8E9"))[Nous avons bâti tout le réseau informatique d'un centre de cinéma et de jeux de Sherbrooke : téléphones, courriel, site web, sauvegardes et sécurité.]
]

#v(0.5in)

// ---------------------------------------------------------------- Chiffres
#grid(columns: (1fr,) * 4,
  ..(
    ("1", "serveur physique pour tout le centre"),
    ("22", "machines virtuelles sur ce serveur"),
    ("5", "réseaux séparés par un pare-feu"),
    ("14", "sites web en HTTPS"),
  ).enumerate().map(((i, (n, l))) => block(width: 100%, inset: (left: if i > 0 { 0.45in } else { 0pt }, right: 0.3in, y: 0.1in), stroke: (left: if i > 0 { 2pt + trame } else { none }))[
    #text(size: 88pt, weight: "bold", fill: sarcelle)[#n] \
    #text(size: 23pt)[#l]
  ])
)

#v(0.5in)

// ---------------------------------------------------------------- Defi et solution
#grid(columns: (1fr, 1.25fr), column-gutter: 0.7in,
  [
    #titre-section[Le défi]
    Le Centre de divertissement de l'Estrie, une entreprise imaginée pour le projet, a quatre employés, deux salles de cinéma, des serveurs de jeux et douze postes publics.

    Il lui faut quand même un annuaire des comptes, le courriel, la téléphonie, des sauvegardes et un pare-feu.

    #v(0.4em)
    #block(fill: fond, radius: 0.2in, inset: 0.35in, width: 100%)[
      #text(size: 22pt, fill: gris)[Budget : 9 152 \$ de coût interne pour 308 heures de travail. À la fin du projet, 274 heures et 6 985 \$ avaient été dépensés, dans le budget.]
    ]
  ],
  [
    #titre-section[Comment c'est fait]
    #for (t, desc) in (
      ("Un serveur, 22 machines", [Proxmox découpe un seul serveur en 22 machines virtuelles : un pare-feu, des serveurs Linux et Windows, et même les postes des employés.]),
      ("Des réseaux séparés", [Les clients, les objets connectés et les employés sont sur des réseaux différents, et le pare-feu ne laisse passer que ce qui est permis. Un poste public n'atteint jamais les données du personnel.]),
      ("Des serveurs décrits en code", [Les serveurs Linux sont décrits dans des fichiers (Terraform, Ansible). Si l'un d'eux brise, une commande le recrée.]),
    ) {
      block(below: 0.75em, [#text(weight: "semibold", size: 28pt, t) \ #desc])
    }
  ],
)

#v(0.45in)

// ---------------------------------------------------------------- Schema, capture et essais
#grid(columns: (1fr, 1fr), column-gutter: 0.6in,
  [
    #titre-section[Le plan du réseau]
    #block(stroke: 2pt + trame, radius: 0.2in, inset: 0.2in, image("figures/reseau.svg", width: 100%))
    #text(size: 18pt, fill: gris)[Relevé sur la configuration réelle le 9 décembre 2026.]
  ],
  [
    #titre-section[Le site du centre]
    #block(stroke: 2pt + trame, radius: 0.15in, clip: true, image("captures/site-public-haut.png", width: 100%))
    #text(size: 18pt, fill: gris)[Le site public tourne sur Kubernetes. On peut y créer un compte et réserver une place.]
    #v(0.35em)
    #block(width: 100%, fill: rgb("#FBF1E1"), radius: 0.25in, inset: 0.4in)[
      #text(size: 34pt, weight: "semibold", fill: ambre.darken(25%))[À essayer au kiosque]
      #v(0.1em)
      #grid(columns: (1fr, 1fr), column-gutter: 0.35in, row-gutter: 0.45em,
        ..(
          ("La serrure à code", [Entrez un code de 10 appuis sur deux boutons. Le serveur le vérifie et le moteur déverrouille la « porte ».]),
          ("Le téléphone IP", [Composez *\*43* et le serveur vous renvoie votre voix.]),
          ("La supervision", [Netdata affiche en direct les 9 serveurs Linux, mesurés chaque seconde.]),
          ("Le site du centre", [Consultez la programmation et réservez une place.]),
        ).map(((t, desc)) => [#text(weight: "semibold", size: 24pt, t) \ #text(size: 20pt, desc)])
      )
    ]
  ],
)

#v(0.45in)

// ---------------------------------------------------------------- Technologies et lecons
#grid(columns: (1.5fr, 1fr), column-gutter: 0.6in,
  [
    #titre-section[Les technologies utilisées]
    #for (groupe, outils) in (
      ("Infrastructure", ("Proxmox VE", "pfSense", "Terraform", "Ansible", "Kubernetes (k3s)")),
      ("Services", ("Active Directory", "hMailServer", "osTicket", "FreePBX", "Apache, PHP et MariaDB", "Jellyfin")),
      ("Sécurité et suivi", ("Caddy et Let's Encrypt", "VPN Xray", "Netdata", "Veeam", "fail2ban")),
      ("Objets connectés", ("MQTT (Mosquitto)", "ESP32", "MicroPython", "Raspberry Pi")),
    ) {
      block(below: 0.5em, [#text(weight: "semibold", fill: sarcelle, groupe) : #outils.join(", ")])
    }
  ],
  [
    #titre-section[Ce que nous avons appris]
    #for t in (
      [Après une panne de courant, trois machines sont restées éteintes. Depuis, les serveurs redémarrent seuls avec l'hôte.],
      [Avec le code et 19 guides, n'importe qui dans l'équipe peut reprendre le service d'un autre.],
      [Le cégep ne nous donnait pas d'adresse publique, donc notre VPN passe par une connexion sortante. Et notre premier Wi-Fi était trop ancien pour la carte ESP32.],
    ) {
      block(below: 0.7em, t)
    }
  ],
)

#v(1fr)

// ---------------------------------------------------------------- Pied
#line(length: 100%, stroke: 2pt + trame)
#v(0.3em)
#grid(columns: (1fr, auto), column-gutter: 0.6in, align: (left + horizon, right + horizon),
  [
    #text(size: 30pt, weight: "semibold", fill: sarcelle)[Équipe 004] \
    #text(size: 26pt)[Nicolas-André Anillo, Alexy Després, Joshua Leclerc et Loucas Viens] \
    #text(size: 21pt, fill: gris)[Cégep de Sherbrooke, Département d'informatique, décembre 2026]
  ],
  grid(columns: (auto, auto), column-gutter: 0.35in, align: horizon,
    text(size: 21pt, fill: gris)[Code et documentation \ du projet],
    image("figures/qr-depot.svg", width: 1.9in),
  ),
)
