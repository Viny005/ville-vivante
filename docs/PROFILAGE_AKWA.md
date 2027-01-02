# Profilage d'une image de la rue d'Akwa en qualité basse (`c25e1d5`)

Ce document présente les mesures réelles exécutées sur le code exact de la pull request #30 (`claude/rendu-akwa`, commit `c25e1d531998b2ea0426cd48877e318c5e2b095d`), en **1920 × 1080**, **qualité basse de jour** (`rue de jour`, vue `VUES[0]` de `mesurer_fluidite.gd`), sur l'ordinateur cible sous Windows avec **Godot 4.8** en rendu matériel **Vulkan Forward+**.

Aucun chiffre n'est extrapolé ni inventé : chaque valeur provient directement d'une exécution mesurée sur `c25e1d5`.

---

## 1. Synthèse : d'où viennent les ~20 ms non expliquées sur ~61 ms ?

Dans `mesurer_fluidite.gd` en 1920 × 1080 qualité basse de jour, on reproduit immédiatement le constat de départ :

- **Temps mesuré par image** : **`57,1 ms`** (`17,5 images/s`, pire image `130,4 ms`) dans `mesurer_fluidite.gd`, et **`55,6 à 58,6 ms`** (`17,1–18,0 images/s`) dans les références instrumentées.
- **Ce que `mesurer_fluidite.gd` affiche** : **`9,5 ms`** de rendu processeur (`rsCPU`) et **`28,4 ms`** de carte graphique (`GPU`), soit une somme brute de **`37,9 ms`** — laissant **`19,2 ms`** (environ **20 ms** sur 57–61 ms) apparemment inexpliquées.

Le profilage chronologique à 100 % du fil principal et les ablations un poste à la fois montrent que ces ~20 ms ne viennent **pas** de la carte graphique, mais de **deux mécanismes cumulés sur le processeur** :

1. **Un angle mort de comptabilité dans `mesurer_fluidite.gd` (tout le travail hors `RenderingServer` est invisible)** :
   - `mesurer_fluidite.gd` ne mesure que `viewport_get_measured_render_time_cpu + get_frame_setup_time_cpu` (`8,1–9,5 ms`) et `viewport_get_measured_render_time_gpu` (`28,4–29,3 ms`).
   - En Vulkan Forward+, le CPU et la GPU travaillent **en pipeline (en parallèle sur des images décalées)** : le temps réel d'image est $\max(\text{CPU total},\ \text{GPU + synchronisation})$, **pas** `rsCPU + GPU`.
   - Or, sur le fil principal CPU, **`36,8 à 39,3 ms` par image** (soit **66 à 67 %** du temps total !) sont passés dans la **boucle physique à 60 Hz** :
     - **`23,1 à 24,8 ms`** dans le GDScript de `world._physics_process` et ses appels synchrones (`move_and_slide` / `move_and_collide`) : **habitants** (`~10,2 ms`), **passants** (`~5,5 ms`), **circulation** (`~4,1 ms`), **`update_hud()`** (`~1,9 ms`), **protagonistes** (`~1,8 ms`), `update_detail` (`~0,7 ms`), caméra/pluie/éclairage (`~0,4 ms`) ;
     - **`13,8 à 14,5 ms`** dans le moteur **entre et après les ticks physiques** (`pEng`) : dont **`~7 à 8 ms/image`** déclenchés par les mises à jour de texte/mise en page de `update_hud()` à 60 Hz (flush `MessageQueue` / `Control` / `TextServer` après chaque tick physique) et **`~6 à 7 ms/image`** par le `flush` des transformations des ~450 nœuds modifiés à chaque tick + `PhysicsServer3D::step()`.
   - S'y ajoutent **`2,0–2,3 ms`** dans `_process` (`personnage_realiste._process` blend shapes faciaux + 31 `AnimationPlayer`), **`1,0–1,2 ms`** de synchronisation avant `frame_pre_draw`, et **`14,9–16,0 ms`** dans `RenderingServer::draw()` (`rsCPU` `9,0–9,4 ms` + soumission Vulkan / attente swapchain).
   - **Total mesuré sur le fil principal** : `24,75 + 14,52 + 1,97 + 1,02 + 15,95 + 0,42 = 58,63 ms` (**100,0 % expliqués**). Pendant ce temps, la GPU termine en **`29,13 ms`** et attend le CPU.

