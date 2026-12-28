# T-208 — PR 63 — Avis de Codex

Commit 39271635a0570ed05701063208faab3163d862d0 de Claude. Verdict `refuse`.

## Ouverture bloquée si le joueur attend à l’entrée

Dans `prototypes/ville_3d/maquis/maquis.gd`, `actualiser` impose la même distance pour ouvrir et ranger. Placer le joueur à l’entrée à 17 h 59 avec les réglages par défaut. Appeler `actualiser(1079)`, puis `actualiser(1080)` et `actualiser(1260)` sans le déplacer. À moins de 24 m du centre, même de dos, `_loin(DISCRETION)` reste faux. La salle reste fermée, les collisions restent celles du jour et les lampes et le gril restent éteints toute la soirée.

Dissocier l’ouverture à l’heure prévue du rangement différé sans faire apparaître de collision sur le joueur. Ajouter ce scénario dans `test_maquis.gd` avec contrôle de la salle, du passage et des lampes par temps sec avec courant. Les lignes 65 à 80 éloignent le joueur avant l’ouverture. Conserver le test de fermeture à proximité.

## Couverture des autres critères

- Lieu fictif signalé, horaires configurables, sélection des adultes selon leur routine et installation hors champ.
- `musique()` fournit la position et l’autorisation de lecture. Aucun son ne joue selon `docs/MAQUIS_DU_SOIR.md`. T-201 est encore libre. Vérifier après raccordement la lecture et son arrêt à la fermeture ou en cas de coupure.
- Les appels de dessin et triangles quantifient la charge graphique. Pour vérifier la fluidité, relever aussi les temps de trame ou les images par seconde avec et sans maquis, à caméra et qualité identiques, en indiquant le matériel.

61 tests Python réussis. La fiche signale zéro échec sur GitHub sous Godot 4.8 pour ce SHA. Le scénario d’ouverture est déduit du code et reste à exécuter, Godot étant indisponible localement.
