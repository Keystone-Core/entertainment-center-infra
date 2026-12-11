"""Graphiques du rapport final, tires directement des classeurs de l'equipe.

    python3 graphiques.py <dossier des polices IBM Plex> <dossier de sortie>

Sources :
  docs/originals/Planification_calculs.xlsx  planification remise en septembre
  docs/Planification_calculs.xlsx            classeur partage de l'equipe (Teams), version du 10 decembre (semaines 6 a 15)
"""
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager
from matplotlib.patches import Patch, Rectangle
import openpyxl

ICI = Path(__file__).resolve().parent
DOCS = ICI.parent.parent
CLASSEUR = DOCS / "Planification_calculs.xlsx"
CLASSEUR_SEPT = DOCS / "originals" / "Planification_calculs.xlsx"

POLICES, SORTIE = Path(sys.argv[1]), Path(sys.argv[2])
SORTIE.mkdir(parents=True, exist_ok=True)
for f in POLICES.rglob("IBMPlexSans-*.otf"):
    font_manager.fontManager.addfont(str(f))

# Palette commune au rapport, a l'affiche et a la presentation
ENCRE = "#1B2B34"
GRIS = "#6B7A83"
TRAME = "#E3E8EB"
SARCELLE = "#0F5257"
SARCELLE_PALE = "#A9CDCF"
AMBRE = "#D98A1E"
BRIQUE = "#B5442E"

plt.rcParams.update({
    "font.family": "IBM Plex Sans",
    "font.size": 9,
    "text.color": ENCRE,
    "axes.labelcolor": ENCRE,
    "axes.edgecolor": GRIS,
    "xtick.color": GRIS,
    "ytick.color": GRIS,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "svg.fonttype": "path",
})

SEMAINES = list(range(6, 16))
SEM = [f"S{s}" for s in SEMAINES]

wb = openpyxl.load_workbook(CLASSEUR, data_only=True)
wb_sept = openpyxl.load_workbook(CLASSEUR_SEPT, data_only=True)
suivi = wb["Budget à jour"]
# Semaine de suivi saisie dans le classeur (cellule B4) : les semaines suivantes sont grisees
SUIVI = int(suivi["B4"].value)
NON_SAISIES = [s for s in SEMAINES if s > SUIVI]


def ligne(ws, rangee, col0=2, n=10):
    vals = []
    for c in range(col0, col0 + n):
        v = ws.cell(rangee, c).value
        vals.append(v if isinstance(v, (int, float)) else None)
    return vals


def enregistrer(fig, nom):
    fig.savefig(SORTIE / nom, bbox_inches="tight")
    plt.close(fig)
    print("  ", nom)


def grille(ax):
    ax.grid(axis="y", color=TRAME, linewidth=0.8)
    ax.set_axisbelow(True)


# 1. Courbe en S en heures : initiale (septembre), revisee, reelle
prevues_sept = ligne(wb_sept["Planification"], 14, col0=3)
prevues = ligne(suivi, 86)
reelles = ligne(suivi, 87)
derniere = max(i for i, v in enumerate(reelles) if v is not None)

fig, ax = plt.subplots(figsize=(6.6, 3.3))
ax.plot(SEM, prevues_sept, color=GRIS, linestyle="--", linewidth=1.4, marker="o", markersize=3,
        label="Prévu, planification initiale (346 h)")
ax.plot(SEM, prevues, color=SARCELLE_PALE, linewidth=2.2, marker="o", markersize=3.5,
        label="Prévu, planification révisée (308 h)")
ax.plot(SEM[: derniere + 1], reelles[: derniere + 1], color=SARCELLE, linewidth=2.4, marker="o",
        markersize=4, label="Heures réelles cumulées")
for i in (3, derniere):
    ax.annotate(f"{reelles[i]:.0f} h", (SEM[i], reelles[i]), textcoords="offset points",
                xytext=(-4, 8), ha="right", color=SARCELLE, fontsize=8.5, fontweight="semibold")
ax.annotate(f"{prevues[derniere]:.0f} h", (SEM[derniere], prevues[derniere]), textcoords="offset points",
            xytext=(6, -2), color=GRIS, fontsize=8.5)
if NON_SAISIES:
    ax.axvspan(derniere + 0.5, len(SEM) - 0.5, color=TRAME, alpha=0.55, linewidth=0)
    ax.text(derniere + 1.5, 20, f"S{NON_SAISIES[0]}–S{NON_SAISIES[-1]}\nnon saisies", ha="center", color=GRIS, fontsize=8)
