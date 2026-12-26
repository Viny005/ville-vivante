# Relecture T-145 — Structure du dépôt, des branches et du code (PR #23)

- **Tâche** : `T-145` (PR [#23](https://github.com/Viny005/ville-vivante/pull/23), branche `fabrice/structure-projet`)
- **Commit relu** : `8e33683e0dc87b17f9245dfeddea6748af529347`
- **Porteur** : `claude-fabrice`
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

`docs/PROPOSITION_STRUCTURE.md` (1 fichier ajouté, +283 lignes, 0 fichier déplacé ou modifié) est un document clair, bien structuré et utile : le diagnostic d'ensemble (branche par défaut `main` réduite à `README.md`, goulet d'étranglement des 6 fichiers partagés, piège `squash` vs `merge` sur les PR empilées 5/7/19), le plan progressif en 5 étapes, les 4 décisions soumises à Merveil et la discipline « rien n'a été déplacé » sont solides. La majorité des métriques chiffrées du dépôt vérifiables localement est exacte.

Le verdict sur le commit `8e33683` est néanmoins **REFUSÉ** au titre du critère **`Constats vérifiés`** : quatre inexactitudes factuelles vérifiées dans l'arbre `.agent/relecture` et sous Godot 4.8 portent directement sur des constats techniques présentés comme établis et sur le périmètre des tâches proposées. Par ailleurs, la branche distante `origin/fabrice/structure-projet` comporte déjà un commit ultérieur (`c1de6f0`, *« Remplacer la mesure par mots-clés par les dépendances réelles »*, poussé 11 minutes après `8e33683`), qui n'est pas le SHA soumis à cette relecture.

---

## Contrôle des critères de la fiche

| Critère | État sur `8e33683` | Constat |
|---|---|---|
| **Rien déplacé sans relecture** | **Conforme** | Diff strictement limité à la création de `docs/PROPOSITION_STRUCTURE.md` (+283 lignes). Aucun fichier déplacé, renommé ou modifié. |
| **Étapes réversibles** | **Conforme** | Étapes 1 à 5 graduées ; le déplacement en masse (étape 4) exige file vide, gel annoncé et décision de Merveil ; la suppression de `livraison/pr4-archive-complete` (décision D) est explicitement signalée comme irréversible et réservée à Merveil. |
| **Constats vérifiés** | **Insuffisant** | Les chiffres généraux du dépôt sont exacts, mais 4 constats techniques précis (couches GDScript, impact du renommage `prototypes/ville_3d` → `jeu/`, lanceur de tests, `ResourceLoader.list_directory`) sont inexacts ou incomplets et faussent les tâches proposées. |

---

## Points bloquants à corriger (`Constats vérifiés`)

### 1. Faux positif sur la règle des trois couches : `weather.gd -> soleil.gd` n'est pas une dépendance vers l'affichage (lignes 81, 260 et 282)

- **Texte relu** (`docs/PROPOSITION_STRUCTURE.md`) :
  - Ligne 81 : *« sur 29 scripts sans affichage, 2 seulement chargent un script qui affiche (`game_config.gd` vers `rendu.gd`, `weather.gd` vers `soleil.gd`). »*
  - Ligne 260 : *« Mesure par mots-clés : 29 scripts sans affichage (3 294 lignes), 34 avec (7 174 lignes), 2 dépendances à corriger »*
  - Ligne 282 (tâche proposée) : *« Test de la règle des trois couches | tests | Un nouveau `test_couches.gd`, `game_config.gd`, `weather.gd` | Échec si un script qui décide charge un script qui affiche ; les deux dépendances actuelles corrigées ou listées comme exceptions »*
- **Constat vérifié dans `.agent/relecture/prototypes/ville_3d/`** :
  - `soleil.gd` (48 lignes) hérite de `RefCounted` et ne contient que du calcul pur (position astronomique NOAA, crépuscule, teinte, probabilités mensuelles de pluie). Il n'utilise ni `Node3D`, ni scène, ni `RenderingServer`.
  - Il a été classé à tort comme script d'affichage par la recherche par mots-clés uniquement à cause du commentaire de documentation ligne 23 (`## Rotation d'une DirectionalLight3D : nord = -Z, est = +X.`).
  - L'audit réel du code (hors commentaires) sur les **62** scripts `.gd` hors tests de `prototypes/ville_3d/` (et non `29 + 34 = 63`) montre que **`game_config.gd -> rendu.gd`** est la seule dépendance d'un script purement logique (`RefCounted`) vers un script de rendu (`Node3D`). `weather.gd -> soleil.gd` est une dépendance `RefCounted -> RefCounted` tout à fait saine.
  - Conséquence : inclure `weather.gd` dans les fichiers à corriger de la tâche proposée (ligne 282) repose sur un faux positif.
- **Note** : l'historique local de `origin/fabrice/structure-projet` montre qu'un commit ultérieur `c1de6f0` (*« Remplacer la mesure par mots-clés par les dépendances réelles »*) existe déjà après `8e33683`, mais son contenu n'a pas été lu ici (hors SHA soumis à relecture et blob absent du clone partiel sans réseau). Il faudra soumettre le nouveau SHA à relecture une fois les trois autres points ci-dessous également vérifiés.

### 2. Impact sous-estimé du renommage `prototypes/ville_3d` → `jeu/` : casse `ressources/registre.json` (et les tests Python) ainsi que `.gitignore` (ligne 147)

- **Texte relu** (ligne 147) :
  - *« Dans Godot, les chemins commencent à `project.godot`. Renommer `prototypes/ville_3d` en `jeu` ne change donc aucun chemin `res://` : seuls le script de contrôle, les contrôles GitHub et les guides sont à mettre à jour. »*
- **Constat vérifié dans `.agent/relecture/`** :
  - `ressources/registre.json` contient **26** références explicites à `prototypes/ville_3d/...` (matières `beton_*`, `bitume_*`, `ecorce_*`, `enduit_*`, `metal_peint_*`, `rameau_*`, `taches.png`, `terre_*`, `tole_*`, plus `source` vers `textures/generate.py` et `materiaux/generer.py`).
  - Ces chemins `dans_le_depot: true` sont **contrôlés activement** par `tools/telecharger_ressources.py:verifier()` et `tests/test_ressources.py:test_registre_du_depot_conforme`. Renommer `prototypes/ville_3d` en `jeu/` sans mettre à jour `ressources/registre.json` fait immédiatement échouer `python -m unittest discover -s tests`.
  - `.gitignore` ligne 11 contient `prototypes/ville_3d/interface/decor/` : sans mise à jour, ce dossier généré ne serait plus ignoré par Git.
  - Des commandes et commentaires pointent aussi vers `prototypes/ville_3d` dans `prototypes/ville_3d/materiaux/generer.py`, `prototypes/banc_rendu/atmosphere.gd`, `prototypes/banc_rendu/project.godot`, `prototypes/ville_3d/interface/demo.gd`, `prototypes/ville_3d/residents/test_residents.gd` et `test_tarifs.gd` (et côté PR ouvertes, `export_presets.cfg` / `scripts/construire-windows.sh` dans #26).
- **Correction demandée** : mentionner explicitement `ressources/registre.json` et `.gitignore` (en plus de `scripts/verifier-ville.sh`, des workflows `.github/`, de `README.md` et des guides) dans la liste des fichiers à mettre à jour lors du renommage `prototypes/ville_3d` → `jeu/`.

### 3. Spécification inexacte du lanceur automatique de tests Godot (lignes 173 et 281)

- **Texte relu** :
  - Ligne 173 : *« Un lanceur prend tous les `test_*.gd`, toujours avec `-- --verify`, et échoue au premier `SCRIPT ERROR`. »*
  - Ligne 281 (tâche proposée) : *« Lanceur qui trouve les tests Godot seul | tests | `scripts/verifier-ville.sh` | Tous les `test_*.gd` lancés avec `-- --verify` ; même nombre de bilans qu'aujourd'hui ; échec au premier `SCRIPT ERROR` »*
- **Constat vérifié dans `.agent/relecture/scripts/verifier-ville.sh`** :
  1. **`verify.gd` serait silencieusement oublié** : `scripts/verifier-ville.sh` lance 15 scripts dans `prototypes/ville_3d`, dont `verify.gd` (28 contrôles de la scène principale) qui **ne correspond pas** au motif `test_*.gd`. Avec uniquement `test_*.gd`, le critère *« même nombre de bilans qu'aujourd'hui »* est impossible sans renommer `verify.gd` ou l'inclure explicitement.
  2. **`prototypes/banc_rendu/test_banc.gd`** appartient à un **projet Godot distinct** (`--path prototypes/banc_rendu`) et ne peut pas être découvert ni lancé avec `--path prototypes/ville_3d`.
  3. **L'arrêt sur `SCRIPT ERROR` existe déjà** : `scripts/verifier-ville.sh` lignes 13–15 échouent déjà dès le premier `SCRIPT ERROR:` ou `ERROR:` grâce à `run_godot()` (`grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR):' "$log"`). Le présenter comme un apport nouveau du lanceur est inexact (il s'agit de *conserver* ce comportement).
- **Correction demandée** : préciser le sort de `verify.gd` (renommer en `test_verify.gd` ou l'inclure), distinguer le projet séparé `prototypes/banc_rendu/test_banc.gd`, et formuler le contrôle `SCRIPT ERROR` comme un comportement déjà en place à préserver.

### 4. Résultat inexact pour `ResourceLoader.list_directory("res://reglages")` (ligne 259)

- **Texte relu** (ligne 259) :
  - *« `ResourceLoader.list_directory("res://reglages")` retrouve exactement les 8 modules de `DOMAINES` »*
- **Constat reproduit sous Godot `4.8.stable.official.6b1d9928d` sur `.agent/relecture/prototypes/ville_3d`** :
  ```text
  LIST_DIRECTORY_COUNT=10
  LIST_DIRECTORY=["affichage.gd", "consequences.gd", "joueur.gd", "mission.gd", "passants.gd", "registre.gd", "schema.gd", "secteurs.gd", "tarifs.gd", "vehicules.gd"]
  WITH_CLE_COUNT=8 MODS=["affichage.gd", "consequences.gd", "joueur.gd", "mission.gd", "passants.gd", "secteurs.gd", "tarifs.gd", "vehicules.gd"]
  ```
- **Problème** : `ResourceLoader.list_directory("res://reglages")` renvoie **10** entrées, dont `registre.gd` lui-même et `schema.gd` (qui n'exposent ni `CLE` ni `TITRE`). La détection des 8 modules exige donc un filtrage explicite (exclure `registre.gd` avant `load()` pour éviter une auto-dépendance, et filtrer sur les scripts portant `CLE` et `TITRE` — ou déplacer les modules dans un sous-dossier dédié).
- **Correction demandée** : rectifier la ligne 259 (10 fichiers retournés, 8 modules après filtrage de `registre.gd` et `schema.gd`) et refléter ce filtrage dans le tableau de section 2 / la tâche proposée.

---

## Remarques mineures (non bloquantes)

1. **Domaine de la première tâche proposée (ligne 279)** : *« Registre des réglages lu depuis le dossier »* porte le domaine `tests` alors qu'elle modifie `reglages/registre.gd` et les modules F2 (`architecture` ou `interface` serait plus cohérent).
2. **Traçabilité du commit `8e33683`** : le pied de commit indique `Tache: aucune` (la tâche `T-145` ayant probablement été inscrite après coup). Lors du prochain commit correctif sur `fabrice/structure-projet`, indiquer `Tache: T-145`.
3. **Instantané daté du 25 décembre** : les chiffres globaux de branches (`23`) et de PR (`13`) reflètent l'instant de l'analyse (au 26 décembre, le dépôt compte plus de branches et de nouvelles PR #26, #30–#38 ; les PR #5, #7, #16, #19 ont évolué). L'avertissement de la section 5 (*« valent pour les versions citées en tête. À refaire avant chaque fusion »*) couvre bien ce point ; inutile de tout recalculer si les versions lues restent clairement datées.

---

## Constats vérifiés et confirmés exacts

Vérifications effectuées localement sur `.agent/relecture` (commit `8e33683`) et sur les métadonnées Git locales (sans accès réseau) :

- **Branche par défaut `origin/main`** : 1 seul fichier (`README.md`).
- **Tronc `29bf913`** : `git ls-tree -r --name-only 29bf913` = **609 fichiers** ; poids mesuré dans `.agent/relecture` (hors `PROPOSITION_STRUCTURE.md`) = **224,06 MiB**, dont **53 fichiers `.glb`** = **157,88 MiB** (**70,5 %**).
- **Poids par dossier (en MiB)** : `prototypes/ville_3d/modeles` 144,4 (`144 Mo`), `architecture` 20,6 (`21 Mo`), `materiaux` 17,6 (`18 Mo`), `interface` 11,9 (`12 Mo`), `docs` 10,6 (`11 Mo`), `ressources` 10,0 (`10 Mo`).
- **`prototypes/ville_3d`** : **458 fichiers**, **197,70 MiB** ; **36** scripts `.gd` à la racine, dont **11** `test_*.gd` (plus `verify.gd`).
- **Taille des fichiers communs sur `29bf913`** : `world.gd` = **669 lignes, 30 fonctions** ; `config_editor.gd` = **698 lignes, 39 fonctions**.
- **Racines** : `content/` = 1 fichier (`mission_proposals.json`), `docs/` = 18 guides `.md` à plat (avant ajout de ce document), `scripts/` = 1 script (`verifier-ville.sh`).
- **PR 15 (`39270c0`) sur les 6 fichiers communs** : `git diff --numstat 29bf913...39270c0` donne exactement `22 / 385 / 0 / 108 / 9 / 1`.
- **PR 16 (`29bf913..6fd6a42`)** : **59 commits**, dont **41** commits automatiques (`Coordination :` / `Journal :` / `Surveillance des agents`).
- **PR 19 (`eca0607`) vs PR 5 (`ef2eb2a`) et PR 7 (`5083099`)** : `ef2eb2a` est bien ancêtre de `eca0607` (0 commit manquant) ; `5083099` a 6 commits absents de `eca0607` (dont 3 issus de PR 14 / `29bf913` et 2 propres à PR 7).
- **Doublons cités** : `origin/chatgpt/economie` au commit `ca0b806` (25 déc.) compte bien **83 fichiers** dans `prototypes/economie_prive` (87 aujourd'hui sur `77319eb`) ; `origin/contexte/ia` porte `AGENTS.md` et `CLAUDE.md` ; `origin/veille-douala` porte `docs/observations-douala.md` ; aucun script `.gd` de `prototypes/ville_3d` n'appelle Python.
- **Suite Python** sur `.agent/relecture` (`python -m unittest discover -s tests -v`) : **53/53 réussis** (`1,647 s`).

## Limites de la vérification

- Le dépôt local étant un clone partiel (`promisor remote`) et l'accès réseau étant interdit, les blobs des commits des autres PR non présents dans le cache local (`ef2eb2a`, `5083099`, `ad3850c`, `9681809`, `eca0607`, `origin/conception/jeu-complet`, `origin/livraison/pr4-archive-complete`, ainsi que `c1de6f0`) n'ont pas pu être relus pour rejouer l'ensemble des 28 paires `git merge-tree`, le chiffre de 30 258 lignes de la PR 2, le poids exact de `livraison/pr4-archive-complete` (138 Mo) et les 25 fichiers en conflit lors du replay `squash` de 5/7/19. Ces chiffres restent déclaratifs du point de vue de cette relecture (seuls les chiffres de la PR 15, de la PR 16 et la filiation 5/7/19 ont été revérifiés dans Git).
- La suite Godot complète n'a pas été relancée (aucun fichier de code n'est modifié par la PR #23) ; seule une sonde ciblée Godot 4.8 a été exécutée pour vérifier `ResourceLoader.list_directory("res://reglages")`.
