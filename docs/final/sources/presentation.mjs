// Presentation devant la classe (11 decembre 2026) : partie d'equipe et parties individuelles.
//   NODE_PATH=<node_modules> APPLY_THEME=<apply_theme.js> node presentation.mjs ../Presentation_classe_2026-12-11.pptx
// Module : pptxgenjs. Chiffres : donnees/classeur.json.
import { createRequire } from "node:module";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const require = createRequire(path.join(process.env.NODE_PATH || ".", "x.js"));
const pptxgen = require("pptxgenjs");
const { applyTheme } = await import(process.env.APPLY_THEME).catch(() => ({ applyTheme: null }));

const ICI = path.dirname(fileURLToPath(import.meta.url));
const SORTIE = process.argv[2] || path.join(ICI, "..", "Presentation_classe_2026-12-11.pptx");
const d = JSON.parse(readFileSync(path.join(ICI, "donnees", "classeur.json"), "utf8"));

const THEME = {
  name: "CDE Equipe 004",
  headFontFace: "Cambria",
  bodyFontFace: "Calibri",
  colors: {
    dk1: "1B2B34", lt1: "FFFFFF", dk2: "0F3D41", lt2: "EAF3F3",
    accent1: "0F5257", accent2: "D98A1E", accent3: "B5442E", accent4: "6B7A83",
    accent5: "A9CDCF", accent6: "2E7D4F", hlink: "0F5257", folHlink: "6B7A83",
  },
};
const HEX = THEME.colors;

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE"; // 13,333 x 7,5 po
pres.author = "Équipe 004";
pres.title = "Implantation d'une infrastructure réseau et de services, équipe 004";
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
const C = pres.SchemeColor;

// ---------------------------------------------------------------- Mises en page
pres.defineSlideMaster({
  title: "TITRE",
  background: { color: HEX.dk2 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.8, y: 2.0, w: 11.7, h: 1.9, fontSize: 40, bold: true, color: C.background1, valign: "bottom", align: "left" }, text: "" } },
    { placeholder: { options: { name: "body", type: "body", x: 0.8, y: 4.1, w: 11.7, h: 1.6, fontSize: 18, color: C.background2, valign: "top" }, text: "" } },
  ],
});
pres.defineSlideMaster({
  title: "SECTION",
  background: { color: HEX.accent1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.8, y: 2.3, w: 11.7, h: 1.4, fontSize: 40, bold: true, color: C.background1, valign: "bottom", align: "left" }, text: "" } },
    { placeholder: { options: { name: "body", type: "body", x: 0.8, y: 3.85, w: 11.7, h: 1.8, fontSize: 18, color: C.background2, valign: "top" }, text: "" } },
  ],
  slideNumber: { x: 12.3, y: 6.95, w: 0.6, h: 0.3, fontSize: 10, color: C.background2, align: "right" },
});
pres.defineSlideMaster({
  title: "CONTENU",
  background: { color: HEX.lt1 },
  margin: [0.5, 0.6, 0.6, 0.6],
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: 0.6, y: 0.35, w: 12.1, h: 0.85, fontSize: 32, bold: true, color: C.accent1, valign: "middle", align: "left" }, text: "" } },
    { text: { text: "Équipe 004, Centre de divertissement de l'Estrie", options: { x: 0.6, y: 6.95, w: 8, h: 0.3, fontSize: 10, color: C.accent4 } } },
  ],
  slideNumber: { x: 12.3, y: 6.95, w: 0.6, h: 0.3, fontSize: 10, color: C.accent4, align: "right" },
});

// ---------------------------------------------------------------- Outils
function texte(slide, t, opts) {
  slide.addText(t, { isTextBox: true, margin: 0, fontFace: THEME.bodyFontFace, color: C.text1, valign: "top", ...opts });
}
function filet(slide, x, y, w, nom, couleur = "E3E8EB") {
  slide.addShape(pres.shapes.LINE, { x, y, w, h: 0, line: { color: couleur, width: 1 }, objectName: "filet " + nom });
}
function terminal(slide, lignes, x, y, w, h, nom, taille = 11) {
  slide.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.06, fill: { color: "16262C" }, line: { type: "none" }, objectName: "terminal " + nom });
  slide.addText(lignes.map((l, i) => ({
    text: l.texte, options: { color: l.couleur || "D7E8E9", bold: !!l.gras, breakLine: i < lignes.length - 1 },
  })), { isTextBox: true, x: x + 0.2, y: y + 0.15, w: w - 0.4, h: h - 0.3, fontFace: "Courier New", fontSize: taille, valign: "top", margin: 0, objectName: "texte terminal " + nom });
}
// Tableau sobre : en-tete en sarcelle, filets gris entre les lignes, pas de fond.
function tableau(slide, entete, lignes, opts, grasPremiere = true) {
  const bord = { type: "solid", pt: 1, color: "D5DDE1" };
  const rien = { type: "none" };
  const rows = [
    entete.map((t) => ({ text: t, options: { bold: true, color: HEX.accent1, fontSize: 15, border: [rien, rien, { type: "solid", pt: 1.5, color: HEX.accent1 }, rien] } })),
    ...lignes.map((l) => l.map((t, j) => ({ text: t, options: { bold: grasPremiere && j === 0, color: j === 0 ? HEX.dk1 : "3D4B53", border: [rien, rien, bord, rien] } }))),
  ];
  slide.addTable(rows, { fontFace: THEME.bodyFontFace, fontSize: 14, valign: "middle", margin: [5, 8, 5, 0], ...opts });
}

