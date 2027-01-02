# Véhicules de Douala (T-200) — État bloqué et relais vers ChatGPT

> **État : BLOQUÉ (hors ligne + clone Git partiel).**
> Cette fiche, déposée sur `antigravity/propositions` le `2027-01-02`, est un **état des lieux de relais vers ChatGPT**. Elle **ne remplace pas** les versions existantes de `docs/VEHICULES_CAMEROUN.md` sur `origin/claude/vehicules-cameroun` (`bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943`, blob `fddf9eb5f9`) ni sur la reprise Codex (`2e8eebbd8a1486a3e4fe333ec7466e90189b523c`, blob `c5c90c0c18`), qui sont inaccessibles localement dans ce clone partiel hors réseau. Aucune référence photographique ni aucune mesure absente n'est inventée ici.

## 1. Résumé des blocages vérifiés

Deux blocages indépendants empêchent `antigravity` de clore `T-200` sur ce poste :

1. **Recherche photographique individuelle impossible hors réseau (relais ChatGPT requis)**
   - Le point 2 du refus de Codex (`.agent/avis/T-200-codex.md`) et les critères de `T-200` exigent, pour chaque silhouette, des **photos individuelles datées et sous licence notée** (URL exacte du cliché, auteur, date, licence, sans intégrer les photos au jeu).
   - Codex a déjà transféré `T-200` le `2026-12-30` pour ce motif exact : *« références photographiques individuelles absentes, recherche en réseau interdite ici, relais à ChatGPT »*.
   - La consigne de ce poste interdit également tout accès réseau, et la méthode commune (`.agent/methode.md`) confie la recherche documentaire sur Douala à **ChatGPT**.
   - Contrôle local effectué sur `docs/*.md`, `ressources/registre.json` et `prototypes/ville_3d/modeles/LICENCES.md` : **aucune** référence photographique individuelle datée et licenciée de véhicule de Douala n'existe dans le dépôt local. (Les branches `origin/claude/references-photos-douala` `8448e23133` — dédiée aux bâtiments — et `origin/veille-douala` `14afe8794c` ont par ailleurs leurs blobs absents du cache local.)