ax.set_ylabel("Heures cumulées")
ax.set_ylim(0, 360)
grille(ax)
ax.legend(frameon=False, loc="upper left", fontsize=8)
enregistrer(fig, "courbe-s-heures.svg")

# 2. CBTP, CRTE et CBTE en dollars
cbtp, crte, cbte = ligne(suivi, 89), ligne(suivi, 90), ligne(suivi, 91)
fig, ax = plt.subplots(figsize=(6.6, 3.3))
ax.plot(SEM, cbtp, color=GRIS, linewidth=1.8, marker="o", markersize=3.5, label="CBTP (coût budgété du travail prévu)")
ax.plot(SEM[: derniere + 1], crte[: derniere + 1], color=BRIQUE, linewidth=2.2, marker="o", markersize=3.5,
        label="CRTE (coût réel du travail effectué)")
ax.plot(SEM[: derniere + 1], cbte[: derniere + 1], color=SARCELLE, linewidth=2.2, marker="o", markersize=3.5,
        label="CBTE (valeur acquise)")
for serie, couleur, dy in ((crte, BRIQUE, -14), (cbte, SARCELLE, 8)):
    ax.annotate(f"{serie[derniere]:,.0f} $".replace(",", " "), (SEM[derniere], serie[derniere]),
                textcoords="offset points", xytext=(6, dy), color=couleur, fontsize=8.5, fontweight="semibold")
if NON_SAISIES:
    ax.annotate(f"{cbtp[-1]:,.0f} $".replace(",", " "), (SEM[-1], cbtp[-1]), textcoords="offset points", xytext=(-8, 6), ha="right", color=GRIS, fontsize=8.5)
    ax.axvspan(derniere + 0.5, len(SEM) - 0.5, color=TRAME, alpha=0.55, linewidth=0)
ax.set_ylabel("Coût cumulé ($)")
ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:,.0f}".replace(",", " ")))
grille(ax)
ax.legend(frameon=False, loc="upper left", fontsize=8)
enregistrer(fig, "cbtp-crte-cbte.svg")

# 3. Gantt a jour : prevu (OTP) et semaines reellement travaillees (heures saisies)
otp = wb["OTP"]
taches = []
for r in range(4, 40):
    no = otp.cell(r, 1).value
    if not no:
        continue
    taches.append({
        "no": no,
        "nom": otp.cell(r, 2).value,
        "lot": otp.cell(r, 3).value,
        "debut": otp.cell(r, 10).value,
        "fin": otp.cell(r, 11).value,
        "heures": [suivi.cell(46 + len(taches), c).value or 0 for c in range(2, 12)],
    })
noms_courts = {
    "T5.1": "Script individuel (Nicolas-André)", "T5.2": "Script individuel (Alexy)",
    "T5.3": "Script individuel (Joshua)", "T5.4": "Script individuel (Loucas)",
}
fig, ax = plt.subplots(figsize=(7.0, 9.4))
n = len(taches)
for i, t in enumerate(taches):
    y = n - 1 - i
    ax.add_patch(Rectangle((t["debut"] - 0.5, y - 0.32), t["fin"] - t["debut"] + 1, 0.64,
                           facecolor=SARCELLE_PALE, edgecolor="none", alpha=0.75))
    for j, h in enumerate(t["heures"]):
        if h:
            semaine = SEMAINES[j]
            ax.add_patch(Rectangle((semaine - 0.36, y - 0.17), 0.72, 0.34, facecolor=SARCELLE, edgecolor="none"))
            ax.text(semaine, y, f"{h:g}", ha="center", va="center", color="white", fontsize=6.3, fontweight="semibold")
    nom = noms_courts.get(t["no"], t["nom"])
    nom = nom if len(nom) <= 46 else nom[:44] + "…"
    ax.text(5.35, y, f"{t['no']}  {nom}", ha="right", va="center", fontsize=7.2, color=ENCRE)
lots = {}
for i, t in enumerate(taches):
    lots.setdefault(t["lot"], []).append(n - 1 - i)
for lot, ys in lots.items():
    if min(ys) > 0:
        ax.axhline(min(ys) - 0.5, color=TRAME, linewidth=0.8)
if NON_SAISIES:
    ax.add_patch(Rectangle((NON_SAISIES[0] - 0.5, -0.6), len(NON_SAISIES), n + 0.2, facecolor="none", edgecolor=GRIS, hatch="////", linewidth=0, alpha=0.35))
    ax.text((NON_SAISIES[0] + NON_SAISIES[-1]) / 2, n - 0.2, "non saisies", ha="center", va="bottom", fontsize=7.2, color=GRIS)
