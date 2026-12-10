// Styles communs au rapport, a la reflexion et a l'affiche.

#let encre = rgb("#1B2B34")
#let gris = rgb("#6B7A83")
#let trame = rgb("#E3E8EB")
#let fond = rgb("#F4F6F7")
#let sarcelle = rgb("#0F5257")
#let sarcelle-pale = rgb("#EAF3F3")
#let ambre = rgb("#D98A1E")
#let brique = rgb("#B5442E")
#let vert = rgb("#2E7D4F")

// 9152 -> "9 152" (espace fine insecable entre les milliers)
#let milliers(n) = {
  let negatif = n < 0
  let entier = calc.round(calc.abs(n))
  let s = str(int(entier))
  let groupes = ()
  while s.len() > 3 {
    groupes.insert(0, s.slice(s.len() - 3))
    s = s.slice(0, s.len() - 3)
  }
  groupes.insert(0, s)
  (if negatif { "−" } else { "" }) + groupes.join("\u{202F}")
}
#let dol(n) = milliers(n) + "\u{00A0}$"
#let hr(n) = {
  let v = if type(n) == float and n != calc.round(n) { str(n).replace(".", ",") } else { str(int(n)) }
  v + "\u{00A0}h"
}
#let pct(x) = str(calc.round(x * 100, digits: 1)).replace(".", ",") + "\u{00A0}%"

// Pastilles de statut
#let pastille(texte, couleur) = box(
  fill: couleur.lighten(82%), inset: (x: 4pt, y: 1.5pt), radius: 6pt, baseline: 1.5pt,
  text(fill: couleur.darken(15%), size: 0.85em, weight: "semibold", texte),
)
#let atteint = pastille("Atteint", vert)
#let partiel = pastille("Partiel", ambre)
#let ouvert = pastille("Ouvert", brique)
#let enCours = pastille("En cours", ambre)
#let ferme = pastille("Fermé", gris)

// Tableau standard : entete sarcelle, rangees alternees
#let tableau(colonnes: (), alignements: left, taille: 8.6pt, ..cellules) = {
  set text(size: taille)
  set par(justify: false, leading: 0.5em)
  table(
    columns: colonnes,
    align: alignements,
    inset: (x: 5pt, y: 4pt),
    stroke: (x, y) => (bottom: if y == 0 { 0.8pt + sarcelle } else { 0.4pt + trame }),
    fill: (x, y) => if y == 0 { sarcelle-pale } else if calc.even(y) { fond } else { none },
    ..cellules,
  )
}
#let th(c) = text(weight: "semibold", fill: sarcelle.darken(20%), c)

// Encadre de constat (verification sur l'infrastructure)
#let constat(titre: "Constat sur l'infrastructure", corps) = block(
  width: 100%, fill: sarcelle-pale, inset: (x: 10pt, y: 8pt), radius: 3pt,
  [#text(weight: "semibold", fill: sarcelle, size: 0.92em, titre) \ #corps],
)
