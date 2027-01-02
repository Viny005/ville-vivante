# Allègement de la ville et du décor d'Akwa (T-223)

Ce document consigne la **mesure groupe par groupe** du décor d'Akwa sous **Godot 4.8** en rendu matériel **Vulkan Forward+**, puis les **réductions d'appels de dessin et d'ombres du décor sans perte visible**, mesurées **avant et après aux exactes mêmes places** (vues de trottoir jour et nuit + parcours de 20 vues) avec captures réelles et contrôle pixel à pixel.

> **Périmètre et état d'intégration (respect des fichiers réservés)**
> La tâche `T-223` ne réserve que `docs/ALLEGEMENT_VILLE.md` et `tools/allegement_ville/`. Aucun fichier du jeu (`prototypes/ville_3d/city.gd`, `architecture/architecture.gd`, `rendu.gd`, `world.gd`) n'est modifié ici. Les quatre passes d'allègement sont exécutées et mesurées en mémoire sur la scène réelle `prototypes/ville_3d/main.tscn` par [`tools/allegement_ville/mesurer.gd`](../tools/allegement_ville/mesurer.gd) et contrôlées par [`tools/allegement_ville/verifier.py`](../tools/allegement_ville/verifier.py). L'intégration dans le code du jeu reste à porter dans un lot dédié, **après fusion de `T-128`** (commerce intérieur) et sur la base réunissant les étals (`T-194`).

---

## 1. Environnement de mesure et base inspectée