ax.set_xlim(5.5, 15.5)
ax.set_ylim(-0.7, n + 0.6)
ax.set_xticks(SEMAINES)
ax.set_xticklabels(SEM)
ax.xaxis.tick_top()
ax.set_yticks([])
ax.spines["left"].set_visible(False)
ax.spines["bottom"].set_visible(False)
ax.spines["top"].set_visible(True)
ax.spines["top"].set_color(GRIS)
for s in SEMAINES:
    ax.axvline(s - 0.5, color=TRAME, linewidth=0.6, zorder=0)
ax.legend(handles=[Patch(color=SARCELLE_PALE, alpha=0.75, label="Période prévue (OTP)"),
                   Patch(color=SARCELLE, label="Semaine travaillée (heures saisies)")],
          frameon=False, loc="lower center", bbox_to_anchor=(0.4, -0.05), ncol=2, fontsize=8)
enregistrer(fig, "gantt-a-jour.svg")

# 4. Budget par lot : budget, cout reel a la semaine de suivi, prevision a terminaison
fig, ax = plt.subplots(figsize=(6.6, 3.2))
noms_lots = ["Gestion", "Infra.", "Sécurité", "Linux", "Windows", "Scripts", "IoT", "Nouveautés", "Tests"]
budget = [suivi.cell(r, 4).value for r in range(8, 17)]
reel = [suivi.cell(r, 9).value for r in range(8, 17)]
prevision = [suivi.cell(r, 12).value for r in range(8, 17)]
x = range(len(noms_lots))
ax.bar([i - 0.27 for i in x], budget, width=0.27, color=SARCELLE_PALE, label="Budget à jour")
ax.bar(x, reel, width=0.27, color=SARCELLE, label=f"Coût réel à S{SUIVI}")
ax.bar([i + 0.27 for i in x], prevision, width=0.27,
       color=[BRIQUE if p > b else GRIS for p, b in zip(prevision, budget)], label="Prévision à terminaison")
for i, (p_, b_) in enumerate(zip(prevision, budget)):
    if p_ > b_:
        ax.annotate(f"+{p_ - b_:.0f} $", (i + 0.27, p_), textcoords="offset points", xytext=(0, 3), ha="center",
                    color=BRIQUE, fontsize=8, fontweight="semibold")
ax.set_xticks(list(x))
ax.set_xticklabels([f"Lot {i}\n{nom}" for i, nom in enumerate(noms_lots)], fontsize=7.5)
ax.set_ylabel("Coût interne ($)")
grille(ax)
ax.legend(frameon=False, fontsize=8, loc="upper right")
enregistrer(fig, "budget-lots.svg")

# 5. AMDEC : risques et criticite a chaque revision
amdec = wb["AMDEC"]
amdec_sept = wb_sept["AMDEC"]


def bloc(ws, r0, r1):
    return [ws.cell(r, 8).value for r in range(r0, r1 + 1) if isinstance(ws.cell(r, 8).value, (int, float))]


revisions = [
    ("21 sept.\n(initiale)", bloc(amdec_sept, 4, 14)),
    ("16 oct.", bloc(amdec, 20, 32)),
    ("2 nov.", bloc(amdec, 38, 53)),
    ("9 nov.", bloc(amdec, 59, 70)),
    ("30 nov.", bloc(amdec, 76, 88)),
]
fig, ax = plt.subplots(figsize=(6.6, 2.9))
xs = range(len(revisions))
total = [len(c) for _, c in revisions]
prio = [sum(1 for v in c if v >= 15) for _, c in revisions]
ax.bar(xs, total, color=SARCELLE_PALE, width=0.55, label="Risques évalués")
ax.bar(xs, prio, color=BRIQUE, width=0.55, label="Criticité ≥ 15 (prioritaires)")
for i, ((_, c), t, p) in enumerate(zip(revisions, total, prio)):
    ax.text(i, t + 0.35, f"{t} risques · C max {max(c):g}", ha="center", fontsize=7.8, color=ENCRE)
    ax.text(i, p / 2, f"{p}", ha="center", va="center", fontsize=8.5, color="white", fontweight="semibold")
ax.set_xticks(list(xs))
ax.set_xticklabels([n for n, _ in revisions])
ax.set_ylabel("Nombre de risques")
ax.set_ylim(0, 20.5)
ax.yaxis.set_major_locator(matplotlib.ticker.MultipleLocator(4))
grille(ax)
ax.legend(frameon=False, fontsize=8, loc="upper center", bbox_to_anchor=(0.5, -0.2), ncol=2)
enregistrer(fig, "amdec-revisions.svg")
