# Relecture T-015 — Missions dans F2, manette, écrans Gens et Sac (PR #15)

- **Tâche** : `T-015` (PR [#15](https://github.com/Viny005/ville-vivante/pull/15), branche `claude/project-thread-u0pwup`)
- **Commit relu** : `21bcafbd6a0054e78febcaf688e4268419394b75` (parents : `39270c0d` et `17bb2e33`)
- **Relecture précédente** : `39270c0d1844b7213d005a999d7efa930c54be74` (`refuse`, commit `8dd37043`)
- **Porteur** : `claude`
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

Le commit de fusion `21bcafb` résout proprement les conflits techniques avec `T-005` et `T-007` (ainsi qu'avec les branches personnages jusqu'à la PR #46) :
- `world.gd` et `monde_interface.gd` partagent `person_nearby()` et `greet_nearby()` entre passants, habitants et patrouilles, et `_voisin()` exclut les agents de patrouille (qui se saluent sans devenir des connaissances, avec contrôle ajouté dans `test_atelier_missions.gd`).
- `monde_interface.gd:read_actions()` ne remet plus `last_social_outcome` à `"none"` qu'en cas de salut (`if salue:`), et `action_use()` n'ouvre plus automatiquement le téléphone au stade `choice` de « Je suis devant » (`and "parcours" in mission`), ce qui rétablit la compatibilité avec `test_parcours_joueur.gd`.
- `pedestrians.gd` et `reglages/passants.gd` unifient création/suppression/trajets (T-015) avec `bassine`, `pose` (`Conversation`/`Negociation`/`Assis`) et `interlocuteur` (contrôlés dans `test_atelier_missions.gd`).
- `reglages/registre.gd` réunit les 16 domaines, `config_editor.gd` complète par `defaut`, `test_atelier.gd` inclut les contrôles `patrouilles`, et les métadonnées de commit sont conformes (`noreply@anthropic.com`, `Responsable / Agent / Tache`).

Toutefois, le verdict reste **REFUSÉ** pour **trois défauts fonctionnels / de contrat déjà signalés sur `39270c0` qui n'ont pas été corrigés** (et sont à nouveau reproduits sous Godot 4.8 sur `21bcafb`), auxquels s'ajoute un **point critique d'ordre de fusion** introduit par l'empilement sur la PR #46 :

1. **Crash (`SCRIPT ERROR` à chaque image physique) de l'écran `Gens` après `relations.restore()`** lorsqu'une sauvegarde mentionne un passant supprimé dans F2 (violation directe du contrat documenté dans `docs/CONFIGURATION_ET_EVENEMENTS.md:98-100`).
2. **Contournement de la restriction de protagoniste (`qui`)** : une mission réservée au protagoniste 2 (`qui = "1"`) peut être acceptée et appropriée par le protagoniste 1 (`owner = 0`).
3. **Rappel automatique après 3 heures de jeu (`RAPPEL = 180` min) inopérant** : un appel reporté avec `R` ne sonne jamais à nouveau lorsqu'aucune autre mission ne l'a remplacé sur le téléphone.
4. **Dépendances de fusion élargies sans verrou** : `21bcafb` fusionne la tête de la **PR #46 (`17bb2e3`)**, embarquant 8 PR encore `EN_REVUE` (`#19`, `#32`, `#38`, `#42`, `#43`, `#44`, `#45`, `#46`) et `coordination/propositions.json` (de PR #32), alors que la fiche `T-015` ne déclare que `T-005` et `T-007`.

---

## Points bloquants

### 1. Crash (`SCRIPT ERROR` continu) de l'écran `Gens` après `relations.restore()` d'un passant supprimé (`relations.gd` / `monde_interface.gd`)

- **Fichiers** : `prototypes/ville_3d/relations.gd` (lignes 61–80), `prototypes/ville_3d/monde_interface.gd` (lignes 529–558), `docs/CONFIGURATION_ET_EVENEMENTS.md` (lignes 98–100).
- **Constat** : inchangé depuis `39270c0`.
  - Le contrat de `docs/CONFIGURATION_ET_EVENEMENTS.md` stipule : *« `snapshot()` et `restore()` de `missions`, `inventaire` et `relations`. Passent par JSON, refusent un état illisible, ignorent ce qui n'existe plus dans l'atelier. Appeler `restore()` après `apply_modules()` »*.
  - `relations.restore()` ne vérifie pas l'existence des clés `p:<id>` dans `pedestrians.par_id` (ni la validité des clés `h:<id>` dans `sim`, ni même le préfixe `p:`/`h:`). Comme `restore()` est appelé **après** `apply_modules()`, le nettoyage de `monde_interface.gd:147-150` ne tourne plus.
  - À l'ouverture de l'écran `Gens`, `_gens()` (`monde_interface.gd:536`) exécute `g.merge({"nom":str(corps.identity),...})` alors que `corps == null` (et, symétriquement, `r.prenom` ligne 542 sur un `h:<id>` inexistant). Une `SCRIPT ERROR` est levée à chaque image physique et `donnees["gens"]` reste vide.
- **Preuve reproduite sur `21bcafb` (Godot 4.8 headless sur `main.tscn`, sonde `probe_t015_v2.gd`)** :
  ```text
  PROBE3_RESTORE ok=true has_deleted_p=true corps_estelle=<null>
  SCRIPT ERROR: Invalid access to property or key 'identity' on a base object of type 'Nil'.
     at: _gens (res://monde_interface.gd:536)
  PROBE3_AFTER_GENS_OPEN gens_count=0
  ```
- **Correction demandée** :
  - Dans `monde_interface.gd:_gens()`, sauter proprement (et purger via `relations.oublier(cle)`) toute clé `p:` dont `corps == null`, toute clé `h:` dont `sim.resident(id).is_empty()` et toute clé au format inconnu ; et dans `relations.restore()`, rejeter ou filtrer les clés ne respectant pas le format `"p:<id>"` / `"h:<entier>"`.
  - Ajouter un contrôle dédié dans `test_atelier_missions.gd` : `relations.restore()` contenant `"p:<supprime>"` et `"h:999999"` suivi de `ouvrir_menu("Gens")` sans `SCRIPT ERROR`.

### 2. Contournement de la restriction de protagoniste (`qui`) (`missions.gd` / `world.gd` / `mission_libre.gd`)

- **Fichiers** : `prototypes/ville_3d/missions.gd` (lignes 64–82), `prototypes/ville_3d/world.gd` (lignes 316–321), `prototypes/ville_3d/mission_libre.gd` (lignes 58–64).
- **Constat** : inchangé depuis `39270c0`.
  - `missions.choisir(actuelle, qui, minute)` renvoie `actuelle` même lorsque `actuelle.stage == "incoming"` n'est pas ouverte pour `qui` (`ouverte(actuelle, qui, minute) == false`).
  - Ni `world.action_use()` ni `mission_libre.accept(character)` ne vérifient que `fiche.qui in ["tous", str(character)]` ni que la mission est ouverte (`active`, `jours`, `debut`/`fin`, `apres`).
  - En basculant du protagoniste 2 (`C`) vers le protagoniste 1 puis en décrochant (`Tab` + `E`), le protagoniste 1 accepte et s'approprie une mission réservée au protagoniste 2 (`owner = 0`).
- **Preuve reproduite sur `21bcafb` (Godot 4.8 headless, sonde `probe2_fast.gd`)** :
  ```text
  PROBE2_ON_P1 mission_id=seulement_p1 stage=incoming ouverte_p1=true
  PROBE2_ON_P0 mission_id=seulement_p1 stage=incoming ouverte_p0=false
  PROBE2_ACCEPT_BY_P0 ok=true stage=seule owner=0
  ```
- **Correction demandée** :
  - Refuser `mission_libre.accept(character)` lorsque `not fiche.qui in ["tous", str(character)]` (et empêcher l'acceptation d'une mission `incoming` quand `not missions.ouverte(mission, player_index, game_minute())` dans `world.action_use()` / `monde_interface.gd`).
  - Couvrir ce scénario dans `test_atelier_missions.gd`.

### 3. Rappel automatique d'un appel reporté (`R`) après 3 heures de jeu inopérant (`missions.gd` / `monde_interface.gd`)

- **Fichiers** : `prototypes/ville_3d/missions.gd` (lignes 64–82), `prototypes/ville_3d/monde_interface.gd` (lignes 180–189), `docs/CONFIGURATION_ET_EVENEMENTS.md` (ligne 84).
- **Constat** : inchangé depuis `39270c0`.
  - Lorsqu'un appel est reporté (`later()` -> `reportee = true`), `missions.choisir()` enregistre `_rappel[id] = minute + 180` mais renvoie toujours `actuelle` s'il n'y a pas d'autre mission prête.
  - Après `+200` minutes de jeu (`minute >= _rappel[id]`), `missions.choisir()` renvoie encore la même instance `mission`. Dans `monde_interface.gd:actualiser_missions()`, `if suivante != mission:` est faux : aucune annonce (`_annoncer`) ni vibration ne se déclenche, `reportee` reste `true` et `note` reste bloquée sur `textes.manque`.
- **Preuve reproduite sur `21bcafb` (Godot 4.8 headless sur `main.tscn`, sonde `probe_t015_v2.gd`)** :
  ```text
  PROBE1_INIT id=objet_egare stage=incoming annonce=Appel de Nadine
  PROBE1_DEFERRED reportee=true rappel_min=882 t0=702
  PROBE1_AFTER_200MIN mission_id=objet_egare annonce= annonce_reste=0.0 reportee=true note=Appel manqué de Nadine. Rappelle-la quand tu seras disponible.
  ```
- **Correction demandée** :
  - Quand `minute >= _rappel[m.identifiant]` pour une mission `reportee`, remettre `m.reportee = false`, restaurer `m.note = m.textes.appel`, retirer `_rappel[m.identifiant]` et déclencher `_annoncer()` / `_vibrer()` même lorsque `suivante == mission`.
  - Ajouter un contrôle dédié dans `test_atelier_missions.gd` vérifiant le rappel effectif après `+180` minutes de jeu.

### 4. Empilement implicite sur la PR #46 (`17bb2e3`) et présence de `coordination/propositions.json`

- **Constat** :
  - Le parent 2 de `21bcafb` n'est pas `T-007` (`40a50da`), mais `17bb2e3` (tête de la PR #46, `T-175`). Le diff complet par rapport au tronc embarque donc **8 pull requests encore `EN_REVUE`** (`T-019`/#19, `T-106`/#32, `T-160`/#38, `T-170`/#42, `T-171`/#43, `T-172`/#44, `T-174`/#45, `T-175`/#46), ainsi que le fichier `coordination/propositions.json` hérité de `c24bc17` (PR #32).
  - Or la fiche de `T-015` ne liste que `dependances: ["T-005", "T-007"]` et la description de la PR #15 n'indique pas qu'elle ne peut être fusionnée qu'après la PR #46. Dans l'issue #10, `T-190`, `T-188`, `T-189` et `T-133` attendent la #15.
- **Correction demandée** :
  - Retirer `coordination/propositions.json` de la branche (fichier de coordination déjà importé, hors périmètre de `T-015`).
  - Clarifier et aligner la base : soit déclarer explicitement dans la fiche `T-015` et la PR #15 que la fusion attend toute la chaîne jusqu'à la PR #46 (`17bb2e3`), soit livrer un commit de `T-015` basé uniquement sur le tronc + `T-007` si l'équipe souhaite intégrer `T-015` avant la fin de revue de la chaîne personnages (#19–#46).

---

## Remarques mineures (non bloquantes)

Les remarques mineures relevées sur `39270c0` restent valables sur `21bcafb` :
1. **Retour visuel téléphone fermé si objet manquant ou sac plein** (`monde_interface.gd:action_use`, `mission_libre.gd:interact`) : appuyer sur `E` sans l'objet requis met à jour `mission.note` sans afficher d'annonce à l'écran tant que le téléphone reste rangé.
2. **Échange d'objet (`donne` + `recoit` sur la même étape) dans un sac plein** (`mission_libre.gd:85-92`) : `sac.recevoir()` précède `sac.retirer()`, ce qui bloque un échange à capacité maximale (et retire l'objet si `donne == recoit`).
3. **Téléphone et carnet posables au sol** (`reglages/objets.gd`, `objets_rue.gd:20`) : `X` permet de poser son téléphone (écran blanc au sol faute de texture) ou son carnet tout en continuant à ouvrir `Tab`/`B`.
4. **Libellés manette PlayStation dans les menus** (`interface/style.gd:61`) : `BOUTONS_MENU` reste figé aux noms Xbox (`A`, `B`, `X`, `Y`, `LB`, `RB`).
5. **Chevauchement de `Saluer` derrière le téléphone ouvert** (`monde_interface.gd:_rencontre`, `docs/visuels/interface/jeu-choix-manette.jpg`).
6. **« Rejoindre » silencieux depuis `Gens` pendant une mission suivie** (`monde_interface.gd:_rejoindre`, ligne 512).
7. **Détails mineurs** : `prototypes/ville_3d/README.md:25` mentionne encore « quinze pages » alors que l'atelier en compte désormais 23 (7 fixes + 16 modules) ; `missions.gd:restore()` ne vérifie pas `is_finite(float(v))` sur `gains_archives` ni les valeurs de `_rappel` ; `monde_interface.gd:_mission()` (lignes 415–417) retourne sur `is_position_behind(but)` avant de masquer `marker.visible` pour un interlocuteur.

---

## Vérifications réellement exécutées sur `21bcafbd6a0054e78febcaf688e4268419394b75`

Toutes les commandes ont été exécutées dans `.agent/relecture-20261227-104504/` (Godot `4.8.stable.official.6b1d9928d` sous Windows, `APPDATA` redirigé vers un dossier temporaire `scratch/` pour `user://`) :

| Suite / Vérification | Résultat réel |
|---|---|
| `python -m unittest discover -s tests -v` | **59/59 réussis** (`4,740 s`), code 0 |
| `python -m tools.akwa` | **5 missions validées**, code 0 |
| `node --test prototypes/akwa/tests/mission.test.js` | **17/17 réussis**, code 0 |
| `godot --headless ... interface/test_interface.gd` | **34 contrôles, 0 échec**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_pedestrians.gd` | **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| Sonde `probe_t015_v2.gd` (Godot 4.8 headless sur `main.tscn`) | **Reproduit Bloquant 1** (`SCRIPT ERROR` `_gens:536`, `gens_count=0`) et **Bloquant 3** (aucun rappel à `+200 min`, `reportee=true`) |
| Sonde `probe2_fast.gd` (Godot 4.8 headless, `missions.gd` / `mission_libre.gd`) | **Reproduit Bloquant 2** (`ouverte_p0=false` mais `accept(0) -> ok=true, owner=0`) |
| `godot --headless --editor ... --import --quit` | Interrompu à la limite de **3 minutes** (71 % ; 5 `.glb` de la chaîne PR #19–#46 non réimportés localement, voir Limites) |
| `godot --headless ... test_atelier_missions.gd -- --verify` | Exécution partielle : 22 premiers contrôles `OK` (`livree()` + début de `passants()`), interrompue à la limite de 3 minutes (concurrence CPU avec deux scènes `main.tscn`) |
| `godot --headless ... test_atelier.gd -- --verify` | Exécution partielle : **51 premiers contrôles `OK`**, 0 échec logique (`settings()` complet + `workshop()` jusqu'à « contact de mission modifié »), interrompue à la limite de 3 minutes |

### Limites de cette relecture
- L'empilement sur la PR #46 (`17bb2e3`) ajoute/modifie ~20 modèles `.glb` de 10 à 18 Mo ; l'import complet `--import --quit` dépassant la limite de 3 minutes par commande Godot sur cette machine, 5 `.glb` de la chaîne personnages (`mami_rose`, `patrouille_femme`, `patrouille_homme`, `lyceen_boris`, `lyceenne_aicha`) et 3 `.glb` véhicules (`tout_terrain`, `camion`, `velo`) n'étaient pas réimportés dans `.godot/imported/`, générant des erreurs de chargement d'assets non imputables au code de `T-015` lors du lancement de `main.tscn`.
- Les autres suites de `scripts/verifier-ville.sh` (`verify.gd`, `test_parcours_joueur.gd`, `residents/test_rue.gd`, `test_traffic.gd`, etc.) n'ont pas pu être relancées dans leur intégralité dans le créneau de 25 minutes.
- Toutes les exécutions Godot ont tourné en `--headless` (pas de test sur vraie manette physique ni sur carte graphique matérielle).

## Conditions d'acceptation

La PR #15 sera prête pour `accepte` dès que :
1. `relations.restore()` et `monde_interface.gd:_gens()` ignorent sans `SCRIPT ERROR` les clés `p:`/`h:` inexistantes ou invalides, avec contrôle dédié dans `test_atelier_missions.gd`.
2. Une mission `incoming` ne peut plus être acceptée par un protagoniste non autorisé par `qui` (ni hors `ouverte()`), avec contrôle dédié dans `test_atelier_missions.gd`.
3. Un appel reporté (`R`) sonne à nouveau après `RAPPEL` (180 min) même sans changement de mission sur le téléphone (`reportee = false`, annonce et vibration déclenchées), avec contrôle dédié dans `test_atelier_missions.gd`.
4. `coordination/propositions.json` est retiré de la branche et la stratégie d'empilement vis-à-vis de la PR #46 (`17bb2e3`) est explicitement alignée entre la PR #15 et la fiche de `T-015`.
5. `scripts/verifier-ville.sh` passe sans échec ni `SCRIPT ERROR` sur le commit final.