2. **Une spirale multiplicative des ticks physiques à 60 Hz (point fixe $T = T_{\text{hors-phys}} / (1 - c / 16{,}67)$)** :
   - Le projet fixe `physics_ticks_per_second = 60` (`16,67 ms` par tick) et `max_physics_steps_per_frame = 8`.
   - Un seul tick physique complet (`pScr + pEng`) coûte **`10,4 à 11,2 ms`** sur ce processeur, soit **62 à 67 %** d'une période de `16,67 ms`.
   - Comme la GPU seule impose déjà une image d'au moins `~28–35 ms`, Godot rattrape l'horloge en lançant **2 à 4 ticks physiques par image** (moyenne **`3,35 à 3,51` ticks/image** à `55,6–58,6 ms`). Ces ticks rallongent l'image CPU, ce qui force l'image suivante à exécuter encore plus de ticks : le facteur d'amplification $1 / (1 - c / 16{,}67)$ vaut **`2,6× à 3,0×`**.
   - **Preuves expérimentales directes** :
     - Couper **toute la logique `_physics_process`** (`A7` / `08`) fait tomber l'image de **`55,6–58,6 ms` à `35,3–36,4 ms`** (`27,5–28,4 images/s`, p95 `36,1–37,2 ms`), limité alors par la GPU (`27,0–28,1 ms`) + synchronisation.
     - Garder **toute la simulation active**, mais plafonner à **1 tick physique par image** (`Engine.max_physics_steps_per_frame = 1`, essais `A17` et `28`) fait tomber l'image de **`55,6–58,6 ms` à `36,6–37,3 ms`** (`26,8–27,3 images/s`), soit **`-19 à -22 ms` gagnées d'un coup** !
   - Cette proximité du pôle d'instabilité ($c \to 16{,}67\text{ ms}$) explique aussi pourquoi une simple variation de **`+0,7 ms/tick`** de la fréquence turbo du Core i5-1334U (partageant son enveloppe thermique avec l'Iris Xe intégrée) suffit à faire osciller le temps d'image entre **`45 ms`** (`2,6` ticks/image) et **`59–61 ms`** (`3,5–3,7` ticks/image), avec des pics `p95` à **`84–94 ms`** (pire image `130 ms`).

---

## 2. Environnement et protocole mesuré

