#!/usr/bin/env bash
# Reconstruit les PDF de docs/final (rapport, reflexion, affiche) a partir des
# classeurs de l'equipe et des sources de ce dossier. Demande Nix.
#
#   ./construire.sh
#
# Le classeur de l'equipe est un fichier Excel partage dans Teams, rempli chaque
# semaine. docs/Planification_calculs.xlsx en est une copie : apres l'avoir
# remplacee par la derniere version, relancer ce script. Les graphiques, les
# tableaux et les chiffres du rapport suivent.
set -euo pipefail
cd "$(dirname "$0")"

construire() { nix build --no-link --print-out-paths "$@" | tail -1; }

echo "Outils (Nix)…"
POLICES="$(construire nixpkgs#ibm-plex)/share/fonts"
TYPST="$(construire nixpkgs#typst)/bin/typst"
DOT="$(construire nixpkgs#graphviz)/bin/dot"
PY="$(construire --impure --expr 'let pkgs = (builtins.getFlake "nixpkgs").legacyPackages.${builtins.currentSystem}; in pkgs.python313.withPackages (p: [ p.openpyxl p.matplotlib ])')/bin/python3"

FONTS_CONF="$(mktemp)"
trap 'rm -f "$FONTS_CONF"' EXIT
printf '<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd"><fontconfig><dir>%s</dir><include ignore_missing="yes">/etc/fonts/fonts.conf</include></fontconfig>\n' "$POLICES" > "$FONTS_CONF"

echo "Donnees et graphiques…"
"$PY" -I donnees.py donnees
"$PY" -I graphiques.py "$POLICES" figures
FONTCONFIG_FILE="$FONTS_CONF" "$DOT" -Tsvg reseau.dot -o figures/reseau.svg
FONTCONFIG_FILE="$FONTS_CONF" "$DOT" -Tpng -Gdpi=200 reseau.dot -o figures/reseau.png

echo "PDF…"
"$TYPST" compile --font-path "$POLICES" --root .. rapport.typ ../Rapport_final_Equipe004.pdf
"$TYPST" compile --font-path "$POLICES" --root .. reflexion-alexy.typ ../Reflexion_individuelle_Alexy_Despres.pdf
"$TYPST" compile --font-path "$POLICES" --root .. reflexion-nicolas.typ ../Reflexion_individuelle_Nicolas-Andre_Anillo.pdf
"$TYPST" compile --font-path "$POLICES" --root .. reflexion-joshua.typ ../Reflexion_individuelle_Joshua_Leclerc.pdf
"$TYPST" compile --font-path "$POLICES" --root .. reflexion-loucas.typ ../Reflexion_individuelle_Loucas_Viens.pdf
"$TYPST" compile --font-path "$POLICES" --root .. affiche.typ ../Affiche_kiosque_2026-12-16.pdf
echo "Termine."
