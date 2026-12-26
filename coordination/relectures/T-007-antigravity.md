# Relecture T-007 — Pluie, patrouilles, loisirs, relations (PR #7)

- **Tâche** : `T-007` (PR [#7](https://github.com/Viny005/ville-vivante/pull/7), branche `claude/project-thread-xcyu3v`)
- **Commit relu** : `094194f21dc10851ad755666a4854069663ea3c2`
- **Porteur** : `claude`
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

Les corrections visées par le critère de la fiche et les commits récents de la branche sont bien présentes et vérifiées :
- **Contrôle fixe (`90da3b1`, critère principal)** : corrigé et validé. Dans `prototypes/ville_3d/residents/patrol.gd`, `_assign_post(fixed)` attribue le poste à un unique agent et le place en tête de `agents` (`agents.push_front(agent)`), de sorte que la boucle `for i in range(agents.size()-1, -1, -1)` avec `leaving = (i >= count)` renvoie les autres agents à la fin d'une ronde tout en conservant le titulaire du poste au carrefour (`z = -42.0`). Validé par `residents/test_rue.gd` (43/43).
- **Manche du parapluie dans la main affichée (`094194f`)** : validé par le code (`_right_hand()` via le `BoneAttachment3D` de `hand_r`, `Props.fit_shaft()`, exclusion mutuelle parapluie/téléphone), par `test_rue.gd` (écart main-manche mesuré à `0,004 m`, transition LOD et retour téléphone ↔ parapluie vérifiés) et par inspection visuelle de `docs/visuels/habitants/parapluie-et-telephone.jpg` et `parapluie-et-telephone.mp4`.
- **Replanification des loisirs F2 (`13059bf`)** : `resident_sim.gd` (`configure_life`) refait bien les rendez-vous du jour uniquement lorsque les réglages de loisirs changent.
- **Réglages F2, circulation, sauvegarde et séparation des mineurs** : pages `Patrouilles` et `Vie de la rue` bien enregistrées et validées (`patrouilles.coherence()` rejette `ronde_duree >= ronde_intervalle`), `world.everyone()` protège les agents de patrouille face à la circulation (`test_atelier.gd` 63/63), compatibilité ascendante de `snapshot()`/`restore()` sans la clé `nouvelles`, et exclusion des mineurs vérifiée.

Cependant, la relecture a mis au jour **deux défauts fonctionnels réels dans le code ajouté par cette PR, tous deux reproduits sous Godot 4.8**, qui justifient un refus court avant fusion (et avant répercussion sur les PR #19, #32 et #38 empilées sur #7).

---

## Défauts bloquants (reproduits sous Godot 4.8)

### 1. Animation `Conversation` morte sur les modèles détaillés pour deux amis réunis (`street_cast.gd`)

- **Fichier** : `prototypes/ville_3d/residents/street_cast.gd`, lignes 368, 376 et 382–384.
- **Constat** :
  - Ligne 368 (avant `body.drive`), le script affecte :
    `body.geste_continu = GESTES.get(pose, &"") if step == Vector2.ZERO else &""`
  - Ligne 376, `body.drive(step*pace, 0.0, false, delta, false)` appelle `realiste.suivre(..., geste_continu, ...)` avec cette valeur.
  - Lignes 382–384 (**après** `body.drive`), lorsqu'un habitant est réuni avec son partenaire `mate` et que c'est son tour de parole, le script affecte :
    ```gdscript
    if (int(Time.get_ticks_msec()/3500.0)+(0 if id < mate else 1))%2 == 0:
        pose = "discuter"
        body.geste_continu = GESTES.discuter
    ```
  - Cette affectation arrive trop tard pour l'image courante et est immédiatement écrasée à la ligne 368 de l'image physique suivante avant le prochain `body.drive()`.
  - Conséquence : sur les cinq loisirs assis (`boire_un_verre`, `manger_poisson`, `regarder_match`, `jouer_ludo`, `jouer_dames`, dont `pose == "assis"`), l'animation `Conversation` (et donc le mouvement des lèvres dans `personnage_realiste.gd`, qui teste `lecteur.current_animation == &"Conversation"`) ne joue **jamais** sur les modèles détaillés. À l'inverse, sur `discuter_dehors` (`pose == "discuter"`), les deux amis jouent `Conversation` en même temps sans alternance.
- **Preuve reproduite (Godot 4.8 headless sur `main.tscn`, sonde locale sur `.agent/relecture`)** :
  - Deux amis adultes réunis sur `boire_un_verre` (`pose = "assis"`, `habiller(true)`, `montrer_detail(true)`), avancés 60 images physiques :
    `PROBE friends_detailed_anims a=[&"Repos"] b=[&"Repos"] any_conv=false`
    `PROBE friends_geste_continu_after_drive a= b=Conversation`
- **Correction demandée** :
  - Calculer `mate` et l'alternance de parole **avant** l'affectation de `body.geste_continu` (ligne 368) et l'appel `body.drive()` (ligne 376) — et couper `Conversation` sur l'habitant qui écoute lorsque la pose de base vaut `"discuter"`.
  - Ajouter un contrôle dans `friends_in_street()` (`residents/test_rue.gd`) avec modèles détaillés activés vérifiant qu'exactement un des deux amis joue `lecteur.current_animation == &"Conversation"`.

### 2. Désaccord entre l'invite `G  Saluer <nom>` et la personne réellement saluée (`world.gd` / `monde_interface.gd`)

- **Fichiers** : `prototypes/ville_3d/world.gd` (lignes 284–288 vs 669–673), `prototypes/ville_3d/monde_interface.gd` (lignes 175–179), `prototypes/ville_3d/residents/patrol.gd` (lignes 46–55).
- **Constat** :
  - `world.gd:update_hud()` (lignes 669–673) et `monde_interface.gd:_rencontre()` (lignes 175–179) cherchent la cible affichée dans l'ordre `pedestrians.nearest(p, 2.2)` → `residents.nearest(p, 2.2)` → `patrol.nearest(p, 2.2)`.
  - `world.gd:read_actions()` (lignes 284–288) appelle à l'inverse `patrol.greet(actor().global_position, standing)` **en premier**, qui utilise par défaut `TALK = 2.6 m` (`patrol.gd:12,46,52`), avant `pedestrians.greet()` (`2.2 m`) et `residents.greet()` (`2.2 m`).
  - Lorsqu'un passant ou un habitant est juste devant le joueur et qu'un agent de patrouille se trouve entre 2,2 m et 2,6 m (ou plus loin que le passant), l'interface propose `G  Saluer <prénom>` mais la touche `G` salue l'agent de patrouille.
- **Preuve reproduite (Godot 4.8 headless sur `main.tscn`)** :
  - Joueur à `(6.35, 0.12, 0.0)`, passant `Joël` à `z = 1.2` (1,2 m), agent de patrouille à `z = 2.4` (2,4 m) :
    `PROBE greet_mismatch hud=G   Saluer Joël patrol_greet=Agent : Bonjour. Tout va bien par ici ?`
- **Correction demandée** :
  - Aligner l'ordre de priorité et la portée (`2.2 m`, ou sélectionner la personne réellement la plus proche parmi `pedestrians`, `residents` et `patrol` via un helper commun) entre `read_actions()`, `update_hud()` et `monde_interface._rencontre()`, et couvrir le cas dans `test_rue.gd`.

---

## Remarques mineures (non bloquantes)

1. **Test manquant sur `patrouilles.coherence()`** : ni `test_atelier.gd` ni `test_rue.gd` ne vérifient explicitement le rejet de `ronde_duree >= ronde_intervalle` par `Config.apply()`. Notre sonde confirme que la règle fonctionne (`coherence_eq_refused=true`, `path=["patrouilles"]`), mais un contrôle dédié éviterait toute régression.
2. **Silhouette simple en `courses` sous parapluie** (`resident_sim.gd:231`, `street_cast.gd:389`) : pour `courses`, `result.parapluie` passe à `true` mais `pose` reste `"discuter"`, si bien qu'en silhouette simple le bras droit ne prend pas la pose `"parapluie"` en marchant (le manche s'allonge depuis la main baissée). Sur modèle détaillé, `bras_telephone.cible = 1.0` masque le problème.
3. **Cas limites de déplacement dans `patrol.gd`** :
   - Lignes 205, 209, 212 et 222 : si un agent qui revient d'une poursuite passe exactement par `body.position.x == 0.0`, `signf(0.0)` vaut `0.0` et vise le milieu de la chaussée au lieu de `±WALK_X` (très rare en flottant ; `1.0 if body.position.x >= 0.0 else -1.0` l'élimine).
   - Lignes 202–207 : si le joueur reste immobile dans une bande de 0,3 m autour de `z = ±55,0` (`EDGE - HIDE`), un agent qui quitte la rue s'arrête à `z = ±78,7` (`stop = 0,3`) avec `gap = 23,7 < HIDE (24,0)` jusqu'à ce que le joueur se déplace de 30 cm (même motif préexistant dans `street_cast.gd`).
4. **Hystérésis pluie après arrêt complet** (`resident_sim.gd:74`) : `set_rain(0.0)` laisse `felt_rain` à `0.12` (`RAIN_SLACK`). Sans effet avec `pluie_seuil = 0.30` par défaut, mais perceptible si un joueur abaisse `pluie_seuil` sous `0.12` dans F2.

---

## Vérifications réellement exécutées sur `094194f21dc10851ad755666a4854069663ea3c2`

Toutes les commandes ont été exécutées dans `.agent/relecture` (Godot `4.8.stable.official.6b1d9928d`, cache `.godot` copié depuis le dépôt local car aucun nouvel asset `.glb`/texture n'est ajouté dans `prototypes/ville_3d/` par cette PR, `APPDATA` redirigé vers un dossier temporaire `scratch/` pour les écritures `user://`) :

| Suite | Résultat réel |
|---|---|
| `python -m unittest discover -s tests -v` | **53/53 réussis** (`1,319 s`), code 0 |
| `python -m tools.akwa` | **5 missions validées**, code 0 |
| `node --test prototypes/akwa/tests/mission.test.js` | **17/17 réussis**, code 0 |
| `godot --headless ... residents/test_rue.gd -- --verify` | **43 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... residents/test_residents.gd -- --verify` | **72 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... residents/test_tarifs.gd` | **27 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_atelier.gd -- --verify` | **63 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_traffic.gd` | **26 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_incidents.gd` | **32 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_pedestrians.gd` | **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_city_conditions.gd` | **11 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... interface/test_interface.gd` | **34 contrôles / 0 échec**, 0 `SCRIPT ERROR`, code 0 |
| Sonde ciblée `probe_t007.gd` (hors dépôt, dans `scratch/`) | Confirme `patrouilles.coherence()` (`refusé=true`) et reproduit les **2 défauts bloquants** ci-dessus |
| Inspection visuelle `docs/visuels/habitants/parapluie-et-telephone.jpg` et `.mp4` | Manche tenu en main, parapluie et téléphone mutuellement exclusifs |

### Limites de cette relecture
- Les autres suites de `scripts/verifier-ville.sh` non touchées directement par le diff (`verify.gd`, `test_config.gd`, `test_encounters.gd`, `test_weather.gd`, `test_rendu.gd`, `test_banc.gd`, `test_architecture.gd`, `test_realisme.gd`) n'ont pas été relancées dans ce créneau de 25 minutes.
- Aucun test sur carte graphique matérielle (exécutions `--headless` uniquement).

## Conditions d'acceptation

La PR #7 sera prête pour `accepte` dès que :
1. L'affectation de `body.geste_continu` pour les amis réunis dans `street_cast.gd` est déplacée avant `body.drive(...)`, avec un contrôle sur modèle détaillé dans `test_rue.gd` prouvant l'alternance de `Conversation`.
2. L'ordre et la portée de salutation `G` sont alignés entre `world.gd` (`read_actions`, `update_hud`) et `monde_interface.gd` (`_rencontre`), avec un contrôle dédié.
3. Les suites Godot concernées (`test_rue.gd`, `test_residents.gd`, `test_atelier.gd`, `verify.gd`) repassent sans échec ni `SCRIPT ERROR`.