| Paramètre | Valeur relevée |
|---|---|
| Commit mesuré | `c25e1d531998b2ea0426cd48877e318c5e2b095d` (PR #30, `claude/rendu-akwa`, 616/616 fichiers extraits dans un dossier temporaire isolé) |
| Moteur | Godot `4.8-stable (official)` (`4.8.stable.official.6b1d9928d`) |
| Système | Windows |
| Processeur | `13th Gen Intel(R) Core(TM) i5-1334U` (12 fils logiques) |
| Carte graphique | `Intel(R) Iris(R) Xe Graphics` (intégrée, `DEVICE_TYPE_INTEGRATED_GPU`) |
| API / Méthode de rendu | Vulkan `1.4.323`, `forward_plus` |
| Fenêtre / Viewport | `1920 × 1080` (`root.size = (1920, 1080)`, écran `1920 × 1200` 60 Hz, échelle OS 1,5) |
| Qualité testée | `Basse` (`qualite = 0` de `rendu.gd` : échelle interne `77 %` = `1478 × 832` en `BILINEAR`, **`MSAA_2X` actif**, SSAO/SDFGI/SSR/brume volumétrique coupés, ombres 2 splits à 60 m sur atlas 2048 px, `VSYNC_DISABLED`, `Engine.max_fps = 0`) |
| Vue testée | `rue de jour` (`VUES[0]` de `mesurer_fluidite.gd` : 10 h 00 = minute `600`, météo `clear`, orientation `0.0`, inclinaison `-0.08`, position `(6.2, 0.12, 35)`) |
| Physique | `physics_ticks_per_second = 60` (`16,67 ms/tick`), `max_physics_steps_per_frame = 8` |
| Inventaire de scène (`lot3`, après 60 images) | `12` habitants, `10` passants, `3` protagonistes (`25` `CharacterBody3D` humains), `6` véhicules (`32` `PhysicsBody3D`), `31` `Skeleton3D` (`14` visibles), `31` `AnimationPlayer` actifs, `3 723` `MeshInstance3D` (`2 339` visibles), `639` maillages à *blend shapes* |

### Principe de mesure (sans modifier `c25e1d5`)

1. **Référence directe** : exécution sans modification de `mesurer_fluidite.gd` en `1920×1080` :
   ```powershell
   & $env:GODOT --path <copie-c25e1d5>/prototypes/ville_3d --resolution 1920x1080 `
     --script res://mesurer_fluidite.gd --quit-after 3000 -- --verify --qualites=0 --attente=60 --images=120
   ```
2. **Profilage instrumenté (trois lots séparés, chacun sous 2 min 15 s)** : un script `SceneTree` externe (hors dépôt) attache deux sondes `ProbeFirst` (`priority = -10000`) et `ProbeLast` (`priority = +10000`) ainsi que les signaux `RenderingServer.frame_pre_draw` et `frame_post_draw`. Chaque image est découpée en **6 tranches strictement contiguës dont la somme vaut 100,0 % de `frame_ms`** :
   - `pScr` : somme des durées `ProbeFirst._physics_process → ProbeLast._physics_process` sur tous les ticks de l'image (GDScript + `move_and_slide` / `move_and_collide` / `intersect_ray`) ;
   - `pEng` : temps moteur hors GDScript durant la boucle physique, scindé en `b` (entre ticks consécutifs) et `a` (entre le dernier tick physique et `ProbeFirst._process`) ;
   - `proc` : `ProbeFirst._process → ProbeLast._process` (`personnage_realiste._process`, `geste_telephone._process`, `AnimationPlayer`, etc.) ;
   - `pre` : `ProbeLast._process → frame_pre_draw` (synchronisation des transformations, squelettes, `RenderingServer`) ;
   - `draw` : `frame_pre_draw → frame_post_draw` (enregistrement CPU `rsCPU` + soumission Vulkan / attente swapchain) ;
   - `wait` : `frame_post_draw →` début du tick physique suivant (événements OS / fin d'itération).
3. **Ablations contrôlées** :
   - **Lot 1** (`25` images de chauffe, `60` mesurées) : logique seule, physique et postes complets.
   - **Lot 2** (`25` chauffe, `60` mesurées) : animations, *blend shapes*, silhouettes, ombres, MSAA, résolution interne (`0,50` / `0,25`), ancien rendu, HUD masqué, caméra vide (`cull_mask = 0`), `max_physics_steps_per_frame = 1`.
   - **Lot 3** (`60` images de pré-chauffe globale, restauration des positions/vitesses entre chaque essai, `20` chauffe, `50` mesurées, référence répétée en début et fin) : élimine la dérive de position des véhicules/passants (`2 935–2 947` appels constants sur les références).

---

## 3. Reproduction de la référence (`mesurer_fluidite.gd`)

Sortie exacte de `mesurer_fluidite.gd` (`--qualites=0 --attente=60 --images=120`, 1920 × 1080) :

| Vue | Qualité | Images/s | Temps moyen / image | Pire image | Processeur (`rsCPU`) | Carte graphique (`GPU`) | Somme naïve `rsCPU + GPU` | Écart non expliqué (`total − somme`) | Appels | Triangles | VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **rue de jour** | Basse | **17,5** | **57,1 ms** | 130,4 ms | **9,5 ms** | **28,4 ms** | 37,9 ms | **19,2 ms** | 2 813 | 1 501 226 | 1 629 Mo |
| pluie de nuit (témoin) | Basse | 17,5 | 57,1 ms | 539,3 ms | 8,8 ms | 33,9 ms | 42,7 ms | 14,4 ms | 2 359 | 1 331 106 | 1 633 Mo |

---

## 4. Décomposition chronologique exacte d'une image (100 % du temps)

Comparaison des trois régimes de référence mesurés en 1920 × 1080 qualité basse de jour :

| Phase sur le fil principal | `lot2 / 01` (régime ~59 ms) | `lot3 / A0` (natif, ~56 ms) | `lot3 / A1` (boost CPU, ~45 ms) | `lot3 / A18` (fin de lot, ~47 ms) |
|---|---:|---:|---:|---:|
| **Temps total / image (`frame_ms`)** | **58,63 ms** (`17,1 fps`) | **55,62 ms** (`18,0 fps`) | **44,80 ms** (`22,3 fps`) | **46,99 ms** (`21,3 fps`) |
| Médiane (`p50`) / `p95` | `53,06` / `94,14 ms` | `53,62` / `83,97 ms` | `43,91` / `61,59 ms` | `47,56` / `64,91 ms` |
| Ticks physiques / image (`60 Hz`) | **`3,51`** | **`3,35`** | **`2,63`** | **`2,84`** |
| 1. `pScr` (GDScript `_physics_process`) | **`24,75 ms`** (`7,05/t`) | **`23,05 ms`** (`6,89/t`) | **`17,42 ms`** (`6,62/t`) | **`18,48 ms`** (`6,51/t`) |
| 2. `pEng` (moteur entre/après ticks : `b + a`) | **`14,52 ms`** (`10,71 + 3,80`) | **`13,76 ms`** (`9,82 + 3,92`) | **`10,21 ms`** (`6,73 + 3,47`) | **`10,98 ms`** (`7,37 + 3,60`) |
| 3. `proc` (`_process` : animations + visages) | `1,97 ms` | `2,34 ms` | `1,71 ms` | `1,81 ms` |
| 4. `pre` (`_process` → `frame_pre_draw`) | `1,02 ms` | `1,18 ms` | `0,99 ms` | `0,97 ms` |
| 5. `draw` (`frame_pre_draw → frame_post_draw`) | `15,95 ms` | `14,89 ms` | `14,17 ms` | `14,41 ms` |
| 6. `wait` (`frame_post_draw` → tick suivant) | `0,42 ms` | `0,40 ms` | `0,31 ms` | `0,33 ms` |
| **Somme des 6 phases** | **`58,63 ms` (100 %)** | **`55,62 ms` (100 %)** | **`44,80 ms` (100 %)** | **`46,99 ms` (100 %)** |
| *Pour mémoire :* `rsCPU` (`setup + view`) | `9,38 ms` (`2,10 + 7,28`) | `9,01 ms` (`2,02 + 6,99`) | `8,14 ms` (`1,97 + 6,17`) | `8,43 ms` (`1,82 + 6,61`) |
| *Pour mémoire :* `GPU` (parallèle) | `29,13 ms` | `29,32 ms` | `28,59 ms` | `28,65 ms` |
| Appels / Triangles | `2 906` / `1,61 M` | `2 935` / `1,64 M` | `2 946` / `1,64 M` | `2 946` / `1,64 M` |

### Détail interne de `pScr` (micro-chronométrage par sous-poste de `world._physics_process`)

| Sous-poste logique | Coût / tick (`lot3 / A1`) | Coût / image (`lot3 / A1`, 2,63 t) | Coût / tick (`lot2 / 01`) | Coût / image (`lot2 / 01`, 3,51 t) | Part de `pScr` |
|---|---:|---:|---:|---:|---:|
| **Habitants** (`residents.tick` + `standings.tick`, 12 corps) | `2,65 ms` | **`6,98 ms`** | `2,89 ms` | **`10,15 ms`** | **~41 %** |
| **Passants** (`pedestrians.tick`, 10 corps) | `1,58 ms` | **`4,15 ms`** | `1,58 ms` | **`5,54 ms`** | **~23 %** |
| **Circulation** (`traffic.tick`, 6 véhicules) | `1,08 ms` | **`2,84 ms`** | `1,18 ms` | **`4,14 ms`** | **~17 %** |
| **HUD** (`update_hud()` appelé à 60 Hz !) | `0,48 ms` | **`1,27 ms`** | `0,53 ms` | **`1,85 ms`** | **~7 %** |
| **Protagonistes** (`characters.drive`, 3 corps) | `0,48 ms` | **`1,26 ms`** | `0,50 ms` | **`1,76 ms`** | **~7 %** |
| `update_detail()` (distance modèles détaillés) | `0,19 ms` | `0,50 ms` | `0,21 ms` | `0,74 ms` | ~3 % |
| `update_camera()` (lancer de rayon) | `0,07 ms` | `0,18 ms` | `0,06 ms` | `0,22 ms` | ~1 % |
| **Pluie** (`update_rain`, jour clair = 0 goutte) | `0,03 ms` | **`0,08 ms`** | `0,03 ms` | **`0,11 ms`** | < 0,5 % |
| `update_daylight()` (court-circuité hors changement de minute) | `0,02 ms` | `0,05 ms` | `0,03 ms` | `0,09 ms` | < 0,5 % |

> **Point critique sur `update_hud()`** : son temps propre en GDScript n'est que de `0,48–0,53 ms/tick`, mais en réaffectant `.text` sur les `Label` du HUD à chaque tick physique, il provoque **`~2,0 à 2,3 ms/tick` supplémentaires dans `pEng`** (`A6` : `pEng` chute de `10,21` à `4,93 ms`, soit `-5,28 ms` ; `lot1 / 07` : `10,14` à `3,98 ms` ; `lot2 / 25` : `14,52` à `4,36 ms`). Son coût CPU total réel est donc de **`~2,5 à 2,8 ms/tick`**, soit **`~6,6 à 10,0 ms/image`** !

---

## 5. Mesures en coupant un poste à la fois

### 5.1. Logique et physique (Lot 3, positions restaurées à chaque essai)

Référence du lot : **`A1_ref_instrumentee` = `44,80 ms` (`22,3 fps`)** au début et **`A18_ref_instrumentee_fin` = `46,99 ms` (`21,3 fps`)** à la fin ; **`A0_ref_native_debut` = `55,62 ms` (`18,0 fps`)**.

| Essai (un poste coupé à la fois) | Image (ms) | FPS | `p95` (ms) | Ticks/img | `pScr` (ms) | `pEng` (ms) | `proc` (ms) | `draw` (ms) | `rsCPU` (ms) | `GPU` (ms) | Appels |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `A0_ref_native_debut` (natif) | 55,62 | 18,0 | 83,97 | 3,35 | 23,05 | 13,76 | 2,34 | 14,89 | 9,01 | 29,32 | 2 935 |
| `A1_ref_instrumentee` (réf. début) | **44,80** | **22,3** | 61,59 | 2,63 | 17,42 | 10,21 | 1,71 | 14,17 | 8,14 | 28,59 | 2 946 |
| `A2_sans_habitants_logique` | **40,08** | 24,9 | 52,19 | 2,43 | **10,69** | 8,76 | 2,17 | 16,83 | 9,45 | 28,53 | 2 947 |
| `A3_sans_passants_logique` | 45,69 | 21,9 | 70,34 | 2,75 | 16,18 | 9,76 | 2,12 | 16,37 | 8,95 | 28,54 | 2 932 |
| `A4_sans_circulation_logique` | 44,32 | 22,6 | 69,61 | 2,65 | 16,07 | 9,94 | 2,09 | 14,66 | 8,14 | 28,06 | 2 852 |
| `A5_sans_pluie_logique` (jour clair) | 56,01 | 17,9 | 90,62 | 3,33 | 23,48 | 13,82 | 1,96 | 15,32 | 9,18 | 28,64 | 2 939 |
| `A5b_pluie_active_jour` (témoin `storm`, 800 gouttes) | 52,92 | 18,9 | 75,90 | 3,16 | 21,89 | 12,46 | 2,02 | 15,15 | 8,72 | **32,04** | 2 947 |
| `A6_sans_hud_update` | **42,57** | 23,5 | 63,41 | 2,59 | 17,34 | **4,93** | 2,05 | 16,75 | 9,42 | 28,54 | 2 937 |
| `A7_sans_logique_totale` (driver off) | **36,41** | **27,5** | **37,18** | 2,18 | **0,02** | **0,15** | 3,74 | 30,42 | 11,76 | 28,05 | 2 842 |
| `A8_sans_physique_moteur` (`PhysicsServer3D` off) | 43,89 | 22,8 | 67,28 | 2,63 | 16,88 | 9,24 | 1,75 | 14,69 | 8,24 | 28,58 | 2 950 |
| `A9_sans_physique_ni_logique` | **36,33** | **27,5** | **36,99** | 2,20 | **0,02** | **0,11** | 3,67 | 30,46 | 11,51 | 28,01 | 2 842 |
| `A17_max_1_phys_step` (`max_physics_steps = 1`) | **37,25** | **26,8** | **41,27** | **1,00** | **8,45** | **5,10** | 2,52 | 19,51 | 10,50 | 28,12 | 2 835 |
| `A18_ref_instrumentee_fin` (réf. fin) | **46,99** | **21,3** | 64,91 | 2,84 | 18,48 | 10,98 | 1,81 | 14,41 | 8,43 | 28,65 | 2 946 |

**Observations clés sur la logique et la physique :**

- **Variabilité thermique entre essais isolés** : sur les petits postes (`A3`, `A4`, `A5`), une variation CPU de ±0,4 ms/tick amplifiée par ~3× suffit à masquer ou inverser le gain brut en `frame_ms` (ex. en `A5`, `pScr/tick` passe temporairement de `6,62` à `7,06 ms/tick`, portant l'image à `56,01 ms` alors que `pluie` ne coûte que `0,03 ms/tick`). C'est pourquoi la colonne **coût par tick (`pScr/t`)** et le micro-chronométrage interne (§ 4) sont indispensables pour interpréter les ablations.
- **Lot 1 confirme les mêmes ordres de grandeur** (`01_ref = 46,63 ms` ; `02_sans_habitants = 41,18 ms` ; `04_sans_circulation = 40,95 ms` ; `07_sans_hud = 37,34 ms` avec `pEng = 3,98 ms` ; `08_sans_toute_logique = 35,27 ms` ; `09_sans_physique_moteur = 35,57 ms`).
- **Pluie de jour clair vs pluie active** : par temps `clear`, `update_rain()` coûte `0,08–0,11 ms/image` (`0` goutte) et `0 ms` GPU. Sous orage forcé de jour (`A5b` / `05b`, `800` gouttes), la logique passe à **`0,62–0,63 ms/image`** (`0,20 ms/tick`) et la **GPU prend `+3,45 à +3,84 ms`** (`28,59 → 32,04 ms` en `lot3`, `27,04 → 30,88 ms` en `lot1`).
- **Physique moteur vs physique synchrone** :
  - Désactiver `PhysicsServer3D.set_active(false)` seule (`A8`) ne retire que **`~0,97 ms`** à `pEng` (`10,21 → 9,24 ms`), et **`0,04 ms`** seulement quand la logique est coupée (`A9` vs `A7` : `0,15 → 0,11 ms`).
  - La raison est dans le code : `PhysicsServer3D.set_active(false)` coupe le pas automatique (`step`), mais **pas** les requêtes synchrones `move_and_slide()` (25 `CharacterBody3D`), `move_and_collide()` (6 véhicules) et `intersect_ray()` (caméra) appelées à chaque tick depuis GDScript, ni le `flush` des transformations dans `pEng`.
  - Un essai complémentaire (`lot2 / 29`, `collision_mask = 0` sur personnages et véhicules) a abaissé le coût par tick de `habitants` (`2,89 → 2,36 ms/t`), `passants` (`1,58 → 1,26 ms/t`) et `protagonistes` (`0,50 → 0,33 ms/t`), soit **`~1,0 ms/tick` (`~3–3,5 ms/image`)** attribuables directement aux tests de collision de `move_and_slide()`. *(Note : cet essai a laissé tomber les corps par gravité sous le sol et n'est pas utilisé pour évaluer le rendu GPU.)*

### 5.2. Postes complets coupés un à un (logique + visibilité + `process_mode`, Lot 3)

Couper un poste entièrement retire à la fois sa logique `_physics_process`, son `_process` (animations/visages), ses appels de dessin CPU (`rsCPU`) et ses triangles GPU :

| Poste coupé complètement | Image (ms) | Δ vs `A1` | FPS | `pScr` (ms) | `pEng` (ms) | `proc` (ms) | `rsCPU` (ms) | `GPU` (ms) | Appels | Triangles |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `A1_ref_instrumentee` (tout actif) | 44,80 | — | 22,3 | 17,42 | 10,21 | 1,71 | 8,14 | 28,59 | 2 946 | 1 639 896 |
| `A10_sans_habitants_complet` (12) | **37,68** | **-7,12** | 26,5 | 10,74 | 8,76 | 1,81 | 7,68 | 27,49 | 2 110 (-836) | 1 292 861 (-347 k) |
| `A11_sans_passants_complet` (10) | **39,04** | **-5,76** | 25,6 | 13,72 | 8,31 | 1,30 | 7,58 | 27,14 | 2 359 (-587) | 1 340 200 (-300 k) |
| `A12_sans_circulation_complet` (6) | **38,46** | **-6,34** | 26,0 | 13,70 | 8,09 | 1,66 | 6,48 | 27,13 | 2 227 (-719) | 1 338 760 (-301 k) |
| `A13_sans_protagonistes_complet` (3) | 44,53 | -0,27 | 22,5 | 16,80 | 10,32 | 1,63 | 8,27 | 27,98 | 2 634 (-312) | 1 434 778 (-205 k) |
| `A14_ville_seule` (sans humains ni trafic) | **32,34** | **-12,46** | **30,9** | 2,82 | 6,07 | 0,25 | **1,82** | **24,04** | **490** (-2 456) | **461 164** (-1,18 M) |

- **Côté appels de dessin et `rsCPU`**, personnages et véhicules représentent **83 % des appels** (`2 456 / 2 946`) et **78 % de `rsCPU`** (`8,14 → 1,82 ms`).
- **Côté GPU**, le constat s'inverse : **la ville seule consomme déjà `24,04 ms` GPU (84 % du temps GPU total !)** avec seulement `490` appels et `461 k` triangles. Tous les personnages et véhicules réunis n'ajoutent que **`+4,55 ms` GPU**.
- En `A14_ville_seule`, même sans aucun personnage ni véhicule, `update_hud()` continue de coûter `1,83 ms` en `pScr` et `~6 ms` en `pEng` sur `1,94` tick/image.

### 5.3. Animations, rendu processeur et carte graphique (Lot 2 + témoins Lot 3)

Référence du lot 2 : **`01_reference_instrumentee` = `58,63 ms` (`17,1 fps`)**, `rsCPU = 9,38 ms`, `GPU = 29,13 ms`, `2 906` appels, `1 611 472` triangles.

| Essai (Lot 2) | Image (ms) | Δ vs `01` | FPS | Ticks/img | `proc` (ms) | `draw` (ms) | `rsCPU` (ms) | `GPU` (ms) | Δ GPU | Appels | Triangles |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `01_reference_instrumentee` | **58,63** | — | 17,1 | 3,51 | 1,97 | 15,95 | 9,38 | **29,13** | — | 2 906 | 1 611 472 |
| `16_sans_blendshapes_process` (`personnage_realiste._process` off) | 49,18 | -9,45 | 20,3 | 2,95 | **0,93** | 15,47 | 8,95 | 27,86 | -1,27 | 2 784 | 1 534 799 |
| `17_sans_animation_players` (31 `AnimationPlayer` off) | 47,36 | -11,27 | 21,1 | 2,86 | **1,18** | 14,66 | 8,44 | 27,81 | -1,32 | 2 791 | 1 584 758 |
| `18_sans_anims_ni_blendshapes` (tout `_process` perso off) | **38,34** | **-20,29** | 26,1 | 2,29 | **0,15** | 12,78 | 6,63 | 26,50 | -2,63 | 2 501 | 1 377 446 |
| `19_sans_modeles_realistes` (silhouettes simples) | 49,78 | -8,85 | 20,1 | 2,92 | **0,16** | 16,76 | 9,50 | 27,20 | -1,93 | **3 896** | **1 911 356** |
| `20_sans_ombres_soleil` (`sun.shadow_enabled = false`) | **29,59** | **-29,04** | **33,8** | **1,76** | 1,38 | 11,58 | 5,35 | **20,79** | **-8,34** | 1 786 | 893 019 |
| `21_sans_msaa` (`MSAA_DISABLED` au lieu de `MSAA_2X`) | 41,20 | -17,43 | 24,3 | 2,48 | 1,88 | 12,00 | 6,47 | **23,91** | **-5,22** | 2 322 | 1 268 473 |
| `22_echelle_050` (`scaling_3d_scale = 0,50` vs `0,77`) | 40,80 | -17,83 | 24,5 | 2,48 | 1,93 | 12,14 | 6,71 | **18,02** | **-11,11** | 2 322 | 1 273 341 |
| `23_echelle_025` (`scaling_3d_scale = 0,25`, 9× moins de pixels) | 40,61 | -18,02 | 24,6 | 2,44 | 1,97 | 11,71 | 6,44 | **12,22** | **-16,91** | 2 322 | 1 276 224 |
| `24_sans_rendu_realiste` (`rendu.actif = false`) | 47,37 | -11,26 | 21,1 | 2,85 | 1,98 | 13,80 | 7,12 | **30,30** | **+1,17** | 3 010 | 2 101 319 |
| `25_sans_hud_visible` (HUD masqué + `update_hud` off) | **39,63** | **-19,00** | 25,2 | 2,37 | 2,26 | 15,05 | 7,64 | 27,89 | -1,24 | 2 362 | 1 420 783 |
| `26_camera_vide_cull0` (aucun rendu 3D, logique active) | **14,81** | **-43,82** | **67,5** | **0,90** | 1,57 | **4,00** | **1,21** | **5,03** | **-24,10** | 96 | 6 384 |
| `27_rien_3d_ni_logique` (image vide témoin) | **13,20** | -45,43 | **75,8** | 0,78 | 0,26 | 11,21 | 1,09 | **5,02** | -24,11 | 96 | 6 384 |
| `28_phys_max_1_step` (`max_physics_steps = 1`) | **36,62** | **-22,01** | **27,3** | **1,00** | 2,53 | 18,73 | 9,37 | 27,18 | -1,95 | 2 478 | 1 348 656 |

*(Contrôle Lot 3 à positions figées : `A15_sans_anims_ni_blendshapes` confirme `proc` `1,71 → 0,16 ms` et `GPU` `28,59 → 27,90 ms` ; `A16_sans_ombres` confirme **`GPU = 20,47 ms` (`-8,12 ms`)**, `2 106` appels (`-840`) et `1 063 k` triangles (`-577 k`). Dans `lot2`, les véhicules s'étant déplacés après les essais `18–20`, `21–23` sont à `2 322` appels : comparer `21`, `22` et `23` entre eux à `2 322` appels constants.)*

**Enseignements majeurs du tableau 5.3 :**

1. **Preuve que le goulot à `57–59 ms` est CPU (et non GPU)** :
   - Entre `21_sans_msaa` (`GPU = 23,91 ms`), `22_echelle_050` (`GPU = 18,02 ms`) et `23_echelle_025` (`GPU = 12,22 ms`), à nombre d'appels strictement identique (`2 322`), on supprime **`11,7 ms` de charge GPU** sans que le temps d'image ne bouge d'une milliseconde (**`41,20 → 40,80 → 40,61 ms`**) ! Le processeur est totalement saturé par `pScr + pEng + proc + draw`.
2. **Double goulot réel (CPU puis GPU)** :
   - **Goulot n° 1 (actuel, 17–22 fps)** : la boucle CPU à 60 Hz (`pScr + pEng = 28 à 39 ms`) amplifiée par 2,6 à 3,5 ticks/image. Le couper ou le plafonner à 1 tick ramène immédiatement à **`35,3–37,3 ms` (`27–28 fps`)**.
   - **Goulot n° 2 (immédiatement derrière, plafond à ~28 fps en 1080p sur Iris Xe)** : la carte graphique (`28,4–29,3 ms`), dominée par le **remplissage des pixels de la ville** (`24,0 ms` ville seule), **les ombres directionnelles** (`~8,1–8,3 ms`) et **le MSAA 2×** (`~5,2 ms`, réactivé en qualité basse dans `c25e1d5` à la ligne 417 de `rendu.gd`).
   - En coupant le rendu 3D (`26_camera_vide_cull0`), l'image tombe à **`14,81 ms` (`67,5 fps`)** : la logique complète (`0,90` tick/image = `5,41 + 2,84 = 8,25 ms`) passe alors largement sous `16,67 ms` et **ne déclenche plus aucune spirale physique** !
3. **Surprise sur les silhouettes simples (`19_sans_modeles_realistes`)** :
   - Les silhouettes procédurales de `player.gd` et `traffic_vehicle.gd` génèrent **plus d'appels de dessin (`3 896` contre `2 906`) et plus de triangles (`1,91 M` contre `1,61 M`)** que les modèles GLB détaillés, à cause des dizaines de `SphereMesh` (boucles de cheveux, doigts, oreilles) et `BoxMesh` individuels par corps.
4. **Surprise sur l'ancien rendu (`24_sans_rendu_realiste`)** :
   - Décocher « Rendu réaliste » est **plus lourd sur la GPU (`30,30 ms`, `2,10 M` triangles, `3 010` appels)** que la qualité basse réaliste (`28,6–29,1 ms`), car `rendu.actif = false` remet l'atlas d'ombres à `4 096 px`, les ombres à `90 m` et réactive les petites pièces de façade.

---

## 6. Bilan chiffré par poste (1920 × 1080, qualité basse de jour, `c25e1d5`)

| Poste | Coût direct mesuré (1 tick / 1 image) | Coût par image en régime ~56–59 ms (3,35–3,51 ticks) | Impact GPU mesuré | Cause principale dans `c25e1d5` |
|---|---|---|---|---|
| **Logique : habitants** (12 corps) | `2,65–2,89 ms/tick` | **`7,0–10,2 ms`** | `~1,1 ms` (`-836` appels) | `residents.tick` + 12× `player.drive()` (`move_and_slide` + 17 nœuds silhouette) |
| **Logique : passants** (10 corps) | `1,49–1,58 ms/tick` | **`4,2–5,5 ms`** | `~1,45 ms` (`-587` appels) | `pedestrians.tick` + 10× `player.drive()` (`move_and_slide` + 17 nœuds silhouette) |
| **Logique : circulation** (6 véhicules) | `1,08–1,18 ms/tick` | **`2,8–4,1 ms`** | `~1,46 ms` (`-719` appels) | `traffic.tick` + `gap_ahead` + 6× `move_and_collide()` + animation roues |
| **Logique : HUD (`update_hud`)** | `0,48–0,53 ms/tick` + **`~2,0–2,3 ms/tick` en `pEng`** | **`6,6–10,0 ms`** (GDScript + flush UI) | `< 0,1 ms` | `update_hud()` appelé à **60 Hz** dans `_physics_process`, réécrivant 9 `Label.text` à chaque tick |
| **Logique : protagonistes + détail + caméra** | `0,74–0,80 ms/tick` | **`1,9–2,7 ms`** | `~0,6 ms` (`-312` appels) | 3× `characters.drive()` + `update_detail()` + raycast caméra |
| **Logique : pluie** | `0,03 ms/tick` (clair) · `0,20 ms/tick` (`storm`) | **`0,08–0,11 ms`** (clair) · `0,62 ms` (`storm`) | `0 ms` (clair) · **`+3,5 à +3,8 ms`** (`storm`) | Inactif par temps clair ; 800 instances MultiMesh sous orage |
| **Physique moteur + flush transforms (`pEng` hors HUD)** | **`~1,8–1,9 ms/tick`** (dont `~0,35 ms/t` `PhysicsServer3D` seul) | **`5,0–6,5 ms`** | `0 ms` | Flush des ~450 nœuds 3D modifiés par tick + `PhysicsServer3D::step()` |
| **Animations & visages (`_process`)** | `1,71–2,34 ms/image` (1×/image) | **`1,7–2,3 ms`** | `~0,7–2,6 ms` (skinning/blend) | `personnage_realiste._process` (`11` `find_blend_shape_by_name` × visage) + 31 `AnimationPlayer` |
| **Rendu processeur (`rsCPU` + soumission)** | `rsCPU = 8,1–9,5 ms` (`draw = 14,2–16,0 ms`) | **`14,2–16,0 ms`** (`pre = 1,0 ms`) | — | `2 813–2 946` appels de dessin (83 % personnages/véhicules) + soumission/synchro Vulkan |
| **Carte graphique (`GPU`)** | **`28,4–29,3 ms/image`** (parallèle au CPU) | **Masqué sous le CPU à 58 ms** ; devient le goulot à **35–36 ms** dès que le CPU est libéré | **`28,4–29,3 ms`** (`24,0` ville + `4,6` persos/trafic ; dont `~8,2` ombres, `~5,2` MSAA 2×, `5,0` fond) | Remplissage 1478×832 × MSAA 2× + ombres soleil + shaders façades/sol |

---

## 7. Pistes d'optimisation classées par effet mesuré (hors périmètre de T-157)

Ces pistes découlent directement des mesures ci-dessus et ne modifient aucun fichier dans cette tâche :

1. **Briser la spirale CPU à 60 Hz (gain immédiat vers 27–28 fps sans toucher au rendu)** :
   - Déplacer `update_hud()` hors de `_physics_process` vers `_process` (1×/image, avec comparaison de texte pour éviter les réaffectations identiques) : économise **`~2,5 ms/tick`** (`~6,6–10 ms/image` + baisse du nombre de ticks).
   - Dans `player.gd:drive()`, ne pas animer les `17` nœuds de la silhouette procédurale lorsque `hips.visible == false` (modèle détaillé actif) : réduit fortement les transformations sales envoyées à chaque tick (`pEng`).
   - Étudier une cadence physique plus basse (`30 Hz`) ou un plafond de sous-pas plus bas / un rafraîchissement étalé des PNJ loin du joueur afin de garder $c \ll 16{,}67\text{ ms}$.
   - Mettre en cache les indices de *blend shapes* dans `personnage_realiste.gd` au lieu d'appeler `find_blend_shape_by_name()` 11 fois par image et par personnage (`~1,0 ms/image`).
2. **Passer ensuite le plafond GPU de ~28 fps vers ≥ 30–40 fps en 1080p qualité basse sur Iris Xe** :
   - En qualité basse (`rendu.gd:417`), couper `MSAA_2X` (`-5,2 ms` GPU) ou le rendre optionnel dans F2 ;
   - Réduire la résolution interne par défaut de la qualité basse (ex. `0,65` ou `0,50` : `-11,1 ms` GPU à `0,50`) et/ou la distance/résolution des ombres directionnelles (`-8,1 ms` GPU sans ombres).

---

## 8. Limites du profilage

- **Enveloppe thermique partagée (i5-1334U + Iris Xe)** : sur cet ordinateur portable, le CPU et la GPU partagent le même budget thermique/électrique. En régime proche de la saturation à 60 Hz, une variation de fréquence CPU de ~6 % déplace la référence entre `44,8 ms` (`lot3 / A1`) et `58,6 ms` (`lot2 / 01`). Les comparaisons les plus fiables s'appuient donc conjointement sur le **coût par tick (`ms/t`)** et sur les essais à positions restaurées (`lot3`).
- **Scène fixe sur la vue `rue de jour`** : les mesures portent sur la vue de référence immobile (`VUES[0]`), sans déplacement continu du joueur ni caméra en rotation.
- **Un seul matériel mesuré** : ces chiffres valent pour un Intel Core i5-1334U avec Intel Iris Xe intégrée sous Windows 1080p (Vulkan 1.4.323, Godot 4.8). Une carte dédiée ou un autre CPU décalera le point d'équilibre entre goulot CPU et goulot GPU.
- **Essai `lot2 / 29` (`collision_mask = 0`)** : ayant laissé les personnages tomber par gravité sous le sol, il n'est cité que pour le coût par tick de `move_and_slide()` et exclu des comparaisons de rendu GPU.