// ================================================================ PARTIE EQUIPE
pres.addSection({ title: "Partie équipe" });

// 1. Titre
{
  const s = pres.addSlide({ masterName: "TITRE", sectionTitle: "Partie équipe" });
  s.addText("Un centre de divertissement entier sur un seul serveur", { placeholder: "title" });
  s.addText([
    { text: "Implantation d'une infrastructure réseau et de services pour le Centre de divertissement de l'Estrie", options: { breakLine: true } },
    { text: "Équipe 004 : Nicolas-André Anillo, Alexy Després, Joshua Leclerc et Loucas Viens, 11 décembre 2026", options: { fontSize: 14 } },
  ], { placeholder: "body" });
  s.addNotes("Partie équipe, 10 minutes pour 10 diapositives, donc environ une minute chacune. Chacun se présente en une phrase, puis on peut se répartir les diapositives (par exemple deux ou trois chacun). Le fil : ce qu'on a construit, comment on s'est organisés, ce qui a marché, ce qui a été difficile et ce qu'on recommande.");
}

// 2. Le projet en chiffres : fiche technique, chiffres a gauche, filets entre les lignes
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Le projet en chiffres", { placeholder: "title" });
  const lignes = [
    ["1", "serveur physique", "Proxmox VE 9.2, 40 fils, 251 Go de RAM"],
    ["23", "machines", "22 VM et 1 conteneur, dont 19 en marche"],
    ["5", "VLAN", "un pare-feu pfSense de 38 règles, qui refuse le reste"],
    ["14", "sites en HTTPS", "certificats Let's Encrypt valides jusqu'en février"],
    ["10 sur 14", "fonctions atteintes", "les 4 autres en partie"],
    ["244 h", "travaillées à la semaine 13", "6 205 $ dépensés, indice des coûts de 1,08"],
  ];
  lignes.forEach(([n, l, desc], i) => {
    const col = Math.floor(i / 3), x = 0.6 + col * 6.25, y = 1.55 + (i % 3) * 1.65;
    if (i % 3 > 0) filet(s, x, y - 0.12, 5.85, "stat " + i);
    texte(s, n, { x, y, w: 2.55, h: 1.3, fontSize: 40, bold: true, color: C.accent1, fontFace: THEME.headFontFace, valign: "middle" });
    texte(s, l, { x: x + 2.7, y: y + 0.22, w: 3.15, h: 0.4, fontSize: 18, bold: true });
    texte(s, desc, { x: x + 2.7, y: y + 0.66, w: 3.15, h: 0.6, fontSize: 14, color: C.accent4 });
  });
  s.addNotes("Les chiffres viennent de la vérification de l'infrastructure du 9 décembre et du classeur à la semaine 13. Tout tient sur un seul serveur, comme le demandait la contrainte Fc2.");
}

// 3. Ce qu'on a construit
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Ce que nous avons construit", { placeholder: "title" });
  const h = 5.45, w = h * 2387 / 2185;
  s.addImage({ path: path.join(ICI, "figures", "reseau.png"), x: 0.6, y: 1.35, w, h, altText: "Schéma du réseau : Internet, réseau du cégep, serveur pve avec le pare-feu fw01 et cinq VLAN (gestion, interne, public, objets connectés, DMZ)", objectName: "schema reseau" });
  const items = [
    ["Un réseau segmenté", "5 VLAN et un pare-feu qui refuse tout ce qu'une règle n'autorise pas."],
    ["Les services d'une entreprise", "Annuaire, courriel, tickets, téléphonie et site web."],
    ["Surveillé et sauvegardé", "Netdata sur les 9 serveurs Linux, sauvegardes vérifiées chaque nuit."],
    ["Accessible à distance", "Un VPN qui passe par une connexion sortante, le cégep ne donnant pas d'adresse publique."],
  ];
  items.forEach(([t, desc], i) => {
    const y = 1.5 + i * 1.3;
    texte(s, t, { x: 7.15, y, w: 5.6, h: 0.4, fontSize: 18, bold: true });
    texte(s, desc, { x: 7.15, y: y + 0.42, w: 5.6, h: 0.7, fontSize: 14, color: C.accent4 });
  });
  s.addNotes("Le schéma vient de la configuration réelle de pve et de fw01. Le pare-feu route entre les cinq VLAN, et le VLAN 20 regroupe les serveurs internes et les postes. Les postes publics ont leur réseau, mais aucun PC n'y est branché.");
}

