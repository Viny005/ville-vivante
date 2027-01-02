# Version d'essai réunie — État de reprise et blocages (`T-224`)

> **Statut : BLOQUÉ** — Ce document consigne l'état vérifié le `2027-01-02` sur le poste `antigravity` (`antigravity/propositions`), sans aucune exécution inventée ni modification hors fichier réservé. La branche d'essai visée reste `claude/version-essai` (**jamais fusionnée** dans `developpement/regles-missions` ni `main`).

## 1. Objet et motif du refus à lever

La tâche **T-224** (*Version d'essai réunie avec tous les lots en attente*) a été refusée en relecture par `codex` sur le commit `6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39` de `claude/version-essai` (avis `63ef5001a0e51514d08c95d6b549c982ba847534`, repris dans `.agent/avis/T-224-codex.md`).

Quatre exigences doivent être satisfaites pour lever le refus :

1. **Réunir la PR #18 et sa correction #34 (Bépanda)** sur `claude/version-essai`, ou consigner une exclusion formellement validée pour la date de référence.
2. **Préciser le statut de la PR #9** (`T-009`, espaces dans les plaques).
3. **Vérifier le chargement de Bépanda**, consigner les conflits résolus et **relancer la suite complète** (Godot 4.8 + Python) sur la révision retenue.
4. **Joindre la référence du fichier Windows non officiel** (`VilleVivante.exe`, outillage PR #26 / `T-102`) ou préciser exactement où en est sa préparation.

## 2. Pourquoi la levée du refus est bloquée sur ce passage

Deux blocages cumulatifs, non contournés conformément aux règles du poste, empêchent de produire la nouvelle révision de `claude/version-essai` depuis ce passage :

### Blocage 1 — Périmètre de branche et de fichiers réservés (inchangé depuis le passage `codex`)

- Ce passage s'exécute sur la branche `antigravity/propositions` et non sur `claude/version-essai`.
- Seul `docs/VERSION_ESSAI.md` est réservé par `T-224` (registre v1088).
- Les fusions et commits Git sont interdits pendant le passage ; les fichiers de Bépanda (`prototypes/ville_3d/quartiers/`, `prototypes/ville_3d/architecture/`, `prototypes/ville_3d/reglages/bepanda.gd`, `docs/QUARTIER_BEPANDA.md`) restent en outre réservés par `T-018` (`EN_REVUE`, `claude`).
- Réunir concrètement #18 + #34 (et le cas échéant #9 ou les 6 PR ayant évolué) exige d'opérer directement sur la branche d'essai `claude/version-essai` (hors fusion) avec autorisation d'y fusionner les branches candidates.

### Blocage 2 — Clone partiel Git hors ligne (`promisor` / `blob:none`)

Le dépôt local est configuré en clone partiel (`remote.origin.promisor=true`, `remote.origin.partialclonefilter=blob:none`) sans accès réseau (`HTTP 403` sur `github.com`). Même en lecture seule, les arbres nécessaires ne peuvent pas être extraits localement :

| Référence | Commit | Total fichiers | Blobs absents | Éléments notables absents |
|---|---|---:|---:|---|
| `origin/claude/version-essai` | `6d1f30d5` | 1 246 | **459** | `docs/VERSION_ESSAI.md` (`3cb7ac6b`), 5 captures JPEG, `export_presets.cfg`, `scripts/construire-windows.sh`, les 8 fichiers en chevauchement avec Bépanda |
| Reprise `codex` | `c5dc1b9e` | 641 | **57** | `docs/VERSION_ESSAI.md` (`e1ea2947`), `coordination/journal/codex.md` (`210d8826`) |
| PR #18 (`claude/quartier-populaire-douala`) | `7601c6dd` | 746 | **11** | Mêmes zones cœur (`architecture.gd`, `facade.gdshader`, `bepanda.gd`, `quartier.gd`, `registre.gd`, `street_cast.gd`, `test_quartier.gd`, `world.gd`, `registre.json`, `verifier-ville.sh`, `QUARTIER_BEPANDA.md`) |
| PR #34 (`claude/bepanda-photos`) | `298a56b1` | 748 | **11** | Mêmes 11 blobs (liste exacte ci-dessous) |
| PR #9 (`claude/project-thread-c84qu9`) | `aa1afc56` | — | **3 / 3** modifiés | `reglages/schema.gd` (`9b0b68dd`), `reglages/vehicules.gd` (`77b63222`), `test_atelier.gd` (`cfc2a873`) |
| `origin/developpement/regles-missions` | `b956658a` | 754 | **0** | Complet localement |

En revanche, **Godot 4.8 est bien disponible et fonctionnel sur ce poste** (`4.8.stable.official.6b1d9928d`, vérifié directement via `$env:GODOT --version`). L'indisponibilité de Godot signalée lors de la relecture de `codex` ne s'applique donc plus sur un poste équipé comme celui-ci dès que les objets Git seront complets et le travail autorisé sur `claude/version-essai`.

## 3. Inventaire vérifié des PR réunies dans `6d1f30d5` et dérive au `2027-01-02`

L'historique premier parent de `06297822..6d1f30d5` confirme la réunion exacte de **30 PR** sur la base commune `06297822` (PR #30). Entre le `2026-12-28` (`6d1f30d5`) et le `2027-01-02` :

- **2 PR ont été intégrées** dans `developpement/regles-missions` :
  - **PR #7** (`T-007`, `7f309f9`) fusionnée en `ccabcc3`.
  - **PR #48** (`T-155`, `ece8d4b`) intégrée en squash en `b956658` (tête actuelle de `developpement/regles-missions`).
- **24 PR réunies dans `6d1f30d5` n'ont pas bougé** sur leur branche distante : `#7`, `#15` (`fef1a3d`), `#19` (`66d1c64`), `#26` (`fdaac18`), `#32` (`875a805`), `#33` (`8448e23`), `#38` (`98baf7c`), `#42` (`d30c77e`), `#45` (`3adc1e3`), `#46` (`17bb2e3`), `#47` (`2152948`), `#48` (`ece8d4b`), `#49` (`b14aaa4`), `#51` (`8e6c709`), `#52` (`e0daaca`), `#55` (`f6af61f`), `#56` (`6a6c49c`), `#58` (`c099ba0`), `#59` (`bfedfbf`), `#61` (`ba9bb5f`), `#62` (`7fac51b`), `#63` (`3927163`), `#64` (`876cd25`), `#65` (`b011c94`).
- **6 PR réunies dans `6d1f30d5` ont reçu de nouveaux commits** après le `2026-12-27` (à actualiser lors de la prochaine passe sur `claude/version-essai`) :

| PR | Tâche | Branche distante | Commit dans `6d1f30d5` | Tête distante (`2027-01-02`) | Statut registre v1088 |
|---|---|---|---|---|---|
| #43 | `T-171` | `origin/claude/cheveux-naturels` | `880ebdf` | `3612535` | `VALIDEE` |
| #44 | `T-172` | `origin/claude/nattes-souples` | `b1f6da3` | `53fddbf` | `VALIDEE` |
| #53 | `T-193` | `origin/claude/tenues-douala` | `a9438d6` | `3b06cb4` | `EN_REVUE` |
| #57 | `T-194` | `origin/claude/project-thread-veh2fq` | `e89ef20` | `9a88c93` | `EN_REVUE` |
| #60 | `T-215` | `origin/claude/metiers-akwa` | `976a289` | `b1c31b7` | `EN_REVUE` |
| #66 | `T-190` | `origin/claude/chapitre-akwa` | `1685630` | `bc6b95f` | `EN_REVUE` |

## 4. Statut des trois PR exclues de `6d1f30d5` (#18, #34 et #9)

### PR #18 (`T-018`) et PR #34 (`T-121`) — Quartier populaire de Bépanda

- **Statut registre v1088** : `T-018` est `EN_REVUE` (`claude`, `origin/claude/quartier-populaire-douala` @ `7601c6dd`), `T-121` est `VALIDEE` (`claude`, `origin/claude/bepanda-photos` @ `298a56b1`).
- **Filiation vérifiée** : `merge-base(7601c6dd, 298a56b1) = 7601c6dd` (la PR #34 contient intégralement la PR #18) et `merge-base(6d1f30d5, 298a56b1) = 06297822` (PR #30). Fusionner `298a56b1` sur `claude/version-essai` réunit donc simultanément #18 et #34.
- **Exclusion** : aucune décision formelle d'exclusion de Bépanda n'est consignée dans le dépôt pour la date de référence. Sauf décision explicite contraire de ChatGPT/Claude dans l'issue #10, #18 + #34 doivent donc être réunies sur `claude/version-essai`.
- **Huit fichiers en chevauchement exact** entre `06297822..6d1f30d5` (625 fichiers modifiés) et `06297822..298a56b1` (39 fichiers modifiés) :

| # | Fichier en chevauchement | Blob `6d1f30d5` | Blob `298a56b1` (PR #18+#34) | Point d'attention lors de la fusion |
|---|---|---|---|---|
| 1 | `prototypes/ville_3d/architecture/architecture.gd` | `0c4760ed` (absent) | `7b0dc59e` (absent) | Concilier les façades/correctifs Bépanda (`T-121`) avec l'intérieur ALIMENTATION (`#65`) et les lots Akwa |
| 2 | `prototypes/ville_3d/monde_interface.gd` | `d33bb00a` (absent) | présent | Conserver les branchements `#15`, `#65`, `#66` tout en gardant la compatibilité scène Bépanda |
| 3 | `prototypes/ville_3d/reglages/registre.gd` | `9cf3e40e` (absent) | `69e93eb7` (absent) | Ajouter `reglages/bepanda.gd` aux 23 domaines F2 déjà réunis (`23 -> 24` domaines) sans doublon |
| 4 | `prototypes/ville_3d/residents/street_cast.gd` | `4f8c59cb` (absent) | `52847e52` (absent) | Vérifier l'appel déplacé des habitants en trop (`8555fad`) avec `#7`, `#19`, `#32`, `#38`, `#53`, `#56`, `#58`, `#60` |
| 5 | `prototypes/ville_3d/world.gd` | `60c643fe` (absent) | `af47deb6` (absent) | Préserver l'ordre validé dans `6d1f30d5` (modèles avant trafic, commerce avant patrouille) + compatibilité Bépanda |
| 6 | `ressources/README.md` | `63dd64f3` (absent) | présent | Fusionner les mentions d'attribution des accessoires/données Bépanda avec les ressources Akwa |
| 7 | `ressources/registre.json` | `43123071` (absent) | `80ed6279` (absent) | Fusionner les entrées tierces Bépanda sans clé en double ni rupture de `tests/test_ressources.py` |
| 8 | `scripts/verifier-ville.sh` | `29e8b1b7` (absent) | `d6f0fbb1` (absent) | Ajouter `test_quartier.gd` en conservant tous les tests réunis (`routes`, `marche`, `interieurs`, `animaux`, etc.) |

Les 31 autres fichiers de `06297822..298a56b1` (dont `quartiers/bepanda.tscn`, `reglages/bepanda.gd`, `test_quartier.gd`, `quartiers/donnees/bepanda.json`, les shaders `quartiers/*.gdshader`, `architecture/facade.gdshader`, `interface/ecrans/carte.gd`, `docs/QUARTIER_BEPANDA.md` et les 6 JPEG Bépanda) sont sans chevauchement de chemin avec `6d1f30d5`.

### PR #9 (`T-009`) — Espaces multiples dans les plaques

- **Statut registre v1088** : `T-009 | VALIDEE | claude | Espaces dans les plaques | prototypes/ville_3d/reglages/vehicules.gd`.
- **Branche distante vérifiée** : `origin/claude/project-thread-c84qu9`, tête `aa1afc567fa5cc27d34dfac2a7a577deb8e29cc3` (`2026-12-27`, fusion avec `0629782` après PR #5), portant le commit propre `ad3850c8c9d3af1aac8bc5e68a53625f3b99a745` (« Traiter plusieurs espaces dans une plaque comme un seul — Précision facultative de la relecture de la pull request 4 »).
- **État GitHub / tronc** : absente des PR ouvertes listées dans `.agent/github.md` au `2027-01-02` et **non intégrée** dans `developpement/regles-missions` (`prototypes/ville_3d/reglages/schema.gd` et `vehicules.gd` ne contiennent pas de réduction d'espaces multiples).
- **Surface de fusion avec `6d1f30d5`** : 3 fichiers modifiés par rapport à `06297822` :
  - `prototypes/ville_3d/reglages/vehicules.gd` : inchangé dans `6d1f30d5` (aucun conflit de chemin) ;
  - `prototypes/ville_3d/reglages/schema.gd` : modifié dans `6d1f30d5` (à vérifier) ;
  - `prototypes/ville_3d/test_atelier.gd` : modifié dans `6d1f30d5` (à vérifier).
- **Action attendue** : confirmer auprès de ChatGPT/Claude si la PR #9 est volontairement fermée/abandonnée (auquel cas documenter son statut exact) ou l'inclure dans `claude/version-essai` avec les 3 fichiers ci-dessus.

## 5. État du fichier Windows non officiel (`T-102` / PR #26)

- **Outillage réuni dans `6d1f30d5`** : la PR #26 (`fdaac181`, `T-102 | VALIDEE | claude`) est déjà fusionnée dans `claude/version-essai` (commit `1e91da9`) et fournit `prototypes/ville_3d/export_presets.cfg`, `scripts/construire-windows.sh`, `docs/JOUER_SOUS_WINDOWS.md` et `.github/workflows/construire-windows.yml`.
- **État de préparation réel au `2027-01-02`** : **non produit à ce stade**.
  - Aucun binaire `VilleVivante.exe` ni lien d'artefact GitHub Actions pour `6d1f30d5` (ou une révision incluant Bépanda) n'est disponible ici.
  - Le dossier local `export_templates/` est vide et les blobs `export_presets.cfg` (`cded67ad`) et `scripts/construire-windows.sh` (`084d6d66`) sont absents du clone partiel hors ligne.
  - La fabrication du fichier Windows non officiel doit intervenir **après** la réunion de #18/#34 (et le règlement de #9) et la réussite de la suite complète sur la nouvelle tête de `claude/version-essai`, soit par déclenchement manuel du workflow `.github/workflows/construire-windows.yml` sur `claude/version-essai`, soit localement avec `scripts/construire-windows.sh` sur un poste disposant des modèles d'export Godot 4.8.

## 6. Protocole de reprise exécutable sur un clone complet autorisé sur `claude/version-essai`

1. **Préparer le clone complet** (sur un poste avec accès Git et autorisation de travailler sur `claude/version-essai`, sans fusion dans `developpement/regles-missions`) :
   ```bash
   git fetch origin claude/version-essai claude/bepanda-photos claude/quartier-populaire-douala claude/project-thread-c84qu9
   git checkout -B claude/version-essai origin/claude/version-essai
   ```
2. **Réunir Bépanda (#18 + #34)** (et décider/réunir #9 `origin/claude/project-thread-c84qu9`, ainsi que les 6 PR ayant évolué `#43`, `#44`, `#53`, `#57`, `#60`, `#66` si la date de référence est actualisée) :
   ```bash
   git merge --no-ff origin/claude/bepanda-photos -m "Version d'essai : réunion des PR 18 et 34 (Bépanda)"
   ```
   Résoudre les 8 fichiers listés en section 4 et consigner chaque conflit et son choix de résolution dans `docs/VERSION_ESSAI.md`.
3. **Vérifier le chargement de Bépanda et exécuter la suite complète** (chaque commande Godot bornée à 3 min avec `--quit-after`) :
   ```bash
   python -m unittest discover -s tests -v
   "$GODOT" --headless --path prototypes/ville_3d --script test_quartier.gd --quit-after 3000
   bash scripts/verifier-ville.sh
   ```
4. **Actualiser les captures et lancer la fabrication Windows non officielle** :
   - Mettre à jour `docs/VERSION_ESSAI.md` (conflits résolus, statut final de #9, résultats réels de `test_quartier.gd` et de `scripts/verifier-ville.sh`, et référence de l'artefact GitHub Actions `construire-windows.yml` ou du build local `VilleVivante.exe`).
   - Soumettre le nouveau commit de `claude/version-essai` à relecture indépendante.
