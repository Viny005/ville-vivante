# Relecture indépendante — T-160 (« Gestes continus et passants variés »)

- **Tâche** : `T-160` (PR #38, branche `claude/gestes-et-passants`, porteur `claude`)
- **Commit relu** : `664a7ce70fca7429a354b9430a77743e4e2e577e` (commits propres à `T-160` au-dessus de `40124e16` : `def5c970`, `b465349b`, `664a7ce7`)
- **Relecteur** : `antigravity`
- **Date** : 27 décembre 2026
- **Critères vérifiés** : *« Tours de parole et expressions en continu, habitants différents sur un même modèle, quatre modèles scolaires et âgés, réglage F2, suite complète réussie »*
- **Verdict** : **REFUSÉ** (`refuse`)

---

## Synthèse

Le cœur technique de `T-160` est soigné : la variété par habitant repose uniquement sur des `instance uniform` partagés sans dupliquer de `ShaderMaterial`, les quatre nouveaux modèles (`mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`, `mami_rose`) sont complets et bien séparés des protagonistes, les rendus publiés (`habitants-varies.jpg`, `sequence-gestes.jpg`, `sequence-gestes.mp4`) sont authentiques avec limites annoncées honnêtement, et le réglage F2 `apparence.variete` agit bien en direct.

Le commit `664a7ce7` ne peut toutefois pas être accepté en l'état pour **trois raisons bloquantes** (dont deux directement liées aux critères propres à `T-160`, reproduites sous Godot 4.8) et plusieurs points à corriger avant validation.

---

## Constats bloquants

### 1. Tours de parole (`a_la_parole()`) rompus dès qu'une troisième personne s'approche

- **Fichiers** : `prototypes/ville_3d/personnage_realiste.gd` (lignes 167–172) et `prototypes/ville_3d/world.gd` (`croiser_regards()`, lignes 169–184).
- **Mécanisme** : `a_la_parole()` calcule la phase et le rôle de parole à partir de `global_position` et de `regard.cible` :
  ```gdscript
  var ici := global_position.x+global_position.z*1.7
  var la: float = regard.cible.x+regard.cible.z*1.7
  var tour := floori(float(Engine.get_physics_frames())/Engine.physics_ticks_per_second/TOUR+(ici+la)*.13)
  return posmod(tour,2)==(0 if ici<la else 1)
  ```
  Or `world.croiser_regards()` oriente `regard.cible` vers la personne **la plus proche** dans `PORTEE_REGARD = 3,6 m`. Dès qu'une troisième personne (le joueur qui s'approche pour écouter ou saluer, ou un autre passant sur le trottoir) passe plus près de l'un des deux interlocuteurs que son partenaire :
  - `A` continue de regarder `B`, tandis que `B` se tourne vers `C` ;
  - `(ici + la)` et l'ordre `ici < la` ne sont plus symétriques entre `A` et `B`, qui se mettent alors à parler ensemble ou à se taire ensemble.
- **Reproduction vérifiée sous Godot 4.8** (`probe_t160.gd` dans `main.tscn`) :
  - À deux seuls (`estelle` à `(5.6, 0.12, 25.25)` et `joel` à `(5.6, 0.12, 24.0)` en `Conversation`) : `PROBE_2_PERSONS_SAME_COUNT = 0 / 60` (alternance propre).
  - Avec `maya` (le joueur) à `0,85 m` de `joel` (`(4.75, 0.12, 24.0)`) : **`PROBE_3_PERSONS_SAME_COUNT = 268 / 400`** (**67 % des images désynchronisées** : `123` images où les deux parlent en même temps, `145` où les deux écoutent/se taisent en même temps).
- **Correction demandée** : dissocier l'interlocuteur de conversation du simple regard vers le passant le plus proche (ou choisir un partenaire de conversation symétrique, indépendant d'un tiers qui passe), et couvrir le cas d'un tiers proche dans `test_realisme.gd`.

### 2. Les uniformes scolaires changent encore de clarté (`-28 %` à `+18 %`), contrairement au contrat

- **Fichiers** : `prototypes/ville_3d/personnage_realiste.gd` (lignes 40, 97–100), `prototypes/ville_3d/apparence/tissu.gdshader` (ligne 34), `docs/APPARENCE_PERSONNAGES.md` (ligne 38).
- **Mécanisme** : pour `UNIFORMES` (`junior_ecolier`, `mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`), `varier()` remet `virage` et `passe` à `0.0`, mais laisse `clarte` tirer dans `[0.72, 1.18]`. Dans `tissu.gdshader:34` (`if (virage != 0.0 || clarte != 1.0) { base = virer(base); }`), `virer()` s'exécute donc quand même et multiplie la couleur de l'uniforme par `clarte`.
- **Reproduction vérifiée sous Godot 4.8** (`probe_t160.gd` sur `mireille_ecoliere`, graines `1..19`) :
  - `PROBE_UNIFORME_CLARTE range = [0.7533, 1.1375]`, `virage = 0.0`, `passe = 0.0`.
  - Deux écoliers du même modèle portent ainsi un uniforme sensiblement plus foncé ou plus clair, ce qui contredit le commentaire `personnage_realiste.gd:40` (*« Uniforme scolaire : mêmes couleurs pour tous »*) et `docs/APPARENCE_PERSONNAGES.md:38` (*« Les uniformes, les agents et les trois protagonistes ne changent pas »*).