// 4. Organisation : une colonne par equipier, puis la facon de travailler
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Comment on s'est organisés", { placeholder: "title" });
  const membres = [
    ["Nicolas-André Anillo", "Chef de projet en S6–S7 et S14–S15", "Ansible, adressage, pare-feu, MQTT, Jellyfin"],
    ["Alexy Després", "Chef de projet en S8–S9", "Terraform, k3s, téléphonie, site web, Netdata"],
    ["Joshua Leclerc", "Chef de projet en S10–S11", "Courriel, tickets, Veeam, Defender, Homarr"],
    ["Loucas Viens", "Chef de projet en S12–S13", "Proxmox, réseau, Active Directory, VPN, Caddy, *arr, AMP"],
  ];
  membres.forEach(([nom, chef, portion], i) => {
    const x = 0.6 + i * 3.05;
    if (i > 0) s.addShape(pres.shapes.LINE, { x: x - 0.2, y: 1.55, w: 0, h: 2.45, line: { color: "E3E8EB", width: 1 }, objectName: "separateur " + i });
    texte(s, nom, { x, y: 1.55, w: 2.75, h: 0.75, fontSize: 19, bold: true, fontFace: THEME.headFontFace, color: C.accent1, valign: "bottom" });
    texte(s, chef, { x, y: 2.4, w: 2.75, h: 0.5, fontSize: 13, color: C.accent2, bold: true });
    texte(s, portion, { x, y: 2.95, w: 2.75, h: 1.05, fontSize: 15 });
  });
  filet(s, 0.6, 4.45, 12.1, "methode");
  const methode = [
    ["Une rencontre par semaine", "Environ une heure. Le lot 0 est passé de 70 à 32 heures quand on a vu que la gestion en prenait moins que prévu."],
    ["Un chef de projet aux deux semaines", "Il anime la rencontre et tient l'AMDEC et le budget à jour. Chacun est passé par la gestion."],
    ["GitHub pour le code et les décisions", "54 demandes de fusion gardent la trace de chaque changement. Le journal réseau en est à sa version 1.23."],
  ];
  methode.forEach(([t, desc], i) => {
    const x = 0.6 + i * 4.1;
    texte(s, t, { x, y: 4.7, w: 3.8, h: 0.4, fontSize: 16, bold: true });
    texte(s, desc, { x, y: 5.15, w: 3.8, h: 1.3, fontSize: 14, color: C.accent4 });
  });
  s.addNotes("Chaque équipier avait une portion technique à livrer et à démontrer, et chacun a été chef de projet deux semaines. Les documents de gestion étaient dans Teams, le code et la documentation technique dans GitHub. Les tests, la documentation et la présentation des semaines 14 et 15 sont faits en équipe.");
}

// 5. Les dates de l'implantation : frise, etiquettes en alternance au-dessus et au-dessous
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("L'implantation, du 28 septembre au 11 décembre", { placeholder: "title" });
  const evenements = [
    ["28 sept.", "S6", "Début de l'implantation : serveur, réseau et pare-feu"],
    ["16 oct.", "S8", "Première révision de l'AMDEC"],
    ["2 nov.", "S10", "Le VPN passe à Xray. L'AMDEC compte 16 risques, dont 12 prioritaires"],
    ["9 nov.", "S11", "Révision de l'AMDEC. voip01 est recréé deux fois sans perte"],
    ["27 nov.", "S13", "Coupure de courant. Le point d'accès Wi-Fi CDE-IoT est installé"],
    ["30 nov.", "S14", "Vérification complète : démarrage automatique, capteur d'eau"],
    ["4 déc.", "S14", "Wi-Fi en WPA2 : la serrure ESP32 vérifie ses premiers codes"],
    ["7 déc.", "S15", "Valeur acquise corrigée dans le classeur"],
  ];
  const y0 = 4.0, x0 = 1.35, pas = (11.95 - 1.35) / (evenements.length - 1);
  s.addShape(pres.shapes.LINE, { x: 0.6, y: y0, w: 12.1, h: 0, line: { color: HEX.accent1, width: 2 }, objectName: "frise" });
  evenements.forEach(([date, sem, quoi], i) => {
    const x = x0 + i * pas, haut = i % 2 === 0;
    s.addShape(pres.shapes.OVAL, { x: x - 0.09, y: y0 - 0.09, w: 0.18, h: 0.18, fill: { color: HEX.accent1 }, line: { color: "FFFFFF", width: 1.5 }, objectName: "jalon " + date });
    s.addShape(pres.shapes.LINE, { x, y: haut ? y0 - 0.55 : y0 + 0.12, w: 0, h: 0.43, line: { color: "C9D3D8", width: 1 }, objectName: "trait " + date });
    texte(s, [
      { text: date, options: { bold: true, color: C.accent1, fontSize: 16, breakLine: true } },
      { text: sem, options: { color: C.accent4, fontSize: 11, breakLine: true } },
      { text: quoi, options: { fontSize: 13 } },
    ], { x: x - 1.05, y: haut ? 1.55 : y0 + 0.6, w: 2.1, h: 1.85, align: "center", valign: haut ? "bottom" : "top" });
  });
  s.addNotes("Les grandes étapes, semaine par semaine. Le début a suivi le plan. Novembre a été chargé : changement de VPN, absence d'un équipier en S10, puis la coupure de courant du 27. Les semaines 14 et 15 ont servi à réparer, vérifier et documenter.");
}

