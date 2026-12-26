# Relecture T-015 — Missions dans F2, manette, écrans Gens et Sac (PR #15)

- **Tâche** : `T-015` (PR [#15](https://github.com/Viny005/ville-vivante/pull/15), branche `claude/project-thread-u0pwup`)
- **Commit relu** : `39270c0d1844b7213d005a999d7efa930c54be74`
- **Porteur** : `claude`
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

Le chantier livré sur `39270c0` est bien structuré et riche : le nouveau type `reference` dans `reglages/schema.gd`, les quatre nouveaux modules F2 (`manette`, `relations`, `missions`, `objets`), l'extension de `passants.gd` (création/suppression et trajets), la prise en charge manette (rue, menus, téléphone, F2), les écrans `Gens` et `Sac` reliés au jeu, les points de branchement économie/sauvegarde (`argent`, `poche()`, `snapshot()`/`restore()`), ainsi que la nouvelle suite `test_atelier_missions.gd` (79/79) forment un ensemble cohérent qui passe l'ensemble des tests exécutés sur sa base actuelle.

Toutefois, le verdict est **REFUSÉ** pour **un critère de fiche non satisfait** et **trois défauts fonctionnels/de contrat réels reproduits sous Godot 4.8**, qui doivent être corrigés avant acceptation :

1. **Critère de fiche non rempli** : les conflits avec `T-005` (PR #5) et `T-007` (PR #7) ne sont pas résolus dans `39270c0`.
2. **Crash (`SCRIPT ERROR` à chaque image) de l'écran `Gens` après `relations.restore()`** lorsqu'une sauvegarde mentionne un passant supprimé dans F2 (violation directe du contrat documenté dans `docs/CONFIGURATION_ET_EVENEMENTS.md`).
3. **Contournement de la restriction de protagoniste (`qui`)** : une mission réservée au protagoniste 2 peut être acceptée et appropriée par le protagoniste 1 en changeant de personnage (`C`) avant de décrocher.
4. **Rappel automatique après 3 heures de jeu (`RAPPEL = 180` min) inopérant** : un appel reporté avec `R` ne sonne jamais à nouveau lorsqu'aucune autre mission ne l'a remplacé sur le téléphone.

---

## Points bloquants

### 1. Critère de fiche non rempli : conflits avec `T-005` et `T-007` non résolus

- **Fiche** : `"criteres": "Conflits avec T-005 et T-007 résolus, tests réussis"`, `"dependances": ["T-005", "T-007"]`.
- **Constat** : le commit `39270c0d1844b7213d005a999d7efa930c54be74` a pour parent `65a9994` (`Merge remote-tracking branch 'origin/developpement/regles-missions'`), basé sur `6b97610` (PR #4). Ni `T-005` (PR #5) ni `T-007` (PR #7) ne sont présents dans la branche. Les conflits annoncés dans la description de la PR #15 (`config_editor.gd`, `pedestrians.gd`, `reglages/passants.gd` avec PR #5 ; `monde_interface.gd`, `reglages/registre.gd`, `world.gd` avec PR #7) restent donc entièrement à résoudre une fois `T-005` et `T-007` intégrées.

### 2. Crash (`SCRIPT ERROR` continu) de l'écran `Gens` après `relations.restore()` d'un passant supprimé (`relations.gd` / `monde_interface.gd`)

- **Fichiers** : `prototypes/ville_3d/relations.gd` (lignes 61–80), `prototypes/ville_3d/monde_interface.gd` (lignes 530–559), `docs/CONFIGURATION_ET_EVENEMENTS.md` (lignes 98–100).
- **Constat** :
  - `docs/CONFIGURATION_ET_EVENEMENTS.md` fixe le contrat pour le futur système de sauvegarde : *« `snapshot()` et `restore()` de `missions`, `inventaire` et `relations`. Passent par JSON, refusent un état illisible, ignorent ce qui n'existe plus dans l'atelier. Appeler `restore()` après `apply_modules()` »*.
  - Or `relations.restore()` ne vérifie pas si les clés `p:<id>` existent encore dans `pedestrians.par_id` (ni si les clés `h:<id>` sont dans `0..sim.size()-1`), et `apply_modules()` ayant déjà tourné avant `restore()`, le nettoyage des lignes 147–150 de `monde_interface.gd` n'a plus lieu.
  - À l'ouverture de l'écran `Gens`, `_gens()` (`monde_interface.gd:536`) exécute `g.merge({"nom":str(corps.identity),...})` alors que `corps` vaut `null`. Résultat : une `SCRIPT ERROR` est levée à **chaque image physique** et `donnees["gens"]` n'est jamais rempli (`gens` reste vide).
- **Preuve reproduite (Godot 4.8 headless sur `main.tscn`, sonde `probe_t015.gd`)** :
  - Snapshot pris avec `"p:estelle"`, suppression d'`"estelle"` dans F2 (`apply_configuration`), puis `relations.restore(saved)` (ordre documenté) et `world.ouvrir_menu("Gens")` :
    ```text
    PROBE5_RESTORE ok=true has_deleted_p=true corps_estelle=<null>
    PROBE5_WOULD_CRASH_GENS=true
    SCRIPT ERROR: Invalid access to property or key 'identity' on a base object of type 'Nil'.
       at: _gens (res://monde_interface.gd:536)
    PROBE5_AFTER_GENS_OPEN gens_count=0
    ```
- **Correction demandée** :
  - Dans `monde_interface.gd:_gens()`, ignorer proprement toute clé `p:` dont `corps == null` et toute clé `h:` dont `sim.resident(id).is_empty()` (en la retirant ou en la sautant avant de construire `g`), et/ou fournir une méthode de nettoyage appelée lors de `restore()` / après `restore()`.
  - Ajouter un contrôle dans `test_atelier_missions.gd` : `relations.restore()` contenant une clé `p:<supprime>` (et une clé `h:` invalide) suivie de `ouvrir_menu("Gens")` sans `SCRIPT ERROR`.

### 3. Une mission réservée à un protagoniste (`qui`) peut être acceptée par un autre protagoniste (`missions.gd` / `world.gd` / `mission_libre.gd`)

- **Fichiers** : `prototypes/ville_3d/missions.gd` (lignes 64–81), `prototypes/ville_3d/world.gd` (lignes 242–246), `prototypes/ville_3d/mission_libre.gd` (lignes 58–64).
- **Constat** :
  - Dans `missions.gd:choisir(actuelle, qui, minute)`, lorsqu'aucune mission ne sonne pour le protagoniste `qui`, la fonction retourne `actuelle` même si `actuelle.stage == "incoming"` n'est **pas** ouverte pour `qui` (`ouverte(actuelle, qui, minute) == false`).
  - Dans `world.gd:action_use()` et `mission_libre.gd:accept(character)`, aucune vérification de `qui`, `active`, `jours`, `debut`/`fin` ou `apres` n'est faite avant d'accepter l'appel.
  - Conséquence : si une mission exclusive au protagoniste 2 (`qui = "1"`) sonne pour lui et que le joueur bascule sur le protagoniste 1 (`C`) puis décroche (`Tab` puis `E`), le protagoniste 1 accepte et s'approprie la mission (`owner = 0`). Le même contournement vaut si une mission en attente devient inactive ou sort de sa plage horaire.
- **Preuve reproduite (Godot 4.8 headless sur `main.tscn`, sonde `probe2_t015.gd`)** :
  - Mission `seulement_p1` configurée avec `qui = "1"`, appelée sur `player = 1`, puis passage sur `player = 0` (`C`), `actualiser_missions()`, `phone_open = true`, `action_use()` :
    ```text
    PROBE2_ON_P1 player=1 mission_id=seulement_p1 stage=incoming ouverte_p1=true
    PROBE2_ON_P0 player=0 mission_id=seulement_p1 stage=incoming ouverte_p0=false
    PROBE2_AFTER_ACCEPT_BY_P0 mission_id=seulement_p1 stage=seule owner=0
    ```
- **Correction demandée** :
  - Empêcher l'acceptation d'une mission en `incoming` lorsque `not missions.ouverte(mission, player_index, game_minute())` (ou vérifier `fiche.qui in ["tous", str(character)]` dans `mission_libre.accept()` et ne pas laisser un appel entrant d'un autre protagoniste décrochable dans `monde_interface.gd` / `missions.choisir()`).
  - Couvrir ce scénario dans `test_atelier_missions.gd`.

### 4. Un appel reporté (`R`) ne sonne jamais à nouveau après 3 heures de jeu (`missions.gd` / `monde_interface.gd`)

- **Fichiers** : `prototypes/ville_3d/missions.gd` (lignes 64–81), `prototypes/ville_3d/monde_interface.gd` (lignes 179–187), `docs/CONFIGURATION_ET_EVENEMENTS.md` (ligne 84).
- **Constat** :
  - `docs/CONFIGURATION_ET_EVENEMENTS.md` indique : *« Un appel reporté sonne à nouveau trois heures de jeu plus tard, ou se rappelle depuis le carnet. »* (`RAPPEL := 180` dans `missions.gd`).
  - Lorsqu'un appel est reporté (`later()` -> `reportee = true`), `missions.choisir()` enregistre `_rappel[id] = minute + 180` mais retourne toujours `actuelle` (la même mission) s'il n'y a aucune autre mission prête.
  - Trois heures de jeu plus tard (`minute >= _rappel[id]`), `missions.choisir()` retourne encore la même instance `mission`. Dans `monde_interface.gd:actualiser_missions()`, le test `if suivante != mission:` est donc **faux** : aucune annonce (`_annoncer`) ni vibration n'est déclenchée, `reportee` reste `true` et `note` reste bloquée sur `textes.manque`.
- **Preuve reproduite (Godot 4.8 headless sur `main.tscn`, sonde `probe_t015.gd`)** :
  - Appel de Nadine (`objet_egare`) reporté à `t0 = 702` (`rappel_min = 882`), puis horloge avancée de `+200` minutes (`902`) et `actualiser_missions()` appelé :
    ```text
    PROBE1_INIT id=objet_egare stage=incoming annonce=Appel de Nadine
    PROBE1_DEFERRED reportee=true rappel_min=882 t0=702
    PROBE1_AFTER_200MIN mission_id=objet_egare annonce= annonce_reste=0.0 reportee=true note=Appel manqué de Nadine. Rappelle-la quand tu seras disponible.
    ```
- **Correction demandée** :
  - Lorsque `minute >= _rappel[m.identifiant]` pour une mission `reportee`, remettre `m.reportee = false`, restaurer `m.note = m.textes.appel`, purger `_rappel[m.identifiant]` et déclencher l'annonce/vibration même si `suivante == mission`.
  - Ajouter un contrôle dans `test_atelier_missions.gd` vérifiant le rappel effectif après `+180` minutes de jeu.

---

## Remarques mineures (non bloquantes)

1. **Aucun retour visible téléphone fermé si un objet manque ou si le sac est plein** (`monde_interface.gd:action_use`, `mission_libre.gd:interact`) : reproduit par `probe_t015.gd` (`PROBE3_MISSING_ITEM` : `note="Il te manque : Enveloppe."`, `annonce={}`, `social_reply=""`, `phone_open=false`). En appuyant sur `E` devant Nadine sans l'enveloppe, le joueur ne voit aucun message à l'écran tant qu'il n'ouvre pas son téléphone. Un `_annoncer(...)` rendrait le blocage immédiatement compréhensible.
2. **Échange d'objet (`donne` et `recoit` sur la même étape) dans un sac plein** (`mission_libre.gd:85–92`) : `sac.recevoir()` est appelé avant `sac.retirer()`. Si le sac est plein en nombre de places ou en poids, l'échange échoue alors que remettre `donne` aurait libéré la place ; de plus, si `donne == recoit`, l'objet est retiré au lieu d'être conservé.
3. **Téléphone et carnet posables au sol tout en restant utilisables** (`reglages/objets.gd`, `objets_rue.gd:20`) : `X` (« Poser au sol ») autorise à poser son téléphone (`PROBE4_DROP_PHONE ok=true`, sans erreur mais avec un écran blanc car `objets_rue.gd` appelle `Objets.objet(forme, n)` sans texture `image`) et son carnet tout en continuant à ouvrir `Tab` et `B`. Un indicateur `poser` (ou une garde sur ces objets personnels) éviterait cette incohérence.
4. **Libellés manette PlayStation dans les menus** (`interface/style.gd:61`) : `_relier_manette()` adapte les noms de boutons en rue pour les manettes PlayStation (`Croix`, `Rond`, `Carré`, `Triangle`, `L1`, `R1`), mais `BOUTONS_MENU` reste figé aux libellés Xbox (`A`, `B`, `X`, `Y`, `LB`, `RB`).
5. **Action `Saluer` visible derrière le téléphone ouvert** (`docs/visuels/interface/jeu-choix-manette.jpg`, `monde_interface.gd:_rencontre`) : sur la capture réelle `jeu-choix-manette.jpg`, `X Saluer Armand` est coupé derrière le bord gauche du téléphone. Masquer les invites de rue lorsque `phone_open` est vrai rendrait l'affichage plus propre.
6. **« Rejoindre » depuis `Gens` silencieux pendant une mission** (`monde_interface.gd:_rejoindre`, ligne 512) : si une mission affiche déjà un objectif, choisir « Rejoindre » ferme le menu sans afficher de repère ni expliquer que la mission suivie passe en priorité.
7. **Détails mineurs** :
   - `prototypes/ville_3d/README.md` (ligne 25) indique encore « quinze pages avec recherche » alors que l'atelier en compte maintenant 19 (7 fixes + 12 modules).
   - `missions.gd:restore()` (lignes 104–113) ne vérifie pas `is_finite(float(v))` sur `gains_archives` ni que les valeurs de `_rappel` sont des nombres finis.
   - `monde_interface.gd:_mission()` (lignes 407–409) retourne sur `if camera.is_position_behind(but): return` avant de masquer `marker.visible` pour un interlocuteur.

---

## Vérifications réellement exécutées sur `39270c0d1844b7213d005a999d7efa930c54be74`

Toutes les commandes ont été exécutées dans `.agent/relecture` (Godot `4.8.stable.official.6b1d9928d` sous Windows, cache `.godot` copié depuis le dépôt local car aucun nouvel asset binaire n'est ajouté dans `prototypes/ville_3d/`, `APPDATA` redirigé vers un dossier temporaire `scratch/` pour les écritures `user://`) :

| Suite | Résultat réel |
|---|---|
| `python -m unittest discover -s tests -v` | **53/53 réussis** (`1,316 s`), code 0 |
| `python -m tools.akwa` | **5 missions validées**, code 0 |
| `node --test prototypes/akwa/tests/mission.test.js` | **17/17 réussis**, code 0 |
| `godot --headless ... test_atelier_missions.gd -- --verify` | **79 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_atelier.gd -- --verify` | **63 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... interface/test_interface.gd` | **34 contrôles / 0 échec**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_pedestrians.gd` | **25 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... verify.gd -- --verify` | **28 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| `godot --headless ... test_config.gd -- --verify` | **23 réussis / 0 échecs**, 0 `SCRIPT ERROR`, code 0 |
| Sondes ciblées `probe_t015.gd` et `probe2_t015.gd` (hors dépôt, dans `scratch/`) | Reproduisent les **3 défauts fonctionnels bloquants** (`SCRIPT ERROR` `_gens:536`, vol de mission `qui="1"`, absence de rappel à `+200 min`) et le manque de retour visuel téléphone fermé |
| Inspection visuelle de `docs/visuels/interface/` (`jeu-sac.jpg`, `jeu-gens.jpg`, `atelier-missions.jpg`, `atelier-passants.jpg`, `jeu-parler-manette.jpg`, `jeu-choix-manette.jpg`, `jeu-appel-en-cours.jpg`) | Rendus propres et cohérents (seul le chevauchement de `X Saluer Armand` derrière le téléphone est noté sur `jeu-choix-manette.jpg`) |

### Limites de cette relecture
- Les suites de `scripts/verifier-ville.sh` non touchées directement par le diff (`test_city_conditions.gd`, `test_traffic.gd`, `test_incidents.gd`, `test_encounters.gd`, `test_weather.gd`, `test_rendu.gd`, `test_banc.gd`, `test_architecture.gd`, `test_realisme.gd`, `residents/test_residents.gd`, `residents/test_tarifs.gd`) n'ont pas été relancées dans ce créneau de 25 minutes.
- Toutes les exécutions Godot ont tourné en `--headless` (aucun test sur vraie manette physique ni sur carte graphique matérielle).

## Conditions d'acceptation

La PR #15 sera prête pour `accepte` dès que :
1. Les dépendances `T-005` et `T-007` sont intégrées et tous les conflits résolus (`config_editor.gd`, `pedestrians.gd`, `reglages/passants.gd`, `monde_interface.gd`, `reglages/registre.gd`, `world.gd`).
2. `relations.restore()` et `monde_interface.gd:_gens()` ignorent sans `SCRIPT ERROR` les clés `p:`/`h:` qui n'existent plus dans l'atelier ou la simulation, avec contrôle dédié.
3. Une mission en `incoming` ne peut plus être acceptée par un protagoniste non autorisé par `qui` (ni hors conditions `ouverte()`), avec contrôle dédié.
4. Un appel reporté (`R`) sonne bien à nouveau après `RAPPEL` (180 minutes de jeu) même sans changement de mission sur le téléphone, avec contrôle dédié.
5. `scripts/verifier-ville.sh` (dont `test_atelier_missions.gd`, `test_atelier.gd`, `interface/test_interface.gd`, `test_pedestrians.gd`, `residents/test_rue.gd`, `test_traffic.gd`) repasse sans échec ni `SCRIPT ERROR`.