- **Correction demandée** : remettre aussi `reglages[&"clarte"] = 1.0` pour `_nom in UNIFORMES` (et vérifier `virage == 0.0`, `passe == 0.0`, `clarte == 1.0` dans `test_realisme.gd`). Par cohérence, dans `tissu.gdshader:34`, tester aussi `|| passe != 0.0` dans la garde d'appel à `virer(base)`.

### 3. Base héritée obsolète dans le périmètre de `T-160` (`apparence/`, `street_cast.gd`, `patrol.gd`)

Le commit `664a7ce7` est encore empilé sur l'ancienne tête de `T-106` (`40124e16`) et embarque dans les fichiers mêmes de `T-160` des défauts déjà refusés sur ses dépendances :
- `prototypes/ville_3d/apparence/oeil.gdshader` (lignes 16, 24, 25, 27) et `cornee.gdshader` (ligne 15) contiennent encore les **cinq `smoothstep` à bornes inversées (`edge0 > edge1`)** (comportement indéfini GLSL) ainsi que l'absence de `OUTPUT_IS_SRGB` pour le mode Compatibility ; `peau.gdshader` garde `render_mode sss_mode_skin` inconditionnel (corrigés depuis sur `T-106` au commit `042464d3`).
- `prototypes/ville_3d/residents/street_cast.gd` (lignes 383–396) pose toujours `body.geste_continu = GESTES.discuter` *après* `body.drive()` puis l'écrase avant `body.drive()` à l'image suivante (reproduit ici : `PROBE_STREET_CAST_SEATED any_conv = false`, `anims = [&"Repos"]` ; en outre, une fois `T-007` corrigé, l'alternance `Time.get_ticks_msec() / 3500` de `street_cast.gd` entrera en conflit avec celle à `5,5 s` sur `Engine.get_physics_frames()` de `personnage_realiste.gd` si les deux se cumulent).
- `prototypes/ville_3d/residents/patrol.gd` n'intègre pas encore la correction `4114342` de `T-019` (retour à l'équipe mixte en cours de ronde).

Rebaser/fusionner les corrections de `T-007`, `T-019` et `T-106` avant validation finale de `T-160`.

---

## Remarques importantes (à corriger avec le prochain commit)

1. **Couverture manquante du réglage F2 `apparence.variete` dans `test_realisme.gd`** :
   - Le réglage `variete` fonctionne bien en direct via `world.apply_configuration()` (vérifié dans `probe_t160.gd` : `scale=(1.026, 1.041, 1.026)`, `vir=-0.195`, `carn=0.777` → `scale=(1, 1, 1)`, `vir=0.0`, `carn=1.0`), mais `test_realisme.gd` ne le teste pas du tout (ni via `Matieres.regler()`, ni via F2). Ajouter un contrôle dédié `variete = 0.0` / `1.0` passant par `apply_configuration()`.
2. **Groupe `Negociation` (boutique)** :
   - `a_la_parole()` ne s'applique qu'à `geste == &"Conversation"`, pas à `&"Negociation"` (alors que `PARLE` inclut `&"Negociation"`). Sur le groupe `boutique` (`sylvie`/`marcel`), les deux personnages restent simultanément en animation de parole/gestes (ou sans alternance) quand leurs modèles complets sont actifs.
3. **Traçabilité et propreté du diff** :
   - Les trois commits de `T-160` (`def5c970`, `b465349b`, `664a7ce7`) portent le pied `Tache: T-106` au lieu de `Tache: T-160` (les adresses `186547739+Viny005@users.noreply.github.com` sont bien conformes).
   - Le diff de la PR #38 contient encore `coordination/propositions.json`, qui ne fait pas partie des fichiers de `T-160`.
   - `docs/PERSONNAGES_ET_VEHICULES.md:16` indique « Environ 50 000 à 87 000 triangles », alors que `mireille_ecoliere.glb` (`40 692`) et `lyceenne_aicha.glb` (`47 700`) sont en dessous de 50 000 (détail mineur).

---

## Points validés