// 6. Ce qui a bien marche
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Ce qui a bien marché", { placeholder: "title" });
  const blocs = [
    ["Une portion, un responsable", "Chacun livrait et démontrait sa partie. Quand un équipier a manqué la semaine 10, on s'est partagé ses tâches, et les services Windows sont arrivés à temps."],
    ["Le code et GitHub", "Terraform crée les serveurs Linux et Ansible les configure avec 11 rôles. Les 54 demandes de fusion gardent la trace de chaque changement et de sa raison."],
    ["Une AMDEC qui a changé l'infrastructure", "Révisée quatre fois. La révision du 30 novembre a fait démarrer les VM avec l'hôte et ajouter un capteur d'eau qui arrête le serveur proprement."],
    ["À l'heure et dans le budget", "Indices de 1,00 pour les délais et de 1,08 pour les coûts à la semaine 13. Un seul dépassement, de 125 $, couvert par la provision."],
  ];
  blocs.forEach(([t, desc], i) => {
    const x = 0.6 + (i % 2) * 6.25, y = 1.6 + Math.floor(i / 2) * 2.5;
    texte(s, t, { x, y: y + 0.2, w: 5.8, h: 0.5, fontSize: 21, bold: true, fontFace: THEME.headFontFace, color: C.accent1 });
    texte(s, desc, { x, y: y + 0.78, w: 5.8, h: 1.4, fontSize: 16 });
  });
  s.addNotes("Une personne responsable par portion, l'infrastructure en code dans GitHub, une AMDEC relue après chaque incident, et un projet à l'heure et dans son budget.");
}

// 7. Problemes : tableau probleme, effet, reponse
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Les problèmes rencontrés", { placeholder: "title" });
  tableau(s, ["Problème", "Ce qui s'est passé", "Où on en est"], [
    ["Le réseau du cégep", "Pas d'adresse publique, filtre DNS, inspection TLS", "VPN sortant par un pont Xray"],
    ["La coupure du 27 novembre", "3 machines restées éteintes, courtier MQTT arrêté, 3 jours sans sauvegarde", "Les VM démarrent seules, capteur d'eau en place"],
    ["Le travail hors du dépôt", "Rôle Jellyfin, script T5.1 et postes de salle invisibles pour l'équipe", "Le code des postes de salle n'est pas encore poussé"],
    ["Le Wi-Fi des objets connectés", "Point d'accès en WPA1, que les ESP32 refusent", "Passé en WPA2 le 4 décembre"],
    ["La gestion en fin de projet", "Valeur acquise fausse jusqu'au 7 décembre, semaines 14 et 15 non saisies", "Formules corrigées le 7 décembre"],
  ], { x: 0.6, y: 1.5, w: 12.1, colW: [3.0, 5.4, 3.7], rowH: 0.82 });
  s.addNotes("Le cégep ne donne pas d'adresse publique, donc le VPN prévu ne pouvait recevoir aucune connexion. Le pont Xray ouvre une connexion sortante vers un serveur hors du cégep. La coupure de courant nous a montré qu'on n'avait jamais testé un redémarrage complet. Le travail fait sur ctrl-iac sans être poussé restait invisible pour les autres. Le Wi-Fi en WPA1 bloquait les ESP32. Et en fin de projet, le suivi s'est relâché.");
}

