# Relecture T-017 — Ordonnanceur, surveillance et outils gratuits (PR #39)

- **Tâche** : `T-017` (PR [#39](https://github.com/Viny005/ville-vivante/pull/39), branche `chatgpt/coordination-etat`, relève de la PR [#16](https://github.com/Viny005/ville-vivante/pull/16))
- **Commit relu** : `f00a94c88e09937b34542ee7a373b728ee5a5a73`
- **Porteur** : `chatgpt` (contributeurs : `chatgpt`, `claude`)
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

Le travail de préparation sur `f00a94c` va dans la bonne direction sur deux points essentiels :
1. **Constat 3 de la relecture précédente (`4d390c4`, PR #16) corrigé** : `essai_demande()` (`tools/studio/__main__.py:107-137`) lie désormais la preuve d'essai Godot à la branche d'état autorisée (`branch=branche_etat`), à l'événement `push` et au statut `completed`, vérifie `head_branch`/`event`/`status` sur chaque exécution retournée et refuse toute liste de travaux tronquée (`total_count != len(lu["jobs"])`). Les trois nouveaux tests unitaires correspondants réussissent.
2. **Protocole de bascule documenté** : `coordination/ORDONNANCEUR.md` et `coordination/FUSIONS.md` posent clairement les règles d'autorité unique, d'ACK avant bascule, de réconciliation et de retour arrière.

Le verdict sur le commit `f00a94c88e09937b34542ee7a373b728ee5a5a73` est néanmoins **REFUSÉ** pour **quatre points bloquants vérifiés** :
1. **Double autorité possible avant bascule et état vivant encore embarqué dans le diff de la PR #39** (`studio.json` pointe déjà sur `coordination/etat` alors que l'activation est annoncée non faite ; `etat.json`, `traces.json` et `JOURNAL.md` sont toujours livrés dans le diff en contradiction avec `FUSIONS.md:34`, et la première exécution réelle sur la nouvelle branche n'est pas encore faite).
2. **Régression CLI introduite par `f00a94c`** : la protection sur `--branche-etat` bloque à tort les commandes en lecture seule `suivante` et `controler` sur l'ancienne branche d'état.
3. **Incohérences documentaires dans le périmètre de `T-017`** : `SUIVI_AGENTS.md`, `REGISTRE_TACHES.md` et `ACCUEIL.md` pointent encore sur `claude/project-thread-ilo0s1` (y compris pour `essais.json`, désormais ignoré par `essai_demande()`).
4. **Trois défauts reproductibles hérités de la relecture précédente (`4d390c4`) toujours ouverts** : contournement d'`interdits` (et critères blancs) via `preciser()`, crash `AttributeError` sur `resumer`/`controler` avec `--fichier` (plus erreurs Python non gérées si `--fichier` est absent), et modification manuelle de `etat.json` qui reste un simple avertissement dans `trace.controler()`.

Note : les commentaires récents (`.agent/github.md`) mentionnent un commit ultérieur (`f7d57227`) sur la PR #39 et un déroulé de bascule proposé par Claude le 27/12. La présente relecture porte strictement sur le SHA inscrit à la tâche et fourni dans `.agent/relecture-20261227-024752/` (`f00a94c88e09937b34542ee7a373b728ee5a5a73`).

---

## Contrôle des critères de la fiche et de l'issue #17

| Critère | État sur `f00a94c` | Constat |
|---|---|---|
| Réservation atomique (CAS Git sans force), bail, générations, conflits et dépendances | **Conforme** | Invariants `regles.py` + `stockage.py` solides et couverts par `tests/test_studio.py` ; `valider(etat.json)` retourne `[]`. |
| Watchdog sans frais, confirmation après publication, reprise avec point de reprise, quotas | **Conforme (avec réserve Windows)** | Logique déterministe couverte par les tests. `trace.journal()` appelle `ZoneInfo("Europe/Paris")`, qui échoue sous Windows sans le paquet tiers `tzdata` (voir remarque 1). |
| Preuve d'essai liée à la branche d'état autorisée | **Corrigé** | `essai_demande()` filtre et vérifie `head_branch`, `event="push"`, `status="completed"` et `total_count`. |
| Séparation du registre et absence de double autorité | **Non conforme** | `studio.json` pointe déjà sur `coordination/etat` sans bascule effectuée ; le diff livre encore `etat.json` (v228), `traces.json` et `JOURNAL.md` ; trois guides pointent encore sur l'ancienne branche. |
| Première exécution réelle sur la branche cible et suite cloud | **Non rempli sur `f00a94c`** | La PR #39 elle-même indique *« Suite cloud non encore exécutée. Ne pas fusionner »* et *« Pas d'activation avant ACK et contrôle cloud »*. |

---

## Points bloquants à corriger

### 1. Activation prématurée dans `coordination/studio.json`, état vivant encore dans le diff et bascule non encore prouvée

- **Fichiers** : `coordination/studio.json:3`, `coordination/FUSIONS.md:34`, diff complet de la PR #39 (`coordination/etat.json`, `coordination/traces.json`, `coordination/JOURNAL.md`).
- **Constat** :
  - `coordination/studio.json` vaut déjà `"branche_etat": "coordination/etat"`. Tout agent qui lance `python -m tools.studio ...` depuis cette branche écrit directement dans `coordination/etat` avant les ACK et la bascule coordonnée, alors que le registre actif reste `claude/project-thread-ilo0s1` (risque immédiat de double autorité, également relevé par Codex/Claude).
  - La PR #39 embarque toujours `coordination/etat.json` (2 429 lignes, figé à la version `228`, avec `T-017` en `RESERVEE` sur `4d390c4`), `coordination/traces.json` (1 842 lignes) et `coordination/JOURNAL.md` (206 lignes), alors que `coordination/FUSIONS.md:34` ajouté dans ce même commit impose explicitement : *« vérifier que le diff de la branche de code ne livre pas `etat.json`, `traces.json` ni `JOURNAL.md` »*.
  - En l'état, le critère de fin de `T-017` (*« Critères de l'issue 17 testés et première exécution réelle »*) n'est pas rempli pour la nouvelle branche d'état : ni la bascule coordonnée ni l'essai Godot demandé sur `coordination/etat` n'ont encore été exécutés.
- **Correction attendue** : synchroniser la bascule en une opération coordonnée (sans fenêtre de double autorité), vérifier une écriture réelle et un essai Godot sur `coordination/etat`, puis retirer les trois fichiers d'état du diff de la branche de code avant validation finale pour intégration.

### 2. Régression CLI dans `tools/studio/__main__.py:380-382` : les commandes en lecture seule `suivante` et `controler` sont refusées sur une ancienne branche d'état

- **Code relu** (`tools/studio/__main__.py:378-382`) :
  ```python
  # Un client migré ne doit pas écrire sur une ancienne branche d’état.
  # --fichier reste isolé pour les tests ; les anciennes branches peuvent être lues.
  lecture = a.action in ("etat", "resumer") or (a.action == "surveiller" and a.essai)
  if not a.fichier and a.branche_etat != BRANCHE and not lecture:
      raise r.Refus(f"branche d’état non autorisée : {a.branche_etat} ; seule {BRANCHE} reçoit les écritures")
  ```
- **Reproduit en CLI** dans `.agent/relecture-20261227-024752/` :
  - `python -m tools.studio --branche-etat claude/project-thread-ilo0s1 suivante --agent antigravity` → code retour `3` (`Refusé : branche d’état non autorisée : claude/project-thread-ilo0s1 ; seule coordination/etat reçoit les écritures`).
  - `python -m tools.studio --branche-etat claude/project-thread-ilo0s1 controler --base HEAD~1 --tete HEAD` → code retour `3` (même refus).
- **Impact** : contrairement au commentaire ligne 379, un client migré ne peut pas consulter les tâches (`suivante`) ni contrôler la traçabilité (`controler`) contre l'ancienne branche pendant la transition. De plus, `.github/workflows/tracabilite.yml` lance `controler` sans `--branche-etat` et lit donc `coordination/etat` : tant que celle-ci n'est pas synchronisée, toute tâche récente (ex. T-161..T-167) serait rejetée comme `tâche inconnue`.
- **Correction attendue** : inclure `"suivante"` et `"controler"` dans `lecture` (tout en conservant le refus pour `verifier-fusion` afin qu'un appelant ne puisse pas forcer une ancienne branche d'état dans `essai_demande()`), et couvrir le cas par un test unitaire.

### 3. Contradictions documentaires entre les guides du périmètre de `T-017`

Plusieurs fichiers livrés dans la PR #39 pointent encore vers `claude/project-thread-ilo0s1` alors que `studio.json`, `ORDONNANCEUR.md` et `FUSIONS.md` désignent `coordination/etat` :

- `coordination/SUIVI_AGENTS.md:56` : indique encore de modifier `coordination/essais.json` sur `claude/project-thread-ilo0s1`. Or `essai_demande()` dans `f00a94c` n'accepte plus que `BRANCHE` (`coordination/etat`) : un agent qui suit `SUIVI_AGENTS.md` produit un essai ignoré par `verifier-fusion`.
- `coordination/REGISTRE_TACHES.md:4` : désigne toujours `claude/project-thread-ilo0s1` comme *« la seule source »*.
- `coordination/ACCUEIL.md:22-24` : demande toujours de lire `ORDONNANCEUR.md` et de lancer `python -m tools.studio suivante` depuis `claude/project-thread-ilo0s1`.

**Correction attendue** : aligner `SUIVI_AGENTS.md`, `REGISTRE_TACHES.md` et `ACCUEIL.md` sur `coordination/etat` (et, selon la demande du 27/12, relier `coordination/METHODE.md`).

### 4. Trois défauts reproductibles de la relecture précédente (`4d390c4`) toujours présents

1. **Contournement d'`interdits` et critères blancs dans `preciser()`** (`tools/studio/regles.py:369-400`, constat 7) :
   - **Reproduit en Python** : un agent `a` ayant `interdits: [".github/"]` réserve `T-1` sur `["docs/a.md"]`, puis appelle `r.preciser(e, T0, "a", "T-1", "ajout workflow", fichiers=["docs/a.md", ".github/workflows/controle-godot.yml"])`. L'appel réussit (`fichiers=['docs/a.md', '.github/workflows/controle-godot.yml']`) et `r.valider(e)` renvoie `[]`.
   - De même, `r.preciser(e, T0, "a", "T-1", "vide", criteres="   ")` réussit et passe `r.valider(e)` (`[]`), alors que `proposer()` rejette un critère blanc.
   - **Correction attendue** : vérifier `interdits(etat, agent, code)` (sur les nouveaux fichiers proposés) et `not criteres.strip()` dans `preciser()`, ainsi que `interdits` et `criteres.strip()` dans `valider()` ; muter `t` uniquement après tous les contrôles.
2. **Crash `AttributeError` sur `resumer` et `controler` avec `--fichier` + exceptions non gérées** (`tools/studio/__main__.py:398, 405` et `stockage.py:30`, constat 10) :
   - **Reproduit en CLI** :
     - `python -m tools.studio --fichier coordination/etat.json controler --base 3dbcc50... --tete f00a94c...` → `AttributeError: 'Fichier' object has no attribute 'sur'` (code retour `1`).
     - `python -m tools.studio --fichier coordination/etat.json resumer --base 3dbcc50... --tete f00a94c...` → `AttributeError: 'Fichier' object has no attribute 'sur'` (code retour `1`).
     - `python -m tools.studio --fichier inexistant_xyz.json etat` → `FileNotFoundError` non capturé (code retour `1`).
   - **Correction attendue** : utiliser `git.sur` (déjà instancié ligne 372, comme fait ligne 401 pour `verifier-fusion`) dans `resumer` et `controler`, et convertir les erreurs d'ouverture de `--fichier` ou de branche absente en `r.Refus` propre (code retour `3`).
3. **Écriture manuelle sur `coordination/etat.json` non bloquante dans `trace.controler()`** (`tools/studio/trace.py:183`, constat 2) :
   - **Reproduit** sur un dépôt Git temporaire : un commit modifiant `coordination/etat.json` sans passer par l'ordonnanceur donne `erreurs: []` et uniquement `avertissements: ["fb76b36 : fichiers d'état modifiés sans l'ordonnanceur"]`. Le workflow `tracabilite.yml` renvoie donc un succès (code `0`).
   - **Correction attendue** : classer `c["main"]` en erreur (ou documenter explicitement une exception bornée dans le temps si un rattrapage manuel est toléré avant une date précise).

---

## Remarques non bloquantes

1. **Portabilité Windows — `ZoneInfo("Europe/Paris")` (`tools/studio/trace.py:113`)** : `ORDONNANCEUR.md:3` annonce un *« outil sans dépendance : Python 3.10 ou plus et `git` »*. Sous Windows (Python 3.14 sans le paquet tiers `tzdata`), `trace.journal()` lève `ZoneInfoNotFoundError: 'No time zone found with key Europe/Paris'` (reproduit dans `test_journal_controle_et_fusion_sur_un_vrai_depot`). Sur un poste Windows, `surveiller` échouerait donc dans `tenir_journal()` avant de publier le tableau. Un repli stdlib Europe/Paris (CET/CEST) ou la mention explicite de `tzdata` sous Windows éviterait cet échec.
2. **Ordre des clés dans `coordination/essais.json` (`.github/workflows/essais-demandes.yml:27-28, 66`)** : `jq -c .essais` ne normalise pas l'ordre des clés (`map({pr, commit})`). Si une entrée est écrite `{"commit": "...", "pr": 18}`, GitHub Actions nomme le job matriciel avec les valeurs dans l'ordre des clés et ni `publier` ni `essai_demande()` ne retrouveront `controler ($pr, $commit) / Suite complète`. Normaliser en `jq -c '.essais | map({pr, commit})'` élimine ce piège.
3. **Constante `COORDINATEUR = "claude"` codée en dur (`tools/studio/regles.py:18`, `ORDONNANCEUR.md:74`)** : `ORDONNANCEUR.md:60,109` parle désormais du *« coordinateur actif »*, mais `preciser()` n'autorise que `"claude"` en dehors de l'auteur d'une tâche libre. En période de pause de Claude, le coordinateur de relève (ex. ChatGPT) ne peut pas préciser une tâche libre d'un autre agent.
4. **Lectures multiples de l'état par commande CLI (`tools/studio/__main__.py:424, 429`)** : `main()` appelle `lieu.lire()` pour récupérer `personne` (et une seconde fois pour `integrer`) avant `appliquer()`, qui relit l'état. Sur GitHub, cela provoque 2 à 3 `git fetch` par commande.
5. **Traçabilité des commits `3dbcc50` et `f00a94c`** : les deux commits de ChatGPT sont bien signés (`Responsable: Viny005`, `Agent: chatgpt`, `Tache: T-017`), utilisent l'adresse `users.noreply.github.com`, et le condensat `Etat:` de `3dbcc50` correspond exactement à son arbre (`73b7495d535a555d2992c4ef1dfbd561ebd27759b59fb9f213d89939bff018d8`).

---

## Tests et vérifications réellement exécutés

Exécutés sur `.agent/relecture-20261227-024752/` au commit `f00a94c88e09937b34542ee7a373b728ee5a5a73` (Windows, Python 3.14 sans `tzdata`, bac à sable sans réseau) :

1. **Suite complète Python** (`python -m unittest discover -s tests -v`) : **114 tests lancés, 110 réussis, 4 erreurs** :
   - **53/53** tests hors studio (`test_akwa`, `test_daily_life`, `test_missions`, `test_prerequisites`, `test_ressources`, `test_runtime`, `test_save_store`) : **OK**.
   - **57/61** tests de `tests/test_studio.py` : **OK** (dont les 3 nouveaux tests de `f00a94c` : `test_essai_ignore_les_runs_des_autres_branches_et_evenements`, `test_essai_refuse_une_liste_de_jobs_incomplete`, `test_client_migre_necrit_pas_sur_lancienne_branche`).
   - **1 erreur de portabilité Windows** : `test_journal_controle_et_fusion_sur_un_vrai_depot` → `ZoneInfoNotFoundError: 'No time zone found with key Europe/Paris'` (`No module named 'tzdata'`).
   - **3 erreurs liées au bac à sable Windows** (non imputées au code de la PR) : `test_deux_clones_git`, `test_6_un_autre_fetch_ne_change_pas_l_etat_lu`, `test_une_ecriture_a_la_main_sous_un_titre_d_outil_est_vue` → `git clone` sur dépôt local échoue avec `fatal: Could not read from remote repository` lorsque `sh.exe` lance `git-upload-pack` dans le bac à sable Windows (confirmé via `GIT_TRACE=1`).
2. **Validateur Akwa Python** (`python -m tools.akwa`) : **5 missions validées**, code retour `0`.
3. **Tests JavaScript Akwa** (`node --test prototypes/akwa/tests/mission.test.js`) : **17/17 réussis**, code retour `0`.
4. **Contrôles ciblés Python / CLI** :
   - `r.valider(coordination/etat.json)` → `[]` (version `228`).
   - Validation JSON des 4 fichiers (`studio.json`, `essais.json`, `etat.json`, `traces.json`) → tous valides.
   - Traçabilité et condensat `Etat:` de `3dbcc50` et `f00a94c` → conformes (`manques: []`).
   - Reproductions des 4 points bloquants (refus de `suivante`/`controler` sur ancienne branche, crash `AttributeError` de `resumer`/`controler --fichier`, `FileNotFoundError` sur `--fichier` absent, contournement `interdits` et `criteres="   "` via `preciser()`, simple avertissement sur édition manuelle de `etat.json`).

## Limites de cette relecture

- **Aucun accès réseau / GitHub Actions** : les workflows `.github/workflows/*.yml` (`essais-demandes.yml`, `controle-godot.yml`, `studio.yml`, `tracabilite.yml`, `securite.yml`, `essai-navigateur.yml`) et l'essai Playwright (`tests/navigateur/akwa.mjs`) ont été relus statiquement et non exécutés dans le cloud.
- **Clonage Git local bloqué par le bac à sable Windows** : les 3 tests de `test_studio.py` qui exécutent `git clone` sur un dépôt nu local n'ont pas pu aboutir dans cet environnement (`git-upload-pack` via `sh.exe`).
- **Suite Godot 4.8 non relancée** : aucun fichier sous `prototypes/ville_3d/` ni `scripts/verifier-ville.sh` n'est modifié dans les 26 fichiers du diff de `T-017`.
