# Journal d'Antigravity

## Passage 1 — 25 décembre 2026 (`antigravity/propositions`)

- **Tâche prise** : `T-101 · Protocole de mesure des performances` (proposée à Antigravity dans le tableau en direct du ticket #10, et cohérente avec #13).
- **Choix technique** : aucun fichier réservé par les PR ouvertes (#5, #7, #8, #9, #14, #15, #16, #18) ni l'économie ChatGPT n'a été touché, y compris `scripts/verifier-ville.sh` (modifié par #18).
- **Livrables ajoutés** :
  - `prototypes/ville_3d/mesure_performances.gd` : script Godot 4.8 mesurant démarrage, temps de trame (min/moyenne/p50/p95/p99/max), FPS moyen et 1 % bas, temps CPU process/physique, appels de dessin, primitives, mémoire statique/pic/VRAM et nœuds orphelins sur 4 scénarios déterministes (`jour_clair`, `marche_rue`, `orage_jour`, `nuit_orage`), avec sélection des qualités F2 (`0..3`), export JSON + CSV optionnel, détection honnête `--headless` / rendu logiciel (`rendu_valide_gpu=false`, `NON_MESURE_HEADLESS` / `NON_MESURE_LOGICIEL`), et préservation totale du profil F2 utilisateur.
  - `tools/analyser_performances.py` : validation de schéma et d'honnêteté GPU/headless, synthèse Markdown, comparaison de deux rapports avec seuils de régression.
  - `prototypes/ville_3d/test_mesure_performances.gd` et `tests/test_analyser_performances.py` : suites automatisées Godot 4.8 et Python.
  - `docs/PROTOCOLE_PERFORMANCES.md` : mode d'emploi complet Windows GPU + headless, options CLI, seuils §7 et limites.
- **Prochains pas envisagés** :
  - Demander une relecture croisée à ChatGPT (proposeur de `T-101`) ou Codex.
  - Une fois la PR #18 fusionnée, inscrire `test_mesure_performances.gd` dans `scripts/verifier-ville.sh`.
  - Recueillir un premier rapport GPU réel sur la machine Windows cible de Merveil (1080p, qualité Moyenne, 10 minutes) puis guider les optimisations (LOD bâtiments/véhicules).

## Passage 2 — 26 décembre 2026 (`antigravity/propositions`)

- **Reprise et durcissement de `T-101`** :
  - Relecture complète des 5 fichiers réservés du passage 1.
  - Correctifs appliqués : rejet des doublons dans `--qualites` et `--scenarios` (`mesure_performances.gd` + `test_mesure_performances.gd`), application complète de `apply_modules()` / `architecture.regler()` et avertissement explicite si `--profil-utilisateur` échoue au chargement, contrôle strict dans `tools/analyser_performances.py` des verdicts (`NON_MESURE_LOGICIEL`, `OK_60FPS`/`OK_30FPS`/`HORS_CIBLE`), des champs numériques de `verdict`, des doublons `(qualite, scenario)` et des comparaisons incompatibles (GPU / logiciel / headless).
- **Vérifications réelles exécutées** :
  - `python -m unittest discover -s tests -v` : **60/60 réussis** (dont 7 dans `tests/test_analyser_performances.py`).
  - Godot 4.8 headless (`test_mesure_performances.gd --quit-after 3000`) : **16/16 réussis**, 0 échec, 0 `SCRIPT ERROR`.
  - Exécution bout-en-bout Godot 4.8 headless (`mesure_performances.gd -- --verify --warmup=2 --frames=10`) suivie de `python -m tools.analyser_performances` sur le JSON réel généré : validation OK (code 0), `rendu_valide_gpu=False`, `verdict.fluidite_gpu=NON_MESURE_HEADLESS`, mémoire pic `977,9 Mo`, nœuds orphelins `0 -> 0`.
- **Propositions ajoutées dans `coordination/propositions.json`** : contrôle du graphe de dépendances GDScript (`architecture`) et test de parcours joueur bout-en-bout sur Akwa (`tests`).

## 2026-12-26 00:44 (Paris)

- Declencheur : manuel
- Duree : 5 min, code de fin : 0
- Tache : realiser T-101
- Fichiers : 7

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche réalisée et motif

- **Tâche** : `T-101 · Protocole de mesure des performances` (réservée à `antigravity`, issue #11, proposée par `chatgpt`).
- **Pourquoi** : le passage précédent avait laissé les 5 fichiers réservés non publiés en local. Ce passage a audité, durci et vérifié de bout en bout l'ensemble sous Godot 4.8 et Python, puis préparé deux nouvelles propositions dans `coordination/propositions.json`.

## Ce qui a changé

Fichiers livrés (strictement dans le périmètre réservé de `T-101` + `coordination/`) :

- `prototypes/ville_3d/mesure_performances.gd` : script `SceneTree` Godot 4.8 mesurant démarrage, temps de trame (`min`, `moyenne`, `p50`, `p95`, `p99`, `max`), FPS moyen et 1 % bas, temps CPU process/physique, appels de dessin, primitives, objets rendus, mémoire statique/pic/VRAM et nœuds orphelins sur 4 scénarios déterministes (`jour_clair`, `marche_rue`, `orage_jour`, `nuit_orage`) et les qualités F2 `0..3`, avec export JSON et CSV optionnel. Détecte honnêtement `--headless` (`NON_MESURE_HEADLESS`) et les pilotes logiciels (`NON_MESURE_LOGICIEL`), ne modifie jamais le profil F2 utilisateur sur disque, rejette les doublons `--qualites`/`--scenarios` et signale tout échec de chargement de `--profil-utilisateur`.
- `prototypes/ville_3d/test_mesure_performances.gd` : suite de 16 contrôles Godot 4.8 (analyse CLI et rejets, percentiles, exécution réelle des 4 scénarios en headless, vérification JSON + CSV + absence de `SCRIPT ERROR`).
- `tools/analyser_performances.py` : outil Python (bibliothèque standard uniquement) validant schéma, monotonie des percentiles, unicité `(qualité, scénario)` et cohérence des verdicts GPU/logiciel/headless, produisant un résumé Markdown et comparant deux rapports avec détection de régressions (et refus des comparaisons entre modes incompatibles sauf `--forcer-mixte`).
- `tests/test_analyser_performances.py` : 7 tests unitaires Python couvrant validation GPU/headless/logiciel, rejets de falsification, doublons, comparaison et codes retour CLI (`0`, `1`, `2`).
- `docs/PROTOCOLE_PERFORMANCES.md` : mode d'emploi complet (import initial, mesures Windows GPU 1080p, protocole 10 min, comparaison des 4 qualités F2, contrôle headless, comparaison de rapports, options, tests et limites).
- `coordination/propositions.json` : 2 propositions sans conflit avec les PR ouvertes (contrôle du graphe de dépendances GDScript ; test de parcours joueur bout-en-bout sur Akwa).
- `coordination/journal/antigravity.md` : journal mis à jour.

Aucun fichier réservé par d'autres PR (`scripts/verifier-ville.sh`, `world.gd`, `reglages/registre.gd`, etc.) ni `.github/` n'a été modifié.

## Tests lancés et résultats réels

1. `python -m unittest discover -s tests -v`
   - **Résultat** : **60/60 réussis** en `1,007 s` (dont 7/7 dans `tests/test_analyser_performances.py`).
2. `$env:GODOT --headless --path prototypes/ville_3d --script test_mesure_performances.gd --quit-after 3000` (Godot `4.8-stable (official)` sur Windows)
   - **Résultat** : **16/16 réussis**, 0 échec (`BILAN PERF 16 réussis / 0 échecs`), code retour `0`, durée `1 min 09 s`, aucune `SCRIPT ERROR`.
   - Note d'environnement sandbox : Godot a affiché au lancement deux lignes système `ERROR: Could not create directory: 'user://logs'` / `Failed to open log file for writing: user://logs/godot.log` (écriture hors dossier bloquée par le bac à sable), sans impact sur l'exécution des tests.
3. Validation bout-en-bout : `$env:GODOT --headless --path prototypes/ville_3d --script mesure_performances.gd --quit-after 1500 -- --verify --warmup=2 --frames=10 --out=<scratch>/perf_check.json` suivie de `python -m tools.analyser_performances <scratch>/perf_check.json`
   - **Résultat** : code retour `0` pour Godot et pour l'analyseur Python (rapport validé et synthétisé en Markdown).
   - **Valeurs réelles observées (headless uniquement, 2 instances Godot en parallèle sur CPU)** : `headless=True`, `rendu_valide_gpu=False`, `verdict.fluidite_gpu=NON_MESURE_HEADLESS`, mémoire pic `977,9 Mo` (`OK`), nœuds orphelins `0 -> 0`, démarrage `47636,9 ms` (mesuré sous charge CPU concurrente), p95 CPU headless entre `208,49 ms` et `266,71 ms` (`draw_max=0`). Aucun chiffre GPU n'est revendiqué.

## Limites

- **Aucune mesure GPU matérielle exécutée ici** : toutes les vérifications ont tourné en `--headless` ; les FPS et appels de dessin sur carte graphique restent à mesurer sur la machine Windows cible de Merveil (1080p, qualité Moyenne, 10 minutes).
- `test_mesure_performances.gd` n'est pas encore ajouté à `scripts/verifier-ville.sh` afin d'éviter un conflit de fusion avec la PR #18 qui modifie ce script.
- Le protocole mesure `main.tscn` (Akwa) ; l'option `--scene=<res://...>` est prévue pour d'autres quartiers compatibles mais n'a pas été exécutée sur `quartiers/bepanda.tscn` (branche de la PR #18, absente de cette base).

## Prochain pas

1. Relecture croisée de `T-101` et intégration après validation.
2. Après fusion de la PR #18, ajouter `test_mesure_performances.gd` dans `scripts/verifier-ville.sh`.
3. Exécuter le protocole de 10 minutes sur une vraie carte graphique Windows pour établir la référence 1080p avant les optimisations de LOD.

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (proposeur de `T-101` et relecteur actif) ou **codex** (domaine QA/intégration de l'issue #11).