// 8. Un incident en detail : la coupure du 27 novembre
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Un incident : la coupure du 27 novembre", { placeholder: "title" });
  const colonne = (titre, points, x, nom) => {
    texte(s, titre, { x, y: 1.55, w: 4.3, h: 0.45, fontSize: 19, bold: true, fontFace: THEME.headFontFace, color: C.accent1 });
    s.addText(points.map((p, i) => ({ text: p, options: { bullet: true, breakLine: i < points.length - 1 } })), {
      isTextBox: true, x, y: 2.15, w: 4.3, h: 4.2, fontFace: THEME.bodyFontFace, fontSize: 15, color: C.text1, valign: "top", paraSpaceAfter: 12, margin: 0, objectName: nom,
    });
  };
  colonne("Ce qui s'est passé", [
    "bkp01 (Veeam) est resté éteint, donc aucune sauvegarde du 27 au 30 novembre.",
    "Le courtier MQTT n'a pas redémarré, parce que son fichier de mots de passe appartenait à root.",
    "Personne ne l'a remarqué avant la vérification complète du 30 novembre.",
    "Au redémarrage suivant, tick01 et ctrl-iac sont restés éteints eux aussi.",
  ], 0.6, "ce qui s'est passe");
  texte(s, [
    { text: "36", options: { color: C.accent3 } },
    { text: " → ", options: { color: C.accent4 } },
    { text: "8", options: { color: C.accent1 } },
  ], { x: 5.15, y: 2.6, w: 3.0, h: 1.2, fontSize: 60, bold: true, fontFace: THEME.headFontFace, align: "center", valign: "middle" });
  texte(s, "criticité du risque « alimentation » dans l'AMDEC du 30 novembre, avant et après les actions", { x: 5.25, y: 3.85, w: 2.8, h: 1.2, fontSize: 13, color: C.accent4, align: "center" });
  colonne("Ce que la révision a changé", [
    "Les VM de service et ctrl-iac démarrent avec l'hôte, vérifié le 9 décembre.",
    "Le courtier MQTT a été corrigé et publie de nouveau.",
    "Un capteur d'eau sur le Raspberry Pi arrête proprement le serveur après 30 secondes d'eau.",
    "L'onduleur reste à acheter, en tête de la liste pour après le projet.",
  ], 8.4, "ce qui a change");
  s.addNotes("C'est l'incident qui nous a le plus appris. On avait testé chaque service, jamais un redémarrage complet du serveur. La révision de l'AMDEC du 30 novembre a fait passer ce risque de 36 à 8. D'où notre recommandation : redémarrer tout le serveur avant la fin et vérifier que chaque service revient seul.");
}

// 9. Valeur acquise
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("La valeur acquise, semaines 6 à 13", { placeholder: "title" });
  const n = 8, labels = d.semaines.semaines.slice(0, n).map((w) => "S" + w);
  s.addChart(pres.charts.LINE, [
    { name: "CBTP (prévu)", labels, values: d.semaines.cbtp.slice(0, n).map(Math.round) },
    { name: "CRTE (coût réel)", labels, values: d.semaines.crte.slice(0, n).map(Math.round) },
    { name: "CBTE (valeur acquise)", labels, values: d.semaines.cbte.slice(0, n).map(Math.round) },
  ], {
    x: 0.6, y: 1.4, w: 8.0, h: 5.2, objectName: "courbe CBTP CRTE CBTE",
    chartColors: [HEX.accent4, HEX.accent3, HEX.accent1], lineSize: 3, lineDataSymbolSize: 7,
    showLegend: true, legendPos: "t", legendFontSize: 12, legendFontFace: "+mn-lt", legendColor: HEX.dk1,
    catAxisLabelColor: HEX.accent4, valAxisLabelColor: HEX.accent4, catAxisLabelFontSize: 12, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    valGridLine: { color: "E3E8EB", size: 1 }, catGridLine: { style: "none" },
    valAxisLabelFormatCode: "# ##0 $", showTitle: true, title: "Coût cumulé ($)", titleFontSize: 13, titleColor: HEX.dk1, titleFontFace: "+mn-lt",
  });
  const valeurs = [
    ["1,00", "indice des délais", "Le travail fait correspond au plan."],
    ["1,08", "indice des coûts", "Chaque dollar dépensé a produit 1,08 $ de travail prévu."],
    ["+1,5 %", "prévision à terminaison", "8 445 $ pour 8 320 $ prévus, à cause du lot 3."],
  ];
  valeurs.forEach(([v, l, desc], i) => {
    const y = 1.55 + i * 1.75;
    texte(s, v, { x: 9.0, y, w: 3.8, h: 0.75, fontSize: 40, bold: true, fontFace: THEME.headFontFace, color: i === 2 ? C.accent3 : C.accent1, valign: "middle" });
    texte(s, l, { x: 9.0, y: y + 0.78, w: 3.8, h: 0.35, fontSize: 16, bold: true });
    texte(s, desc, { x: 9.0, y: y + 1.12, w: 3.8, h: 0.5, fontSize: 13, color: C.accent4 });
  });
  s.addNotes("Jusqu'en S11, on travaillait plus d'heures que prévu. En S12 et S13, on en a fait moins, mais la valeur acquise reste au-dessus du prévu, donc on a produit autant avec moins d'heures. Le seul dépassement est le lot 3 (FreePBX et le site web), 125 $, couvert par la provision. La courbe s'arrête à S13, la dernière semaine saisie.");
}

