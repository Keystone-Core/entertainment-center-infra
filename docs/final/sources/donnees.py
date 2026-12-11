"""Exporte en JSON les chiffres des classeurs que le rapport cite.

    python3 donnees.py <dossier de sortie>

Le rapport (rapport.typ) lit ces fichiers : aucun chiffre n'est recopie a la main.
"""
import json
import sys
from pathlib import Path

import openpyxl

ICI = Path(__file__).resolve().parent
DOCS = ICI.parent.parent
SORTIE = Path(sys.argv[1])
SORTIE.mkdir(parents=True, exist_ok=True)

wb = openpyxl.load_workbook(DOCS / "Planification_calculs.xlsx", data_only=True)
sept = openpyxl.load_workbook(DOCS / "originals" / "Planification_calculs.xlsx", data_only=True)
otp, suivi, budget = wb["OTP"], wb["Budget à jour"], wb["Budget"]


def nombre(v):
    if isinstance(v, float) and v.is_integer():
        return int(v)
    return round(v, 2) if isinstance(v, float) else v


# Semaine de suivi inscrite au classeur (cellule B4) et sa colonne d'avancement cumule
# (ligne 45 : colonne O = S6 ... colonne X = S15)
SUIVI = int(suivi["B4"].value)
COL_AVANCEMENT = 15 + SUIVI - 6
assert suivi.cell(45, COL_AVANCEMENT).value == SUIVI, suivi.cell(45, COL_AVANCEMENT).value

# Taches : prevu (OTP), reel cumule et avancement a la semaine de suivi
heures_sept = {sept["OTP"].cell(r, 1).value: sept["OTP"].cell(r, 6).value for r in range(4, 40)}
taches = []
for i, r in enumerate(range(4, 40)):
    no = otp.cell(r, 1).value
    rs = 46 + i
    assert suivi.cell(rs, 1).value.startswith(no), (no, suivi.cell(rs, 1).value)
    taches.append({
        "no": no,
        "nom": otp.cell(r, 2).value,
        "lot": otp.cell(r, 3).value,
        "ressource": otp.cell(r, 4).value,
        "type": otp.cell(r, 5).value,
        "prevu_sept": nombre(heures_sept[no]),
        "prevu": nombre(otp.cell(r, 6).value),
        "cout": nombre(otp.cell(r, 9).value),
        "sem_debut": otp.cell(r, 10).value,
        "sem_fin": otp.cell(r, 11).value,
        "reel": nombre(suivi.cell(rs, 12).value),
        "avancement": nombre(suivi.cell(rs, COL_AVANCEMENT).value),
        "semaines_travaillees": [6 + j for j in range(10) if suivi.cell(rs, 2 + j).value],
    })

# Budget par lot : septembre, decembre, suivi a la semaine de suivi
lots = []
for k, r in enumerate(range(5, 14)):
    rs = 8 + k
    lots.append({
        "lot": budget.cell(r, 1).value,
        "heures_sept": nombre(sept["Budget"].cell(r, 2).value),
        "total_sept": nombre(sept["Budget"].cell(r, 5).value),
        "heures": nombre(budget.cell(r, 2).value),
        "main_oeuvre": nombre(budget.cell(r, 3).value),
        "fournitures": nombre(budget.cell(r, 4).value),
        "total": nombre(budget.cell(r, 5).value),
        "heures_reelles": nombre(suivi.cell(rs, 7).value),
        "fournitures_reelles": nombre(suivi.cell(rs, 8).value),
        "cout_reel": nombre(suivi.cell(rs, 9).value),
        "prevision": nombre(suivi.cell(rs, 12).value),
        "ecart": nombre(suivi.cell(rs, 13).value),
    })


def synthese(ws):
    return {ws.cell(r, 1).value: nombre(ws.cell(r, 2).value) for r in range(27, 34)}


semaines = {
    "semaines": list(range(6, 16)),
    "heures_prevues_sept": [nombre(sept["Planification"].cell(14, c).value) for c in range(3, 13)],
    "heures_prevues": [nombre(suivi.cell(86, c).value) for c in range(2, 12)],
    "heures_reelles": [nombre(suivi.cell(87, c).value) for c in range(2, 12)],
    "heures_semaine": [nombre(suivi.cell(82, c).value) for c in range(2, 12)],
    "cbtp": [nombre(suivi.cell(89, c).value) for c in range(2, 12)],
    "crte": [nombre(suivi.cell(90, c).value) for c in range(2, 12)],
    "cbte": [nombre(suivi.cell(91, c).value) for c in range(2, 12)],
}

indicateurs = {suivi.cell(r, 1).value: nombre(suivi.cell(r, 2).value) for r in range(23, 43)
               if suivi.cell(r, 1).value}

fournitures = [{"poste": wb["Parametres"].cell(r, 1).value, "montant": nombre(wb["Parametres"].cell(r, 2).value)}
               for r in range(10, 14)]

amdec = wb["AMDEC"]
risques = []
for r in range(76, 89):
    risques.append({
        "fonction": amdec.cell(r, 1).value, "mode": amdec.cell(r, 2).value,
        "g": amdec.cell(r, 5).value, "f": amdec.cell(r, 6).value, "nd": amdec.cell(r, 7).value,
        "c": amdec.cell(r, 8).value, "action": amdec.cell(r, 9).value,
        "responsable": amdec.cell(r, 10).value, "statut": amdec.cell(r, 11).value,
        "c_apres": amdec.cell(r, 15).value,
    })
initiaux = []
for r in range(4, 15):
    ws = sept["AMDEC"]
    initiaux.append({"fonction": ws.cell(r, 1).value, "mode": ws.cell(r, 2).value, "c": ws.cell(r, 8).value,
                     "c_apres": ws.cell(r, 15).value, "responsable": ws.cell(r, 10).value})

donnees = {
    "taches": taches, "lots": lots, "semaines": semaines, "indicateurs": indicateurs,
    "synthese_sept": synthese(sept["Budget"]), "synthese": synthese(budget),
    "cout_interne_sept": nombre(sept["Budget"].cell(16, 5).value), "cout_interne": nombre(budget.cell(16, 5).value),
    "prix_client_sept": nombre(sept["Budget"].cell(23, 3).value), "prix_client": nombre(budget.cell(23, 3).value),
    "provision_sept": nombre(sept["Budget"].cell(15, 5).value), "provision": nombre(budget.cell(15, 5).value),
    "fournitures": fournitures, "risques_30nov": risques, "risques_initiaux": initiaux,
}
(SORTIE / "classeur.json").write_text(json.dumps(donnees, ensure_ascii=False, indent=1, default=str))
print("  classeur.json :", len(taches), "taches,", len(lots), "lots,", len(risques), "risques")