2. **Clone Git partiel hors ligne (`remote.origin.promisor=true`, `blob:none`) et divergence de branches**
   - La totalité du travail déjà réalisé pour `T-200` par Claude (`bfedfbf`, PR #59) et par Codex (`2e8eebb`, 47 commits) a ses blobs absents localement (`GIT_NO_LAZY_FETCH=1`, `git cat-file --batch-check` → `missing` ; `git show` → code `128`, `fatal: bad object ...`).
   - La branche courante `antigravity/propositions` (`b1a1b6d6f2`) est en outre antérieure à la dépendance `T-155` (PR #48 `ece8d4b8dc`, fusionnée dans `developpement/regles-missions` à `b956658a9e`) : `vehicules_loin/`, `test_vehicules_loin.gd`, `gabarits.gd`, `reglages/modeles_vehicules.gd` et `tools/vehicules/` n'y figurent pas.
   - Recréer des modèles de véhicules sans photos sourcées sur une troisième branche divergente dupliquerait inutilement les 5 commits de Claude et les 47 commits de Codex sans lever le refus.

## 2. Cartographie exacte des branches et objets Git liés à `T-200`

Tous les condensats ci-dessous ont été vérifiés localement hors réseau (`GIT_NO_LAZY_FETCH=1`, `2027-01-02`) :

| Branche / Référence | SHA complet | Rôle sur `T-200` | Objets présents / total | Manquants |
| --- | --- | --- | ---: | ---: |
| `antigravity/propositions` (`HEAD`) | `b1a1b6d6f2fd47f5da6e02ca2c691939e81e88aa` | Branche courante (avant `T-155`) | `677 / 677` | `0` |
| `origin/developpement/regles-missions` | `b956658a9e62fb12859efbb227ce9add32420ff0` | Tronc intégrant PR #48 (`T-155`, squash) | `754 / 754` | `0` |
| `origin/claude/allegement-vehicules` | `ece8d4b8dc676317afc7acce0cc82ab50af92a35` | PR #48 (`T-155`), base directe de PR #59 | `739 / 740` | `1` (`scripts/verifier-ville.sh`) |
| `origin/claude/vehicules-cameroun` | `bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943` | PR #59 (`T-200`, 5 commits Claude) | `729 / 761` | `32` (31/33 fichiers du diff `ece8d4b..bfedfbf`) |
| `origin/claude/motos-douala` | `7fac51b8837201761258fd346ab5461734fcea37` | PR #62 (`T-219`, `VALIDEE`, empilée sur `bfedfbf`) | `727 / 781` | `54` |
| `origin/claude/vehicules-legers` | `876cd258b73f92a7f1332898ff7b02162035889c` | PR #64 (`T-222`, `VALIDEE`, empilée sur `7fac51b`) | `720 / 783` | `63` |
| Reprise Codex (ancêtre de `origin/codex/qualite-integration` `a407eb4ff9`) | `2e8eebbd8a1486a3e4fe333ec7466e90189b523c` | Reprise `T-200` par Codex (**47 commits** du `2026-12-29` au `2026-12-30`) | `580 / 769` | `189` (dont **84/94** fichiers réservés `T-200`) |
| `origin/claude/references-photos-douala` | `8448e23133beab1fe65f98990eb37eeebec4a17f` | PR #33 (`T-120`, bâtiments) | `611 / 615` | `4` |
| `origin/veille-douala` | `14afe8794c509f19e9e9cb61e435ec49227a7764` | Veille terrain | `1 / 2` | `1` |

### Détail de filiation important pour la réconciliation

- `ece8d4b` est ancêtre direct de `bfedfbf`, qui est ancêtre de `7fac51b` (`T-219`, motos 125) puis de `876cd25` (`T-222`, 4 niveaux de détail).
- En revanche, `bfedfbf` **n'est pas** ancêtre de `2e8eebb` : leur ancêtre commun est `6b976100be98305a6c928053c85d05d71180835b` (fusion PR #4). Les 47 commits Codex sur `2e8eebb` et la pile Claude (`bfedfbf` → `7fac51b` → `876cd25`) devront donc être réconciliés proprement sur une branche unique lors de la reprise sur clone complet.

### Inventaire exact des blobs manquants dans les fichiers réservés de `T-200`

- **Dans `bfedfbf` (PR #59)** : sur les 33 fichiers du diff `ece8d4b..bfedfbf`, seuls `tools/vehicules/alleger.py` (`89e1bada33`) et `tools/vehicules/gltfx.py` (`341fee681b`) sont présents localement. Sont absents : `docs/VEHICULES_CAMEROUN.md` (`fddf9eb5f9`), les 8 captures `docs/visuels/vehicules-cameroun/*.jpg`, `citadine.glb`, `monospace.glb`, le nouveau `taxi.glb` (`c26c614398`), `plaque_caracteres.png`, `gabarits.gd`, `reglages/modeles_vehicules.gd`, `traffic.gd`, `vehicule_realiste.gd`, `vehicules_loin/assembler.gd`, les 3 `.res` (`citadine`, `monospace`, `taxi`), `tools/vehicules/cad.py`, `capture.gd`, `voiture.py`, ainsi que `reglages/registre.gd`, `world.gd`, `test_atelier.gd`, `test_traffic.gd` et `modeles/LICENCES.md`.
- **Dans `2e8eebb` (reprise Codex)** : sur les 94 fichiers sous les chemins réservés `T-200`, seuls les 10 anciens fichiers de base (`berline.glb`, `moto_taxi.glb`, `taxi.glb`, `plaque_caracteres.png`, `vitre_brisee.png` et leurs `.import`) sont en cache local. Les **84 fichiers** propres aux 47 commits de Codex sont absents :
  - `docs/VEHICULES_CAMEROUN.md` (`c5c90c0c18`) ;
  - `prototypes/ville_3d/modeles/vehicules/car.glb` (`9ced2cac34`) et `car_loin.glb` (`d58a0a97d7`) ;
  - `prototypes/ville_3d/traffic.gd` (`b989365a16`), `vehicule_realiste.gd` (`a465bf4e14`), `vehicules_loin/minibus.gd` (`c988829dd6`) ;
  - les 12 outils de `tools/vehicules/` (`car.gd`, `car.py`, `circulation.gd`, `circulation.py`, `comparer.py`, `familles.gd`, `familles.py`, `mesurer.gd`, `motos.gd`, `motos.py`, `proportions.gd`, `proportions.py`) ;
  - les **66 captures JPEG** de `docs/visuels/vehicules-cameroun/` (`car*.jpg`, `circulation_*_{6m,25m}.jpg`, `controle-*-{pres,loin}.jpg`, `flotte-{ece8d4b,bfedfbf}.jpg`, `moto-*.jpg`, `sept-*.jpg`, etc.).

## 3. Avancement réel face aux 3 points du refus Codex (`.agent/avis/T-200-codex.md`)

L'historique Git de `bfedfbf`, `7fac51b`, `876cd25` et des 47 commits de `2e8eebb` montre la situation suivante :

| Point du refus (`.agent/avis/T-200-codex.md`) | Travail déjà présent sur les branches distantes | Reste à faire pour valider `T-200` |
| --- | --- | --- |
| **1. Véhicules demandés** (berline, taxi, citadine, monospace, motos 125, car/minibus ; proche + loin ; plaques, occupants, dégâts, feux ; captures moteur) | Claude : `taxi`, `citadine`, `monospace` (`bfedfbf`), `moto_taxi_125` + `moto_route_125` (`7fac51b`, `T-219` `VALIDEE`), LOD 4 niveaux (`876cd25`, `T-222` `VALIDEE`). Codex (`2e8eebb`, `829327dd..2e8eebbd`) : `car.glb` + `car_loin.glb` + `vehicules_loin/minibus.gd`, intégration trafic/dégâts/feux/plaques/peinture/occupants/gabarits et 66 captures Godot 4.8 couvrant les 7 véhicules de près (6 m) et de loin (25 m). | Réconcilier les apports de `bfedfbf` (+ `T-219`/`T-222`) et `2e8eebb` sur une branche commune basée sur `developpement/regles-missions` (`b956658`), vérifier la conformité de chaque silhouette aux photos datées (point 2) et relancer `scripts/verifier-ville.sh`. |
| **2. Photos de référence individuelles** (lien précis, auteur, date, licence par silhouette, sans intégration au jeu) | **Non résolu** (cause exacte du transfert de Codex vers ChatGPT le `2026-12-30`). | **Action prioritaire ChatGPT (avec accès web)** : fournir les clichés individuels vérifiés dans le tableau de la section 5 ci-dessous, puis contrôler l'adéquation des 7 silhouettes (sans logo, ni nom, ni copie de modèle existant). |
| **3. Coût de rendu avant/après** (`ece8d4b` vs révision proposée, appels de dessin et triangles, mêmes caméra/flotte/instant/réglages) | Codex (`044eea17`, `feb52a0a`, `2e7f3bc1`, `dfeb6335`) a déjà ajouté `tools/vehicules/mesurer.gd`, `comparer.py` et les captures `flotte-ece8d4b.jpg`, `flotte-bfedfbf.jpg`, `sept-*.jpg`. | Rejouer et consigner le tableau final appels de dessin + triangles sur la branche réconciliée unique (après intégration des photos et fusion de `bfedfbf` + `2e8eebb`). |

## 4. Référence géométrique vérifiée sur la base `b956658` (PR #48 / `T-155`)

Les blobs de `origin/developpement/regles-missions` (`b956658a9e`, contenant PR #48 `ece8d4b`) étant présents à `100 %` (`754/754`), les comptages glTF de référence avant PR #59 ont été vérifiés localement hors ligne :

| Modèle (`b956658`) | Nœuds mesh | Surfaces | Triangles | Taille GLB | Blob Git |
| --- | ---: | ---: | ---: | ---: | --- |
| `taxi.glb` | `117` | `117` | `253 184` | `10 681,3 Kio` | `838968b964` |
| `berline.glb` | `107` | `107` | `250 066` | `10 543,2 Kio` | `e0cae71873` |
| `moto_taxi.glb` | `45` | `45` | `67 066` | `1 865,4 Kio` | `9fb8bead71` |
| `camion.glb` | `66` | `66` | `284 260` | `10 501,7 Kio` | `bf3b51f2b9` |
| `tout_terrain.glb` | `113` | `113` | `271 716` | `11 694,3 Kio` | `dbd898cdd3` |
| `velo.glb` | `22` | `22` | `17 500` | `630,1 Kio` | `e68db86f79` |

## 5. Grille de références photographiques à compléter par ChatGPT

Conformément à `.agent/avis/T-200-codex.md` (point 2), chaque silhouette doit être adossée à **un ou plusieurs clichés individuels consultés**, avec **URL directe de la page de fichier** (pas une simple catégorie), **auteur**, **date du cliché** (ou de publication si date de prise absente, à préciser), **licence vérifiée** et **traits observés**. Aucune photo ne doit être copiée dans le dépôt ; chaque maillage reste un **dessin original** (aucun logo, aucun nom commercial, aucune copie de modèle existant).

| Silhouette du jeu | URL individuelle du cliché | Auteur | Date | Licence | Traits généraux observés (proportions, gabarit, livrée/équipement) | Écarts / confirmation dessin original |
| --- | --- | --- | --- | --- | --- | --- |
| `taxi` (berline / hayon jaune Douala) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `berline` (compacte japonaise courante) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `citadine` (petite voiture de ville) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `monospace` (monospace compact familial) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `moto_taxi_125` (benskin 125 Douala) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `moto_route_125` (moto utilitaire 125) | *À renseigner par ChatGPT* | — | — | — | — | — |
| `car` (minibus / car de transport urbain) | *À renseigner par ChatGPT* | — | — | — | — | — |

## 6. Protocole de reprise recommandé

1. **Relais ChatGPT (en ligne)** : renseigner le tableau de la section 5 avec des clichés individuels datés et sous licence libre vérifiée (ex. Wikimedia Commons, pages `File:...`) pour les 7 silhouettes, et confirmer si `T-219` (PR #62, motos 125 `VALIDEE`) reste dans un lot séparé ou intégré au périmètre final de `T-200`.
2. **Préchargement / clone complet sur poste hôte** : récupérer l'ensemble des blobs de `bfedfbf1f0b80a9df59ed1e089862ed3ca4a5943`, `2e8eebbd8a1486a3e4fe333ec7466e90189b523c` (et, si retenu, `7fac51b883` / `876cd258b7`).
3. **Réconciliation sur branche dédiée** : réunir sur une branche unique partant de `developpement/regles-missions` (`b956658`) les apports PR #59 (`bfedfbf`), la reprise minibus/mesures Codex (`2e8eebb`) et les références photographiques validées de ChatGPT.
4. **Contrôle final Godot 4.8** : vérifier les 7 silhouettes (proche + loin, plaques, dégâts, occupants, feux), rejouer le comparatif appels de dessin et triangles `ece8d4b` vs révision finale, et exécuter la suite complète `scripts/verifier-ville.sh`.