- **Architecture des variations sans surcoût matériel** : `matieres.gd`, `peau.gdshader`, `tissu.gdshader` et `personnage_realiste.gd` utilisent uniquement des `instance uniform` (`carnation`, `virage`, `passe`, `clarte`) ; `peau.gdshader` et `tissu.gdshader` ont tous leurs `smoothstep` à bornes croissantes (`edge0 < edge1`).
- **Validation statique Godot 4.8** :
  - `shader_check.py` sur les 5 shaders de `apparence/` : `{"ok": true, "checked": 5, "errors": []}`.
  - `gd_check.py` sur les 10 scripts GDScript du périmètre `T-160` : `{"ok": true, "checked": 10, "errors": [], "error_count": 0}`.
- **Quatre nouveaux modèles (`mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`, `mami_rose`)** :
  - Tous présents avec leur `.glb.import`, `30` animations chacun, licences CC0/Ville Vivante renseignées dans l'en-tête GLB et dans `modeles/LICENCES.md`, noms de matériaux cohérents avec `matieres.gd`.
  - Répartition par âge vérifiée (`street_cast.gd:modele_pour()`, `reglages_visuels.gd` exclut bien `HABITANTS` et `AGENTS` des protagonistes, `galerie.gd` liste bien les 21 personnages).
  - Syntaxe de `tools/modeles/cast.py` valide (`py_compile`).
- **Réglage F2 `variete`** : déclaré dans `reglages/apparence.gd` (`0.0` à `1.0`, pas `0.1`, défaut `1.0`), validé par `test_atelier.gd` et vérifié en direct via `world.apply_configuration()` dans `probe_t160.gd`.
- **Visuels publiés** : inspection directe de `habitants-varies.jpg`, `sequence-gestes.jpg` et `sequence-gestes.mp4` — vraies captures Godot cohérentes avec la documentation (et défauts visibles honnêtement listés dans `docs/APPARENCE_PERSONNAGES.md`).

---

## Tests exécutés et résultats réels

Exécutés sur la copie `.agent/relecture-20261227-025759/` au commit `664a7ce70fca7429a354b9430a77743e4e2e577e` (Windows, Python `3.14.7`, Godot `4.8.stable.official.6b1d9928d`, `APPDATA`/`LOCALAPPDATA` redirigés vers `scratch/appdata`, sans réseau) :

1. `python -m unittest discover -s tests -v` : **53/53 réussis** (`1,659 s`), code `0`.
2. `python -m tools.akwa` : **5 missions validées**, code `0`.
3. `node --test prototypes/akwa/tests/mission.test.js` : **17/17 réussis**, code `0`.
4. `python -m py_compile tools/modeles/cast.py` + inspection Python des en-têtes GLB des 21 personnages : **21/21 conformes** (`30` animations, `.import` présent, mention MakeHuman CC0 / Ville Vivante).
5. `python .agent/skills/godot-shaders-vfx/scripts/shader_check.py` (`peau`, `tissu`, `oeil`, `cornee`, `cheveux`) : **5/5 valides**, `0` erreur.
6. `python .agent/skills/godot-gdscript/scripts/gd_check.py --no-import` (10 fichiers `.gd` de `T-160`) : **10/10 valides**, `0` erreur.
7. `test_atelier.gd -- --verify` (Godot 4.8 headless) : **`BILAN ATELIER 64 réussis / 0 échecs`**, code `0` (avec erreurs de chargement liées au cache d'import local incomplet, voir limites).
8. Sonde ciblée `probe_t160.gd` (hors dépôt, dans `scratch/`, Godot 4.8 headless) : code `0` ; reproduit `PROBE_3_PERSONS_SAME_COUNT = 268 / 400 (both_talk=123, both_listen=145)`, `PROBE_UNIFORME_CLARTE range = [0.7533, 1.1375]`, `PROBE_STREET_CAST_SEATED any_conv = false`, et confirme `PROBE_2_PERSONS_SAME_COUNT = 0 / 60` et l'application F2 de `variete = 0.0`.

## Limites de cette relecture

- **Import complet Godot interrompu par la limite de 3 minutes par commande** : la branche modifiant/ajoutant 26 `.glb` de 9 à 17 Mo avec textures compressées sur CPU, deux passages bornés de `godot --headless --editor --import --quit` n'ont pas suffi à réimporter l'ensemble dans le créneau de 25 minutes (il restait `lyceen_boris.glb`, `lyceenne_aicha.glb`, `mami_rose.glb` et plusieurs `.glb` de la base non réimportés sur ce poste). Les suites Godot qui dépendent du réimport complet de tous les `.glb` (`test_realisme.gd`, `residents/test_rue.gd`, `sequence_gestes.gd`, reste de `scripts/verifier-ville.sh`) n'ont donc pas été exécutées jusqu'au bout sur un cache neuf.
- Aucun test GPU interactif (rendus vérifiés sur les captures/vidéo livrées + analyse statique des shaders).