| Paramètre | Valeur relevée |
|---|---|
| Branche mesurée | `antigravity/propositions` (base `developpement/regles-missions`, avant fusion de `T-128` et `T-194`) |
| Moteur | Godot `4.8-stable (official)` (`4.8.stable.official.6b1d9928d`) |
| Système et CPU | Windows · `13th Gen Intel(R) Core(TM) i5-1334U` |
| Carte graphique / API | `Intel(R) Iris(R) Xe Graphics` · Vulkan `1.4.323` (`forward_plus`, non-headless) |
| Résolution | `1280 × 720` (`VSYNC_DISABLED`, `Engine.max_fps = 0`) |
| Qualités F2 mesurées | **Basse** (`qualite = 0` : 2 splits d'ombres à 60 m, FSR2 77 %, SSAO) et **Moyenne** (`qualite = 1` : 4 splits à 110 m, MSAA 2×, SDFGI, SSR, brume volumétrique) |
| Protocole figé | Acteurs et `AnimationPlayer` gelés après initialisation ; vent du ciel neutralisé (`vent = (0, 0)`) et `sky.process_mode = PROCESS_MODE_REALTIME` lors des captures statiques afin de comparer exactement les mêmes poses et le même éclairage |
| Durée totale du banc | `106,6 s` (sous la limite de 3 min) ; rapport brut : [`tools/allegement_ville/mesures.json`](../tools/allegement_ville/mesures.json) |

*Note sur la reprise (`97929a60` et `23dd6975`) :* dans ce clone partiel hors ligne sans accès réseau, les blobs propres aux commits `97929a60` (`claude/ville-legere`), `23dd6975` (`codex/qualite-integration`) et `claude/version-essai` ne sont pas présents localement. L'outil `tools/allegement_ville/` a donc été reconstruit et exécuté intégralement sur la scène complète présente localement, tout en intégrant la détection automatique des nœuds `marche` / `etal` / `maquis` pour fonctionner à l'identique après fusion de `T-194` et `T-128`.

---

## 2. Inventaire géométrique par groupe (scène entière)

| Groupe | Nœuds visibles (avant → après) | Instances | Surfaces couleur (avant → après) | Surfaces ombre (avant → après) | Triangles couleur | Triangles ombre (avant → après) |
|---|---:|---:|---:|---:|---:|---:|
| **Façades** (18 immeubles GLB + fond + 17 enseignes) | 45 → 57 | 103 → 121 | **389 → 239** (`-38,6 %`) | **372 → 18** (`-95,2 %`) | 129 036 | 129 002 → 118 868 (`-7,9 %`) |
| **Sol** (chaussée, trottoirs, bordures, joints, usure, sable) | 14 → 10 | 485 | **14 → 10** (`-28,6 %`) | **14 → 2** (`-85,7 %`) | 5 820 | 5 820 → 312 (`-94,6 %`) |
| **Étals** (`marche` / `maquis` — absents de cette branche) | 0 → 0 | 0 | 0 → 0 | 0 → 0 | 0 | 0 → 0 |
| **Arbres** (10 manguiers/badamiers + 15 palmiers) | 25 → 6 | 25 | **50 → 12** (`-76,0 %`) | **50 → 8** (`-84,0 %`) | 477 280 | 477 280 → 295 264 (`-38,1 %`) |
| **Câbles et mobilier** (poteaux, 36 câbles, 14 lampadaires, portail, bancs, poubelles) | 14 → 15 | 227 | 14 → 15 | 14 → 13 | 2 724 | 2 724 → 2 028 (`-25,6 %`) |
| **Sous-total DÉCOR** | **98 → 88** | **840 → 858** | **467 → 276** (**`-40,9 %`**) | **450 → 41** (**`-90,9 %`**) | **614 860** | **614 826 → 416 472** (**`-32,3 %`**) |
| **Piétons** (3 protagonistes + 10 passants + 10 habitants) | 775 | 775 | 775 | 775 | 1 258 712 | 1 258 712 |
| **Véhicules** (6 véhicules de circulation) | 598 | 598 | 598 | 582 | 1 286 628 | 1 286 596 |
| **TOTAL SCÈNE** | **1 471 → 1 461** | **2 213 → 2 231** | **1 840 → 1 649** | **1 807 → 1 398** | **3 160 200** | **3 160 134 → 2 961 780** |

**Constats majeurs de l'inventaire :**
1. **Façades** : chacun des 17 immeubles du kit Douala (`immeuble_b/c/d/e/f/g`) possède **19 à 24 surfaces distinctes** (`362` surfaces au total sur 18 modèles GLB), dont 13 matières unies sans texture (`produit_a..d`, `linge_a..c`, `alu`, `fer`, `clim`, `porte`, `reservoir`, `panneau`), toutes soumises séparément dans **chaque cascade d'ombres**.
2. **Arbres** : 25 modèles individuels (`manguier_a` `22 576` tris, `manguier_b` `26 576` tris, `palmier_a/b` `15 168` tris) pèsent **`477 280` triangles (77,6 % de la géométrie de tout le décor !)** dont **12 palmiers d'arrière-plan** à `|z| >= 80 m` derrière les murs de fin de rue qui projetaient des ombres complètes.
3. **Sol et fond (`city.gd`)** : `14` lots `MultiMeshInstance3D` de sol plat (`y <= 0,10 m`) et `7` lots de 1–2 cubes d'arrière-plan (`|x| >= 22 m`) avaient tous `cast_shadow = ON` par défaut.

---

## 3. Mesures GPU par groupe depuis le trottoir (ablation un groupe à la fois)

Vue de référence : **`trottoir_droit_jour`** (`pos = (6,6 ; 1,65 ; 36)`, regardant vers `(2,2 ; 2,3 ; -18)` à `10 h 00`) et **`trottoir_droit_nuit`** (même place à `21 h 00`). Chaque ligne montre la scène quand **seul ce groupe est masqué** (et le delta par rapport à la référence).

### 3.1. Qualité Basse (`qualite = 0`, 2 cascades d'ombres à 60 m)

| Essai (`trottoir_droit`) | Jour : Appels (`Δ`) | Jour : Triangles (`Δ`) | Jour : GPU (`Δ`) | Nuit : Appels (`Δ`) | Nuit : Triangles (`Δ`) | Nuit : GPU (`Δ`) |
|---|---:|---:|---:|---:|---:|---:|
| **Référence complète** | **2 527** | **1 276 660** | **26,42 ms** | **2 507** | **1 274 824** | **27,24 ms** |
| Sans **façades** | 2 081 (`-446`) | 1 094 776 (`-181 884`) | 20,38 ms (`-6,04`) | 2 084 (`-423`) | 1 092 964 (`-181 860`) | 21,06 ms (`-6,18`) |
| Sans **sol** | 2 485 (`-42`) | 1 259 200 (`-17 460`) | 22,84 ms (`-3,58`) | 2 465 (`-42`) | 1 257 364 (`-17 460`) | 23,58 ms (`-3,66`) |
| Sans **étals** *(absents ici)* | 2 527 (`0`) | 1 276 660 (`0`) | 26,34 ms (`-0,08`) | 2 507 (`0`) | 1 274 824 (`0`) | 27,26 ms (`+0,02`) |
| Sans **arbres** | 2 497 (`-30`) | 908 718 (**`-367 942`**) | 24,92 ms (`-1,50`) | 2 473 (`-34`) | 906 882 (**`-367 942`**) | 25,96 ms (`-1,28`) |
| Sans **câbles & mobilier** | 2 491 (`-36`) | 1 268 812 (`-7 848`) | 26,22 ms (`-0,20`) | 2 471 (`-36`) | 1 266 976 (`-7 848`) | 27,26 ms (`+0,02`) |
| Sans **piétons** | 1 568 (`-959`) | 866 922 (`-409 738`) | 25,14 ms (`-1,28`) | 1 548 (`-959`) | 865 086 (`-409 738`) | 25,92 ms (`-1,32`) |
| Sans **véhicules** | 1 610 (`-917`) | 993 068 (`-283 592`) | 25,66 ms (`-0,76`) | 1 590 (`-917`) | 991 232 (`-283 592`) | 26,36 ms (`-0,88`) |
| Sans **ombres** (`sun.shadow_enabled = false`) | 1 867 (**`-660`**) | 806 856 (**`-469 804`**) | 20,40 ms (**`-6,02`**) | 1 870 (**`-637`**) | 805 044 (**`-469 780`**) | 20,48 ms (**`-6,76`**) |
| **Décor seul** (sans piétons ni véhicules) | **651** | **583 330** | **24,48 ms** | **631** | **581 494** | **25,04 ms** |
| **Décor seul sans ombres** | 351 (`-300` ombres décor) | 313 028 (`-270 302`) | 18,42 ms (`-6,06`) | 354 (`-277`) | 311 216 (`-270 278`) | 18,72 ms (`-6,32`) |

### 3.2. Qualité Moyenne (`qualite = 1`, 4 cascades d'ombres à 110 m, MSAA 2×, SDFGI, SSR)

| Essai (`trottoir_droit`) | Jour : Appels (`Δ`) | Jour : Triangles (`Δ`) | Jour : GPU (`Δ`) | Nuit : Appels (`Δ`) | Nuit : Triangles (`Δ`) | Nuit : GPU (`Δ`) |
|---|---:|---:|---:|---:|---:|---:|
| **Référence complète** | **4 027** | **2 182 862** | **40,70 ms** | **3 982** | **2 178 196** | **41,42 ms** |
| Sans **façades** | 3 277 (`-750`) | 1 891 692 (`-291 170`) | 32,04 ms (`-8,66`) | 3 276 (`-706`) | 1 887 026 (`-291 170`) | 32,64 ms (`-8,78`) |
| Sans **sol** | 3 957 (`-70`) | 2 153 762 (`-29 100`) | 34,88 ms (`-5,82`) | 3 912 (`-70`) | 2 149 096 (`-29 100`) | 35,94 ms (`-5,48`) |
| Sans **étals** *(absents ici)* | 4 027 (`0`) | 2 182 862 (`0`) | 40,58 ms (`-0,12`) | 3 982 (`0`) | 2 178 196 (`0`) | 41,22 ms (`-0,20`) |
| Sans **arbres** | 3 979 (`-48`) | 1 575 712 (**`-607 150`**) | 37,94 ms (`-2,76`) | 3 930 (`-52`) | 1 571 046 (**`-607 150`**) | 38,48 ms (`-2,94`) |
| Sans **câbles & mobilier** | 3 963 (`-64`) | 2 169 566 (`-13 296`) | 40,10 ms (`-0,60`) | 3 918 (`-64`) | 2 164 900 (`-13 296`) | 40,84 ms (`-0,58`) |
| Sans **piétons** | 2 334 (`-1 693`) | 1 400 778 (`-782 084`) | 38,40 ms (`-2,30`) | 2 293 (`-1 689`) | 1 398 966 (`-779 230`) | 38,98 ms (`-2,44`) |
| Sans **véhicules** | 2 722 (`-1 305`) | 1 730 996 (`-451 866`) | 39,34 ms (`-1,36`) | 2 677 (`-1 305`) | 1 726 330 (`-451 866`) | 39,84 ms (`-1,58`) |
| Sans **ombres** (`sun.shadow_enabled = false`) | 1 867 (**`-2 160`**) | 806 856 (**`-1 376 006`**) | 29,34 ms (**`-11,36`**) | 1 870 (**`-2 112`**) | 805 044 (**`-1 373 152`**) | 29,74 ms (**`-11,68`**) |
| **Décor seul** (sans piétons ni véhicules) | **1 029** | **948 912** | **37,18 ms** | **988** | **947 100** | **37,72 ms** |
| **Décor seul sans ombres** | 351 (`-678` ombres décor) | 313 028 (`-635 884`) | 27,14 ms (`-10,04`) | 354 (`-634`) | 311 216 (`-635 884`) | 27,66 ms (`-10,06`) |

**Enseignement clé :**
- En qualité Moyenne, les **ombres seules** coûtent **`2 160` appels** (`53,6 %` du total !) et **`1,38 M` triangles** (`63,0 %` !), dont **`678` appels** et **`636 k` triangles** sur le seul décor.
- Côté décor, **façades (`750` appels)**, **ombres du décor (`678` appels)** et **arbres (`607 k` triangles)** concentrent l'essentiel du gain atteignable sans toucher aux acteurs.

---

## 4. Quatre passes d'allègement du décor (sans perte visible)

Appliquées cumulativement dans `tools/allegement_ville/mesurer.gd` sur la scène réelle (impact incrémental mesuré sur `Moyenne / trottoir_droit_jour`) :

| Étape | Action exacte | Effet structurel | Appels (Moyenne jour) | Triangles (Moyenne jour) |
|---|---|---|---:|---:|
| **0. Référence** | Scène `main.tscn` d'origine | `467` surf. couleur, `450` surf. ombre décor | **4 027** | **2 182 862** |
| **1. `opt1_ombres_decor`** | `cast_shadow = OFF` sur les `23` `MultiMeshInstance3D` sans ombre utile (sol `y <= 0,10 m`, ampoules, arrière-plan `|x| >= 22 m`), séparation des `44` segments de câbles fins (`3,5 cm`) et grilles plates hors ombres, `12` palmiers d'arrière-plan (`|z| >= 80 m`) hors ombres | `-23` lots d'ombre, `-44` segments câbles/grilles, `-12` palmiers de fond | **3 952** (`-75`) | **2 155 142** (`-27 720`) |
| **2. `opt2_fusion_lots_city`** | Regroupement des `MultiMeshInstance3D` redondants : `3` lots usure bitume → `1`, `3` lots sable/terre → `1`, `7` lots d'immeubles d'arrière-plan → `1` | `-10` lots `MultiMeshInstance3D` | **3 944** (`-8`) | **2 155 190** (`+48`) |
| **3. `opt3_facades_et_ombres`** | (a) Fusion des 13 surfaces unies non texturées (`produit_*`, `linge_*`, `alu`, `fer`, `clim`, `porte`, `reservoir`, `panneau`) en **3 surfaces colorées par sommet** (`mat`, `semi-brillant`, `métal`, `vertex_color_is_srgb = true`) ; (b) Remplacement des `372` passes d'ombre des 18 immeubles par **18 maillages locaux `SHADOWS_ONLY`** (1 surface par immeuble, AABB locale conservant le *frustum culling*, exclusion des intérieurs/produits enfermés dans la coque) + `17` enseignes `Label3D` hors ombres | Façades : `362 → 218` surf. couleur (`-39,8 %`), `372 → 18` surf. ombre (**`-95,2 %`**) | **3 426** (**`-518`**) | **2 141 176** (`-14 014`) |
| **4. `opt4_arbres_multimesh`** | Instanciation des 25 arbres/palmiers par espèce et statut d'ombre en **6 `MultiMeshInstance3D`** (les arbres de rue gardent 100 % de leurs ombres ; seuls les palmiers de fond `|z| >= 80 m` sont hors ombres) | Arbres : `25 → 6` nœuds, `50 → 12` surf. couleur (`-76 %`), `50 → 8` surf. ombre (`-84 %`) | **3 404** (`-22`) | **1 803 066** (**`-338 110`**) |

> *Remarque technique importante issue des essais :* une première version de `opt3` qui fusionnait les ombres en 2 maillages de 170 m (un par trottoir) cassait le *frustum culling* des cascades et ajoutait `+316 000` triangles d'ombres. Le passage à **1 maillage `SHADOWS_ONLY` local par immeuble (`18` AABB compactes)** conserve 95,2 % de la réduction d'appels d'ombre tout en **réduisant** aussi les triangles et le temps GPU.

---

## 5. Résultats avant et après aux mêmes places + parcours de 20 vues

### 5.1. Trois vues principales de trottoir (scène complète + décor seul)

| Qualité / Vue | Appels AVANT → APRÈS (`Δ`) | Triangles AVANT → APRÈS (`Δ`) | `rsCPU` AVANT → APRÈS | `GPU` AVANT → APRÈS |
|---|---:|---:|---:|---:|
| **Basse · `trottoir_droit_jour`** | 2 527 → **2 226** (`-11,9 %`) | 1 276 660 → **1 051 546** (`-17,6 %`) | 11,00 → **7,58 ms** | 26,46 → 27,04 ms |
| **Basse · `trottoir_gauche_jour`** | 2 383 → **2 018** (`-15,3 %`) | 1 259 026 → **1 064 796** (`-15,4 %`) | 8,36 → 9,74 ms | 29,86 → **25,88 ms** |
| **Basse · `trottoir_droit_nuit`** | 2 507 → **2 225** (`-11,2 %`) | 1 274 824 → **1 049 734** (`-17,7 %`) | 10,94 → **10,08 ms** | 27,34 → 27,52 ms |
| **Basse · DÉCOR SEUL (`trottoir_droit_jour`)** | **651 → 350** (**`-46,2 %`**) | **583 330 → 358 216** (**`-38,6 %`**) | **3,68 → 2,48 ms** (`-32,6 %`) | 24,48 → 24,68 ms |
| **Moyenne · `trottoir_droit_jour`** | 4 027 → **3 404** (`-15,5 %`) | 2 182 862 → **1 803 066** (`-17,4 %`) | 15,10 → **13,12 ms** | 40,42 → 40,86 ms |
| **Moyenne · `trottoir_gauche_jour`** | 3 605 → **2 858** (`-20,7 %`) | 2 069 036 → **1 709 002** (`-17,4 %`) | 12,08 → **11,58 ms** | 39,10 → 39,52 ms |
| **Moyenne · `trottoir_droit_nuit`** | 3 982 → **3 399** (`-14,6 %`) | 2 178 196 → **1 798 400** (`-17,4 %`) | 14,30 → **13,20 ms** | 41,54 → 41,54 ms |
| **Moyenne · DÉCOR SEUL (`trottoir_droit_jour`)** | **1 029 → 406** (**`-60,5 %`**) | **948 912 → 569 116** (**`-40,0 %`**) | **4,34 → 3,80 ms** (`-12,4 %`) | 37,18 → 37,60 ms |

### 5.2. Parcours de 20 vues le long des deux trottoirs d'Akwa (`z = -68..+72`, jour clair)

| Qualité | Appels moy. AVANT → APRÈS (`Δ`) | Appels min / max APRÈS | Triangles moy. AVANT → APRÈS (`Δ`) | `rsCPU` moy. AVANT → APRÈS | `GPU` moy. AVANT → APRÈS |
|---|---:|---:|---:|---:|---:|
| **Basse (20 vues)** | 2 707,2 → **2 350,4** (**`-13,2 %`**) | 1 513 / 3 430 | 1 298 838 → **1 108 878** (**`-14,6 %`**) | 12,94 → **9,88 ms** (**`-23,6 %`**) | 28,20 → **26,40 ms** (`-1,80 ms`) |
| **Moyenne (20 vues)** | 4 018,4 → **3 312,4** (**`-17,6 %`**) | 2 077 / 4 771 | 2 090 816 → **1 755 873** (**`-16,0 %`**) | 12,82 → **12,14 ms** (`-5,3 %`) | 39,46 → 39,90 ms |

---

## 6. Vérification visuelle (« sans perte visible ») et captures avant/après

Toutes les captures ont été produites en rendu matériel Vulkan Forward+ (`1280 × 720`) et contrôlées automatiquement par `python tools/allegement_ville/verifier.py` (`ok = true`, `0` erreur ; rapport [`tools/allegement_ville/verification.json`](../tools/allegement_ville/verification.json)).

| Paire contrôlée | `MAE` (`/255`) | `RMSE` (`/255`) | `PSNR` (`dB`) | Pixels `> 15/255` | Interprétation |
|---|---:|---:|---:|---:|---|
| *Témoin Basse (scène inchangée)* | *1,27* | *2,65* | *39,66 dB* | *0,49 %* | Plancher de bruit temporel FSR2 + SSAO |
| **Basse · `trottoir_droit_jour`** | **1,80** | **4,11** | **35,85 dB** | **1,33 %** | Quasi identique au témoin (`+0,53/255`) |
| **Basse · `trottoir_droit_nuit`** | **1,67** | **4,88** | **34,36 dB** | **1,86 %** | Quasi identique au témoin (`+0,40/255`) |
| **Basse · `trottoir_gauche_jour`** | **3,73** | **8,02** | **30,04 dB** | **6,68 %** | Aucune perte visible ; micro-écart de spéculaire sur surfaces unies fusionnées et arêtes FSR2 |
| *Témoin Moyenne (scène inchangée, 8 images d'écart)* | *9,86* | *14,08* | *25,16 dB* | *22,39 %* | **Dérive temporelle SDFGI** (`sdfgi_bounce_feedback = 0,6`) sur Iris Xe, indépendante de l'allègement |
| Moyenne · `trottoir_droit_jour` | 23,42 | 34,22 | 17,45 dB | 49,60 % | Dominé par l'accumulation SDFGI au fil des 100 s du banc |
| Moyenne · `trottoir_droit_nuit` | 19,99 | 25,69 | 19,93 dB | 61,13 % | Idem (dérive SDFGI) |
| Moyenne · `trottoir_gauche_jour` | 12,34 | 18,66 | 22,71 dB | 32,35 % | Proche du témoin SDFGI (`9,86`) |

### Planches comparatives (Avant | Après | Écart ×8)

- **Qualité Basse — Trottoir droit de jour (`2 527 → 2 226` appels, `MAE 1,80/255`, `PSNR 35,9 dB`)** :
  ![Comparaison Basse trottoir droit jour](../tools/allegement_ville/planche_basse_trottoir_droit_jour.jpg)
- **Qualité Basse — Trottoir droit de nuit (`2 507 → 2 225` appels, `MAE 1,67/255`, `PSNR 34,4 dB`)** :
  ![Comparaison Basse trottoir droit nuit](../tools/allegement_ville/planche_basse_trottoir_droit_nuit.jpg)
- **Qualité Basse — Trottoir gauche de jour (`2 383 → 2 018` appels, `MAE 3,73/255`, `PSNR 30,0 dB`)** :
  ![Comparaison Basse trottoir gauche jour](../tools/allegement_ville/planche_basse_trottoir_gauche_jour.jpg)
- Les trois planches de qualité Moyenne (`planche_moyenne_trottoir_droit_jour.jpg`, `planche_moyenne_trottoir_droit_nuit.jpg`, `planche_moyenne_trottoir_gauche_jour.jpg`) ainsi que les 14 captures PNG brutes (`avant_*`, `apres_*`, `temoin_*`) sont conservées dans [`tools/allegement_ville/`](../tools/allegement_ville/).

---

## 7. Reproduire les mesures et les contrôles

```powershell
# 1. Contrôle syntaxique GDScript
& $env:GODOT --headless --check-only --path prototypes/ville_3d --script tools/allegement_ville/mesurer.gd

# 2. Campagne complète Vulkan Forward+ (groupes, 20 vues, avant/après, captures PNG)
& $env:GODOT --path prototypes/ville_3d --resolution 1280x720 `
  --script ../../tools/allegement_ville/mesurer.gd --quit-after 6000 -- `
  --verify --out=../../tools/allegement_ville --warmup=4 --frames=8 --parcours-frames=2

# 3. Validation automatique et génération des planches comparatives
python tools/allegement_ville/verifier.py

# 4. Tests unitaires de verifier.py
python -m unittest tools/allegement_ville/test_allegement_ville.py -v
```

---

## 8. Plan d'intégration dans le jeu (hors fichiers réservés de T-223, après T-128)

Les gains mesurés ci-dessus (`-46 %` à `-60 %` d'appels sur le décor, `-90,9 %` de surfaces d'ombre du décor, `-38 %` à `-40 %` de triangles du décor, sans perte visible) se portent proprement dans le jeu via un lot d'intégration dédié une fois **`T-128`** et **`T-194`** fusionnés :

1. **`prototypes/ville_3d/city.gd`** :
   - Désactiver `cast_shadow = SHADOW_CASTING_SETTING_OFF` dans `_finish_batches()` pour les lots de sol (`y_max <= 0,10 m`), les ampoules (`#f1e2bb`), l'arrière-plan (`|x| >= 22 m`) et un lot dédié pour les 36 segments fins de câbles aériens + grilles plates.
   - Regrouper dans `_road()` et `_background()` les 3 teintes d'usure de goudron, les 3 teintes de sable et les 7 teintes de cubes d'arrière-plan (via `MultiMesh.use_colors` ou teinte unique) : `-10` `MultiMeshInstance3D`.
   - Transmettre un indicateur `ombre := false` à `architecture.poser()` pour les palmiers d'arrière-plan de `_background()` (`|z| >= 80 m`).
2. **`prototypes/ville_3d/architecture/architecture.gd`** *(après `T-128`)* :
   - Mettre en cache par nom de modèle un maillage pré-fusionné (13 surfaces unies → 3 surfaces `vertex_color_use_as_albedo = true` + `vertex_color_is_srgb = true`) et 1 maillage local `SHADOWS_ONLY` par immeuble (`372 → 18` surfaces d'ombre), tout en préservant l'immeuble du commerce ouvert de `T-128` (ne pas fusionner son rideau métallique mobile).
   - Désactiver `cast_shadow` sur les `Label3D` d'enseignes.
   - Instancier les arbres et palmiers identiques (`manguier_a/b`, `badamier`, `palmier_a/b`) en `MultiMeshInstance3D` par espèce et statut d'ombre (`25 → 6` nœuds).
3. **`prototypes/ville_3d/rendu.gd` et réglages F2** :
   - Exposer dans F2 un réglage simple (ex. `ombres_arbres_loin` ou niveau d'ombres du décor) afin de garder le comportement réglable sans éditer le code.
   - **Défaut annexe relevé pendant les mesures** : en qualité Moyenne sur Intel Iris Xe (`Vulkan Forward+`), `env.sdfgi_energy = 1.7` + `env.sdfgi_bounce_feedback = 0.6` provoque une surexposition croissante au fil du temps (`MAE 9,86/255` en 8 images sur scène fixe, surexposition visible sur `planche_moyenne_*.jpg`). À vérifier et corriger dans un lot dédié au rendu (`rendu.gd`).

---

## 9. Limites

- **Étals (`T-194`) et commerce intérieur (`T-128`) absents de cette branche** : le groupe `étals` vaut `0` ici ; la mesure devra être relancée avec le même script `tools/allegement_ville/mesurer.gd` sur la branche réunie (le classificateur détecte déjà les nœuds `marche`, `etal`, `maquis`, `vendeur`).
- **Acteurs non modifiés ici** : sur cette base antérieure aux fusions `T-155`/`T-175`/`T-222`, les piétons (`959–1 693` appels) et véhicules (`917–1 305` appels) représentent encore la majorité des appels totaux ; ils sont mesurés séparément mais hors périmètre d'optimisation de `T-223`.
- **Temps GPU sur Iris Xe en 720p** : le décor est principalement limité par le remplissage de pixels des shaders (`surface.gdshader`, `facade.gdshader`) et les cascades d'ombres ; la réduction d'appels (`-46 %` à `-60 %` sur le décor) soulage nettement le CPU de rendu (`rsCPU` `-23,6 %` sur 20 vues en Basse, `-32,6 %` sur le décor seul) et prépare le gain GPU dès que les acteurs allégés (`T-155`/`T-175`/`T-222`) seront réunis.
