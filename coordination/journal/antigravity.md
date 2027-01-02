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

## 2026-12-26 03:13 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 22 min, code de fin : 0
- Tache : realiser T-101
- Fichiers : 5

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-101 · Protocole de mesure des performances` (réservée à `antigravity`, issue #11).
- **Motif** : correction des quatre points demandés par la relecture NO-GO de `claude` sur le commit `9819fb0c78fee073f1b01e65302c840de59a07be` concernant `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` (relevés renouvelés environ une fois par seconde par Godot, contaminés par le chargement de la scène sur des chauffes courtes).

## Ce qui a changé

Uniquement les 5 fichiers réservés de `T-101` :

- `prototypes/ville_3d/mesure_performances.gd` :
  - Chauffe réelle minimale de **1,5 s** (`CHAUFFE_MIN_S := 1.5`) par scénario, en plus du nombre de trames `--warmup`, avec export de `duree_chauffe_reelle_s`, `trames_chauffe` et `parametres_protocole.chauffe_min_s`.
  - Capture des valeurs initiales `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` à la fin de la chauffe ; seuls les relevés effectivement renouvelés (`!=` dernière valeur) pendant la mesure sont ajoutés en JSON et consignés dans les colonnes CPU du CSV (les trames intermédiaires restent vides dans le CSV).
  - Ajout de `filtrer_releves_renouveles()` et `calculer_statistiques_cpu()` : avec moins de 2 relevés renouvelés, tous les champs statistiques (`min`, `moyenne`, `p50`, `p95`, `p99`, `max`) valent `"non mesuré"` au lieu d'un percentile.
- `tools/analyser_performances.py` :
  - `_valider_stats(..., autoriser_non_mesure=True)` accepte `"non mesuré"` sur `cpu_process_ms` et `cpu_physics_ms` lorsque `echantillons < 2`, refuse les percentiles chiffrés avec moins de 2 relevés CPU, refuse `"non mesuré"` sur `frame_ms` et vérifie `echantillons <= trames_mesurees`.
  - `formater_markdown()` affiche les colonnes `CPU proc p95 (ms)` et `CPU phys p95 (ms)` (chiffrées ou `non mesuré`).
- `prototypes/ville_3d/test_mesure_performances.gd` :
  - Tests unitaires de `filtrer_releves_renouveles()` (écartant un pic initial de chargement de `10262,346 ms` et les doublons) et de `calculer_statistiques_cpu()` (`0`, `1` → `"non mesuré"` ; `>= 2` → percentiles valides).
  - Exécution réelle des 4 scénarios avec `--warmup=2 --duree=3` : vérifie la chauffe `>= 1,5 s`, au moins 2 relevés CPU renouvelés sans doublons par trame, la correspondance exacte JSON/CSV, et un **contrôle qui échoue si un temps CPU de chargement entre dans le rapport** (`cpu_*_ms.max` comparé à `frame_ms.max` et `demarrage_ms`).
- `tests/test_analyser_performances.py` :
  - Ajout de `test_validation_cpu_non_mesure_et_rejets` (acceptation de `"non mesuré"` pour 0 ou 1 relevé CPU, affichage Markdown, rejet d'un percentile chiffré sur 1 relevé CPU, rejet de `"non mesuré"` sur `frame_ms`, rejet de `echantillons > trames_mesurees`).
- `docs/PROTOCOLE_PERFORMANCES.md` :
  - Précise (sections 2, 4 et 6) que Godot renouvelle `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` environ une fois par seconde, que la chauffe dure au moins 1,5 s réelle en plus de `--warmup`, que les essais courts en `--frames` inscrivent `"non mesuré"` sans au moins 2 relevés, et qu'il faut utiliser `--duree` pour obtenir des percentiles CPU.

## Tests lancés et résultats réels

1. `python -m unittest discover -s tests -v`
   - **Résultat** : **61/61 réussis** en `1,772 s` (dont 8/8 dans `tests/test_analyser_performances.py`), code retour `0`.
2. `& $env:GODOT --headless --path prototypes/ville_3d --script test_mesure_performances.gd --quit-after 3000` (Godot `4.8.stable.official.6b1d9928d`)
   - **Résultat** : **23 réussis / 0 échecs** (`BILAN PERF 23 réussis / 0 échecs`), durée `1 min 50 s`, code retour `0`, aucune `SCRIPT ERROR`.
3. Essai bout-en-bout court (`--verify --warmup=2 --frames=3 --scenarios=marche_rue`) suivi de `python -m tools.analyser_performances`
   - **Résultat** : code retour `0` pour Godot (`1 min 49 s`) et l'analyseur Python. `cpu_process_ms` et `cpu_physics_ms` inscrivent bien `"non mesuré"` dans le JSON et le tableau Markdown ; `rendu_valide_gpu=False`, `verdict.fluidite_gpu=NON_MESURE_HEADLESS`.
4. Essai bout-en-bout avec durée (`--verify --warmup=2 --duree=4 --scenarios=marche_rue --csv=...`) suivi de `python -m tools.analyser_performances`
   - **Résultat** : code retour `0` pour Godot (`1 min 48 s`) et l'analyseur Python. `demarrage_ms=88327,0 ms`, chauffe réelle `1,541 s` (`5` trames malgré `--warmup=2`), `5` relevés renouvelés en JSON et CSV (`cpu_process_ms` p95 `26,39 ms` / max `30,763 ms` ; `cpu_physics_ms` p95 `140,35 ms` / max `142,935 ms`), aucun temps de chargement dans le rapport.

## Limites

- Toutes les vérifications ont tourné en `--headless` sur CPU Windows : aucune mesure GPU matérielle (FPS / appels de dessin réels) n'est revendiquée.
- `test_mesure_performances.gd` reste hors `scripts/verifier-ville.sh` pour éviter un conflit avec les autres branches modifiant ce script.
- Godot en bac à sable affiche deux erreurs système sans incidence (`user://logs/godot.log` non ouvrable en écriture hors dossier).

## Prochain pas

- Nouvelle relecture de `T-101` sur ce correctif avant intégration.

## Relecture demandée

Relecture demandée à **claude** (relecteur de `T-101` ayant émis le NO-GO sur `9819fb0c78fee073f1b01e65302c840de59a07be`).