// 10. Recommandations, chacune avec ce qui l'a fait naitre
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Partie équipe" });
  s.addText("Ce qu'on recommande", { placeholder: "title" });
  const recos = [
    ["Inventorier les contraintes de l'environnement dès la définition et les mettre au cahier des charges.", "Le réseau du cégep n'a pas d'adresse publique et bloque les jeux. Le VPN a dû changer, et le panneau AMP n'a aucun serveur de jeu."],
    ["Pousser son travail dans le dépôt le jour même, y compris ce qui est fait sur le poste de contrôle.", "Le rôle Jellyfin, le script T5.1 et les postes de salle sont restés sur ctrl-iac, invisibles pour les autres."],
    ["Avant la fin, redémarrer tout le serveur et vérifier que chaque service revient seul.", "Après la coupure du 27 novembre, Veeam n'a rien sauvegardé pendant trois jours, et personne ne l'a vu."],
    ["Faire vérifier les formules de la valeur acquise par un second équipier dès la première semaine.", "La valeur acquise est restée fausse jusqu'au 7 décembre."],
    ["Garder la même personne responsable du classeur, même quand le chef de projet change.", "Les heures des semaines 14 et 15 n'ont jamais été saisies."],
  ];
  recos.forEach(([t, vecu], i) => {
    const y = 1.5 + i * 1.04;
    texte(s, t, { x: 0.6, y: y + 0.02, w: 12.1, h: 0.42, fontSize: 19, bold: true });
    texte(s, vecu, { x: 0.6, y: y + 0.45, w: 12.1, h: 0.4, fontSize: 14, color: C.accent4 });
  });
  s.addNotes("Chaque recommandation vient d'un problème qu'on a vécu, écrit en gris sous chacune. Fin de la partie équipe : on passe aux parties individuelles.");
}

