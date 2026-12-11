# Étape 3 : rapport final et présentations

Tout ce que demande l'énoncé de l'étape 3 (`3_RapportFinalPresentation.pdf`, fourni par l'enseignant et non versionné), pour l'équipe 004 (groupe 04320).

| Livrable | Fichier | Énoncé |
| -------- | ------- | ------ |
| Rapport final (PDF) | [`Rapport_final_Equipe004.pdf`](Rapport_final_Equipe004.pdf) | Page titre, table des matières, planification (contexte, définition, CdCF, AMDEC, plan de management, OTP, budgets, Gantt, courbe en S), schéma du réseau, solutions, conclusion, IAG |
| Réflexion individuelle d'Alexy | [`Reflexion_individuelle_Alexy_Despres.pdf`](Reflexion_individuelle_Alexy_Despres.pdf) | Une page par membre |
| Réflexion individuelle de Nicolas-André | [`Reflexion_individuelle_Nicolas-Andre_Anillo.pdf`](Reflexion_individuelle_Nicolas-Andre_Anillo.pdf) | Une page par membre |
| Réflexion individuelle de Loucas | [`Reflexion_individuelle_Loucas_Viens.pdf`](Reflexion_individuelle_Loucas_Viens.pdf) | Une page par membre |
| Présentation du 11 décembre | [`Presentation_classe_2026-12-11.pptx`](Presentation_classe_2026-12-11.pptx) | Partie équipe (10 min) et parties individuelles (5 min chacune) |
| Affiche du kiosque | [`Affiche_kiosque_2026-12-16.pdf`](Affiche_kiosque_2026-12-16.pdf) | Présentation publique du 16 décembre |
| Plan du kiosque | [`Kiosque_2026-12-16.md`](Kiosque_2026-12-16.md) | Installation, discours, liste de vérification |

## Qui présente quoi le 11 décembre

La partie équipe (diapositives 1 à 9, 10 minutes) est répartie entre les quatre équipiers. Chacun se présente en une phrase à la diapositive 1. Le nom du présentateur s'affiche en bas à droite de chaque diapositive et en tête de ses notes, et chaque bloc a sa section dans PowerPoint (« Partie équipe : … »).

| Diapositives | Sujet | Présentées par |
| ------------ | ----- | -------------- |
| 1 à 3 | Ouverture, le projet en chiffres, ce qu'on a construit | Loucas |
| 4 et 5 | L'organisation, la chronologie de l'implantation | Nicolas-André |
| 6 et 7 | Ce qui a bien marché, les problèmes rencontrés | Alexy |
| 8 et 9 | La valeur acquise, les recommandations | Joshua |

Les parties individuelles suivent, 5 minutes chacune : Alexy (10 à 15), Nicolas-André (16 à 21), Joshua (22), Loucas (23 à 28).

## D'où viennent les chiffres

- **Gestion** : le classeur de l'équipe au 7 décembre, [`docs/Planification_calculs.xlsx`](../Planification_calculs.xlsx), et la planification de septembre dans [`docs/originals/`](../originals/). Les graphiques et les tableaux du rapport sont produits par `sources/graphiques.py` et `sources/donnees.py` directement à partir de ces classeurs : aucun chiffre n'est recopié à la main. La courbe finale s'arrête à la semaine 13, la dernière saisie (décision d'équipe).
- **Technique** : l'infrastructure elle-même, vérifiée en lecture seule le 9 décembre 2026 (inventaire Proxmox, copie nocturne de la configuration de `fw01`, services de chaque serveur, sites HTTPS, journaux MQTT). Quand la documentation et l'infrastructure divergent, le rapport suit l'infrastructure; l'annexe A du rapport liste chaque vérification.
- **Captures d'écran** : prises le 9 décembre sur les services en marche (site public, Netdata), dans `sources/captures/`.

## Ce qui reste à faire par l'équipe

1. **La réflexion individuelle de Joshua** (celles d'Alexy, de Nicolas-André et de Loucas sont faites) : une page, sur l'organisation de l'équipe et sa propre gestion, avec les points forts, les axes d'amélioration (outils vus en cours), des pistes pour de futurs travaux et l'impact de l'IAG. Elle doit être écrite par lui.
2. **Relire la réflexion d'Alexy** et l'ajuster : c'est une réflexion personnelle, rédigée à partir des faits du projet.
3. **Les parties individuelles de la présentation** : une diapositive de séparation par équipier est déjà en place, avec une piste de sujet dans les notes; chacun ajoute ses diapositives (5 minutes, avec des captures d'écran, sans démonstration en direct). Modifier le `.pptx` directement dans PowerPoint.
4. **Facultatif : les heures des semaines 14 et 15.** Si l'équipe les saisit dans le classeur, `sources/construire.sh` régénère le rapport avec la courbe complète.
5. **Mettre à jour la documentation technique** avec les écarts de l'annexe A (le rapport ne touche qu'à `docs/final/`) :
   - les postes de salle `pc-salle-01` et `pc-salle-02` existent (kiosques Jellyfin), mais leur code (Terraform et rôle `poste_salle`) n'est que dans un commit local de `ctrl-iac`, à pousser;
   - la serrure ESP32 a vérifié des codes depuis `CDE-IoT` le 4 décembre, et le point d'accès est en WPA2 depuis ce jour; le module `rpi-01` publie aussi;
   - les neuf serveurs Linux attendent un redémarrage après une mise à jour du noyau;
   - aucun téléphone n'était enregistré sur `voip01` le 9 décembre.
6. **Avant le kiosque** : suivre la liste de [`Kiosque_2026-12-16.md`](Kiosque_2026-12-16.md), en particulier remettre des séances au programme du site, qui est vide.

## Reconstruire

Les PDF se reconstruisent avec Nix :

```bash
cd docs/final/sources
./construire.sh
```

Le script récupère Typst, Graphviz, Python (openpyxl, matplotlib) et les polices IBM Plex, puis régénère les données, les graphiques, le schéma du réseau et les PDF.

La présentation a été générée par `sources/presentation.mjs` (pptxgenjs), mais une fois les diapositives des équipiers ajoutées, c'est le `.pptx` qui fait foi : ne pas la régénérer par-dessus. Le script ne contient pas les diapositives de Loucas. Pour changer une partie générée, régénérer la présentation dans un autre fichier, puis recopier seulement les diapositives modifiées dans le `.pptx`, avec leurs notes. C'est ce qui a été fait le 10 décembre pour les diapositives 11 à 16, sans toucher aux autres.

| Source | Rôle |
| ------ | ---- |
| `sources/rapport.typ` | Rapport final |
| `sources/reflexion-alexy.typ` | Réflexion d'Alexy |
| `sources/reflexion-nicolas.typ` | Réflexion de Nicolas-André |
| `sources/reflexion-loucas.typ` | Réflexion de Loucas |
| `sources/affiche.typ` | Affiche du kiosque |
| `sources/commun.typ` | Couleurs, tableaux et formats communs |
| `sources/donnees.py` | Extrait les chiffres des classeurs vers `donnees/classeur.json` |
| `sources/graphiques.py` | Courbe en S, CBTP/CRTE/CBTE, Gantt à jour, budget par lot, révisions de l'AMDEC |
| `sources/reseau.dot` | Schéma conceptuel du réseau (Graphviz) |
| `sources/presentation.mjs` | Présentation du 11 décembre |