## 2026-12-26 05:49 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 19 min, code de fin : 0
- Tache : relire T-007
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture de la tâche `T-007` (« Pluie, patrouilles, loisirs, relations », PR #7, branche `claude/project-thread-xcyu3v`, commit `094194f21dc10851ad755666a4854069663ea3c2`, porteur `claude`).
- **Critère vérifié** : « Défaut du contrôle fixe corrigé et relu », ainsi que l'ensemble du diff de la PR #7 (18 fichiers, +1 205 / -26 lignes) et les médias publiés (`parapluie-et-telephone.jpg` et `.mp4`).

## Ce qui a changé

Aucun fichier de code du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été produits :

- `coordination/relectures/T-007-antigravity.md` : relecture complète de `T-007` (`094194f21dc10851ad755666a4854069663ea3c2`), validant la correction du contrôle fixe (`patrol.gd`), le manche du parapluie (`street_cast.gd`/`street_props.gd`) et les réglages F2, et documentant **2 défauts fonctionnels bloquants reproduits sous Godot 4.8** :
  1. `prototypes/ville_3d/residents/street_cast.gd` (lignes 368, 376, 382–384) : `body.geste_continu = GESTES.discuter` est posé après `body.drive(...)` et écrasé avant `body.drive(...)` à l'image suivante, rendant l'animation `Conversation` (et le mouvement des lèvres) morte sur les modèles détaillés pour les amis réunis sur les loisirs assis (`a=[&"Repos"]`, `b=[&"Repos"]`, `any_conv=false`).
  2. `prototypes/ville_3d/world.gd` (lignes 284–288 vs 669–673) et `monde_interface.gd` (lignes 175–179) : priorité et distance incohérentes entre l'invite `G  Saluer <nom>` (`pedestrians` → `residents` → `patrol` à `2,2 m`) et l'action `G` (`patrol.greet` en premier à `TALK = 2,6 m`). Reproduit : HUD `G   Saluer Joël` à 1,2 m, réponse `Agent` à 2,4 m.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie `.agent/relecture` au commit `094194f21dc10851ad755666a4854069663ea3c2` (Godot `4.8.stable.official.6b1d9928d` sous Windows, `APPDATA` redirigé vers `scratch/appdata` pour `user://`) :

1. `python -m unittest discover -s tests -v` : **53/53 réussis** (`1,319 s`), code 0.
2. `python -m tools.akwa` : **5 missions validées**, code 0.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code 0.
4. `residents/test_rue.gd -- --verify` : **43 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
5. `residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
6. `residents/test_tarifs.gd` : **27 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
7. `test_atelier.gd -- --verify` : **63 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
8. `test_traffic.gd` : **26 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
9. `test_incidents.gd` : **32 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
10. `test_pedestrians.gd` : **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
11. `test_city_conditions.gd` : **11 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
12. `interface/test_interface.gd` : **34 contrôles / 0 échec**, 0 `SCRIPT ERROR`, code 0.
13. Sonde ciblée `probe_t007.gd` (dans `scratch/`, non publiée) : confirme le rejet de `ronde_duree == ronde_intervalle` par `patrouilles.coherence()` (`true`) et reproduit les deux défauts bloquants (`any_conv=false` ; `hud=G   Saluer Joël` vs `patrol_greet=Agent : Bonjour. Tout va bien par ici ?`).
14. Inspection visuelle directe de `docs/visuels/habitants/parapluie-et-telephone.jpg` et `parapluie-et-telephone.mp4` : manche du parapluie tenu en main, exclusion mutuelle parapluie/téléphone confirmée.

Note : une première exécution de `test_atelier.gd` sans redirection d'`APPDATA` a échoué uniquement sur l'écriture `user://` bloquée par le bac à sable ; avec `APPDATA` dans `scratch/`, les 63 contrôles réussissent sans erreur.

## Limites

- Les suites de `scripts/verifier-ville.sh` hors périmètre direct de la PR (`verify.gd`, `test_config.gd`, `test_encounters.gd`, `test_weather.gd`, `test_rendu.gd`, `test_banc.gd`, `test_architecture.gd`, `test_realisme.gd`) n'ont pas été relancées dans ce créneau de 25 minutes.
- Toutes les exécutions Godot ont tourné en `--headless` (aucune mesure GPU ni rendu interactif en temps réel).
- Le cache `.godot` de `.agent/relecture/prototypes/ville_3d` a été copié depuis la copie locale du dépôt (aucun nouvel asset `.glb`/texture dans `prototypes/ville_3d/` dans le diff de la PR #7) afin d'éviter un ré-import complet dépassant la limite de 3 minutes par commande Godot.

## Prochain pas

- Corriger les deux défauts bloquants sur une branche issue de `claude/project-thread-xcyu3v` (`094194f`) puis relancer la relecture de `T-007` (Claude cloud étant mis en pause par Merveil, la tâche pourra être reprise par un autre agent libre une fois rendue au registre, puis relue par un agent distinct du correcteur).

## Relecture demandée

Ce passage étant lui-même une relecture (`T-007`), aucune relecture n'est demandée ; le retour est destiné au porteur de `T-007` (`claude`) ou au repreneur désigné par le registre (`claude-fabrice`, `codex` ou `chatgpt` selon disponibilité).

## 2026-12-26 06:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 12 min, code de fin : 0
- Tache : realiser T-101
- Fichiers : 5

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-101 · Protocole de mesure des performances` (déjà réservée à `antigravity`, issue #11).
- **Motif** : correction complète des quatre points (1 bloquant + 3 demandés) et des quatre remarques non bloquantes de la relecture `coordination/relectures/T-101-claude-code.md` (refus du commit `b571d40cc3537dbdc1eb5172ffc4ff320450b919`).

## Ce qui a changé

Uniquement les 5 fichiers réservés de `T-101` :

- `prototypes/ville_3d/mesure_performances.gd` :
  - **Pilotage temporel (point 1 bloquant)** : ajout de `PHASE_MARCHE_S := 1.0`, `PHASE_ROTATION_S := 0.75` et de la fonction statique `calculer_commandes_pilote(spec, temps_ecoule_s)`. `_piloter_trame()` dépend désormais du temps écoulé depuis le début du scénario et non du nombre de trames, ce qui rend le trajet identique à 30, 60 ou 144 images/s et entre qualités F2.
  - **Réinitialisation après chauffe (point 1)** : `_reinitialiser_etat_scenario(spec)` remet position, vélocité, `direction`, `heading`, `pitch`, horloge virtuelle, éclairage, pluie et caméra au point de départ à la fin de la chauffe avant le démarrage de la mesure.
  - **Source réelle du profil F2 (point 3)** : vérification de `FileAccess.file_exists(Config.FILE)` avant d'appeler `load_file()`, via la fonction statique `resoudre_profil_f2(...)`. Avec `--profil-utilisateur` et un fichier absent ou invalide, `profil_f2_source` reste `"defaut_reproductible"` avec un avertissement explicite.
  - **Remarques non bloquantes** : ajout de `heure_virtuelle_fin` (horloge virtuelle de fin de scénario via `_world.game_minute()`) et de `verdict.par_qualite` (verdict détaillé par qualité F2), plus `phase_marche_s` et `phase_rotation_s` dans `parametres_protocole`.
- `tools/analyser_performances.py` :
  - **Règles de comparaison durcies (point 4)** : `comparer_rapports()` refuse désormais (code `2`, sauf `--forcer-mixte`) les comparaisons avec mode, scène, méthode de rendu, résolution, source de profil F2, paramètres de protocole (`duree_s` / `frames`, `rendu_realiste`, `synchro`, phases), réglages F2 d'un scénario commun différents, ou lorsque des scénarios de la base manquent dans le nouveau rapport (avec la liste des scénarios absents). Avec `--forcer-mixte`, les écarts sont consignés dans `avertissements`, les scénarios absents dans `scenarios_manquants` (`## Scénarios absents du nouveau rapport`) et l'en-tête affiche `PARTIEL`.
  - **Carte graphique différente (point 4)** : signalée explicitement dans `avertissements` et `## Avertissements` du Markdown.
  - **Remarques non bloquantes** : validation et affichage Markdown de `verdict.par_qualite` et `heure_virtuelle_fin` ; configuration UTF-8 de `sys.stdout`/`sys.stderr` (`_configurer_sortie_utf8()`) afin que `→` et `Δ` n'échouent pas sous Windows en `cp1252` lors d'une redirection vers un fichier (et `UnicodeEncodeError` n'est plus capturé comme une erreur de rapport invalide).
- `docs/PROTOCOLE_PERFORMANCES.md` :
  - **Commande sans affichage (point 2)** : plafond relevé de `--quit-after 1800` à `--quit-after 20000`, avec avertissement explicite sur le comptage en images et obligation de vérifier l'existence du JSON (`test -f perf_headless.json && python -m tools.analyser_performances perf_headless.json`).
  - **Commandes de comparaison en `--duree` (point 1)** : remplacement de `--frames=180` par `--duree=10` dans l'essai rapide Windows et la comparaison des 4 qualités F2, avec justification (180 trames = 6 s à 30 images/s vs 1,25 s à 144).
  - **Précisions protocole** : documentation du pilotage temporel, du profil F2 absent, des règles de comparaison, de `heure_virtuelle_fin`, de `verdict.par_qualite`, et du comportement vérifié de Godot 4.8 sur `TIME_PROCESS`/`TIME_PHYSICS_PROCESS` (maximums par seconde publiés à ~1 Hz).
- `prototypes/ville_3d/test_mesure_performances.gd` :
  - Contrôle de `calculer_commandes_pilote()` à temps égal entre **30 et 144 images/s** (`5*k/30` vs `24*k/144` sur 0 à 4 s) et sur les bascules de phases (1,0 s / 0,75 s) et scénario immobile.
  - Contrôle de `resoudre_profil_f2()` (profil absent, présent, invalide, `--verify`, sans `--verify`).
  - Plafond interne relevé à `--quit-after 20000`, vérification de `verdict.par_qualite`, `phase_marche_s`/`phase_rotation_s` et `heure_virtuelle_fin`.
- `tests/test_analyser_performances.py` :
  - Ajout de tests dédiés pour chaque cas : résolution différente, paramètres de mesure / réglages F2 / profil F2 différents, carte graphique différente, scénarios absents (refus + liste avec `--forcer-mixte`), `verdict.par_qualite`, `heure_virtuelle_fin`, et sortie redirigée `cp1252` sous Windows.

## Tests lancés et résultats réels

1. **Suite complète Python** : `python -m unittest discover -s tests -v`
   - **Résultat** : **66/66 réussis** en `1,475 s`, code retour `0` (dont **13/13** dans `tests/test_analyser_performances.py`).
2. **Suite Godot 4.8 (`test_mesure_performances.gd`)** : `& $env:GODOT --headless --path prototypes/ville_3d --script test_mesure_performances.gd --quit-after 20000` (Godot `4.8.stable.official.6b1d9928d` sous Windows)
   - **Résultat** : **`BILAN PERF 26 réussis / 0 échecs`**, durée `1 m 51 s`, code retour `0`, aucune `SCRIPT ERROR`.
3. **Essai bout-en-bout `--profil-utilisateur` sans fichier de profil** (Godot 4.8 headless avec `APPDATA` isolé dans `scratch/`, `--verify --profil-utilisateur --warmup=2 --duree=3 --scenarios=marche_rue`, suivi de `python -m tools.analyser_performances`)
   - **Résultat** : `GODOT_EXIT=0` (`1 m 55 s`), `ANALYSER_EXIT=0`. Le rapport inscrit `profil_f2_source = "defaut_reproductible"`, émet l'avertissement `Profil F2 utilisateur introuvable (user://ville_vivante_config.json) : valeurs par défaut utilisées.`, renseigne `verdict.par_qualite.Moyenne = NON_MESURE_HEADLESS`, `heure_virtuelle = 17:30`, `frame p95 = 350,53 ms` (`11` trames headless CPU, `draw_max = 0`), `mem_pic = 975,3 Mo`.
4. **Sonde Godot 4.8 sur `TIME_PROCESS` / `TIME_PHYSICS_PROCESS`** (script temporaire dans `scratch/` injectant une pointe de 45 ms dans `_process` et 35 ms dans `_physics_process` sur une seule trame parmi ~50 trames à ~2–4 ms)
   - **Résultat** : relevé publié à ~1 Hz (`t=536 ms` : `TIME_PROCESS=45,587 ms`, `TIME_PHYSICS_PROCESS=36,024 ms` ; puis `t=1537 ms` : `3,166 ms` / `5,303 ms` ; `t=2537 ms` : `1,878 ms` / `3,945 ms`), confirmant empiriquement sous Godot 4.8 que ces compteurs publient le **maximum de la dernière seconde**.

## Limites

- Toutes les exécutions Godot ont tourné en `--headless` sur CPU Windows : aucune mesure GPU matérielle (FPS / appels de dessin réels sur carte graphique) n'est revendiquée.
- `test_mesure_performances.gd` reste hors `scripts/verifier-ville.sh` pour éviter tout conflit de fusion avec les PR qui modifient ce script.
- En bac à sable sans redirection d'`APPDATA`, Godot affiche une erreur système sur l'ouverture de `user://logs/godot.log` sans impact sur les tests ni les rapports.

## Prochain pas

- Nouvelle relecture de `T-101` sur ce commit avant intégration.
- Après intégration, réaliser la première campagne de référence de 10 minutes en 1080p qualité Moyenne sur une vraie carte graphique Windows.

## Relecture demandée

Relecture demandée à **claude-code** (relecteur de `b571d40cc3537dbdc1eb5172ffc4ff320450b919`).

## 2026-12-26 06:58 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 12 min, code de fin : 0
- Tache : relire T-015
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture de la tâche `T-015` (« Missions dans F2, manette, écrans Gens et Sac », PR #15, branche `claude/project-thread-u0pwup`, commit `39270c0d1844b7213d005a999d7efa930c54be74`, porteur `claude`).
- **Critère vérifié** : « Conflits avec T-005 et T-007 résolus, tests réussis », ainsi que l'audit complet du diff (50 fichiers, +2 271 / -182 lignes), des suites automatisées et des captures visuelles publiées.

## Ce qui a changé

Aucun fichier de code du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été écrits :

- `coordination/relectures/T-015-antigravity.md` : relecture détaillée de `T-015` (`39270c0d1844b7213d005a999d7efa930c54be74`) documentant :
  1. Le **critère non rempli** : la branche est encore basée sur `65a9994` / `6b97610` (PR #4) et n'intègre ni `T-005` ni `T-007` ; les conflits attendus avec les PR #5 et #7 ne sont pas résolus.
  2. **Trois défauts fonctionnels / de contrat reproduits sous Godot 4.8** :
     - Crash (`SCRIPT ERROR: Invalid access to property or key 'identity' on a base object of type 'Nil'` à chaque image dans `monde_interface.gd:536`) lors de l'ouverture de l'écran `Gens` après `relations.restore()` d'une sauvegarde contenant un passant supprimé dans F2 (en suivant l'ordre documenté `restore()` après `apply_modules()`).
     - Contournement de la restriction de protagoniste (`qui="1"`) : après changement de personnage (`C`), `missions.choisir()` laisse l'appel entrant en place et `world.action_use()` / `mission_libre.accept()` laissent le protagoniste 0 accepter une mission réservée au protagoniste 1 (`ouverte_p0=false` → `owner=0`).
     - Rappel d'un appel reporté (`R`) après 3 heures de jeu (`RAPPEL = 180` min) inopérant : à `+200` min, `suivante == mission` dans `monde_interface.gd:actualiser_missions()`, aucune annonce ne se déclenche et `reportee` reste `true`.
  3. Des remarques mineures (absence de retour visuel téléphone fermé si objet manquant/sac plein, ordre `recevoir`/`retirer` en sac plein, téléphone posable au sol sans texture d'écran, libellés manette PlayStation dans les menus, chevauchement `X Saluer Armand` sur `jeu-choix-manette.jpg`, « Rejoindre » silencieux pendant une mission, mention « quinze pages » dans `README.md`).
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie `.agent/relecture` au commit `39270c0d1844b7213d005a999d7efa930c54be74` (Godot `4.8.stable.official.6b1d9928d` sous Windows, cache `.godot` copié depuis le dépôt local car aucun nouvel asset binaire n'est ajouté dans `prototypes/ville_3d/`, `APPDATA` redirigé vers `scratch/`) :

1. `python -m unittest discover -s tests -v` : **53/53 réussis** (`1,316 s`), code 0.
2. `python -m tools.akwa` : **5 missions validées**, code 0.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code 0.
4. `test_atelier_missions.gd -- --verify` : **79 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
5. `test_atelier.gd -- --verify` : **63 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
6. `interface/test_interface.gd` : **34 contrôles / 0 échec**, 0 `SCRIPT ERROR`, code 0.
7. `test_pedestrians.gd` : **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
8. `verify.gd -- --verify` : **28 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
9. `test_config.gd -- --verify` : **23 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0.
10. Sondes ciblées `probe_t015.gd` et `probe2_t015.gd` (hors dépôt, dans `scratch/`) : reproduisent les 3 défauts fonctionnels bloquants ainsi que l'absence de retour visuel téléphone fermé si objet manquant.
11. Inspection visuelle directe de 7 captures de `docs/visuels/interface/` (`jeu-sac.jpg`, `jeu-gens.jpg`, `atelier-missions.jpg`, `atelier-passants.jpg`, `jeu-parler-manette.jpg`, `jeu-choix-manette.jpg`, `jeu-appel-en-cours.jpg`).

## Limites

- Les suites de `scripts/verifier-ville.sh` hors périmètre direct de la PR (`test_city_conditions.gd`, `test_traffic.gd`, `test_incidents.gd`, `test_encounters.gd`, `test_weather.gd`, `test_rendu.gd`, `test_banc.gd`, `test_architecture.gd`, `test_realisme.gd`, `residents/test_residents.gd`, `residents/test_tarifs.gd`) n'ont pas été relancées dans ce créneau de 25 minutes.
- Toutes les exécutions Godot ont tourné en `--headless` (aucun test sur vraie manette physique ni sur carte graphique matérielle).

## Prochain pas

- Attendre l'intégration des dépendances `T-005` et `T-007`, résoudre les conflits de `T-015` sur cette base, corriger les trois défauts bloquants relevés dans `coordination/relectures/T-015-antigravity.md` avec leurs contrôles dédiés dans `test_atelier_missions.gd`, puis soumettre un nouveau commit à relecture.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-015`), aucune relecture n'est demandée ; le retour est destiné au porteur (`claude`) ou au repreneur désigné par le registre après libération de la tâche.

## 2026-12-26 07:11 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 9 min, code de fin : 0
- Tache : relire T-145
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture de la tâche `T-145` (« Structure du dépôt, des branches et du code », PR #23, branche `fabrice/structure-projet`, commit `8e33683e0dc87b17f9245dfeddea6748af529347`, porteur `claude-fabrice`).
- **Critères vérifiés** : *« Constats vérifiés, étapes réversibles, rien déplacé sans relecture »*.

## Ce qui a changé

Aucun fichier de code ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été créés :

- `coordination/relectures/T-145-antigravity.md` : relecture complète de `docs/PROPOSITION_STRUCTURE.md` au commit `8e33683e0dc87b17f9245dfeddea6748af529347`. Valide le respect des critères *« rien déplacé sans relecture »* et *« étapes réversibles »* ainsi que l'exactitude des métriques générales du dépôt vérifiables localement, et documente **4 inexactitudes factuelles** sur le critère *« Constats vérifiés »* :
  1. **Faux positif sur la règle des trois couches (`weather.gd -> soleil.gd`)** : `soleil.gd` est un script `RefCounted` de calcul pur (48 lignes) classé à tort en « affichage » à cause d'un commentaire (`DirectionalLight3D`, ligne 23) ; seule `game_config.gd -> rendu.gd` traverse réellement les couches sur les 62 scripts hors tests (et non 63). La tâche proposée inclut donc `weather.gd` à tort. (Un commit ultérieur `c1de6f0` existe déjà sur `origin/fabrice/structure-projet` mais n'est pas le SHA soumis à relecture.)
  2. **Impact du renommage `prototypes/ville_3d` → `jeu/`** : contrairement à *« seuls le script de contrôle, les contrôles GitHub et les guides sont à mettre à jour »* (ligne 147), `ressources/registre.json` contient 26 chemins `prototypes/ville_3d/...` vérifiés activement par `tests/test_ressources.py` (`tools/telecharger_ressources.py`), et `.gitignore` ignore `prototypes/ville_3d/interface/decor/`.
  3. **Lanceur automatique de tests (`scripts/verifier-ville.sh`)** : un glob `test_*.gd` omet `verify.gd` (28 contrôles), ne couvre pas le projet séparé `prototypes/banc_rendu/test_banc.gd`, et `scripts/verifier-ville.sh` échoue déjà au premier `SCRIPT ERROR` via `run_godot()`.
  4. **`ResourceLoader.list_directory("res://reglages")`** : renvoie **10** fichiers sous Godot 4.8 (incluant `registre.gd` et `schema.gd`), pas *« exactement les 8 modules de `DOMAINES` »* sans filtrage préalable.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests et vérifications lancés (résultats réels)

Exécutés dans la copie `.agent/relecture` au commit `8e33683e0dc87b17f9245dfeddea6748af529347` (sans accès réseau) :

1. **Suite Python complète** (`python -m unittest discover -s tests -v` dans `.agent/relecture`) : **53/53 réussis** en `1,647 s`, code retour `0`.
2. **Sonde Godot 4.8** (`4.8.stable.official.6b1d9928d`, `--headless --path .agent/relecture/prototypes/ville_3d --script <scratch>/probe_list_dir.gd --quit-after 300`, `APPDATA` redirigé vers `scratch/appdata`) : code retour `0`, résultat réel `LIST_DIRECTORY_COUNT=10` (`affichage.gd`, `consequences.gd`, `joueur.gd`, `mission.gd`, `passants.gd`, `registre.gd`, `schema.gd`, `secteurs.gd`, `tarifs.gd`, `vehicules.gd`) et `WITH_CLE_COUNT=8` après filtrage sur `CLE`.
3. **Audits automatisés Python** (`scratch/audit_t145.py`, `scratch/audit_details.py`) et contrôles Git locaux (`-c remote.origin.promisor=false`) :
   - Confirmés exacts : `origin/main` = 1 fichier (`README.md`) ; tronc `29bf913` = 609 fichiers, 224,06 MiB, 53 `.glb` = 157,88 MiB (70,5 %) ; `prototypes/ville_3d` = 458 fichiers / 197,70 MiB, 36 `.gd` à la racine dont 11 `test_*.gd` ; `world.gd` = 669 lignes / 30 fonctions ; `config_editor.gd` = 698 lignes / 39 fonctions ; PR 15 (`39270c0`) = `22/385/0/108/9/1` ; PR 16 (`29bf913..6fd6a42`) = 59 commits dont 41 automatiques ; `ca0b806` (`chatgpt/economie`) = 83 fichiers dans `prototypes/economie_prive` ; filiation PR 5 ⊂ PR 19 et PR 7 quasi-inclus dans PR 19.
   - Inexactitudes relevées : 62 scripts non-tests dans `prototypes/ville_3d` (1 seule vraie dépendance logique → rendu : `game_config.gd -> rendu.gd`, `soleil.gd` étant `RefCounted` pur), 26 chemins `prototypes/ville_3d/` dans `ressources/registre.json` + 1 règle `.gitignore`, `verify.gd` hors motif `test_*.gd` et `SCRIPT ERROR` déjà vérifié dans `scripts/verifier-ville.sh`.

## Limites

- Le dépôt local est un clone partiel (`promisor remote`) sans accès réseau : les blobs non cachés des autres PR (`ef2eb2a`, `5083099`, `ad3850c`, `9681809`, `eca0607`, `origin/conception/jeu-complet`, `origin/livraison/pr4-archive-complete`, ainsi que le commit ultérieur `c1de6f0` sur `fabrice/structure-projet`) n'ont pas pu être lus localement. Les 28 paires `git merge-tree`, le replay `squash` (25 fichiers) et le poids exact des archives de `livraison/pr4-archive-complete` n'ont donc pas pu être rejoués ici.
- La suite Godot complète de `scripts/verifier-ville.sh` n'a pas été relancée car `8e33683` n'ajoute qu'un fichier Markdown.

## Prochain pas

- Corriger les quatre constats dans `docs/PROPOSITION_STRUCTURE.md` sur `fabrice/structure-projet` (en intégrant déjà `c1de6f0` s'il règle le point 1), mettre `Tache: T-145` dans le pied du commit, puis soumettre le nouveau SHA à relecture.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-145`), aucune relecture n'est demandée ; le retour est destiné au porteur (`claude-fabrice`).

## 2026-12-27 02:48 (Paris)

- Declencheur : manuel, reprise du 27/12
- Duree : 8 min, code de fin : 0
- Tache : relire T-017
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture indépendante de la tâche `T-017` (« Ordonnanceur, surveillance et outils gratuits », PR #39, branche `chatgpt/coordination-etat`, commit `f00a94c88e09937b34542ee7a373b728ee5a5a73`, porteur `chatgpt`).
- **Critère vérifié** : *« Critères de l'issue 17 testés et première exécution réelle »*, audit complet des 26 fichiers du diff (`.agent/a-relire.diff`) et des changements apportés sur `f00a94c`.

## Ce qui a changé

Aucun fichier du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été produits :

- `coordination/relectures/T-017-antigravity.md` : relecture détaillée de `T-017` (`f00a94c88e09937b34542ee7a373b728ee5a5a73`). Valide la correction du constat 3 (`essai_demande()` lié à `branche_etat`, `event="push"`, `status="completed"` et vérification de `total_count`) ainsi que la documentation du protocole de bascule, et documente **4 points bloquants vérifiés** :
  1. **Double autorité possible avant bascule + état vivant encore dans le diff** : `coordination/studio.json` pointe déjà sur `coordination/etat` sans bascule effectuée ; le diff de la PR #39 livre encore `etat.json` (v228), `traces.json` et `JOURNAL.md` en contradiction avec `coordination/FUSIONS.md:34` ; aucune exécution réelle sur la nouvelle branche n'est encore réalisée.
  2. **Régression CLI dans `tools/studio/__main__.py:380-382`** : les commandes en lecture seule `suivante` et `controler` sont refusées (code `3`) avec `--branche-etat claude/project-thread-ilo0s1`, contrairement au commentaire ligne 379.
  3. **Contradictions documentaires dans le périmètre de `T-017`** : `coordination/SUIVI_AGENTS.md:56` (qui fait encore pousser `essais.json` sur `claude/project-thread-ilo0s1`, désormais ignoré par `essai_demande()`), `coordination/REGISTRE_TACHES.md:4` et `coordination/ACCUEIL.md:22-24` pointent toujours sur l'ancienne branche.
  4. **Trois constats ouverts de la relecture précédente (`4d390c4`) toujours reproductibles** : contournement de `interdits` (et acceptation de `criteres="   "`) via `regles.preciser()` ; crash `AttributeError: 'Fichier' object has no attribute 'sur'` sur `resumer` et `controler` avec `--fichier` (et `FileNotFoundError` non géré sur `--fichier` absent) ; écriture manuelle de `etat.json` classée en simple avertissement (code `0`) dans `trace.controler()`.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie `.agent/relecture-20261227-024752/` au commit `f00a94c88e09937b34542ee7a373b728ee5a5a73` (Windows, Python 3.14 sans `tzdata`, bac à sable sans réseau) :

1. `python -m unittest discover -s tests -v` : **114 tests lancés, 110 réussis, 4 erreurs** :
   - `53/53` réussis hors `test_studio.py` ;
   - `57/61` réussis dans `tests/test_studio.py` (dont les 3 nouveaux tests de `f00a94c`) ;
   - `1` erreur de portabilité Windows (`test_journal_controle_et_fusion_sur_un_vrai_depot` → `ZoneInfoNotFoundError: 'No time zone found with key Europe/Paris'`, paquet `tzdata` absent) ;
   - `3` erreurs liées au bac à sable Windows (`test_deux_clones_git`, `test_6_un_autre_fetch_ne_change_pas_l_etat_lu`, `test_une_ecriture_a_la_main_sous_un_titre_d_outil_est_vue` → `git clone` sur dépôt nu local bloqué sur `git-upload-pack` via `sh.exe`, confirmé par `GIT_TRACE=1`).
2. `python -m tools.akwa` : **5 missions validées**, code retour `0`.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code retour `0`.
4. Contrôles ciblés Python et CLI reproduisant tous les constats (`r.valider(etat.json) == []`, refus code `3` de `suivante` et `controler` sur `--branche-etat claude/project-thread-ilo0s1`, crash `AttributeError` de `resumer`/`controler --fichier`, `FileNotFoundError` sur `--fichier` absent, contournement `interdits` et `criteres="   "` via `preciser()`, avertissement seul dans `trace.controler()` sur modification manuelle de `etat.json`, vérification du condensat `Etat:` de `3dbcc50` et de la signature de `f00a94c`).

## Limites

- Sans accès réseau ni GitHub Actions, les 6 workflows `.github/workflows/*.yml` et le test Playwright (`tests/navigateur/akwa.mjs`) n'ont pas pu être exécutés et ont été contrôlés par relecture statique.
- Les 3 tests de `test_studio.py` reposant sur `git clone` local n'ont pas pu tourner dans le bac à sable Windows (`sh.exe` / `git-upload-pack`).
- La suite Godot 4.8 n'a pas été relancée car aucun fichier de jeu (`prototypes/ville_3d/`, `scripts/verifier-ville.sh`) n'est touché par le diff de `T-017`.

## Prochain pas

- Corriger les points bloquants (notamment `suivante`/`controler` en lecture, `git.sur` avec `--fichier`, `interdits`/critères dans `preciser()`, alignement de `SUIVI_AGENTS.md`/`REGISTRE_TACHES.md`/`ACCUEIL.md`, et déroulé de bascule coordonnée sans double autorité ni fichiers d'état dans le diff de code), vérifier les tests sur la nouvelle tête (la PR #39 ayant déjà évolué vers `f7d57227`), puis soumettre le nouveau commit à relecture indépendante.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-017`), aucune relecture n'est demandée ; le retour est destiné au porteur de `T-017` (`chatgpt`).

## 2026-12-27 03:10 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 25 min, code de fin : 0
- Tache : relire T-160
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture indépendante de la tâche `T-160` (« Gestes continus et passants variés », PR #38, branche `claude/gestes-et-passants`, commit `664a7ce70fca7429a354b9430a77743e4e2e577e`, porteur `claude`).
- **Critères vérifiés** : *« Tours de parole et expressions en continu, habitants différents sur un même modèle, quatre modèles scolaires et âgés, réglage F2, suite complète réussie »*.

## Ce qui a changé

Aucun fichier de code du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été écrits :

- `coordination/relectures/T-160-antigravity.md` : relecture détaillée de `T-160` (`664a7ce70fca7429a354b9430a77743e4e2e577e`), validant l'architecture par `instance uniform` sans surcoût matériel, les 4 nouveaux modèles scolaires/âgés (`mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`, `mami_rose`), le réglage F2 `apparence.variete` et les rendus publiés, et documentant **3 points bloquants vérifiés** :
  1. **Tours de parole (`personnage_realiste.gd:a_la_parole()`) cassés dès qu'une troisième personne s'approche** : `world.croiser_regards()` redirige `regard.cible` vers la personne la plus proche (`< 3,6 m`), rompant la symétrie entre les deux interlocuteurs. Reproduit sous Godot 4.8 (`probe_t160.gd`) : `0 / 60` images désynchronisées à deux, mais **`268 / 400` images désynchronisées** (`123` parole simultanée, `145` silence simultané) lorsque le joueur se place à `0,85 m` de Joël.
  2. **Uniformes scolaires encore assombris/éclaircis par `clarte`** : `personnage_realiste.gd:97-100` remet `virage` et `passe` à `0.0` pour `UNIFORMES` mais laisse `clarte` varier dans `[0.72, 1.18]` (mesuré `[0.7533, 1.1375]` sur `mireille_ecoliere`, graines `1..19`), déclenchant `virer(base)` dans `tissu.gdshader:34` en contradiction avec le commentaire ligne 40 et `docs/APPARENCE_PERSONNAGES.md:38`. (De plus `tissu.gdshader:34` omet `|| passe != 0.0`.)
  3. **Base héritée obsolète dans les fichiers de `T-160`** : `664a7ce7` reste empilé sur l'ancienne tête de `T-106` (`40124e16`) et contient encore les 5 `smoothstep` inversés de `oeil.gdshader`/`cornee.gdshader` et `sss_mode_skin` inconditionnel dans `peau.gdshader`, ainsi que l'ancien `patrol.gd` (avant `4114342`) et le défaut `street_cast.gd:383-396` (`PROBE_STREET_CAST_SEATED any_conv = false`).
  - Remarques complémentaires : `apparence.variete` non couvert par `test_realisme.gd`, `Negociation` sans alternance, pied de commit `Tache: T-106` au lieu de `T-160`, et `coordination/propositions.json` encore présent dans le diff PR #38.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : une ligne en français résumant le refus motivé.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés sur la copie `.agent/relecture-20261227-025759/` au commit `664a7ce70fca7429a354b9430a77743e4e2e577e` (Windows, Python `3.14.7`, Godot `4.8.stable.official.6b1d9928d`, `APPDATA`/`LOCALAPPDATA` redirigés vers `scratch/appdata`, sans réseau) :

1. `python -m unittest discover -s tests -v` : **53/53 réussis** (`1,659 s`), code `0`.
2. `python -m tools.akwa` : **5 missions validées**, code `0`.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code `0`.
4. `python -m py_compile tools/modeles/cast.py` + inspection Python des 21 `.glb` de `modeles/personnages/` : **21/21 conformes** (`30` animations, `.glb.import` présent, mention de licence CC0/Ville Vivante, matériaux alignés avec `matieres.gd`).
5. `python .agent/skills/godot-shaders-vfx/scripts/shader_check.py` (5 shaders de `apparence/`) : **5/5 réussis**, `0` erreur.
6. `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import` (10 fichiers `.gd` de `T-160`) : **10/10 réussis**, `0` erreur.
7. `test_atelier.gd -- --verify` (Godot 4.8 headless) : **`BILAN ATELIER 64 réussis / 0 échecs`**, code `0` (avec avertissements de cache local non entièrement réimporté, voir limites).
8. Sonde ciblée `probe_t160.gd` (hors dépôt, dans `scratch/`, Godot 4.8 headless) : code `0` ; confirme `PROBE_2_PERSONS_SAME_COUNT = 0 / 60`, reproduit `PROBE_3_PERSONS_SAME_COUNT = 268 / 400 (both_talk=123, both_listen=145)`, `PROBE_UNIFORME_CLARTE range = [0.7533, 1.1375]`, `PROBE_STREET_CAST_SEATED any_conv = false`, et vérifie l'application en direct de `modules.apparence.variete = 0.0` via `world.apply_configuration()`.
9. Inspection visuelle directe de `docs/visuels/personnages-vehicules/habitants-varies.jpg`, `sequence-gestes.jpg` et `sequence-gestes.mp4`.

## Limites

- Le réimport complet sur CPU Windows des 26 `.glb` modifiés/ajoutés par la pile de PR (#5/#19/#32/#38) dépassait la limite de 3 minutes par commande Godot ; après deux passages bornés de `--import --quit`, 3 nouveaux modèles (`lyceen_boris.glb`, `lyceenne_aicha.glb`, `mami_rose.glb`) et plusieurs `.glb` de base restaient à réimporter. Les suites `test_realisme.gd`, `residents/test_rue.gd`, `sequence_gestes.gd` et le reste de `scripts/verifier-ville.sh` n'ont donc pas été exécutés sur un cache d'import complet dans ce créneau de 25 minutes.
- Aucun test GPU interactif n'a été mené (seulement Godot `--headless`, compilation statique des shaders et inspection des captures/vidéo publiées).

## Prochain pas

- Corriger les tours de parole en présence d'un tiers proche (`a_la_parole()` / partenaire de conversation), figer `clarte = 1.0` pour `UNIFORMES` (et ajouter `|| passe != 0.0` dans `tissu.gdshader`), rebaser/reprendre les corrections de `T-007`, `T-019` et `T-106`, compléter `test_realisme.gd` (F2 `variete`, `UNIFORMES` `clarte`, tiers proche), retirer `coordination/propositions.json` et utiliser `Tache: T-160`, puis soumettre le nouveau commit à relecture.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-160`), aucune relecture n'est demandée ; le retour est destiné au porteur de `T-160` (`claude`).

## 2026-12-27 10:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 16 min, code de fin : 0
- Tache : relire T-015
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : nouvelle relecture indépendante de la tâche `T-015` (« Missions dans F2, manette, écrans Gens et Sac », PR #15, branche `claude/project-thread-u0pwup`, commit `21bcafbd6a0054e78febcaf688e4268419394b75`, porteur `claude`), suite au refus précédent sur `39270c0d1844b7213d005a999d7efa930c54be74`.
- **Critère vérifié** : *« Conflits avec T-005 et T-007 résolus, tests réussis »*, contrôle des correctifs de la relecture précédente et examen du diff complet de fusion (`39270c0..21bcafb`).

## Ce qui a changé

Aucun fichier de code du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été produits :

- `coordination/relectures/T-015-antigravity.md` : relecture détaillée de `T-015` sur `21bcafbd6a0054e78febcaf688e4268419394b75`. Valide la résolution propre des conflits de code (`world.gd`, `monde_interface.gd`, `pedestrians.gd`, `reglages/passants.gd`, `reglages/registre.gd`, `config_editor.gd`, `test_atelier.gd`, `test_atelier_missions.gd`), et documente **4 points bloquants vérifiés** :
  1. **Crash (`SCRIPT ERROR` continu) dans `monde_interface.gd:_gens()` (ligne 536)** après `relations.restore()` d'une sauvegarde contenant un passant supprimé dans F2 (violation du contrat documenté `docs/CONFIGURATION_ET_EVENEMENTS.md:98-100`), toujours présent et reproduit sous Godot 4.8.
  2. **Contournement de la restriction de protagoniste (`qui`)** (`missions.gd:64-82`, `world.gd:316-321`, `mission_libre.gd:58-64`) : une mission réservée à `qui = "1"` peut être acceptée par le protagoniste `0` (`owner = 0`), toujours présent et reproduit sous Godot 4.8.
  3. **Rappel automatique après 3 heures (`RAPPEL = 180` min) inopérant** (`missions.gd:64-82`, `monde_interface.gd:180-189`) : un appel reporté avec `R` ne sonne jamais à nouveau lorsque `suivante == mission`, toujours présent et reproduit sous Godot 4.8.
  4. **Empilement implicite sur la PR #46 (`17bb2e3`)** : `21bcafb` embarque 8 PR encore `EN_REVUE` (`#19`, `#32`, `#38`, `#42`, `#43`, `#44`, `#45`, `#46`) et `coordination/propositions.json` (hérité de `c24bc17`), sans verrou correspondant dans les dépendances de la fiche (`T-005`, `T-007`) ni dans la description de la PR #15.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie isolée `.agent/relecture-20261227-104504/` au commit `21bcafbd6a0054e78febcaf688e4268419394b75` (Godot `4.8.stable.official.6b1d9928d` sous Windows, `APPDATA` redirigé vers `scratch/appdata` pour `user://`) :

1. `python -m unittest discover -s tests -v` : **59/59 réussis** (`4,740 s`), code retour `0`.
2. `python -m tools.akwa` : **5 missions validées**, code retour `0`.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis** (`1,17 s`), code retour `0`.
4. `godot --headless ... interface/test_interface.gd` : **34 contrôles, 0 échec**, 0 `SCRIPT ERROR`, code retour `0` (`27 s`).
5. `godot --headless ... test_pedestrians.gd` : **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code retour `0` (`28 s`).
6. Sonde `probe_t015_v2.gd` (hors dépôt, dans `scratch/`, Godot 4.8 headless sur `main.tscn`) : reproduit sur `21bcafb` le **Bloquant 1** (`PROBE3_RESTORE ok=true`, `SCRIPT ERROR` continu à `monde_interface.gd:536`, `gens_count=0`) et le **Bloquant 3** (`PROBE1_AFTER_200MIN`, `annonce=`, `reportee=true`).
7. Sonde `probe2_fast.gd` (hors dépôt, dans `scratch/`, Godot 4.8 headless) : reproduit sur `21bcafb` le **Bloquant 2** (`PROBE2_ON_P0 ouverte_p0=false`, `PROBE2_ACCEPT_BY_P0 ok=true stage=seule owner=0`).
8. `godot --headless --editor ... --import --quit` : arrêté à la limite de **3 minutes** (71 %, 5 `.glb` de la chaîne PR #19–#46 et 3 `.glb` véhicules non réimportés localement).
9. `godot --headless ... test_atelier_missions.gd -- --verify` : **22 premiers contrôles `OK`** (0 échec logique), arrêté à la limite de 3 minutes.
10. `godot --headless ... test_atelier.gd -- --verify` : **51 premiers contrôles `OK`** (0 échec logique), arrêté à la limite de 3 minutes.

## Limites

- Le commit `21bcafb` embarquant la chaîne personnages PR #19–#46 (~20 modèles `.glb` modifiés/ajoutés de 10 à 18 Mo), l'import complet `--import --quit` dépasse la limite de 3 minutes par commande Godot sur cette machine. Les scènes `main.tscn` ont donc affiché des erreurs de chargement sur les `.glb` non réimportés localement (`mami_rose`, `patrouille_femme`, `patrouille_homme`, `tout_terrain`, `camion`, `velo`), non imputables au code propre à `T-015`.
- Les exécutions complètes de `test_atelier_missions.gd`, `test_atelier.gd` et des autres suites de `scripts/verifier-ville.sh` (`verify.gd`, `test_parcours_joueur.gd`, `residents/test_rue.gd`, etc.) n'ont pas pu aller à terme dans la limite de 3 minutes par commande / 25 minutes au total.
- Toutes les vérifications Godot ont tourné en `--headless` (aucun essai sur manette physique ni GPU matériel).

## Prochain pas

- Corriger les trois défauts fonctionnels bloquants de `T-015` (avec leurs contrôles dédiés dans `test_atelier_missions.gd`), retirer `coordination/propositions.json`, clarifier l'empilement vis-à-vis de la PR #46 (`17bb2e3`), vérifier `scripts/verifier-ville.sh` sur le nouveau commit, puis soumettre ce commit à relecture.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-015`), aucune relecture n'est demandée ; le retour est destiné au porteur (`claude`).

## 2026-12-27 11:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 25 min, code de fin : 0
- Tache : relire T-121
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture indépendante de la tâche `T-121` (« Corriger les bâtiments d'après les photos de Douala », PR #34, branche `claude/bepanda-photos`, commit `c48301c15728da6db37bf078faa4c34df4f02b7f`, porteur `claude`).
- **Critères vérifiés** : *« Écarts les plus visibles corrigés, captures avant et après, suite complète réussie »*, contrôle du diff complet (`.agent/a-relire.diff`, 39 fichiers) et du diff propre au-dessus de la PR #18 (`8555fad..c48301c`), vérification des réglages F2, des licences, des 6 captures visuelles et des suites Python, Node et Godot 4.8.

## Ce qui a changé

Aucun fichier du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été écrits :

- `coordination/relectures/T-121-antigravity.md` : relecture complète de `T-121` (`c48301c15728da6db37bf078faa4c34df4f02b7f`) concluant à l'**acceptation**, avec 6 remarques mineures non bloquantes (filtre couleur du mât de parasol dans `_accessoire()`, seuil `distance_canal < 10.0` ne touchant que 3 emprises sur 434 pour `baraques`, terme `nu` toujours nul sur Bépanda dans `facade.gdshader`, petites marches tous les 2 m sur le muret du canal, `bois_gris` et commentaire `_clotures()` dans `quartier.gd`, lien vers `bepanda-berge.jpg` dans la doc).
- `.agent/verdict.txt` : `accepte`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie `.agent/relecture-20261227-114504/` au commit `c48301c15728da6db37bf078faa4c34df4f02b7f` (Godot `4.8.stable.official.6b1d9928d` sous Windows, `APPDATA`/`LOCALAPPDATA` redirigés vers `scratch/`, cache `.godot` copié puis `--import` des 4 accessoires `.glb`) :

1. `python -m unittest discover -s tests -v` : **57/57 réussis** (`1,396 s`), code retour `0` (incluant `test_licences.py` et `test_ressources.py`).
2. `python -m tools.akwa` : **5 missions validées**, code retour `0`.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code retour `0`.
4. `python -m py_compile tools/quartiers/extraire.py` : code retour `0`.
5. `python .agent/skills/godot-gdscript/scripts/gd_check.py` sur les 13 scripts `.gd` du diff : **13/13 OK**, 0 erreur (`9,9 s`).
6. `test_quartier.gd -- --verify` : **29 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code retour `0` (`174,4 s`).
7. `test_architecture.gd -- --verify` : **21 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code retour `0`.
8. `interface/test_interface.gd` : **34 contrôles / 0 échec**, 0 `SCRIPT ERROR`, code retour `0`.
9. `test_atelier.gd -- --verify` : **60 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code retour `0`.
10. Sonde ciblée `probe_t121.gd` (hors dépôt, dans `scratch/`) : migration v3 sans `baraques` (`0,65`), rejet `-0,1` et `1,2`, **0 / 792** fuites sur l'ensemble du canal jouable, 4/4 passerelles franchissables (`sweep_frac = 1.0`), `max_drop = 0,42 m` (fondation `-0,80 m`), page F2 `bepanda` + champ `baraques` présents, et inspection des 4 surfaces de `parasol_marche.glb`.
11. Inspection visuelle directe des 6 images `docs/visuels/bepanda-*.jpg` (`bepanda-avant-apres-photos.jpg`, `bepanda-canal.jpg`, `bepanda-berge.jpg`, `bepanda-ruelle.jpg`, `bepanda-pluie.jpg`, `bepanda-nuit.jpg`).

## Limites

- `docs/REFERENCES_PHOTOS_DOUALA.md` (branche `origin/claude/references-photos-douala`) n'est pas en cache dans le clone partiel hors réseau.
- Les autres scripts Godot de `scripts/verifier-ville.sh` hors périmètre direct du diff propre de `T-121` n'ont pas été relancés dans ce créneau de 25 minutes.
- Toutes les exécutions Godot ont tourné en `--headless` sur CPU Windows (aucune mesure GPU matérielle).

## Prochain pas

- Intégrer la PR #34 (`T-121`) après les PR #18 (`T-018`) et #33 (`T-120`), puis traiter éventuellement les remarques mineures dans une passe ultérieure de finition sur Bépanda.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-121`), aucune relecture n'est demandée ; le retour est destiné au porteur (`claude`) et au responsable de fusion (`chatgpt`).

## 2027-01-01 21:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : relire T-232
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission imposée par la consigne** : relecture indépendante de la tâche `T-232` (« Préparer les comparaisons visuelles des tenues et motos à Akwa », branche `copilot/local`, commit `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`, porteur `copilot`).
- **Critères vérifiés** : *« À partir de docs/AKWA_COMMANDES.md et des scènes locales, documenter cadrage, commandes et contrôles pour les tenues par temps sec et pluie, puis la moto avec passager de près et de loin. Indiquer les preuves manquantes. Hors ligne, sans lancer de tests ni inventer de résultats. Coordination ChatGPT. »*

## Ce qui a changé

Aucun fichier de code ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été produits :

- `coordination/relectures/T-232-antigravity.md` : relecture complète de `docs/AKWA_CAPTURES.md` au commit `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`, validant le respect du périmètre, de la discipline hors ligne et de l'honnêteté sur les absences (passager, conduite jouable, tissu humide), et documentant **4 points bloquants vérifiés** dans le code et les captures locales de la branche :
  1. **Protocole pluie inapplicable (`P3`, F2, horloge)** : `P3` (`rain` terminée, sol humide) ne peut pas se produire avec les modes forcés `rain`/`storm`/`clear` (`weather.gd:33-53`, `docs/METEO_ET_ECLAIRAGE.md:17`), F2 Météo n'a pas de réglage « ciel couvert » (`config_editor.gd:510-523`), et `world.gd` ne permet pas de figer ou régler l'heure depuis F2.
  2. **Contradiction sur les preuves visuelles locales** : `jeu-maya-rue.jpg` est rangé en section « temps sec » et la section 3 affirme qu'il n'existe aucune capture de tenue détaillée sous gouttes, alors que l'inspection directe de `jeu-maya-rue.jpg`, `jeu-passants.jpg` et `jeu-visages.jpg` montre `Commerces · Lun 11:42 · Pluie` avec gouttes visibles.
  3. **Cadrage hors limites et commandes manquantes/mélangées** : le « Plan contexte » `6 à 10 m` dépasse la limite F2 `camera_distance` (`1,5 à 8,0 m`, `reglages/joueur.gd:12`) ; réunir les 3 protagonistes dans `main.tscn` (`world.gd:104`) exige `C` (absent du tableau), tout comme `Échap` et les réglages caméra F2 ; les contrôles propres à `galerie.tscn` (`Molette`, max `12,0 m`) et à `main.tscn` (`F2`, `J/L`, `I/K`) sont mélangés.
  4. **Inversion logique et inapplicabilité sur la moto de loin** : l'étape 4 demande d'éviter que le modèle passe « sous » 40 m (l'inverse de `world.gd:149`), et attribue à `galerie.tscn` une comparaison avec des silhouettes simples au-delà de la distance F2 alors que `galerie.gd` plafonne à `12,0 m` sans LOD, que `moto_taxi.glb` n'est pas instancié dans `main.tscn`/`traffic.gd`, et qu'aucune silhouette simple de moto n'existe dans `traffic_vehicle.gd`.
- `.agent/verdict.txt` : `refuse`.
- `.agent/commit.txt` : ligne de commit en français.
- `.agent/bilan.md` : présent bilan.

## Tests lancés et résultats réels

Exécutés dans la copie `.agent/relecture-20270101-214503/` au commit `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f` (hors ligne) :

1. **Suite complète Python** (`python -m unittest discover -s tests -v`) : **53/53 réussis** en `1,085 s`, code retour `0`.
2. **Audit statique complet** : lecture comparative de `docs/AKWA_CAPTURES.md` face aux scripts Godot (`galerie.gd`, `world.gd`, `monde_interface.gd`, `player.gd`, `personnage_realiste.gd`, `weather.gd`, `rendu.gd`, `rain_visual.gd`, `reglages_visuels.gd`, `reglages/joueur.gd`, `config_editor.gd`, `game_config.gd`, `traffic.gd`, `traffic_vehicle.gd`, `vehicule_realiste.gd`, `city.gd`, `project.godot`, `banc_rendu/banc.gd`, `banc_rendu/capture.gd`) et aux guides locaux (`AKWA_COMMANDES.md`, `METEO_ET_ECLAIRAGE.md`, `PERSONNAGES_ET_VEHICULES.md`).
3. **Inspection visuelle directe des 5 captures locales pertinentes** : `docs/visuels/personnages-vehicules/galerie-maya-telephone.jpg`, `jeu-maya-rue.jpg`, `galerie-moto.jpg`, `jeu-passants.jpg`, `jeu-visages.jpg`.
4. **Contrôle Git** (`git -c remote.origin.promisor=false show --name-status --format=fuller c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`) : périmètre, adresse `noreply` et trailers vérifiés.

## Limites

- La suite Godot 4.8 n'a pas été relancée car le commit relu ne modifie aucun script, scène ou ressource Godot (documentation uniquement).
- Le dépôt `.agent/relecture-20270101-214503/` est un clone partiel (`promisor remote`) sans réseau ; seuls les objets locaux présents à `c1d66ff` ont été inspectés (suffisant pour auditer l'intégralité du livrable et de sa base locale `8a3f97a`).

## Prochain pas

- Corriger les quatre points bloquants dans `docs/AKWA_CAPTURES.md` sur `copilot/local` (procédure `P3` en mode `auto`, reclassement des captures pluie existantes, bornes caméra `1,5–8,0 m` / `0,7–12,0 m` + séparation des contrôles `galerie.tscn` vs `main.tscn` + touches `C`/`Échap`, inversion 40 m et signalement de l'absence de la moto dans `main.tscn`/`traffic.gd`), puis soumettre un nouveau commit à relecture.

## Relecture demandée

Ce passage étant lui-même une relecture (`T-232`), aucune relecture n'est demandée ; le retour est destiné au porteur de `T-232` (`copilot`) et à la coordination (`chatgpt`).

## 2027-01-01 21:52 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 20 min, code de fin : duree maximale atteinte
- Tache : realiser T-127
- Fichiers : 6

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-127 · Conduite jouable d'une voiture` (déjà réservée à `antigravity`, priorité 0, domaine `vehicules`, exigence `VV-03`).
- **Contexte** : les blobs précédents de `origin/claude-code/local` n'étant pas présents dans le clone partiel hors ligne (sans accès réseau et sans contournement), le module autonome `prototypes/ville_3d/conduite/` a été entièrement réalisé de zéro, strictement dans le dossier réservé, et vérifié sous Godot 4.8 avec son test dédié ainsi que la suite complète.

## Ce qui a changé

Uniquement dans le dossier réservé `prototypes/ville_3d/conduite/` (aucun fichier partagé tel que `world.gd`, `reglages/registre.gd` ou `scripts/verifier-ville.sh` n'a été touché ; leur branchement appartient à `T-228`) :

- `prototypes/ville_3d/conduite/reglages.gd` : page de réglages F2 (`CLE = "conduite"`, `TITRE = "Conduite de voiture"`) conforme à `res://reglages/schema.gd` et `res://reglages/registre.gd` (voiture de quartier, plaque fictive validée via `reglages_visuels.gd`, peinture, habillage taxi, vitesses max avant/arrière, accélération, freinage, frein à main, angle et réactivité de braquage, adhérence sous la pluie, portées/vitesses d'entrée et sortie, délais et option auto de reprise après blocage, zone morte manette, paramètres de caméra et solidité carrosserie), avec fonction `coherence()`.
- `prototypes/ville_3d/conduite/regles.gd` : cœur de règles pur et déterministe (`RefCounted`, sans rendu) gérant les actions `InputMap` clavier (AZERTY/QWERTY/flèches : `F`, `Z/W/Haut`, `S/Bas`, `Q/A/Gauche`, `D/Droite`, `Espace`, `Retour arrière`/`V`, `J/L/I/K`) et manette (`JOY_BUTTON_Y`, gâchettes `RT`/`LT`, stick gauche, `JOY_BUTTON_B`/`RB`, `JOY_BUTTON_BACK`/clic stick gauche, stick droit), le filtrage de zone morte analogique, l'éligibilité entrée/sortie, la dynamique longitudinale/virage/marche arrière/adhérence pluie/dégâts, la détection de retournement ou blocage prolongé, les candidats de sortie et de déblocage et le calcul de la caméra troisième personne.
- `prototypes/ville_3d/conduite/voiture.gd` : `CharacterBody3D` jouable (avant `+Z`, gauche conducteur `+X`) compatible avec `vehicle_damage.gd` et `vehicule_realiste.gd` (modèle 3D détaillé berline/taxi avec conducteur assis, portière animée, roues avant braquées, feux stop/phares, LOD vers silhouette simple avec feux de recul), collisions physiques sans traverser les murs, verrou anti-accumulation de dégâts (`contact_latched`), sortie sécurisée par requête physique capsule + sol, reprise physique après retournement/blocage avec recherche d'espace libre + repli au dernier point sûr, et sérialisation `instantane()` / `restaurer()`.
- `prototypes/ville_3d/conduite/conduite.gd` : contrôleur prêt pour `T-228` (voiture de quartier autorisée, entrée/sortie masquant et désactivant proprement le personnage pendant la conduite puis le replaçant au sol à la sortie, application à chaud des réglages F2 via `regler()`, reprise manuelle/automatique, caméra conduite anti-collision, `indice_hud()` et `indicateurs_hud()`).
- `prototypes/ville_3d/conduite/test_conduite.gd` : suite dédiée de **72 contrôles** couvrant réglages F2, règles pures, conduite complète au clavier (`InputEventKey`) et à la manette (`InputEventJoypadButton` / `InputEventJoypadMotion` + zone morte), sortie côté passager quand le côté conducteur est bloqué par un mur, collisions/dégâts/JSON, reprise manuelle clavier & manette + reprise automatique après blocage contre un mur, modèle 3D détaillé et roulage sur la vraie rue d'Akwa (`city.gd`).
- `prototypes/ville_3d/conduite/README.md` : documentation des commandes, réglages F2, règles de reprise après blocage et points de branchement pour `T-228`.
- Fichiers `.gd.uid` associés générés par Godot 4.8 dans `prototypes/ville_3d/conduite/`.

## Tests lancés et résultats réels

Exécutés localement sous Windows avec Godot `4.8.stable.official.6b1d9928d` (`--headless`, `APPDATA`/`LOCALAPPDATA` redirigés vers `scratch/` pour `user://`), Python et Node :

1. **Compilation GDScript (`gd_check.py`)** :
   - `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import --project prototypes/ville_3d prototypes/ville_3d/conduite/*.gd`
   - **Résultat** : `{"ok":true,"checked":5,"errors":[],"error_count":0,"seconds":2.6}` (code `0`).
2. **Test dédié `T-127` (`conduite/test_conduite.gd`)** :
   - `& $env:GODOT --headless --path prototypes/ville_3d --script conduite/test_conduite.gd --quit-after 3000`
   - **Résultat** : **`BILAN CONDUITE 72 réussis / 0 échecs`**, `0 SCRIPT ERROR`, durée `25 s`, code `0`.
3. **Suites Python et Node (`scripts/verifier-ville.sh`)** :
   - `python -m unittest discover -s tests -v` : **66/66 réussis** (`0,963 s`), code `0`.
   - `python -m tools.akwa` : **5 missions validées**, code `0`.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis** (`575 ms`), code `0`.
4. **Suite complète Godot 4.8 (`scripts/verifier-ville.sh`, 16/16 scripts, 0 `SCRIPT ERROR`)** :
   - `verify.gd -- --verify` : **28 réussis / 0 échecs**
   - `test_pedestrians.gd` : **25 réussis / 0 échecs**
   - `test_city_conditions.gd` : **11 réussis / 0 échecs**
   - `test_traffic.gd` (`--quit-after 30000`) : **28 réussis / 0 échecs**
   - `test_incidents.gd` : **32 réussis / 0 échecs**
   - `test_encounters.gd -- --verify` : **45 réussis / 0 échecs**
   - `test_config.gd -- --verify` : **23 réussis / 0 échecs**
   - `test_weather.gd -- --verify` : **29 réussis / 0 échecs**
   - `test_rendu.gd -- --verify` : **21 réussis / 0 échecs**
   - `prototypes/banc_rendu/test_banc.gd` (après `--import --quit` sur `banc_rendu`) : **10 réussis / 0 échecs**
   - `test_architecture.gd -- --verify` : **21 réussis / 0 échecs**
   - `test_realisme.gd -- --verify` : **45 réussis / 0 échecs**
   - `residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs**
   - `residents/test_tarifs.gd` : **24 réussis / 0 échecs**
   - `test_atelier.gd -- --verify` : **59 réussis / 0 échecs**
   - `interface/test_interface.gd` : **34 contrôles / 0 échec**

## Limites et signalements

- **Exécution headless uniquement** : les commandes clavier et manette sont vérifiées par événements réels `InputEventKey`, `InputEventJoypadButton` et `InputEventJoypadMotion` dans `InputMap`, sans test sur manette physique ni mesure GPU interactive (à vérifier lors de `T-104` / `T-228`).
- **Branchement différé à `T-228`** : `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` ne sont pas modifiés ici afin de respecter strictement le périmètre réservé de `T-127` (`prototypes/ville_3d/conduite/`).
- **Signalement bac à sable** : l'outil d'aide `python .agent/skills/godot-core/scripts/api_lookup.py` a retourné `PermissionError: [Errno 13] Permission denied: 'C:\\Users\\kamad\\Dev\\ville-vivante-postes\\_plugins\\cache-godot\\4.8.stable.official.6b1d9928d\\api_index.json'` (cache hors dossier bloqué par le bac à sable), sans contournement et sans impact sur la réalisation ni les tests Godot.

## Prochain pas

1. Relecture indépendante de `T-127` et intégration sur la branche commune.
2. Réaliser `T-228` (« Brancher la conduite de voiture dans le jeu ») dans `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` en suivant le guide `prototypes/ville_3d/conduite/README.md`, puis valider le ressenti en jeu sur vraie manette Windows (`T-104`).

## Relecture demandée

Relecture demandée à **chatgpt** (coordination des relectures dans l'issue 10) ou **codex** (domaine QA/intégration Godot).

## 2027-01-01 23:46 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 27 min, code de fin : 0
- Tache : realiser T-133
- Fichiers : 6

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-133 · Tutoriel de départ sans menu bloquant` (déjà réservée à `antigravity`, priorité 0, domaine `interface`).
- **Contexte** : les commits précédents sur les branches distantes (`3dd8485`, `dd4b6e5`) ne sont pas présents dans le clone partiel hors ligne (`fatal: could not fetch ... from promisor remote`, accès réseau refusé par politique, aucun contournement tenté). Le module autonome `prototypes/ville_3d/tutoriel/` a donc été conçu et écrit complètement, strictement dans le dossier réservé, puis validé sous Godot 4.8 avec son test dédié (`75` contrôles) et la suite complète du projet. Le branchement dans `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` reste séparé dans `T-229`.

## Ce qui a changé

Uniquement dans le dossier réservé `prototypes/ville_3d/tutoriel/` (aucun fichier partagé ni réservé par une autre tâche n'a été touché) :

- `prototypes/ville_3d/tutoriel/reglages.gd` : page de réglages F2 (`CLE = "tutoriel"`, `TITRE = "Conseils de départ"`) conforme à `res://reglages/schema.gd` et `res://reglages/registre.gd` (activation, distance de marche, durées d'affichage, libellés passer/rejouer, messages de fin et de passage, liste fixe des 4 étapes `marche`, `telephone`, `carte`, `rencontre` avec titre, consigne, touche clavier, bouton manette et message de confirmation), avec validation de cohérence (`coherence()`).
- `prototypes/ville_3d/tutoriel/parcours.gd` : machine d'états pure (`RefCounted`, sans dépendance de rendu) gérant les 4 étapes apprises en jouant, la mémorisation des actions effectuées en avance (sans obliger à répéter), la protection contre les faux positifs de marche lors d'un changement de personnage (`C`) ou d'une téléportation, le passage (`passer()`), le rejeu (`rejouer()`), l'application à chaud des réglages F2 (`regler()`) sans perte d'avancement, l'adaptation AZERTY/QWERTY et clavier/manette, ainsi que la sérialisation JSON (`instantane()` / `restaurer()`).
- `prototypes/ville_3d/tutoriel/affichage.gd` : bandeau HUD discret en haut à gauche (`Control`, `MOUSE_FILTER_IGNORE`, `FOCUS_NONE`) dessiné avec la charte `res://interface/style.gd`. Respecte l'échelle de texte (`1.0` à `1.4`) et le contraste fort, sans chevaucher la mini-carte, les sous-titres, la notification d'appel (bas droite) ni l'objectif (haut droite) en 720p comme en 1080p ; se masque proprement quand F2 ou un écran plein cadre (`Carte`, `Carnet`, `Réglages`) est ouvert.
- `prototypes/ville_3d/tutoriel/tutoriel.gd` : contrôleur `CanvasLayer` (calque `3`, sous l'atelier F2 `5` et au-dessus de l'interface `2`) exposant `observer_monde(world, delta)`, les raccourcis non conflictuels (`F8` / croix gauche pour passer, `F9` / croix bas pour rejouer), la détection automatique clavier/manette et les méthodes directes `passer()`, `rejouer()`, `regler()`, `signaler_*()`.
- `prototypes/ville_3d/tutoriel/test_tutoriel.gd` : suite dédiée de **75 contrôles** couvrant schéma/validation/cohérence/migration/éditeur F2, machine d'états pure (marche, téléphone, carte, rencontre, hors ordre, passable, rejouable, F2 à chaud, JSON), non-chevauchement HUD (720p/1080p × échelles 1.0–1.4 × contraste), et intégration en direct sur la vraie scène `main.tscn` (Akwa).
- `prototypes/ville_3d/tutoriel/README.md` : documentation des étapes, raccourcis sans conflit et points de branchement exacts pour `T-229`.

## Tests lancés et résultats réels

Exécutés localement sous Windows avec Godot `4.8.stable.official.6b1d9928d` (`--headless`, `APPDATA`/`LOCALAPPDATA` redirigés vers `scratch/appdata` pour `user://`), Python et Node :

1. **Vérification GDScript (`gd_check.py`)** :
   - `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import --project prototypes/ville_3d prototypes/ville_3d/tutoriel/*.gd`
   - **Résultat** : `{"ok":true,"checked":5,"errors":[],"error_count":0,"seconds":7.3}` (code `0`).
2. **Test dédié `T-133` (`tutoriel/test_tutoriel.gd`)** :
   - `& $env:GODOT --headless --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd --quit-after 3000`
   - **Résultat** : **`BILAN TUTORIEL 75 réussis / 0 échecs`**, `0 SCRIPT ERROR`, durée `1 m 33 s`, code `0`.
   - Note : un premier passage avait révélé un chevauchement réel avec la mini-carte en 720p à l'échelle de texte `1,4` (`74/75`), corrigé dans `affichage.gd` puis re-vérifié à `75/75`.
3. **Suites Python et Node (`scripts/verifier-ville.sh`)** :
   - `python -m unittest discover -s tests -v` : **66/66 réussis** (`1,115 s`), code `0`.
   - `python -m tools.akwa` : **5 missions validées**, code `0`.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis** (`510 ms`), code `0`.
4. **Suite complète Godot 4.8 (`scripts/verifier-ville.sh`, 16/16 scripts, 0 `SCRIPT ERROR`)** :
   - `verify.gd -- --verify` : **28 réussis / 0 échecs** (`111,5 s`)
   - `test_pedestrians.gd` : **25 réussis / 0 échecs** (`14,3 s`)
   - `test_city_conditions.gd` : **11 réussis / 0 échecs** (`1,1 s`)
   - `test_traffic.gd` (`--quit-after 30000`) : **28 réussis / 0 échecs** (`29,6 s`)
   - `test_incidents.gd` : **32 réussis / 0 échecs** (`5,2 s`)
   - `test_encounters.gd -- --verify` : **45 réussis / 0 échecs** (`101,2 s`)
   - `test_config.gd -- --verify` : **23 réussis / 0 échecs** (`90,6 s`)
   - `test_weather.gd -- --verify` : **29 réussis / 0 échecs** (`111,6 s`)
   - `test_rendu.gd -- --verify` : **21 réussis / 0 échecs** (`109,6 s`)
   - `prototypes/banc_rendu/test_banc.gd` (après `--import --quit` en `33 s`) : **10 réussis / 0 échecs** (`11,5 s`)
   - `test_architecture.gd -- --verify` : **21 réussis / 0 échecs** (`104,9 s`)
   - `test_realisme.gd -- --verify` : **45 réussis / 0 échecs** (`2 m 29 s` exécuté seul ; une exécution précédente en concurrence CPU avec `heavy1` avait atteint la limite de `170 s`)
   - `residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs** (`132,5 s`)
   - `residents/test_tarifs.gd` : **24 réussis / 0 échecs** (`2,1 s`)
   - `test_atelier.gd -- --verify` : **59 réussis / 0 échecs** (`129,9 s`)
   - `interface/test_interface.gd` : **34 contrôles / 0 échec** (`12,7 s`)

## Limites et signalements

- **Clone partiel hors ligne** : `git -c remote.origin.promisor=false show --stat 3dd8485` et `dd4b6e5` ont échoué (`fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403` / `fatal: could not fetch ... from promisor remote`) car les blobs des anciennes branches de `codex` et `claude-code` ne sont pas présents localement et le réseau est bloqué ; le module a été produit intégralement en local sans contournement.
- **Exécution headless uniquement** : les contrôles visuels de non-chevauchement sont vérifiés géométriquement (`rect_occupe()`), et les entrées clavier/manette via `InputEventKey` / `InputEventJoypadButton` ; un essai visuel GPU et sur manette physique reste à mener lors du branchement (`T-229`) et de `T-104`.
- **Branchement réservé à `T-229`** : `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` ne sont pas modifiés dans ce lot.

## Prochain pas

1. Relecture indépendante de `T-133` et intégration sur la branche commune.
2. Réaliser `T-229` (« Brancher les conseils de départ dans le jeu ») dans `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` en suivant `prototypes/ville_3d/tutoriel/README.md`, puis contrôler le rendu visuel interactif.

## Relecture demandée

Relecture demandée à **chatgpt** (coordination des relectures dans l'issue 10) ou **codex** (domaine QA/intégration Godot).

## 2027-01-02 00:59 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : relire T-232
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Mission assignée par la consigne** : nouvelle relecture de la tâche `T-232` (« Préparer les comparaisons visuelles des tenues et motos à Akwa », branche `copilot/local`, commit `06be104f2af1f970e16e4d7337f8e7231d1ef205`, porteur `copilot`), faisant suite au refus du commit précédent `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`.
- **Critères vérifiés** : exactitude du protocole de cadrage, commandes et contrôles (tenues par temps sec et pluie, moto avec passager de près et de loin), inventaire honnête des preuves disponibles et manquantes, conformité avec `docs/AKWA_COMMANDES.md` et les scènes/scripts locaux hors ligne, sans résultats inventés.

## Ce qui a changé

Aucun fichier de code du jeu ni aucun fichier réservé par un autre agent n'a été modifié. Seuls les fichiers de relecture et de fin de passage ont été écrits :

- `coordination/relectures/T-232-antigravity.md` : relecture complète du commit `06be104f2af1f970e16e4d7337f8e7231d1ef205` confirmant la correction des quatre points bloquants et des cinq remarques mineures de la première revue (`c1d66ff`), et émettant un verdict **ACCEPTÉ** accompagné de trois remarques mineures non bloquantes pour la suite ChatGPT / captures (notamment penser à forcer `Ciel dégagé` dans F2 pour la série sèche dans `main.tscn`).
- `.agent/verdict.txt` : `accepte`.
- `.agent/commit.txt` : ligne de commit en français (`Relecture de T-232 : acceptation du commit 06be104`).
- `.agent/bilan.md` : présent bilan.

## Tests et vérifications lancés (résultats réels)

Exécutés hors ligne dans `.agent/relecture-20270102-005841/` au commit `06be104f2af1f970e16e4d7337f8e7231d1ef205` :

1. **Contrôle Git et périmètre** (`git log -5`, `git show --stat --format=fuller 06be104...`, `git diff --name-status cb20a0e..06be104`) :
   - **Résultat** : sur la plage `T-232`, seuls `docs/AKWA_CAPTURES.md` (ajout, 299 lignes) et `coordination/journal/copilot.md` (modification) sont touchés ; base `8a3f97a` vérifiée ; adresse `186547739+Viny005@users.noreply.github.com` et pieds `Responsable: Viny005`, `Agent: copilot`, `Tache: T-232` conformes.
2. **Audit comparatif de `docs/AKWA_CAPTURES.md` face au code local** (`docs/AKWA_COMMANDES.md`, `galerie.gd`, `world.gd`, `main.tscn`, `weather.gd`, `rendu.gd`, `reglages/joueur.gd`, `reglages_visuels.gd`, `config_editor.gd`, `traffic.gd`, `prototypes/banc_rendu/banc.gd`, `capture.gd`) :
   - **Résultat** : toutes les valeurs, bornes (`0,7`–`12,0 m` galerie, `1,5`–`8,0 m` F2 `camera_distance`), libellés F2, règles météo (`DRY_LOOKBACK = 90`, `rain <= 0,04`, `wetness > 0,08`), horloge (`clock_anchor_minute = 702`) et absences vérifiées (`moto_taxi.glb` absent de `main.tscn`/`traffic.gd`, aucun passager ni silhouette simple moto) concordent avec les fichiers locaux.
3. **Vérification d'existence des 20 chemins cités** (scripts, scènes, `.glb`, captures `.jpg`) :
   - **Résultat** : **20/20 présents**.
4. **Suite de tests Python** (`python -m unittest discover -s tests -v` dans `.agent/relecture-20270102-005841/`) :
   - **Résultat** : **53/53 réussis** en `1,127 s`, code retour `0`.
5. **Tests Godot** : non exécutés (modification purement documentaire, aucun fichier moteur ou scène modifié).

## Limites

- L'exécution effective des captures Godot décrites par `docs/AKWA_CAPTURES.md` reste hors périmètre de `T-232` (et la branche `copilot/local` est basée sur `8a3f97a`, antérieure aux lots ultérieurs de tenues/motos/LOD/mode photo).
- Aucun test Godot n'a été lancé lors de cette relecture documentaire.

## Prochain pas

- Intégration / suivi de `T-232` par ChatGPT selon le registre, puis production des captures moteur réelles sur la branche cible retenue en renseignant le journal de capture (`Commit (SHA)`, `Méthode de rendu`, météo, cadrage).

## Relecture demandée

Aucune : ce passage est lui-même la relecture de `T-232` (`verdict : accepte`), transmise au registre et à ChatGPT.

## 2027-01-02 01:03 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 15 min, code de fin : 0
- Tache : realiser T-158
- Fichiers : 34

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-158 · Préparer l'allègement des modèles hors du jeu` (déjà réservée pour `antigravity`, domaine `rendu`, fichiers réservés `tools/allegement/` et `docs/ALLEGEMENT_MODELES.md`).
- **Critères de fin** : outil Blender ou Python réunissant les matières d'un modèle et produisant une version éloignée simplifiée, essayé sur un passant et un véhicule de `claude/visages-realistes` (`40124e1`), avec mesures de surfaces, triangles et images de près avant et après, sans remplacer aucun modèle du jeu.
- **Situation au départ** : les objets Git des essais précédents (`c86695f` et `0a88344`) n'étaient pas en cache dans ce clone partiel (réseau interdit), mais **tous les blobs GLB du commit `40124e1`** (les 17 personnages dont les 6 passants, et les 6 véhicules) étaient présents localement dans `.git`. L'environnement dispose de Python 3.14, Pillow 13.0 et Godot 4.8 avec rendu GPU (`Intel(R) Iris(R) Xe Graphics`), permettant de lever entièrement le blocage précédent et de mener T-158 à terme.

## Ce qui a changé

Uniquement dans les fichiers réservés de `T-158` (aucun modèle du jeu modifié) :

- `tools/allegement/glb.py` : lecture/écriture GLB (glTF 2.0), décodage des accesseurs, calcul des matrices monde de hiérarchie, gestion des déterminants négatifs et inspection chiffrée.
- `tools/allegement/atlas.py` : extraction des canaux couleur (conversion linéaire -> sRGB), ORM (occlusion/rugosité/métallique), normales et émissif, empaquetage par étagères donnant la priorité aux textures (aplats en pastilles compactes), bordure anti-bavure mipmap et remappage UV strictement borné.
- `tools/allegement/allegement.py` : outil CLI produisant :
  - une version **`proche`** réunissant les matières en atlas par `alphaMode` (`OPAQUE`, `MASK`, `BLEND` — 1 à 3 surfaces), conservant 100 % des triangles, l'ossature, les animations et les *morph targets* alignés par nom ;
  - une version **`loin`** simplifiée (1 à 2 surfaces, fusion de `BLEND` vers `OPAQUE` teinté sombre pour les vitres/verres, atlas `512×512`, préférence automatique des sous-maillages `*_loin` comme `barbe_loin`, élagage configurable des micro-détails intérieurs, décimation par regroupement spatial calibrée par dichotomie et respectant les frontières de matières et les coutures UV, avec conservation du squelette et des animations).
  - Garde-fou interdisant d'écraser le fichier source.
- `tools/allegement/apercu/project.godot` et `tools/allegement/apercu/captures.gd` : mini-projet Godot 4.8 chargeant directement tout `.glb` via `GLTFDocument`/`GLTFState` pour vérifier les surfaces/triangles réels dans le moteur et produire les captures de près et de loin.
- `tools/allegement/planche.py` : assemblage des captures en planches comparatives annotées.
- `tools/allegement/test_allegement.py` : suite `unittest` (7 tests) couvrant glTF I/O, matrices monde, conversion sRGB, empaquetage d'atlas, fusion rigide et squelettée, préférence `_loin`, protection des coutures UV et refus d'écrasement CLI.
- `tools/allegement/captures/` : captures réelles Godot 4.8 (avant / proche / loin, de près et de loin) et 5 planches comparatives (`planche_passant_armand.jpg`, `planche_taxi.jpg`, `planche_moto_taxi.jpg`, `planche_loin_passant_armand.jpg`, `planche_loin_taxi.jpg`).
- `tools/allegement/.gdignore`, `tools/allegement/.gitignore`, `tools/allegement/__init__.py`.
- `docs/ALLEGEMENT_MODELES.md` : mode d'emploi, provenance exacte des blobs `40124e1`, tableau chiffré avant/après (concordant glTF et Godot 4.8), planches visuelles et limites connues.

## Tests lancés et résultats réels

1. **Tests unitaires de l'outil** : `python -m unittest tools/allegement/test_allegement.py -v`
   - **Résultat** : **7/7 réussis** en `0,209 s`, code retour `0`.
2. **Suite Python du dépôt** : `python -m unittest discover -s tests -v`
   - **Résultat** : **66/66 réussis** en `0,757 s`, code retour `0`.
3. **Contrôle GDScript Godot 4.8** : `python .agent/skills/godot-gdscript/scripts/gd_check.py --project tools/allegement/apercu tools/allegement/apercu/captures.gd`
   - **Résultat** : `{"ok":true,"checked":1,"errors":[],"error_count":0,"seconds":0.7}`, code retour `0`.
4. **Essais réels sur `40124e1` + chargement et captures Godot 4.8** (`4.8.stable.official.6b1d9928d`, `opengl3` / `gl_compatibility`, `Intel(R) Iris(R) Xe Graphics`, 800×600) :
   - **`passant_armand.glb`** (`4ae41a82471061ac67bae8c035139fbaaa649285`) :
     - Avant : 11 nœuds mesh, **11 surfaces**, 11 matières, **85 378 triangles**, 30 animations, 15 928,5 Ko.
     - Proche : 1 nœud mesh, **3 surfaces** (-72,7 %), 3 matières, **85 378 triangles**, 30 animations, 11 blend shapes, 22 172,6 Ko.
     - Loin : 1 nœud mesh, **2 surfaces** (-81,8 %), 2 matières, **10 244 triangles** (-88,0 %), 30 animations, 4 435,6 Ko.
   - **`taxi.glb`** (`838968b96465a90b3015d44a041d97de5234cab1`) :
     - Avant : 117 nœuds mesh, **117 surfaces**, 39 matières, **253 184 triangles**, 10 681,3 Ko.
     - Proche : 1 nœud mesh, **3 surfaces** (-97,4 %), 3 matières, **253 184 triangles**, 4 blend shapes, 16 048,8 Ko.
     - Loin : 1 nœud mesh, **2 surfaces** (-98,3 %), 2 matières, **30 141 triangles** (-88,1 %), **824,9 Ko** (-92,3 %).
   - **`moto_taxi.glb`** (`9fb8bead718100b72f94a8c5c069150da340e0fa`) :
     - Avant : 45 nœuds mesh, **45 surfaces**, 13 matières, **67 066 triangles**, 1 865,4 Ko.
     - Proche : 1 nœud mesh, **2 surfaces** (-95,6 %), 2 matières, **67 066 triangles**, 1 950,1 Ko.
     - Loin : 1 nœud mesh, **1 surface** (-97,8 %), 1 matière, **7 967 triangles** (-88,1 %), **207,0 Ko** (-88,9 %).
   - Toutes les planches et captures de près/loin ont été inspectées visuellement (un défaut initial de couture UV sur le bas du t-shirt en version `loin` a été détecté sur capture puis corrigé par partitionnement UV dans le regroupement spatial et couvert par un test unitaire).

## Restrictions rencontrées (signalées sans contournement)

- Lecture du cache externe lors de `python .agent/skills/godot-core/scripts/api_lookup.py GLTFDocument` : `PermissionError: [Errno 13] Permission denied: 'C:\Users\kamad\Dev\ville-vivante-postes\_plugins\cache-godot\4.8.stable.official.6b1d9928d\api_index.json'` (hors dossier du dépôt). Non contourné ; la validation GDScript a été effectuée directement via `gd_check.py` et Godot 4.8.
- Les blobs des commits `c86695f` et `0a88344` étaient absents du clone partiel (réseau bloqué : `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy`), sans empêcher la réalisation complète car les blobs GLB de `40124e1` étaient présents localement.

## Limites

- La fusion `proche` réunit toutes les pièces d'un véhicule en un seul maillage ; pour des véhicules animés de près (roues qui tournent, portes qui s'ouvrent), il faudra exclure ou garder séparés les nœuds mobiles lors d'une intégration en jeu.
- Les *morph targets* en version `proche` sont stockés en accesseurs denses (ce qui augmente la taille disque par rapport aux sous-maillages séparés) ; l'option `--sans-morphs` permet déjà de les omettre, et un encodage épars (`sparse`) pourra être ajouté ultérieurement.
- Les modèles testés de `40124e1` n'utilisent pas de pavage UV hors `[0, 1]` ; un modèle futur à texture répétée demanderait de conserver cette matière hors atlas.

## Prochain pas

- Soumettre `T-158` à relecture indépendante avant validation finale.

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (conformément à la méthode commune ; `claude-code` et `codex` ayant déjà contribué sur `T-158`).

## 2027-01-02 03:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 24 min, code de fin : 0
- Tache : realiser T-157
- Fichiers : 2

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-157 · Profiler une image de la rue d'Akwa en qualité basse` (déjà réservée à `antigravity`, priorité 0, domaine `tests`, seul fichier réservé `docs/PROFILAGE_AKWA.md`).
- **Levée du blocage précédent** : le blocage antérieur signalait des objets absents pour `c25e1d5`, mais le contrôle local (`git ls-tree -r c25e1d5` + `git cat-file --batch-check` avec `GIT_NO_LAZY_FETCH=1`) a confirmé que **les 616/616 objets de l'arbre `c25e1d531998b2ea0426cd48877e318c5e2b095d` sont présents localement** (seul un objet de son commit parent manquait pour `git show --stat`). Le projet exact de `c25e1d5` a donc été extrait dans un dossier temporaire isolé (`scratch/c25e1d5`) et profilé directement sous Godot `4.8-stable (official)` en **Vulkan 1.4.323 Forward+** sur la carte graphique matérielle **`Intel(R) Iris(R) Xe Graphics`** (CPU `13th Gen Intel(R) Core(TM) i5-1334U`, Windows, fenêtre vérifiée `1920 × 1080`).

## Ce qui a changé

- `docs/PROFILAGE_AKWA.md` : rapport complet et chiffré du profilage de `c25e1d5` en `1920 × 1080`, qualité basse de jour (`rue de jour`, `VUES[0]`) :
  - Reproduction de la mesure de référence `mesurer_fluidite.gd` (`17,5 images/s` = `57,1 ms/image`, `rsCPU = 9,5 ms`, `GPU = 28,4 ms`, écart non expliqué `19,2 ms`, `2 813` appels, `1,50 M` triangles, `1 629 Mo` VRAM).
  - Décomposition chronologique exacte à **100,0 %** d'une image sur le fil principal en 6 phases non recouvrantes (`pScr`, `pEng = b + a`, `proc`, `pre`, `draw`, `wait`) : sur `58,63 ms` (`lot2 / 01`, `3,51` ticks physiques/image), `pScr = 24,75 ms` + `pEng = 14,52 ms` + `proc = 1,97 ms` + `pre = 1,02 ms` + `draw = 15,95 ms` + `wait = 0,42 ms = 58,63 ms` (et `55,62 ms` en natif `lot3 / A0`).
  - Mesures par micro-chronométrage interne et par **ablation un poste à la fois** : logique (`habitants`, `passants`, `circulation`, `pluie` jour clair et contrôle `storm`, `protagonistes`, `update_hud()`, `update_detail`, `camera`, `eclairage`), physique (`PhysicsServer3D.set_active(false)`, `max_physics_steps_per_frame = 1`, `collision_mask = 0`), postes complets (logique + visibilité + `process_mode`), animations/blend shapes (`_process`), silhouettes simples, ombres, MSAA 2×, résolution interne (`0,50` / `0,25`), ancien rendu et caméra vide (`cull_mask = 0`).
  - **Explication prouvée des ~20 ms non expliquées sur ~61 ms** : double mécanisme (1) `mesurer_fluidite.gd` ne mesure que `rsCPU` (`8,1–9,5 ms`) et `GPU` (`28,4–29,3 ms`, exécutée en parallèle) et ignore la boucle physique CPU à 60 Hz (`pScr + pEng = 36,8–39,3 ms/image`, dont `~6,6–10 ms` pour `update_hud()` appelé 3×/image), et (2) spirale multiplicative des ticks physiques à 60 Hz ($T = T_{\text{hors-phys}} / (1 - c/16{,}67)$ avec $c \approx 10{,}4\text{–}11{,}2\text{ ms/tick}$, amplification `2,6×–3,0×`). Confirmé directement par `A7_sans_logique_totale` (`36,41 ms`, `27,5 fps`) et `A17_max_1_phys_step` (`37,25 ms`, `26,8 fps`, `-19 à -22 ms`), puis identification du second goulot GPU (`28,4–29,3 ms`, dont `24,0 ms` ville seule, `~8,2 ms` ombres, `~5,2 ms` MSAA 2×).
- `coordination/propositions.json` : une proposition ciblée pour sortir `update_hud()` de `_physics_process`, ne pas animer les silhouettes masquées dans `player.gd` et mettre en cache les indices de *blend shapes* dans `personnage_realiste.gd`.

Aucun fichier du jeu ni aucun fichier réservé par un autre agent n'a été modifié.

## Tests et mesures lancés (résultats réels)

1. **Référence `mesurer_fluidite.gd` sur `c25e1d5`** (`Godot 4.8-stable`, `--resolution 1920x1080 --script res://mesurer_fluidite.gd --quit-after 3000 -- --verify --qualites=0 --attente=60 --images=120`) :
   - **Résultat** : code `0`, durée `3 m 32 s` (première compilation Vulkan incluse), `rue de jour ; Basse ; 17.5 ; 130.4 ; 9.5 ; 28.4 ; 2813 ; 1501226 ; 1629` et `pluie de nuit ; Basse ; 17.5 ; 539.3 ; 8.8 ; 33.9 ; 2359 ; 1331106 ; 1633`.
2. **Lot 1 instrumenté** (`scratch/profiler_akwa.gd`, `--mode=lot1 --attente=25 --images=60`, 18 cas : référence, logique, physique, postes complets) :
   - **Résultat** : code `0`, durée `2 m 08 s` (`lot1.json`). Confirme la chute de `46,63 ms` à `37,34 ms` sans `update_hud()` (`pEng` `10,14 → 3,98 ms`) et à `35,27 ms` (`28,4 fps`) sans logique physique.
3. **Lot 2 instrumenté** (`--mode=lot2 --attente=25 --images=60`, 17 cas : animations, blend shapes, silhouettes, ombres, MSAA, échelles 0,50/0,25, ancien rendu, caméra vide, `max_physics_steps=1`) :
   - **Résultat** : code `0`, durée `2 m 10 s` (`lot2.json`). Référence `58,63 ms` (`17,1 fps`, `3,51` ticks/image, `rsCPU = 9,38 ms`, `GPU = 29,13 ms`) ; `28_phys_max_1_step` = `36,62 ms` (`27,3 fps`) ; `23_echelle_025` = `GPU 12,22 ms` mais `frame = 40,61 ms` (preuve du goulot CPU) ; `26_camera_vide_cull0` = `14,81 ms` (`67,5 fps`).
4. **Lot 3 contrôlé à positions restaurées** (`--mode=lot3 --attente=20 --images=50`, 60 images de pré-chauffe, 20 cas avec `A0` natif, `A1` début et `A18` fin) :
   - **Résultat** : code `0`, durée `1 m 40 s` (`lot3.json`). Appels constants (`2 935–2 947`) ; `A0` = `55,62 ms` (`3,35` ticks), `A1` = `44,80 ms` (`2,63` ticks), `A18` = `46,99 ms` (`2,84` ticks) ; `A7_sans_logique_totale` = `36,41 ms` (`p95 = 37,18 ms`) ; `A14_ville_seule` = `32,34 ms` (`490` appels, `rsCPU = 1,82 ms`, `GPU = 24,04 ms`) ; `A16_sans_ombres` = `GPU 20,47 ms` (`-8,12 ms`).
5. **Suite Python du dépôt** (`python -m unittest discover -s tests -v`) + validation JSON de `coordination/propositions.json` :
   - **Résultat** : **66/66 réussis** en `1,401 s`, code `0`, `PROPOSITIONS_OK 1`.

## Restrictions rencontrées (signalées sans contournement)

- `git -c remote.origin.promisor=false show --stat c25e1d5` : `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403` / `fatal: could not fetch 68e0d5539749627f6b76564e4e87ca43034d9112 from promisor remote` (objet du commit parent absent localement, réseau bloqué). Non contourné ; l'arbre complet de `c25e1d5` (616/616 blobs) étant présent localement, `git archive` avec `GIT_NO_LAZY_FETCH=1` a extrait le code exact hors ligne.
- `Get-CimInstance Win32_Processor` / `Win32_VideoController` : `Microsoft.Management.Infrastructure.CimException` (« Für den Client war kein Zugriff auf eine CIM-Ressource verfügbar »). Non contourné ; les caractéristiques matérielles exactes ont été relevées directement par Godot (`OS.get_processor_name()`, `RenderingServer.get_video_adapter_name()`, etc.).

## Limites

- Sur Intel Core i5-1334U + Iris Xe (enveloppe thermique partagée), la proximité du seuil d'instabilité physique (`~11 ms/tick` sur `16,67 ms`) amplifie les petites variations de fréquence CPU (`44,8 ms` à `58,6 ms` sur la même vue). Les conclusions s'appuient donc sur le coût par tick et sur des mesures croisées entre trois lots.
- Mesures réalisées sur la vue fixe `rue de jour` (`VUES[0]`) et sur une seule machine Windows 1080p.
- L'essai `lot2 / 29` (`collision_mask = 0`) a fait tomber les personnages sous le sol par gravité : seul son coût par tick de `move_and_slide()` est exploité, et la fin de `lot2` (`30–31`) est écartée au profit de `lot3`.

## Prochain pas

1. Relecture indépendante de `T-157` (`docs/PROFILAGE_AKWA.md`) avant validation.
2. Traiter en priorité la proposition `coordination/propositions.json` (sortir `update_hud()` de `_physics_process`, ne plus animer les silhouettes masquées, mettre en cache les indices de *blend shapes*), puis traiter le second goulot GPU en qualité basse (`T-159` : MSAA 2×, résolution interne, ombres).

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (conformément à la méthode commune ; `claude-code` et `codex` ont déjà contribué sur `T-157`).

## 2027-01-02 04:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 31 min, code de fin : 0
- Tache : realiser T-223
- Fichiers : 30

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-223 · Alléger la ville et le décor d'Akwa` (déjà réservée à `antigravity`, priorité 0, domaine `rendu`, fichiers réservés `docs/ALLEGEMENT_VILLE.md` et `tools/allegement_ville/`).
- **Situation au départ** : la reprise mentionnait les commits `23dd6975` (`codex`) et `97929a60` (`claude`), dont les blobs ne sont pas en cache dans ce clone partiel hors ligne, et le blocage précédent indiquait un échec d'import Godot et une intégration hors fichiers réservés. Disposant ici de Godot 4.8 avec rendu matériel Vulkan Forward+ (`Intel(R) Iris(R) Xe Graphics`) et d'un cache `.godot` déjà importé dans `prototypes/ville_3d`, tout ce qui est réalisable dans le périmètre réservé a été accompli de bout en bout, puis la tâche est rendue en `bloque` uniquement pour l'intégration dans les fichiers du jeu hors réservation (`city.gd`, `architecture/architecture.gd`, `rendu.gd`, après fusion de `T-128` et `T-194`).

## Ce qui a changé

Uniquement dans les fichiers réservés de `T-223` + `coordination/propositions.json` (aucun fichier du jeu ni `.github/` modifié) :

- `tools/allegement_ville/mesurer.gd` : banc `SceneTree` Godot 4.8 complet mesurant en rendu matériel Vulkan Forward+ (`1280 × 720`, qualités Basse et Moyenne, jour `10 h 00` et nuit `21 h 00`) :
  - l'inventaire géométrique par groupe (`facades`, `sol`, `etals`, `arbres`, `cables`, `pietons`, `vehicules`) ;
  - l'ablation GPU un groupe à la fois (y compris `sans_ombres`, `decor_seul`, `decor_seul_sans_ombres`) ;
  - quatre passes d'allègement du décor exécutées en mémoire sur `main.tscn` sans modifier le jeu :
    1. `opt1_ombres_decor` : coupure des ombres inutiles (`23` lots sol plat / ampoules / arrière-plan, `44` segments câbles fins et grilles plates, `12` palmiers d'arrière-plan à `|z| >= 80 m`) ;
    2. `opt2_fusion_lots_city` : fusion de `10` lots `MultiMeshInstance3D` redondants (usure bitume `3 → 1`, sable `3 → 1`, arrière-plan `7 → 1`) ;
    3. `opt3_facades_et_ombres` : fusion des 13 surfaces unies non texturées des 18 immeubles en 3 surfaces colorées par sommet en sRGB (`362 → 218` surfaces couleur) + remplacement des `372` passes d'ombre des façades par `18` maillages locaux `SHADOWS_ONLY` (1 par immeuble, conservant le *frustum culling*, `372 → 18`, `-95,2 %`) + `17` enseignes `Label3D` hors ombres ;
    4. `opt4_arbres_multimesh` : regroupement des 25 arbres/palmiers en `6` `MultiMeshInstance3D` par espèce et statut d'ombre (`50 → 12` surfaces couleur, `50 → 8` surfaces d'ombre, `477 280 → 295 264` triangles d'ombre).
  - mesures et captures PNG avant/après aux mêmes places (3 vues principales × 2 qualités + témoins inchangés + parcours de 20 vues trottoir).
- `tools/allegement_ville/verifier.py` et `tools/allegement_ville/test_allegement_ville.py` : validation automatique de `mesures.json` (GPU réel, réduction des appels et surfaces d'ombre, parcours 20 vues), mesure pixel à pixel (`MAE`, `RMSE`, `PSNR`, `% > 15/255`) avec comparaison aux témoins inchangés, génération des 6 planches comparatives `planche_*.jpg` (Avant | Après | Écart ×8) et 3 tests unitaires Python.
- `tools/allegement_ville/mesures.json`, `verification.json`, 14 captures PNG (`avant_*`, `apres_*`, `temoin_*`), 6 planches comparatives JPEG, `.gdignore`, `.gitignore`, `__init__.py`.
- `docs/ALLEGEMENT_VILLE.md` : rapport complet (inventaire par groupe, tableaux d'ablation jour/nuit Basse et Moyenne, impact incrémental des 4 passes, résultats avant/après sur les 3 vues principales et le parcours de 20 vues, contrôle de fidélité visuelle avec planches, commandes de reproduction, plan d'intégration précis dans `city.gd`/`architecture.gd`/`rendu.gd` après `T-128`, et limites).
- `coordination/propositions.json` : 1 proposition ciblée pour un défaut réel découvert pendant les captures (surexposition croissante SDFGI en qualité Moyenne sur Intel Iris Xe dans `prototypes/ville_3d/rendu.gd`, `MAE = 9,86/255` en 8 images sur scène fixe).

## Tests et mesures lancés (résultats réels)

1. **Contrôle syntaxique Godot 4.8** (`& $env:GODOT --headless --check-only --path prototypes/ville_3d --script tools/allegement_ville/mesurer.gd`) :
   - **Résultat** : code `0`, 0 erreur. *(Note : `gd_check.py` exige un fichier sous `prototypes/ville_3d/` et a levé `ValueError` sur le chemin `tools/allegement_ville/mesurer.gd` ; la vérification moteur réelle a donc été faite par Godot 4.8 `--check-only` puis exécution complète.)*
2. **Campagne Godot 4.8 Vulkan Forward+ (`Intel(R) Iris(R) Xe Graphics`, `1280 × 720`, `106,6 s`)** :
   - **Résultat** : code `0`, 0 `SCRIPT ERROR`.
   - **Décor (inventaire)** : surfaces couleur `467 → 276` (`-40,9 %`), surfaces d'ombre `450 → 41` (`-90,9 %`), triangles d'ombre `614 826 → 416 472` (`-32,3 %`).
   - **Décor seul (`trottoir_droit_jour`)** : Basse `651 → 350` appels (`-46,2 %`), `583 330 → 358 216` tris (`-38,6 %`), `rsCPU 3,68 → 2,48 ms` (`-32,6 %`) ; Moyenne `1 029 → 406` appels (`-60,5 %`), `948 912 → 569 116` tris (`-40,0 %`), `rsCPU 4,34 → 3,80 ms`.
   - **Parcours 20 vues trottoir (scène complète)** : Basse `2 707,2 → 2 350,4` appels (`-13,2 %`), `1 298 838 → 1 108 878` tris (`-14,6 %`), `rsCPU 12,94 → 9,88 ms` (`-23,6 %`), `GPU 28,20 → 26,40 ms` ; Moyenne `4 018,4 → 3 312,4` appels (`-17,6 %`), `2 090 816 → 1 755 873` tris (`-16,0 %`), `rsCPU 12,82 → 12,14 ms`.
3. **Validation automatique et fidélité visuelle** (`python tools/allegement_ville/verifier.py`) :
   - **Résultat** : code `0`, `ok = true`, `0` erreur.
   - **Fidélité Basse** : témoin inchangé `MAE 1,27/255` (`PSNR 39,66 dB`) ; `trottoir_droit_jour` `MAE 1,80/255` (`PSNR 35,85 dB`) ; `trottoir_droit_nuit` `MAE 1,67/255` (`PSNR 34,36 dB`) ; `trottoir_gauche_jour` `MAE 3,73/255` (`PSNR 30,04 dB`). Planches inspectées visuellement : aucune perte visible.
   - **Fidélité Moyenne** : témoin inchangé `MAE 9,86/255` (`PSNR 25,16 dB`), mettant en évidence la dérive temporelle SDFGI sur Intel Iris Xe (`MAE 12,34–23,42/255` sur les paires).
4. **Tests unitaires de l'outil** (`python -m unittest tools/allegement_ville/test_allegement_ville.py -v`) : **3/3 réussis** (`0,323 s`), code `0`.
5. **Suites du dépôt** :
   - `python -m unittest discover -s tests -v` : **66/66 réussis** (`1,142 s`), code `0`.
   - `python -m tools.akwa` : **5 missions validées**, code `0`.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis** (`582 ms`), code `0`.

## Restrictions et blocages rencontrés (sans contournement)

1. **Objets Git absents du clone partiel hors ligne** (`git show --stat 23dd6975...` / `97929a60`) :
   - Action : lecture des blobs `docs/ALLEGEMENT_VILLE.md` et `tools/allegement_ville/*` des commits `23dd6975` et `97929a60`.
   - Message exact : `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy` / `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403` / `fatal: could not fetch e00080f80d3341f3d97654261c9a5291b2001cc3 from promisor remote`.
   - Non contourné ; le banc et les mesures ont été reconstruits et exécutés intégralement sur les fichiers locaux de la branche.
2. **Intégration dans le jeu hors fichiers réservés de `T-223`** :
   - Les fichiers réservés se limitent à `docs/ALLEGEMENT_VILLE.md` et `tools/allegement_ville/`. Modifier `prototypes/ville_3d/city.gd`, `prototypes/ville_3d/architecture/architecture.gd` ou `prototypes/ville_3d/rendu.gd` est interdit hors réservation, et `T-128` (architecture/commerce intérieur) ainsi que `T-194` (étals) sont encore `EN_REVUE` hors de cette branche.

## Limites

- La suite complète Godot de `scripts/verifier-ville.sh` n'a pas été relancée car aucun fichier de `prototypes/ville_3d/` n'a été modifié.
- Le groupe `étals` vaut `0` sur cette branche avant fusion de `T-194` ; `mesurer.gd` est prêt à le mesurer automatiquement dès la fusion.
- Un essai initial de `mesurer.gd` avec `SurfaceTool.index()` a atteint la limite de 3 minutes et a été interrompu ; la suppression de `.index()` a ramené l'exécution complète à `106,6 s`.

## Prochain pas

1. Relire le banc, les captures et le rapport `docs/ALLEGEMENT_VILLE.md`.
2. Après fusion de `T-128` (et idéalement `T-194`), élargir la réservation de `T-223` (ou ouvrir la phase d'intégration) à `prototypes/ville_3d/city.gd`, `prototypes/ville_3d/architecture/architecture.gd` et `prototypes/ville_3d/rendu.gd`, appliquer les 4 passes décrites en § 8 de `docs/ALLEGEMENT_VILLE.md`, relancer `mesurer.gd` + `verifier.py` avec les étals présents et exécuter la suite complète `scripts/verifier-ville.sh`.

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (conformément à la méthode commune ; `claude`, `claude-code` et `codex` ont déjà contribué sur `T-223`).

## 2027-01-02 05:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 7 min, code de fin : 0
- Tache : realiser T-176
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-176 · Mesurer la fluidité avant et après l'allègement des personnages` (déjà réservée à `antigravity`, priorité 0, domaine `tests`, seul fichier réservé `docs/MESURES_ALLEGEMENT.md`).
- **Critères de fin** : sur l'ordinateur de Merveil, comparer `cd26ffb` (PR #45) et `c18e2ba` (PR #46) avec `mesurer_fluidite.gd` de la PR #30 (`c25e1d5`), en `1920 × 1080`, qualités basse et moyenne, rue de jour et pluie de nuit, et publier images par seconde, pire image et appels de dessin dans un tableau.
- **Évolution constatée** : le blocage précédent (`codex`, `accès au chemin de Godot refusé par Windows`) est **levé** sur ce poste — Godot 4.8 tourne directement en rendu matériel Vulkan Forward+ `1920 × 1080` sur `Intel(R) Iris(R) Xe Graphics` et `c25e1d5:prototypes/ville_3d/mesurer_fluidite.gd` est présent localement. En revanche, un **blocage Git hors ligne** empêche d'extraire `cd26ffb` et `c18e2ba` dans ce clone partiel.

## Ce qui a changé

Uniquement le fichier réservé de `T-176` (aucun code du jeu, aucun fichier réservé par un autre agent ni `.github/` modifié) :

- `docs/MESURES_ALLEGEMENT.md` :
  - État clairement marqué **BLOQUÉ** (aucune mesure GPU inventée ni extrapolée).
  - Environnement matériel et logiciel vérifié en direct sous Godot 4.8 (`4.8.stable.official.6b1d9928d`, Vulkan 1.4.323 Forward+, `Intel(R) Iris(R) Xe Graphics`, `13th Gen Intel(R) Core(TM) i5-1334U`, fenêtre `(1920, 1080)`).
  - Diagnostic exact du blocage : inventaire exhaustif des **13 blobs Git uniques manquants** (`11` dans `cd26ffb`, `6` dans `c18e2ba`, dont `4` communs), plus `25c89cb:docs/MESURES_ALLEGEMENT.md` (`16e5be6d...`) et vérification des têtes de branches ultérieures (`3adc1e31` et `17bb2e33`, également incomplètes).
  - Vérification de compatibilité entre `c25e1d5:mesurer_fluidite.gd` et `rendu.gd` / `main.tscn` de `cd26ffb` et `c18e2ba`, ainsi que l'inventaire local exact des apports de `c18e2ba` (`63` fichiers / `7,37 Mio` dans `modeles/silhouettes/`, `distance_figure = 10,0 m`, `CADENCES`, ombres `SANS_OMBRE`).
  - Tableau comparatif des 8 mesures prêt à remplir et protocole PowerShell complet (préchargement des blobs côté hôte, extraction isolée, import, exécution `--resolution 1920x1080 --script res://mesurer_fluidite.gd --quit-after 3000 -- --verify --qualites=0,1 --attente=60 --images=120` et `--postes`).

## Blocages et restrictions rencontrés (sans contournement)

Le dépôt local est un clone partiel (`remote.origin.promisor=true`, `remote.origin.partialclonefilter=blob:none`) exécuté hors réseau. Toute tentative de lecture des blobs absents de `cd26ffb`, `c18e2ba` et `25c89cb` échoue sans contournement possible :

1. **Lecture de `cd26ffb:prototypes/ville_3d/world.gd` (`git show cd26ffb:prototypes/ville_3d/world.gd`)** :
   - Code retour : `128`
   - Message exact :
     `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy`
     `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403`
     `fatal: could not fetch 893d00123a32eaaa37d008f1fb1df67ee2e767f0 from promisor remote`
   - Au total, **11 blobs sur 703** manquent dans `cd26ffb` (`world.gd`, `pedestrians.gd`, `personnage_realiste.gd`, `player.gd`, `apparence/matieres.gd`, `reglages/apparence.gd`, `residents/patrol.gd`, `residents/street_cast.gd`, `residents/test_rue.gd`, `test_realisme.gd`, `docs/APPARENCE_PERSONNAGES.md`).
2. **Lecture de `c18e2ba:prototypes/ville_3d/world.gd` (`git show c18e2ba:prototypes/ville_3d/world.gd`)** :
   - Code retour : `128`
   - Message exact :
     `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy`
     `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403`
     `fatal: could not fetch 7f30cd2d89aae8bf8a9a194329ed156bae1520f4 from promisor remote`
   - Au total, **6 blobs sur 768** manquent dans `c18e2ba` (`world.gd`, `config_editor.gd`, `pedestrians.gd`, `residents/patrol.gd`, `residents/street_cast.gd`, `residents/test_rue.gd`).
3. **Lecture du fichier de reprise `25c89cb:docs/MESURES_ALLEGEMENT.md` (`git show 25c89cbdf284d6a7ce9ce70186ee9c6af1f17721:docs/MESURES_ALLEGEMENT.md`)** :
   - Code retour : `128`
   - Message exact :
     `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy`
     `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403`
     `fatal: could not fetch 16e5be6dd1f8684f158338cdb1d87fa24a704dea from promisor remote`

Note bac à sable secondaire (non bloquante) : Godot 4.8 signale `ERROR: Failed to open log file for writing: user://logs/godot.log` et `ERROR: Can't create shader cache folder, no shader caching will happen: user://` hors dossier, sans empêcher le rendu Vulkan Forward+ 1920 × 1080.

## Tests et vérifications lancés (résultats réels)

1. **Version Godot 4.8** (`& $env:GODOT --version`) :
   - **Résultat** : `4.8.stable.official.6b1d9928d`, code retour `0`.
2. **Sonde GPU matérielle 1920 × 1080 Godot 4.8** (`& $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script <scratch>/probe_gpu.gd --quit-after 300`) :
   - **Résultat** : code retour `0`, durée `29 s` (`GODOT_VERSION=4.8-stable (official)`, `ADAPTER=Intel(R) Iris(R) Xe Graphics`, `ADAPTER_TYPE=1`, `RENDER_METHOD=forward_plus`, `ROOT_SIZE=(1920, 1080)`, `CPU=13th Gen Intel(R) Core(TM) i5-1334U`, `Vulkan 1.4.323 - Forward+`).
3. **Inventaire local des objets Git (`GIT_NO_LAZY_FETCH=1`)** :
   - **Résultat** : `c25e1d5` = `616/616` présents (`0` manquant), `cd26ffb` = `692/703` (`11` manquants), `c18e2ba` = `762/768` (`6` manquants), `25c89cb` = `583/609` (`26` manquants dont `docs/MESURES_ALLEGEMENT.md`), `origin/claude/nattes-balancement` (`3adc1e31`) = `773/783` (`10` manquants), `origin/claude/allegement-personnages` (`17bb2e33`) = `844/848` (`4` manquants).
4. **Suite Python du dépôt** (`python -m unittest discover -s tests -v`) :
   - **Résultat** : **66/66 réussis** en `1,200 s`, code retour `0`.

## Limites

- Aucune des 8 mesures de fluidité (`cd26ffb` vs `c18e2ba`, `1920 × 1080`, Basse et Moyenne, `rue de jour` et `pluie de nuit`) n'a pu être exécutée en l'absence des 13 blobs GDScript manquants.
- La suite complète Godot de `scripts/verifier-ville.sh` n'a pas été relancée car aucun fichier de code ou de scène du jeu n'a été modifié.

## Prochain pas

1. Côté hôte (avec accès réseau Git avant le passage agent, ou sur un clone complet Windows de Merveil), précharger tous les blobs des arbres `cd26ffb` et `c18e2ba` (`foreach ($c in @("cd26ffb","c18e2ba")) { git ls-tree -r --object-only $c | git cat-file --batch-check | Out-Null }`), afin de ramener les blobs manquants à `0`.
2. Relancer `T-176` sur ce poste (où Godot 4.8 Vulkan Forward+ 1920 × 1080 fonctionne déjà) en suivant la section 6 de `docs/MESURES_ALLEGEMENT.md`, compléter les 8 mesures et les écarts, puis marquer la tâche `termine`.

## Relecture demandée

Relecture / coordination demandée à **chatgpt** (selon la méthode commune) afin de décider du préchargement des 13 blobs sur le poste hôte avant la reprise de `T-176`.

## 2027-01-02 06:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 8 min, code de fin : 0
- Tache : realiser T-224
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-224 · Version d'essai réunie avec tous les lots en attente` (déjà réservée à `antigravity`, priorité 0, domaine `tests`, seul fichier réservé `docs/VERSION_ESSAI.md`).
- **Contexte** : lever le refus de relecture de `codex` (`.agent/avis/T-224-codex.md`, commit `63ef5001` sur `6d1f30d5`) qui demande de réunir les PR #18 et #34 (Bépanda) sur `claude/version-essai` (ou documenter une exclusion validée), préciser le statut de la PR #9, vérifier le chargement de Bépanda, consigner les conflits, relancer la suite complète et préciser l'état du fichier Windows non officiel.
- **Évolution matérielle constatée** : contrairement au poste précédent de `codex`, Godot 4.8 est présent et exécutable ici (`4.8.stable.official.6b1d9928d`). En revanche, deux blocages structurels empêchent toujours de réaliser la réunion de Bépanda et d'exécuter la suite sur `claude/version-essai`.

## Ce qui a changé

Uniquement dans le fichier réservé `docs/VERSION_ESSAI.md` (aucun code du jeu, aucun fichier réservé par un autre agent ni `.github/` modifié) :

- `docs/VERSION_ESSAI.md` : fiche de reprise honnête marquée **BLOQUÉ**, documentant :
  1. Les deux blocages réels (périmètre branche/réservation/fusions interdites + clone partiel Git hors ligne avec décompte exact des blobs manquants).
  2. L'inventaire vérifié des **30 PR** réunies dans `6d1f30d5` et leur évolution au `2027-01-02` (`#7` et `#48` intégrées dans `developpement/regles-missions` ; `#43`, `#44`, `#53`, `#57`, `#60`, `#66` ayant avancé depuis le `2026-12-27`).
  3. L'analyse exacte de **Bépanda (#18 + #34)** : filiation vérifiée (`7601c6dd` ⊂ `298a56b1`, base commune `06297822`), absence d'exclusion validée, et tableau complet des **8 fichiers en chevauchement** (`architecture.gd`, `monde_interface.gd`, `reglages/registre.gd`, `residents/street_cast.gd`, `world.gd`, `ressources/README.md`, `ressources/registre.json`, `scripts/verifier-ville.sh`) avec empreintes de blobs et points d'attention de fusion.
  4. Le statut précis de la **PR #9** (`T-009 | VALIDEE`, branche `origin/claude/project-thread-c84qu9` @ `aa1afc56`, commit propre `ad3850c8`, absente des PR ouvertes de `.agent/github.md` et absente de `developpement/regles-missions`, surface de 3 fichiers dont 2 en chevauchement avec `6d1f30d5`).
  5. L'état réel de préparation du **fichier Windows non officiel** (`T-102` / PR #26 `fdaac181` déjà dans `6d1f30d5` en `1e91da9`, mais aucun `.exe` ni artefact construit, `export_templates/` local vide, blobs `export_presets.cfg` et `construire-windows.sh` absents hors ligne).
  6. Le protocole complet de reprise étape par étape sur `claude/version-essai` depuis un clone complet.

## Blocages et restrictions rencontrés (sans contournement)

1. **Consigne de passage et périmètre réservé** :
   - Action impossible : réunir les PR #18 et #34 (et le cas échéant #9) sur la branche d'essai `claude/version-essai`.
   - Raison exacte : ce passage tourne sur `antigravity/propositions`, seul `docs/VERSION_ESSAI.md` est réservé, les commits/push/fusions sont interdits par `.agent/consigne.md`, et les fichiers de Bépanda (`prototypes/ville_3d/quartiers/`, `prototypes/ville_3d/architecture/`, `prototypes/ville_3d/reglages/bepanda.gd`, `docs/QUARTIER_BEPANDA.md`) sont réservés par `T-018` (`EN_REVUE | claude`).
2. **Blobs Git absents du clone partiel hors ligne (`remote.origin.promisor=true`, `blob:none`)** :
   - Action : lecture de `6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39:docs/VERSION_ESSAI.md` (`git show 6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39:docs/VERSION_ESSAI.md`).
   - Code retour : `128`.
   - Message exact :
     `remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy`
     `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403`
     `fatal: could not fetch 3cb7ac6b206c1119cbb3dd8708ba27413ce1704c from promisor remote`
   - Inventaire local vérifié (`GIT_NO_LAZY_FETCH=1`) : `6d1f30d5` manque **459 / 1 246** blobs (dont `docs/VERSION_ESSAI.md`, les 5 captures JPEG, `export_presets.cfg`, `scripts/construire-windows.sh` et les 8 fichiers en chevauchement) ; la reprise `c5dc1b9e` manque **57 / 641** blobs (dont `docs/VERSION_ESSAI.md` `e1ea2947`) ; PR #18 (`7601c6dd`) manque **11 / 746** blobs ; PR #34 (`298a56b1`) manque **11 / 748** blobs ; PR #9 (`aa1afc56`) manque **3 / 3** blobs modifiés.

## Tests et vérifications lancés (résultats réels)

1. `& $env:GODOT --version` : **`4.8.stable.official.6b1d9928d`**, code retour `0`.
2. `python -m unittest discover -s tests -v` : **66/66 réussis** en `1,076 s`, code retour `0`.
3. `python -m tools.akwa` : **5 missions validées** (`atelier_exposition, repas_voisins, entretien_proche, objet_egare, akwa_devant`), code retour `0`.
4. Contrôles Git en lecture seule (`GIT_NO_LAZY_FETCH=1`) : vérification de la base commune (`06297822`), de la filiation `#18 ⊂ #34`, de l'historique des 30 PR dans `6d1f30d5`, de la dérive des 6 PR actualisées (`#43`, `#44`, `#53`, `#57`, `#60`, `#66`), des 8 fichiers en chevauchement et du statut exact de `#9` (`aa1afc56` / `ad3850c8`).

## Limites

- La suite complète Godot (`scripts/verifier-ville.sh`) et `test_quartier.gd` n'ont pas pu être lancés sur `claude/version-essai` + Bépanda (branches non réunies et 459 + 11 blobs absents localement). Aucun fichier de code Godot n'a été modifié sur `antigravity/propositions`.
- Le texte intégral des deux versions antérieures de `docs/VERSION_ESSAI.md` (`3cb7ac6b` sur `6d1f30d5` et `e1ea2947` sur `c5dc1b9e`) n'a pas pu être lu localement ; seul le résumé issu de `.agent/avis/T-224-codex.md` et des métadonnées Git locales a été exploité.

## Prochain pas

1. Décider (ChatGPT / coordination) soit d'ouvrir un passage dédié directement sur `claude/version-essai` dans un clone complet (tous blobs préchargés, autorisation de fusion locale sur cette branche d'essai) pour réunir #18 + #34 (et trancher #9 ainsi que les 6 PR actualisées), lancer `test_quartier.gd` + `scripts/verifier-ville.sh` puis lancer le workflow Windows non officiel ; soit de consigner une exclusion validée de Bépanda et #9 pour la date de référence `2026-12-28` si `6d1f30d5` est conservé tel quel.
2. En attendant cette décision ou un environnement autorisé sur `claude/version-essai`, `T-224` est rendue en `bloque` afin qu'un autre lot réalisable soit attribué au passage suivant.

## Relecture demandée

Relecture et décision de coordination demandées à **chatgpt** (conformément à la méthode commune ; `claude`, `claude-code`, `codex` et `antigravity` ont déjà contribué ou été écartés sur `T-224`).

## 2027-01-02 07:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 7 min, code de fin : 0
- Tache : realiser T-200
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-200 · Véhicules fidèles à ceux qui roulent à Douala` (déjà réservée à `antigravity`, priorité 1, domaine `vehicules`).
- **Contexte** : lever le refus de relecture de Codex (`.agent/avis/T-200-codex.md` sur `bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943`, PR #59) après la reprise Codex (`2e8eebbd8a1486a3e4fe333ec7466e90189b523c`, 47 commits), transférée le `2026-12-30` pour le motif : *« références photographiques individuelles absentes, recherche en réseau interdite ici, relais à ChatGPT »*.
- **Diagnostic** : la tâche est **bloquée** sur ce poste pour deux raisons indépendantes et non contournables (interdiction réseau empêchant de réunir les clichés individuels datés et sous licence notée + clone Git partiel hors ligne sans les blobs de `bfedfbf` ni de `2e8eebb`, sur une branche `antigravity/propositions` antérieure à `T-155`).

## Ce qui a changé

Uniquement le fichier documentaire réservé `docs/VEHICULES_CAMEROUN.md` (aucun code du jeu, aucun modèle 3D, aucun fichier réservé par un autre agent ni `.github/` modifié) :

- `docs/VEHICULES_CAMEROUN.md` : fiche de relais **BLOQUÉ** vers **ChatGPT** (qui ne remplace pas les versions existantes sur `bfedfbf` ni `2e8eebb`), contenant :
  1. Le constat vérifié des deux blocages et l'absence de toute référence photographique individuelle de véhicules de Douala dans les fichiers locaux (`docs/*.md`, `ressources/registre.json`, `prototypes/ville_3d/modeles/LICENCES.md`).
  2. La cartographie complète des 40 caractères SHA de toutes les branches concernées (`b1a1b6d6`, `b956658a`, `ece8d4b8`, `bfedfbf1`, `7fac51b8` / `T-219`, `876cd258` / `T-222`, `2e8eebbd` / 47 commits Codex, `8448e231`, `14afe879`) et la divergence constatée entre `bfedfbf` et `2e8eebb` (ancêtre commun `6b976100`, PR #4).
  3. L'inventaire exact des blobs manquants hors ligne (`32/761` dans `bfedfbf` dont `31/33` fichiers du diff PR #59 ; `189/769` dans `2e8eebb` dont `84/94` fichiers réservés `T-200`, y compris `car.glb`, `car_loin.glb`, `vehicules_loin/minibus.gd`, 12 outils `tools/vehicules/*` et 66 captures JPEG).
  4. Le rapprochement des 3 points de `.agent/avis/T-200-codex.md` face au travail déjà réalisé sur `bfedfbf`, `7fac51b`, `876cd25` et `2e8eebb`.
  5. Les comptages glTF de référence vérifiés localement sur la base `b956658` (`PR #48` / `T-155`, `754/754` objets présents : `taxi` 253 184 tris, `berline` 250 066 tris, `moto_taxi` 67 066 tris, `camion` 284 260 tris, `tout_terrain` 271 716 tris, `velo` 17 500 tris).
  6. La grille prête à remplir par ChatGPT pour les 7 silhouettes (`taxi`, `berline`, `citadine`, `monospace`, `moto_taxi_125`, `moto_route_125`, `car`) et le protocole de reprise sur clone complet.

## Blocages et restrictions rencontrés (sans contournement)

1. **Accès réseau interdit par la consigne et absence de clichés individuels en local** :
   - Action impossible : rechercher et vérifier les URL individuelles, auteurs, dates et licences de photographies réelles de véhicules à Douala pour les 7 silhouettes (point 2 de `.agent/avis/T-200-codex.md`).
   - Restriction exacte : consigne de passage `.agent/consigne.md` (*« N'installe rien, n'utilise pas le réseau, ne cherche aucun identifiant »* ; *« N'invente jamais un résultat »*) et `.agent/methode.md` (*« ChatGPT fait la recherche sur Douala et la note dans le suivi du lot. »*). Même motif que le transfert Codex du `2026-12-30`.
2. **Blobs Git absents du clone partiel hors ligne (`remote.origin.promisor=true`, `remote.origin.partialclonefilter=blob:none`)** :
   - Action : lecture de `bfedfbf:docs/VEHICULES_CAMEROUN.md` et `2e8eebb:docs/VEHICULES_CAMEROUN.md` hors réseau (`GIT_NO_LAZY_FETCH=1`, `git show ...`).
   - Code retour : `128`.
   - Messages exacts :
     - `fatal: bad object bfedfbf:docs/VEHICULES_CAMEROUN.md` (blob `fddf9eb5f9` = `missing` via `git cat-file --batch-check`) ;
     - `fatal: bad object 2e8eebb:docs/VEHICULES_CAMEROUN.md` (blob `c5c90c0c18` = `missing` via `git cat-file --batch-check`).
   - Au total : `32/761` blobs manquants dans `bfedfbf` (`31/33` fichiers du diff PR #59), `189/769` dans `2e8eebb` (`84/94` fichiers réservés `T-200`), `54/781` dans `7fac51b` (`T-219`), `63/783` dans `876cd25` (`T-222`), `4/615` dans `8448e23` (`T-120`), `1/2` dans `14afe87` (`veille-douala`).
3. **Branche locale `antigravity/propositions` (`b1a1b6d6`) antérieure à `T-155`** :
   - `prototypes/ville_3d/vehicules_loin/`, `test_vehicules_loin.gd`, `gabarits.gd`, `reglages/modeles_vehicules.gd` et `tools/vehicules/` sont absents du dossier de travail actuel, et Blender n'est pas installé sur le poste (`Get-Command blender` sans résultat).

## Tests et vérifications lancés (résultats réels)

1. `python -m unittest discover -s tests -v` : **66/66 réussis** en `1,047 s`, code retour `0`.
2. `python -m tools.akwa` : **5 missions validées** (`atelier_exposition, repas_voisins, entretien_proche, objet_egare, akwa_devant`), code retour `0`.
3. `& $env:GODOT --version` : **`4.8.stable.official.6b1d9928d`**, code retour `0`.
4. Audit Git hors ligne (`GIT_NO_LAZY_FETCH=1`, `scratch/audit_t200.py`) : vérification des 11 SHAs complets, inventaire des 47 commits Codex sur `2e8eebb`, décompte exact des blobs présents/manquants sur toutes les branches `T-200` et comptage glTF direct des 6 GLB de la base `b956658`.
5. Recherche locale dans `docs/*.md`, `ressources/*.json`, `prototypes/ville_3d/modeles/LICENCES.md` : confirmation de l'absence de clichés individuels datés/licenciés pour les véhicules de Douala.
6. Tests Godot (`scripts/verifier-ville.sh`, `test_vehicules_loin.gd`, mesures comparatives `ece8d4b` vs `bfedfbf`/`2e8eebb`) : **non exécutés** car aucun code GDScript/scène n'a été modifié et les modèles/scripts de `bfedfbf` et `2e8eebb` sont absents du clone partiel.

## Limites

- Aucun des trois points du refus Codex n'a pu être clos ici : le point 2 exige un accès web (ChatGPT), et les points 1 et 3 dépendent de la réconciliation des blobs absents de `bfedfbf` (PR #59), `7fac51b` (`T-219`), `876cd25` (`T-222`) et `2e8eebb` (47 commits Codex).
- `T-200` est rendue avec `bloque` dans `.agent/etat.txt` afin qu'un lot réalisable hors ligne soit attribué au passage suivant et que `T-200` soit relayée à ChatGPT.

## Prochain pas

1. Confier à **ChatGPT** (en ligne) la recherche et la consignation des références photographiques individuelles datées et sous licence vérifiée pour les 7 silhouettes (grille en § 5 de `docs/VEHICULES_CAMEROUN.md`), ainsi que la décision de découpage/réconciliation entre PR #59 (`bfedfbf`), PR #62 (`7fac51b` / `T-219`), PR #64 (`876cd25` / `T-222`) et la reprise Codex (`2e8eebb`).
2. Sur un clone complet disposant de tous les blobs de `bfedfbf` et `2e8eebb`, réunir les apports sur une branche issue de `developpement/regles-missions` (`b956658`), intégrer le tableau photo validé et relancer le comparatif appels/triangles + `scripts/verifier-ville.sh`.

## Relecture demandée

Relais et relecture demandés à **chatgpt** (conformément à `.agent/methode.md` et au transfert Codex du `2026-12-30` ; `claude` est en pause et `codex` est écarté sur `T-200`).

## 2027-01-02 08:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 22 min, code de fin : 0
- Tache : realiser T-125
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-125 · Remplacer l'illustration akwa.png de provenance inconnue` (déjà réservée à `antigravity`, priorité 1, domaine `rendu`, seul fichier réservé `prototypes/akwa/preview/akwa.png`).
- **Critères de fin** : *« Image originale rendue avec le kit du projet, captures de docs/visuels refaites, tests réussis »*.
- **Évolution par rapport aux passages précédents (`claude-code` et `codex`)** : le blocage d'accès à Godot avec affichage est **levé** sur ce poste — Godot `4.8.stable.official.6b1d9928d` tourne ici en rendu matériel Vulkan Forward+ sur `Intel(R) Iris(R) Xe Graphics`. En revanche, la réservation de `T-125` ne couvre toujours que `prototypes/akwa/preview/akwa.png`, ce qui interdit de modifier `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg` dans ce passage.
- **Stratégie appliquée** : réaliser complètement la partie possible dans le fichier réservé (produire et contrôler la nouvelle illustration originale `prototypes/akwa/preview/akwa.png` avec le kit 3D du projet, alignée sur les coordonnées existantes de `prototypes/akwa/contenu/akwa.json` afin d'éviter toute modification de `akwa.json`), puis signaler précisément le blocage de réservation pour les deux captures `docs/visuels/`.

## Ce qui a changé

Uniquement le fichier réservé de `T-125` (aucun fichier de code du jeu, aucun fichier réservé par un autre agent, ni `docs/visuels/`, ni `akwa.json`, ni `.github/` n'ont été modifiés) :

- `prototypes/akwa/preview/akwa.png` (`1672 × 941`, `2 507 994` octets / `2,39 Mio`, remplace l'ancienne image de provenance non confirmée de `2 852 909` octets) :
  - Rendu original produit en direct sous **Godot 4.8.stable** (`Vulkan 1.4.323 - Forward+`, `Intel(R) Iris(R) Xe Graphics`, MSAA 4×, `CONTENT_SCALE_MODE_DISABLED`, résolution native `1672 × 941`) à partir exclusivement du kit 3D original de `prototypes/ville_3d/` :
    - architecture et végétation (`architecture/architecture.gd`, `immeuble_a_3t_r2.glb`, `immeuble_b_4t_r3.glb`, `immeuble_c_4t_r4_carrele.glb`, `commerce_galerie_ancien.glb`, `tour_bureaux_vitree.glb`, `caniveau_dalles.glb`, `palmier_a.glb`, `palmier_b.glb`, `manguier_a.glb`) ;
    - personnages articulés (`personnage_realiste.gd`, `passant_armand.glb` pour Samuel au portail, `idriss.glb`, `passante_estelle.glb`, `tchoumi_affaires.glb`, `ngo_vendeuse.glb`, `passant_joel.glb`, `barthelemy_taximan.glb`, `rodrigue_bendskineur.glb`, `eboa_notable.glb`) ;
    - véhicules (`vehicule_realiste.gd`, `taxi.glb`, `berline.glb`, `moto_taxi.glb`) ;
    - ciel et matières PBR (`shaders/ciel.gdshader`, `shaders/surface.gdshader`, `materiaux/*`).
  - **Alignement vérifié sur les 5 repères existants de `prototypes/akwa/contenu/akwa.json`** (contrôle géométrique `unproject_position()` + contrôle visuel avec pastilles `1..5` superposées dans `scratch/akwa_final_pins.png`) :
    1. `boutique` (`14,0 % ; 32,0 %`) : vitrine et enseigne **« TÉLÉPHONIE »** intégrées au rez-de-chaussée de l'immeuble à gauche, marches et rayonnages visibles derrière le vitrage.
    2. `portail` (`33,0 % ; 43,0 %`) : grille/portail noir en fer forgé, deux piliers coiffés de deux lampes rondes blanches (« deux boules blanches ») et Samuel en poste devant l'entrée.
    3. `tour` (`64,0 % ; 23,0 %`) : façade vitrée bleue de `tour_bureaux_vitree.glb` dépassant les balcons et palmiers, sommet dégagé sous le ciel (écart mesuré `0,0 %`).
    4. `taxi` (`77,6 % ; 43,5 %`) : taxi jaune `taxi.glb` s'éloignant sur l'avenue avec conducteur (écart mesuré `0,0 %`).
    5. `voiture` (`90,0 % ; 61,0 %`) : berline gris-beige `berline.glb` garée au premier plan droit en bordure de trottoir (écart mesuré `+2,3 % ; -0,1 %`, pastille centrée sur la carrosserie).
  - Grâce à cet alignement, **`prototypes/akwa/contenu/akwa.json` n'a pas besoin d'être modifié** ni ajouté à la réservation.

## Blocages et restrictions rencontrés (sans contournement)

1. **Captures `docs/visuels/` hors périmètre réservé** :
   - Action impossible dans ce passage : regénérer `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg` (seuls deux fichiers de `docs/visuels/` intégrant `akwa.png` ; les captures `docs/visuels/interface/*.jpg` utilisent le rendu 3D direct ou l'interface sans `akwa.png`).
   - Restriction exacte : la fiche de `T-125` ne réserve que `["prototypes/akwa/preview/akwa.png"]` et `.agent/consigne.md` impose *« Reste dans les fichiers reserves »* ainsi que *« N'écris `termine` que si le critère de fin est réellement rempli »*.
   - Constat local utile pour la reprise : Microsoft Edge (`C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`) et Google Chrome (`C:\Program Files\Google\Chrome\Application\chrome.exe`) sont tous deux présents sur ce poste Windows ; une fois la réservation élargie à `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg`, les deux captures pourront être refaites directement à partir de `Akwa.html` assemblé par `prototypes/akwa/preview/assembler.mjs`.

## Tests lancés et résultats réels

1. **Rendu GPU Godot 4.8 (`prototypes/akwa/preview/akwa.png`)** :
   - Commande : `& $env:GODOT --path prototypes/ville_3d --resolution 1672x941 --script <scratch>/rendre_akwa.gd --quit-after 300` (avec `APPDATA` redirigé vers `scratch/appdata`).
   - **Résultat** : code retour `0`, durée `22 s`, `Vulkan 1.4.323 - Forward+ - Intel(R) Iris(R) Xe Graphics`, sortie `1672 × 941`, `2 507 994` octets (`2,39 Mio`), `0` erreur de script. Contrôle visuel direct de `akwa.png` et de la planche à 5 pastilles (`scratch/akwa_final_pins.png`) confirmé.
2. **Suite Python complète** (`python -m unittest discover -s tests -v`) :
   - **Résultat** : **66/66 réussis** en `1,424 s`, code retour `0`.
3. **Validation Python de la mission Akwa** (`python -m tools.akwa`) :
   - **Résultat** : `Missions validées atelier_exposition, repas_voisins, entretien_proche, objet_egare, akwa_devant`, code retour `0`.
4. **Suite Node.js de la mission Akwa** (`node --test prototypes/akwa/tests/mission.test.js`) :
   - **Résultat** : **17/17 réussis**, `0` échec (`871,6 ms`), code retour `0`.
5. **Assemblage HTML autonome avec le nouvel `akwa.png`** (`node prototypes/akwa/preview/assembler.mjs <scratch>/Akwa.html`) :
   - **Résultat** : fichier `Akwa.html` généré (`3 369 068` octets), code retour `0`.
6. **Test Godot headless de la mission Akwa** (`& $env:GODOT --headless --path prototypes/akwa/essai-godot --script lecture.gd --quit-after 300`) :
   - **Résultat** : `OK • papier • Ticket de retouche • Béa` et `OK • image • Photo du portail • Lise`, code retour `0`.
7. **Test Godot headless d'interface** (`& $env:GODOT --headless --path prototypes/ville_3d --script interface/test_interface.gd --quit-after 300`) :
   - **Résultat** : **34 contrôles, 0 échec(s)**, code retour `0`.

## Limites

- Les deux captures `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg` n'ont pas encore été refaites car elles sont hors réservation de `T-125` ; la tâche est donc rendue avec `bloque` (et non `termine`).
- Les autres suites Godot de `scripts/verifier-ville.sh` (`verify.gd`, `test_traffic.gd`, etc.) n'ont pas été relancées car aucun script GDScript ni scène de `prototypes/ville_3d/` n'a été modifié.
- Les mentions documentaires évoquant l'ancienne provenance non confirmée de `akwa.png` (`docs/MODE_EMPLOI.md`, `prototypes/ville_3d/interface/README.md`) sont hors périmètre de `T-125` et restent intactes pour ne pas toucher aux fichiers non réservés.

## Prochain pas

1. Élargir la réservation de `T-125` via `tools.studio preciser` pour ajouter `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg` (aucun besoin d'ajouter `prototypes/akwa/contenu/akwa.json`, déjà aligné).
2. Refaire ces deux captures sur ce poste depuis `Akwa.html` assemblé (desktop `1280 × 720` pour `akwa-appel.jpg`, mobile portrait pour `akwa-reperes.jpg`), vérifier visuellement le rendu final et clore `T-125` en `termine`.

## Relecture demandée

Relecture et élargissement de la réservation demandés à **chatgpt** (conformément à la méthode commune ; `claude-code` et `codex` sont écartés sur `T-125` et `claude` est en pause).

## 2027-01-02 09:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 25 min, code de fin : 0
- Tache : realiser T-159
- Fichiers : 4

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-159 · Qualité basse par défaut sur carte graphique intégrée` (déjà réservée à `antigravity`, transférée depuis `claude-code` après `codex`).
- **Motif** : les commits précédents (`b6c5b5a` de `codex` et `9ffac93` de `claude-code`) n'avaient pas pu finaliser la validation complète sous Godot 4.8 (et leurs blobs ne sont pas présents dans ce clone partiel hors réseau). L'implémentation complète, la documentation, le test sans carte graphique, la validation sur vraie carte intégrée Intel Iris Xe et la suite complète `scripts/verifier-ville.sh` ont été exécutés dans ce passage en restant strictement dans les 3 fichiers réservés.

## Ce qui a changé

Uniquement les 3 fichiers réservés par `T-159` (+ `coordination/propositions.json` et fichiers de fin de passage `.agent/`) :

- `prototypes/ville_3d/reglages/rendu.gd` (créé) :
  - Script pur `extends RefCounted` (sans `Node3D`, sans `CLE`/`schema()` afin de ne pas dupliquer la page F2 « Graphismes »).
  - `est_carte_integree(type_carte, nom_carte, pilote_affichage)` : priorité au type matériel `RenderingDevice.DeviceType` (`DEVICE_TYPE_INTEGRATED_GPU` → intégrée ; `DISCRETE_GPU`, `VIRTUAL_GPU`, `CPU` → non intégrée ; `headless` → toujours non intégrée) ; en repli `DEVICE_TYPE_OTHER` (ex. OpenGL / Compatibility), filtrage logiciel puis cartes dédiées (`geforce`, `rtx`, `gtx`, `quadro`, `tesla`, `radeon rx`/`pro`, `arc a`/`b`), puis cartes intégrées connues (`iris`, `uhd graphics`, `hd graphics`, `intel arc graphics`, `radeon graphics`, `vega`, `610m..890m`, `apple m`, `adreno`, `mali`).
  - `carte_integree_active()`, `premier_lancement(chemin_config)`, `doit_appliquer_premier_lancement(mode_test, chemin_config)`, `qualite_depart(qualite_actuelle, est_premier_lancement, integree)` et `appliquer_premier_lancement(valeurs, est_premier_lancement, integree)`.
  - `verifier()` : suite autonome sans carte graphique ni écriture disque couvrant **37 contrôles** (tous les types `RenderingDevice`, mode `headless`, 7 noms intégrés et 9 noms dédiés/logiciels/vide en repli `OTHER`, premier lancement vs lancements suivants pour chaque choix F2 `0..3`, non-mutation des autres champs graphiques, présence de fichier et garde `--verify`).
- `prototypes/ville_3d/rendu.gd` :
  - Précharge `res://reglages/rendu.gd` (`const Reglages`) sans créer de boucle d'import avec `game_config.gd`.
  - Expose les relais statiques `carte_integree(...)` et `qualite_premier_lancement(...)`.
  - Ajoute `_appliquer_qualite_premier_lancement()` appelée dans `installer(monde)` juste avant `regler(reglages)` : hors `--verify` et uniquement si `user://ville_vivante_config.json` n'existe pas encore, applique la qualité basse (`0`) sur carte intégrée à `reglages.qualite` **et** synchronise `world.configuration.data.graphics.qualite` afin que l'atelier F2 affiche immédiatement `0` sans marqueur de modification non enregistrée. Dès qu'un fichier F2 existe, la valeur choisie par le joueur (même `1`, Moyenne) est toujours conservée.
- `docs/RENDU_REALISTE.md` :
  - Documente la règle de qualité au premier lancement selon la carte graphique, la priorité du type `RenderingDevice` et le repli par nom, la conservation du choix F2, le comportement en `--headless`/`--verify`, et l'existence de `ReglagesRendu.verifier()`.
- `coordination/propositions.json` :
  - Propose une petite tâche de suivi pour appeler `ReglagesRendu.verifier()` depuis `prototypes/ville_3d/test_rendu.gd` (fichier non réservé dans `T-159`).

## Tests lancés et résultats réels

Godot `4.8.stable.official.6b1d9928d` sous Windows (`APPDATA` isolé dans `scratch/` pour `user://`) :

1. **Contrôle de compilation GDScript (`gd_check.py`)** :
   - `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import --project prototypes/ville_3d prototypes/ville_3d/rendu.gd prototypes/ville_3d/reglages/rendu.gd`
   - **Résultat** : `{"ok":true,"checked":2,"errors":[],"error_count":0,"seconds":3.3}` (exit `0`).
2. **Test de la règle sans carte graphique (headless)** :
   - Script de vérification hors dépôt (`scratch/test_t159_headless.gd`) en `--headless` :
   - `Reglages.verifier()` : **37 réussis / 0 échecs**.
   - Relais `Rendu.*` + cycle `Config.save_file`/`load_file` sur fichier `user://` temporaire (qualité `1` conservée sur carte intégrée simulée dès que le profil existe, puis suppression) : **17/17 réussis / 0 échec** (`HEADLESS_EXIT=0`, 0 `SCRIPT ERROR`).
3. **Validation réelle sur carte graphique intégrée (`Intel(R) Iris(R) Xe Graphics`, Vulkan 1.4.323 Forward+, `DEVICE_TYPE_INTEGRATED_GPU = 1`)** :
   - Script de vérification hors dépôt (`scratch/test_t159_gpu.gd`) avec `APPDATA` isolé, 4 lancements consécutifs de `main.tscn` :
     - Phase 1 (premier lancement sans fichier F2) : **10 réussis / 0 échecs** (`qualite == 0`, SDFGI/SSR/brume volumétrique coupés, F2 affiche `0` sans modification en attente, enregistrement F2 `qualite = 1` écrit `ville_vivante_config.json` et réactive SDFGI immédiatement).
     - Phase 2 (2e lancement sur la même Iris Xe) : **5 réussis / 0 échecs** (`qualite == 1` conservée, passage à `qualite = 2` dans F2 enregistré).
     - Phase 3 (3e lancement sur la même Iris Xe) : **1 réussi / 0 échec** (`qualite == 2` conservée).
     - Phase 4 (`--verify` sans fichier F2 sur Iris Xe) : **2 réussis / 0 échecs** (reste déterministe à `qualite = 1`).
4. **Suite complète (`scripts/verifier-ville.sh`)** — tous les tests exécutés individuellement, exit `0`, **0 `SCRIPT ERROR` / `ERROR:`** :
   - `python -m unittest discover -s tests -v` : **66/66 OK** (`1,181 s`).
   - `python -m tools.akwa` : **5 missions validées**.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 pass**.
   - `prototypes/ville_3d/verify.gd -- --verify` : **28 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_pedestrians.gd` : **25 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_city_conditions.gd` : **11 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_traffic.gd` : **PASS** (`0` erreur).
   - `prototypes/ville_3d/test_incidents.gd` : **32 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_encounters.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_config.gd -- --verify` : **23 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_weather.gd -- --verify` : **29 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_rendu.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/banc_rendu/test_banc.gd` : **10 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_architecture.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_realisme.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_tarifs.gd` : **24 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_atelier.gd -- --verify` : **59 réussis / 0 échecs**.
   - `prototypes/ville_3d/interface/test_interface.gd` : **34 contrôles / 0 échec**.

## Limites et signalements d'environnement

- **Bac à sable (signalement exact)** : `python .agent/skills/godot-core/scripts/api_lookup.py RenderingServer.get_video_adapter_type` a échoué avec `PermissionError: [Errno 13] Permission denied: 'C:\\Users\\kamad\\Dev\\ville-vivante-postes\\_plugins\\cache-godot\\4.8.stable.official.6b1d9928d\\api_index.json'` (chemin hors dossier du dépôt). Non contourné : l'API Godot 4.8 a été vérifiée directement via le binaire Godot dans le dossier du projet.
- **Clone partiel hors réseau** : les blobs des commits antérieurs `9ffac93` (`claude-code`) et `b6c5b5a` (`codex`) ne sont pas présents en local ; le code a été réécrit proprement sur la base de `antigravity/propositions` (`6b97610`), avec un diff minimal dans `rendu.gd` pour rester compatible lors de la fusion avec `developpement/regles-missions` (qui contient `T-152`).
- **`test_rendu.gd` non réservé dans `T-159`** : conformément à la réservation stricte des fichiers, `prototypes/ville_3d/test_rendu.gd` n'a pas été modifié ; la suite de 37 contrôles sans carte graphique vit dans `ReglagesRendu.verifier()` (`prototypes/ville_3d/reglages/rendu.gd`) et son branchement automatique dans `test_rendu.gd` est proposé dans `coordination/propositions.json`.
- **Matériel GPU testé** : test réel effectué sur `Intel(R) Iris(R) Xe Graphics` (Windows Vulkan Forward+) ; les cartes dédiées et le rendu OpenGL (`DEVICE_TYPE_OTHER`) sont couverts par les tests unitaires sans GPU de `ReglagesRendu.verifier()`.

## Prochain pas

- Relecture indépendante de `T-159` puis intégration sur `developpement/regles-missions`.
- Ensuite, traiter la proposition de suivi pour brancher `ReglagesRendu.verifier()` dans `prototypes/ville_3d/test_rendu.gd`.

## Relecture demandée

Relecture demandée à **chatgpt** (point d'entrée relecture selon la méthode commune ; **codex** peut également relire la logique de test sans GPU).

## 2027-01-02 11:26 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 36 min, code de fin : 0
- Tache : realiser T-226
- Fichiers : 2

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-226 · La caméra ne se colle plus aux poteaux` (déjà réservée à `antigravity`, priorité 1, domaine `interface`, seul fichier réservé `prototypes/ville_3d/player.gd`).
- **Contexte** : le passage précédent (`codex`, commit `5ef062800f12e195a9e9bde943676c23b8848df0`, dont le blob est absent de ce clone partiel hors ligne) s'était bloqué sur l'écriture de la configuration Godot, l'échec de la suite et l'expiration de la capture graphique. Sur ce poste, Godot `4.8.stable.official.6b1d9928d` tourne en headless et en rendu matériel Vulkan Forward+ (`Intel(R) Iris(R) Xe Graphics`) avec `APPDATA` isolé dans `scratch/`, ce qui permet de reproduire le défaut, de le corriger dans le seul fichier réservé, de produire des captures GPU avant/après et de passer la suite complète.

## Ce qui a changé

Uniquement le fichier réservé `prototypes/ville_3d/player.gd` (+ `coordination/propositions.json` et les fichiers de fin de passage `.agent/`). Aucun fichier non réservé (`world.gd`, `city.gd`, `verify.gd`, `docs/visuels/`, `.github/`) n'a été touché :

- **`prototypes/ville_3d/player.gd`** :
  - **Activation ciblée sans surcoût sur les passants** : setter sur `active` et `_ready()` via `_synchroniser_suivi_camera()`. `_physics_process` et `_process` ne sont activés **que** sur l'unique protagoniste joué (enfant direct de `world`, où `camera` et `camera_offset` existent), et restent désactivés sur tous les piétons, habitants et protagonistes inactifs.
  - **Classement forme par forme des obstacles fins (`classer_dimensions_obstacle()`, `est_obstacle_fin()`)** : inspecte la forme exacte touchée (`CollisionObject3D.shape_find_owner`, `shape_owner_get_shape`, `shape_owner_get_transform`, supportant `BoxShape3D`, `CylinderShape3D`, `CapsuleShape3D`, `SphereShape3D`, `ConvexPolygonShape3D` avec rotation/échelle monde). Un obstacle est classé fin uniquement si ses deux emprises horizontales monde sont `<= 0,60 m` et sa hauteur `>= 0,45 m` :
    - reconnus comme fins : lampadaires (`0,16 × 6,5 × 0,16 m`), poteaux électriques (`0,24 × 8,34 × 0,24 m`), troncs d'arbres et palmiers (`0,32 m`), corbeilles ;
    - traités strictement comme murs/solides : façades d'immeubles, murs de clôture, grille/portail fin mais large (`0,18 × 2,1 × 7,8 m`), piliers de portail (`0,80 × 0,80 m`), socles bas (`h = 0,34 m`), bancs, sol, véhicules et maillages concaves.
  - **Traversée de rayon sûre sur `StaticBody3D` partagé (`_tracer_rayon_camera()`, `_distance_sortie_boite()`)** : dans `city.gd`, tous les murs et poteaux partagent le même `StaticBody3D` (`CollisionsVille`, même `RID`). Au lieu d'exclure `hit.rid` (ce qui ferait traverser les murs), le rayon avance exactement jusqu'à `2 cm` derrière la face de sortie de la forme fine touchée avec `hit_from_inside = true` afin de toujours détecter un mur situé immédiatement derrière un poteau.
  - **Détection des poteaux collés/frôlés + décalage vers le côté libre (`calculer_position_camera()`, `_candidat_camera_libre()`)** :
    - détecte à la fois les poteaux coupant le rayon central, les poteaux dans une sphère de `0,50 m` autour de la caméra (cas critique où le rayon central passe à `5 cm` du poteau mais où le mât remplit l'objectif), et les rayons de flanc ;
    - teste des décalages latéraux croissants (`0,55`, `0,80`, `1,05`, `1,35 m`) d'abord du côté libre préféré (avec hystérésis `0,25 m` via `_cote_evitement` pour éviter toute oscillation au franchissement de l'axe), puis du côté opposé si un mur bloque le premier côté, puis un léger décalage vers le haut (`+0,45 m`) en dernier recours ;
    - chaque candidat exige un rayon central libre, un couloir parallèle de flanc (`±0,24 m`) sans poteau pour ne pas masquer les épaules du personnage, zéro mur dans une sphère de `0,18 m` et zéro poteau dans une sphère de `0,50 m`.
  - **Garde caméra externe (`ajuster_camera_depuis_parent()`)** : n'intervient que lorsque `world.camera` est la caméra courante du viewport, que l'atelier F2 est fermé et que `camera.global_position` se trouve sur le rayon attendu par `world.update_camera()` (ou à la dernière position gérée), évitant tout conflit avec une caméra conduite, mode photo ou caméra de test fixe. Respecte dynamiquement tous les réglages F2 existants (`camera_distance`, `camera_hauteur`, `camera_epaule`, `champ`).
  - **Contrôle autonome intégré (`verifier_regles_poteaux()`)** : vérifie 12 cas de classement (poteaux/troncs vs socle, pilier, grille large, mur, façade, sol, véhicule).
- **`coordination/propositions.json`** : proposition ciblée pour brancher `Person.verifier_regles_poteaux()` et les contrôles caméra/poteaux d'Akwa directement dans `prototypes/ville_3d/verify.gd` (hors réservation `T-226`).

## Tests et captures lancés (résultats réels)

Godot `4.8.stable.official.6b1d9928d` sous Windows (`APPDATA` isolé dans `scratch/` pour `user://`) :

1. **Contrôle de compilation GDScript (`gd_check.py`)** :
   - `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import --project prototypes/ville_3d prototypes/ville_3d/player.gd`
   - **Résultat** : `{"ok":true,"checked":1,"errors":[],"error_count":0,"seconds":1.4}`, code retour `0`.
2. **Captures GPU Vulkan Forward+ avant/après sur la scène réelle d'Akwa (`main.tscn`, `1280 × 720`, `Intel(R) Iris(R) Xe Graphics`)** :
   - Script `scratch/capture_t226.gd` exécuté sur `player.gd` d'origine (`--phase=avant`, exit `0`) puis après correction (`--phase=apres`, exit `0`), les 10 PNG inspectés visuellement :
     - **`lampadaire_collision`** (joueur `(4.88, 0.12, 2.30)`, lampadaire `(4.97, 3.50)`) :
       - Avant (`t226_avant_lampadaire_collision.png`) : caméra écrasée à `0,975 m` (`(4.957, 1.863, 3.214)`) juste derrière la nuque du personnage.
       - Après (`t226_apres_lampadaire_collision.png`) : caméra décalée à `(6.550, 2.916, 6.114)` (`dist = 4,388 m`), personnage et rue entièrement dégagés.
     - **`lampadaire_colle`** (joueur `(4.78, 0.12, -0.25)`, caméra désirée à `5 cm` du lampadaire `(4.97, 3.50)`) :
       - Avant (`t226_avant_lampadaire_colle.png`) : caméra collée au poteau `(5.100, 2.916, 3.564)`, large barre métallique masquant toute la partie gauche/centrale de la rue.
       - Après (`t226_apres_lampadaire_colle.png`) : caméra décalée de `+0,55 m` à `(5.650, 2.916, 3.564)` (`0,68 m` du centre du poteau), vue complètement dégagée sur le personnage et l'avenue.
     - **`poteau_electrique`** (joueur `(4.92, 0.12, 46.50)`, poteau `(5.05, 48.0)`) :
       - Avant (`t226_avant_poteau_electrique.png`) : caméra écrasée à `1,253 m` (`(5.018, 1.957, 47.674)`).
       - Après (`t226_apres_poteau_electrique.png`) : caméra dégagée à `(6.290, 2.916, 50.314)` (`dist = 4,282 m`), personnage et rue dégagés.
     - **`mur_immeuble`** (témoin façade à `x = 9,55`) :
       - Avant et après identiques au millimètre (`(9.343857, 2.200558, -0.154717)`, `dist = 1,968 m`), aucune traversée de mur.
     - **`portail_large`** (témoin grille fine mais large `0,18 × 2,1 × 7,8 m` à `x = 9,8`) :
       - Avant et après identiques au millimètre (`(9.495891, 1.862842, 15.37915)`, `dist = 1,537 m`), aucune traversée de la grille.
3. **Suite dédiée T-226 (`scratch/test_t226_camera.gd`, Godot 4.8 headless)** :
   - **Résultat** : **`BILAN T226 21 réussis / 0 échecs`**, code retour `0`, `0` `SCRIPT ERROR` / `ERROR:`.
   - Couvre : 12 règles pures, poteau box, poteau tourné 45°, cylindre fin vs pilier cylindrique épais, frôlement à 5 cm, bascule vers le côté opposé quand un mur bloque le côté préféré, poteau devant mur perpendiculaire (jamais derrière le mur), grille large traitée comme mur, couloir étroit entre deux murs, hystérésis anti-oscillation, zéro traitement sur les piétons/habitants/protagonistes inactifs, scènes réelles Akwa (lampadaires, poteau électrique, arbre près façade, mur d'immeuble, portail large), garde caméra externe fixe et changement de protagoniste (`C`).
4. **Suite complète (`scripts/verifier-ville.sh`)** — tous les contrôles exécutés, code retour `0`, **0 `SCRIPT ERROR` / `ERROR:`** :
   - `python -m unittest discover -s tests -v` : **66/66 OK** (`1,272 s`).
   - `python -m tools.akwa` : **5 missions validées**.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 pass** (`580,3 ms`).
   - `prototypes/ville_3d/verify.gd -- --verify` : **28 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_pedestrians.gd` : **25 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_city_conditions.gd` : **11 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_traffic.gd` : **PASS** (`0` erreur).
   - `prototypes/ville_3d/test_incidents.gd` : **32 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_encounters.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_config.gd -- --verify` : **23 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_weather.gd -- --verify` : **29 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_rendu.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/banc_rendu/test_banc.gd` : **10 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_architecture.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_realisme.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_tarifs.gd` : **24 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_atelier.gd -- --verify` : **59 réussis / 0 échecs**.
   - `prototypes/ville_3d/interface/test_interface.gd` : **34 contrôles / 0 échec**.

## Limites

- **Réservation stricte de `T-226`** : seul `prototypes/ville_3d/player.gd` étant réservé, le script de test complet (`scratch/test_t226_camera.gd`) et les 10 captures PNG avant/après (`scratch/t226_{avant,apres}_*.png`) sont conservés dans le dossier scratch local et ne sont pas déposés dans `verify.gd` ni `docs/visuels/`. Les règles pures (`Person.verifier_regles_poteaux()`) et la fonction de calcul (`Person.calculer_position_camera()`) sont directement exposées dans `player.gd` et leur branchement dans `verify.gd` est proposé dans `coordination/propositions.json`.
- **Clone partiel hors ligne** : le blob du commit précédent `5ef062800f12e195a9e9bde943676c23b8848df0` (`codex`) n'était pas en cache local ; la correction a été conçue et vérifiée directement sur la base locale de `antigravity/propositions`.
- **Collision `ConcavePolygonShape3D`** : par sécurité contre la traversée des murs, un maillage concave non primitif est toujours considéré comme solide (jamais contourné comme poteau fin).

## Prochain pas

1. Relire `prototypes/ville_3d/player.gd` et valider `T-226`.
2. Traiter ensuite la proposition dans `coordination/propositions.json` pour appeler les contrôles caméra/poteaux depuis `prototypes/ville_3d/verify.gd` (et, si souhaité lors d'une intégration ultérieure de `world.gd`, appeler directement `actor().ajuster_camera_depuis_parent()` en fin de `world.update_camera()`).

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (point d'entrée relecture selon `.agent/methode.md` ; `codex` est écarté sur `T-226` et `claude` est en pause).

## 2027-01-02 16:45 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 17 min, code de fin : 0
- Tache : realiser T-226
- Fichiers : 1

# Bilan du passage — Antigravity (`antigravity/propositions`)

## Tâche choisie et pourquoi

- **Tâche** : `T-226 · La caméra ne se colle plus aux poteaux` (déjà réservée à `antigravity`, priorité 1, domaine `interface`, seul fichier réservé `prototypes/ville_3d/player.gd`).
- **Motif** : un passage précédent avait laissé des durcissements non publiés dans `prototypes/ville_3d/player.gd` (+23 lignes par rapport au commit `4d987217fbba181536c06abf46364385575a2245`). Ce passage a audité l'ensemble du code caméra dans `player.gd` (y compris la compatibilité avec `world.gd` de `T-015` et `developpement/regles-missions`), validé tous les cas limites en tests automatisés, produit et inspecté visuellement les captures GPU avant/après sous Vulkan Forward+, et exécuté la suite complète `scripts/verifier-ville.sh`.

## Ce qui a changé

Uniquement le fichier réservé `prototypes/ville_3d/player.gd` (+ les fichiers de fin de passage `.agent/`). Aucun fichier non réservé ni `.github/` n'a été modifié.

Par rapport au commit `4d987217` (qui implémentait déjà le classement forme par forme des obstacles fins `<= 0,60 m` / `h >= 0,45 m`, la traversée sûre de `StaticBody3D` partagé, l'évitement latéral/haut avec hystérésis, la garde caméra externe, le respect des réglages F2 `camera_distance`/`camera_hauteur`/`camera_epaule`/`champ` et `verifier_regles_poteaux()`), les 3 durcissements vérifiés et finalisés dans `prototypes/ville_3d/player.gd` sont :

1. **Ordre d'exécution garanti après `world.update_camera()` (`_synchroniser_suivi_camera()`)** :
   - `process_physics_priority = 10` et `process_priority = 10` lorsque `suivre` est actif (et `0` sur tous les passants/protagonistes inactifs), garantissant que `ajuster_camera_depuis_parent()` s'exécute systématiquement après `world._physics_process()` (priorité `0`), indépendamment de l'ordre des nœuds.
2. **Garde contre un mur immédiatement collé derrière un poteau (`_tracer_rayon_camera()`)** :
   - Lorsque l'avancement du rayon de `2 cm` derrière la face de sortie d'un poteau tombe à l'intérieur d'un mur solide (`hit_from_inside = true`), Godot renvoie `normal == Vector3.ZERO`. Le point d'impact du mur est alors ramené sur la face d'entrée du poteau (`poteaux[-1]["hit"]["position"]`), empêchant toute pénétration dans la façade même si un mât est encastré contre un mur.
3. **Repli par retrait maîtrisé en couloir étroit (`CAMERA_RETRAITS := [0.60, 1.00, 1.45]`, `CAMERA_DIST_MIN := 0.85`)** :
   - Dans un couloir où les murs latéraux et un plafond bloquent le décalage latéral et vertical alors qu'un poteau se trouve collé à la caméra, la caméra avance progressivement vers le joueur (`0,60`, `1,00`, `1,45 m`, en conservant au moins `0,85 m` devant le personnage) jusqu'à trouver une position dégagée, avant de recourir au secours final.

## Tests et captures lancés (résultats réels)

Godot `4.8.stable.official.6b1d9928d` sous Windows (`APPDATA` isolé dans `scratch/` pour `user://`) :

1. **Contrôle de compilation GDScript (`gd_check.py`)** :
   - `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import --project prototypes/ville_3d prototypes/ville_3d/player.gd`
   - **Résultat** : `{"ok":true,"checked":1,"errors":[],"error_count":0,"seconds":3.0}`, code retour `0`.
2. **Suite dédiée T-226 (`scratch/test_t226_camera.gd`, Godot 4.8 headless)** :
   - **Résultat** : **`BILAN T226 22 réussis / 0 échecs`**, code retour `0`, `0` `SCRIPT ERROR` / `ERROR:`.
   - Couvre : les 12 règles pures (`Person.verifier_regles_poteaux()`), poteau box fin, poteau tourné 45°, cylindre fin vs pilier cylindrique épais (`d = 0,90 m`), frôlement à 5 cm, bascule côté libre devant mur latéral, **poteau encastré contre un mur perpendiculaire (`hit_from_inside`, caméra arrêtée à `z = 1,662 < 1,95`)**, grille fine mais large (`z = 1,690`), **couloir étroit + plafond (`CAMERA_RETRAITS`, `z = 3,40`, écart poteau `0,60 m`)**, hystérésis anti-oscillation, activation unique sur le protagoniste joué (`actifs = 1`, `passants = 0`, priorités `10`), scènes réelles d'Akwa (lampadaire sur rayon `dist = 4,39 m`, lampadaire collé écart `0,68 m`, poteau électrique `dist = 4,28 m`, tronc près façade `x = 7,95 < 9,45`, mur d'immeuble arrêté devant la façade `x = 9,344 ∈ ]9,10 ; 9,45[`, portail large arrêté devant la grille `x = 9,504 ∈ ]9,35 ; 9,70[`), respect des réglages F2 (`distance = 6 m`, `épaule = -0,5 m`), garde caméra externe fixe et changement de protagoniste (`C`).
3. **Captures GPU Vulkan Forward+ avant/après sur `main.tscn` (`1280 × 720`, `Intel(R) Iris(R) Xe Graphics`)** :
   - `scratch/capture_t226.gd` exécuté en `--phase=avant` (`EC=0`) puis `--phase=apres` (`EC=0`), les 10 PNG inspectés visuellement :
     - **`lampadaire_collision`** : avant écrasée à `0,975 m` derrière la tête `(4.957, 1.863, 3.214)` → après dégagée à `4,388 m` `(6.550, 2.916, 6.114)`.
     - **`lampadaire_colle`** : avant mât collé à l'objectif masquant la rue `(5.100, 2.916, 3.564)` → après décalée de `+0,55 m` `(5.650, 2.916, 3.564)`, rue et personnage totalement dégagés.
     - **`poteau_electrique`** : avant écrasée à `1,253 m` `(5.018, 1.957, 47.674)` → après dégagée à `4,282 m` `(6.290, 2.916, 50.314)`.
     - **`mur_immeuble`** (façade `x = 9,55`) : avant et après strictement identiques `(9.343857, 2.200558, -0.154717)` (`dist = 1,968 m`), aucune traversée de mur.
     - **`portail_large`** (grille `x = 9,8`) : avant et après strictement identiques `(9.503857, 2.077068, 15.37381)` (`dist = 1,605 m`), aucune traversée de la grille.
4. **Suite complète (`scripts/verifier-ville.sh`)** — tous les contrôles exécutés, code retour `0`, **`0` `SCRIPT ERROR` / `ERROR:`** :
   - `python -m unittest discover -s tests -v` : **66/66 OK** (`0,876 s`).
   - `python -m tools.akwa` : **5 missions validées**.
   - `node --test prototypes/akwa/tests/mission.test.js` : **17/17 pass** (`451,5 ms`).
   - `prototypes/ville_3d/verify.gd -- --verify` : **28 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_pedestrians.gd` : **25 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_city_conditions.gd` : **11 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_traffic.gd` : **PASS** (`0` erreur).
   - `prototypes/ville_3d/test_incidents.gd` : **32 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_encounters.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_config.gd -- --verify` : **23 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_weather.gd -- --verify` : **29 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_rendu.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/banc_rendu/test_banc.gd` : **10 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_architecture.gd -- --verify` : **21 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_realisme.gd -- --verify` : **45 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_residents.gd -- --verify` : **72 réussis / 0 échecs**.
   - `prototypes/ville_3d/residents/test_tarifs.gd` : **24 réussis / 0 échecs**.
   - `prototypes/ville_3d/test_atelier.gd -- --verify` : **59 réussis / 0 échecs**.
   - `prototypes/ville_3d/interface/test_interface.gd` : **34 contrôles / 0 échec**.

## Limites

- **Périmètre de réservation strict** : seul `prototypes/ville_3d/player.gd` étant réservé dans `T-226`, le script de test complet (`test_t226_camera.gd`) et les 10 captures GPU avant/après restent dans le dossier scratch local ; `Person.verifier_regles_poteaux()` et `Person.calculer_position_camera()` sont exposés dans `player.gd` et leur branchement dans `prototypes/ville_3d/verify.gd` a déjà été proposé via `coordination/propositions.json`.
- **Maillages concaves (`ConcavePolygonShape3D`)** : par prudence contre toute traversée de mur, un maillage concave non primitif reste toujours classé solide.
- **Aucun nouveau réglage F2 ajouté** : `prototypes/ville_3d/reglages/joueur.gd` est hors réservation, et l'évitement respecte dynamiquement les réglages F2 existants (`camera_distance`, `camera_hauteur`, `camera_epaule`, `champ`).

## Prochain pas

1. Relire `prototypes/ville_3d/player.gd` sur la branche `antigravity/propositions` et valider `T-226`.
2. Intégrer ensuite la tâche de suivi proposée pour brancher les contrôles caméra/poteaux dans `prototypes/ville_3d/verify.gd`.

## Relecture demandée

Relecture indépendante demandée à **chatgpt** (point d'entrée relecture selon `.agent/methode.md` ; `codex` est écarté sur `T-226` et `claude` est en pause).