// ================================================================ PARTIES INDIVIDUELLES
pres.addSection({ title: "Alexy Després" });
{
  const s = pres.addSlide({ masterName: "SECTION", sectionTitle: "Alexy Després" });
  s.addText("L'infrastructure en code", { placeholder: "title" });
  s.addText([
    { text: "Alexy Després", options: { breakLine: true } },
    { text: "Terraform, Ansible et Kubernetes, 5 minutes", options: { fontSize: 15 } },
  ], { placeholder: "body" });
  s.addNotes("Mon aspect technique : l'infrastructure en code. Chaque serveur Linux est décrit dans un fichier, et une commande le crée ou le recrée tel quel.");
}
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Alexy Després" });
  s.addText("De la VM au service", { placeholder: "title" });
  const etapes = [
    ["Terraform", "crée le pare-feu et 11 VM Linux dans Proxmox, à partir de fichiers versionnés.", "15 ressources dans l'état"],
    ["Ansible", "installe et configure chaque service avec un rôle : FreePBX, Netdata, Caddy, k3s, site web…", "11 rôles"],
    ["k3s", "fait tourner le site du centre en conteneurs : PHP, MariaDB et phpMyAdmin.", "3 conteneurs"],
  ];
  etapes.forEach(([t, desc, chiffre], i) => {
    const x = 0.6 + i * 4.2;
    s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y: 1.55, w: 3.75, h: 3.3, rectRadius: 0.08, fill: { color: C.background2 }, line: { type: "none" }, objectName: "etape " + t });
    texte(s, t, { x: x + 0.35, y: 1.85, w: 3.1, h: 0.6, fontSize: 28, bold: true, fontFace: THEME.headFontFace, color: C.accent1 });
    texte(s, desc, { x: x + 0.35, y: 2.6, w: 3.1, h: 1.5, fontSize: 16 });
    texte(s, chiffre, { x: x + 0.35, y: 4.2, w: 3.1, h: 0.4, fontSize: 15, bold: true, color: C.accent2 });
    if (i < 2) s.addShape(pres.shapes.RIGHT_ARROW, { x: x + 3.82, y: 3.0, w: 0.3, h: 0.4, fill: { color: C.accent4 }, line: { type: "none" }, objectName: "fleche " + i });
  });
  texte(s, "Le 9 novembre, voip01 a été détruit et recréé deux fois, lors d'un changement d'image Debian, sans rien perdre.", { x: 0.6, y: 5.35, w: 12.1, h: 0.8, fontSize: 17, color: C.accent1 });
  s.addNotes("Terraform parle à l'API de Proxmox et crée les VM. Ansible se connecte en SSH et installe chaque service. k3s fait tourner le site en conteneurs.");
}
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Alexy Després" });
  s.addText("voip01, dans le code et sur le serveur", { placeholder: "title" });
  texte(s, "terraform/hosts.tf", { x: 0.6, y: 1.4, w: 5.9, h: 0.35, fontSize: 13, bold: true, color: C.accent4 });
  terminal(s, [
    { texte: "# FreePBX 17 only supports Debian 12.", couleur: "8FA9AE" },
    { texte: "voip01 = {" },
    { texte: "  vm_id       = 2020" },
    { texte: "  description = \"FreePBX IP telephony\"" },
    { texte: "  ip          = \"10.10.20.20\"" },
    { texte: "  debian      = 12" },
    { texte: "  cores       = 2" },
    { texte: "  memory      = 4096" },
    { texte: "  disk        = 32" },
    { texte: "}" },
  ], 0.6, 1.8, 5.9, 3.3, "hosts.tf", 14);
  texte(s, "Sur ctrl-iac, le 9 décembre", { x: 6.85, y: 1.4, w: 5.9, h: 0.35, fontSize: 13, bold: true, color: C.accent4 });
  terminal(s, [
    { texte: "$ terraform state list", couleur: "E8B86A" },
    { texte: "proxmox_virtual_environment_vm.fw01" },
    { texte: "...linux[\"k3s01\"]" },
    { texte: "...linux[\"mon01\"]" },
    { texte: "...linux[\"mqtt01\"]" },
    { texte: "...linux[\"pc-salle-01\"]" },
    { texte: "...linux[\"proxy01\"]" },
    { texte: "...linux[\"voip01\"]" },
    { texte: "...linux[\"web01\"]   (15 ressources)" },
  ], 6.85, 1.8, 5.9, 3.3, "terraform state", 14);
  texte(s, "Pour donner plus de mémoire à voip01, on change une ligne, et terraform plan montre le changement avant de l'appliquer.", { x: 0.6, y: 5.4, w: 12.1, h: 0.8, fontSize: 17, color: C.accent1 });
  s.addNotes("À gauche, la description de voip01 dans le dépôt. À droite, la liste de ce que Terraform gère sur le serveur, telle qu'elle sortait le 9 décembre.");
}
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Alexy Després" });
  s.addText("Le site du centre, sur Kubernetes", { placeholder: "title" });
  const w = 7.3, h = w * 900 / 1440;
  s.addShape(pres.shapes.RECTANGLE, { x: 0.58, y: 1.43, w: w + 0.04, h: h + 0.04, fill: { color: "E3E8EB" }, line: { type: "none" }, objectName: "cadre capture site" });
  s.addImage({ path: path.join(ICI, "captures", "site-public.png"), x: 0.6, y: 1.45, w, h, altText: "Page d'accueil du site public du Centre de divertissement de l'Estrie", objectName: "capture site public" });
  texte(s, "www.divertissementestrie.ca, capture du 9 décembre", { x: 0.6, y: 1.5 + h + 0.1, w, h: 0.3, fontSize: 11, color: C.accent4 });
  terminal(s, [
    { texte: "$ kubectl -n web get pods", couleur: "E8B86A" },
    { texte: "NAME          STATUS   AGE" },
    { texte: "mariadb-...   Running  28d" },
    { texte: "php-...       Running  28d" },
    { texte: "phpmyadmin-.. Running  30d" },
  ], 8.2, 1.45, 4.55, 1.75, "kubectl", 13);
  const pts = ["Publié en HTTPS par Caddy (proxy01)", "Comptes, réservations et affiches", "Sauvegarde de chaque nuit rechargée dans une base de test (T5.2)"];
  s.addText(pts.map((p, i) => ({ text: p, options: { bullet: true, breakLine: i < pts.length - 1 } })), {
    isTextBox: true, x: 8.2, y: 3.5, w: 4.55, h: 2.6, fontFace: THEME.bodyFontFace, fontSize: 15, color: C.text1, valign: "top", paraSpaceAfter: 10, margin: 0, objectName: "points site",
  });
  s.addNotes("Le site public tourne sur k3s01 en trois conteneurs, redémarrés automatiquement s'ils tombent. Le même code tourne sur web01 comme serveur de développement. Chaque nuit, mon script T5.2 sauvegarde la base et ne garde la copie que si elle se recharge dans une base de test.");
}
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Alexy Després" });
  s.addText("La supervision avec Netdata", { placeholder: "title" });
  const w = 7.3, h = w * 900 / 1440;
  s.addShape(pres.shapes.RECTANGLE, { x: 0.58, y: 1.43, w: w + 0.04, h: h + 0.04, fill: { color: "E3E8EB" }, line: { type: "none" }, objectName: "cadre capture netdata" });
  s.addImage({ path: path.join(ICI, "captures", "netdata-tableau.png"), x: 0.6, y: 1.45, w, h, altText: "Tableau de bord Netdata de mon01 : processeur, mémoire et réseau des serveurs", objectName: "capture netdata" });
  texte(s, "Netdata sur mon01, capture du 9 décembre", { x: 0.6, y: 1.5 + h + 0.1, w, h: 0.3, fontSize: 11, color: C.accent4 });
  texte(s, [
    { text: "Les 9 serveurs Linux se mesurent chaque seconde et envoient tout à mon01, qui garde l'historique et lève les alertes.", options: { breakLine: true } },
    { text: " ", options: { breakLine: true, fontSize: 8 } },
    { text: "Le 9 décembre, Netdata signalait que les 9 serveurs attendaient un redémarrage après une mise à jour du noyau.", options: { breakLine: true } },
    { text: " ", options: { breakLine: true, fontSize: 8 } },
    { text: "La version gratuite n'affiche que 5 serveurs à la fois dans le tableau commun, mais chaque serveur garde sa propre page sur mon01.", options: { color: C.accent4, fontSize: 14 } },
  ], { x: 8.2, y: 1.5, w: 4.5, h: 4.9, fontSize: 16 });
  s.addNotes("Rien ne sort vers le nuage, tout reste sur mon01. Si on me demande pourquoi l'alerte est jaune, c'est le redémarrage en attente.");
}
{
  const s = pres.addSlide({ masterName: "CONTENU", sectionTitle: "Alexy Després" });
  s.addText("Ce que je retiens pour un prochain projet", { placeholder: "title" });
  tableau(s, ["Ce qui s'est passé", "La prochaine fois"], [
    ["Mon lot a dépassé de 5 heures (FreePBX, site web).", "Faire réviser l'estimation dès que la tâche grossit."],
    ["J'ai attendu le Wi-Fi du laboratoire pour tester l'ESP32.", "Tester la carte tout de suite sur un autre réseau."],
    ["Chef de projet en S8–S9, je saisissais les heures sans regarder la courbe.", "Relire les indicateurs chaque semaine."],
    ["Claude Code a servi pour 35 de mes 53 contributions.", "Continuer, en vérifiant chaque résultat sur la machine."],
  ], { x: 0.6, y: 1.6, w: 12.1, colW: [6.3, 5.8], rowH: 0.95, fontSize: 16 }, false);
  s.addNotes("Ce que je referais dès le premier jour d'un prochain projet : décrire les serveurs en code.");
}

// Parties des equipiers : a completer par chacun
const equipiers = [
  ["Nicolas-André Anillo", "Piste : le Raspberry Pi des objets connectés (Wi-Fi CDE-IoT, capteur de gaz) ou la sauvegarde nocturne du pare-feu (T5.1)"],
  ["Joshua Leclerc", "Piste : les sauvegardes Veeam et leur vérification automatique chaque matin (T5.3)"],
  ["Loucas Viens", "Piste : le pont Xray qui sort du réseau du cégep, ou le capteur d'eau qui arrête le serveur"],
];
for (const [nom, piste] of equipiers) {
  pres.addSection({ title: nom });
  const s = pres.addSlide({ masterName: "SECTION", sectionTitle: nom });
  s.addText(nom, { placeholder: "title" });
  s.addText([
    { text: "Partie individuelle, 5 minutes, avec captures d'écran", options: { breakLine: true } },
    { text: piste, options: { fontSize: 15 } },
  ], { placeholder: "body" });
  s.addNotes(`${nom}, ajoute tes diapositives après celle-ci (5 minutes). Les consignes demandent un aspect technique innovateur de ta participation, des captures d'écran plutôt qu'une démonstration en direct, et tes observations personnelles pour un prochain projet. La piste n'est qu'une suggestion.`);
}

// Fin
pres.addSection({ title: "Conclusion" });
{
  const s = pres.addSlide({ masterName: "TITRE", sectionTitle: "Conclusion" });
  s.addText("Merci! Des questions?", { placeholder: "title" });
  s.addText([
    { text: "Code, journal réseau et 19 guides : github.com/Keystone-Core/entertainment-center-infra", options: { breakLine: true } },
    { text: "La serrure à code et le téléphone seront au kiosque du 16 décembre.", options: { fontSize: 14 } },
  ], { placeholder: "body" });
  s.addNotes("Questions probables : pourquoi un seul nœud k3s; où sont les mots de passe (sur ctrl-iac, jamais dans le dépôt public); que se passe-t-il si le serveur tombe (Terraform et Ansible reconstruisent les serveurs Linux, et les sauvegardes remettent les données).");
}

await pres.writeFile({ fileName: SORTIE });
if (applyTheme) await applyTheme(SORTIE, THEME);
console.log("ecrit", SORTIE, applyTheme ? "(theme applique)" : "(theme NON applique)");
