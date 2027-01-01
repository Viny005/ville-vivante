# Module `conduite` — Conduite jouable d'une voiture (T-127 / VV-03)

Module autonome livré dans `prototypes/ville_3d/conduite/`, prêt à être branché dans la scène principale par la tâche `T-228` (`world.gd`, `reglages/registre.gd`, `scripts/verifier-ville.sh`). Aucun fichier hors de ce dossier n'est modifié ici.

## Contenu

- `reglages.gd` : page de réglages F2 (`CLE = "conduite"`, `TITRE = "Conduite de voiture"`) conforme au contrat `res://reglages/schema.gd`.
- `regles.gd` : logique pure et déterministe (`RefCounted`, sans dépendance de rendu) : actions clavier et manette, zone morte analogique, conditions d'entrée/sortie, dynamique longitudinale et braquage (avant `+Z`, gauche conducteur `+X`), adhérence sous la pluie, détection de blocage/retournement et caméra de suivi.
- `voiture.gd` : `CharacterBody3D` jouable compatible avec `vehicle_damage.gd` et `vehicule_realiste.gd` (berline ou taxi détaillé avec portière animée, conducteur assis, roues avant braquées, feux de frein/recul, plus silhouette de repli au loin).
- `conduite.gd` : contrôleur de haut niveau (voiture de quartier autorisée, entrée/sortie sécurisée sans coincement dans les murs, reprise après blocage manuelle ou automatique, caméra anti-collision, indicateurs HUD et application à chaud des réglages F2).
- `test_conduite.gd` : suite dédiée Godot 4.8.

## Commandes (clavier AZERTY / QWERTY et manette)

| Action `InputMap` | Clavier | Manette |
|---|---|---|
| `conduite_entrer_sortir` | `F` | `Y` / Triangle (`JOY_BUTTON_Y`) |
| `conduite_accelerer` | `Z` / `W` / `Haut` | Gâchette droite (`JOY_AXIS_TRIGGER_RIGHT`) |
| `conduite_freiner` | `S` / `Bas` | Gâchette gauche (`JOY_AXIS_TRIGGER_LEFT`) |
| `conduite_gauche` | `Q` / `A` / `Gauche` | Stick gauche `-X` (`JOY_AXIS_LEFT_X`) |
| `conduite_droite` | `D` / `Droite` | Stick gauche `+X` (`JOY_AXIS_LEFT_X`) |
| `conduite_frein_main` | `Espace` | `B` / Rond ou `RB` (`JOY_BUTTON_B`, `JOY_BUTTON_RIGHT_SHOULDER`) |
| `conduite_debloquer` | `Retour arrière` ou `V` | `Back` / `Select` ou clic stick gauche (`JOY_BUTTON_BACK`, `JOY_BUTTON_LEFT_STICK`) |
| `conduite_camera_*` | `J` / `L` / `I` / `K` | Stick droit (`JOY_AXIS_RIGHT_X`, `JOY_AXIS_RIGHT_Y`) |

Toutes les touches choisies (`F`, `Espace`, `Retour arrière`, `V`) évitent les conflits avec `world.gd`.

## Reprise après blocage

- **Manuelle** : `Retour arrière` / `V` au clavier ou `Back` / clic stick gauche à la manette redresse la voiture et la dégage sur une position au sol libre d'obstacle (repli sur le dernier point sûr mémorisé si encerclée), avec un délai de recharge réglable dans F2 (`recharge_deblocage`).
- **Automatique** (désactivable dans F2 via `reprise_automatique`) : si la voiture est retournée ou bloquée contre un obstacle malgré une accélération maintenue pendant `delai_blocage`, elle se remet automatiquement en état roulant.

## Réglages F2 (`conduite/reglages.gd`)

Paramètres modifiables et validés : présence de la voiture de quartier, plaque fictive, peinture, habillage taxi, vitesses max avant/arrière, accélération, freinage, frein à main, angle de braquage, réactivité de direction, adhérence sous la pluie, distance/vitesses d'entrée et sortie, délais et mode de reprise après blocage, zone morte manette, distance/hauteur/recentrage caméra et solidité de la carrosserie.

## Branchement prévu (`T-228`)

1. Dans `prototypes/ville_3d/reglages/registre.gd` : charger `res://conduite/reglages.gd` (ou exposer son chemin dans `modules()`).
2. Dans `prototypes/ville_3d/world.gd` :
   - instancier `conduite = preload("res://conduite/conduite.gd").new()`, `add_child(conduite)`, `conduite.installer_commandes()`, `conduite.creer_voiture_quartier()` ;
   - transmettre `configuration.data.modules.conduite` dans `apply_modules()` via `conduite.regler(...)` ;
   - appeler `conduite.tick(delta, actor(), weather_state.get("wetness", 0.0), nuit)` dans `_physics_process()` et suspendre la marche à pied quand `conduite.est_en_conduite()` ;
   - déléguer `update_camera()` à `conduite.mettre_a_jour_camera(camera, delta)` pendant la conduite et afficher `conduite.indice_hud(actor())` / `conduite.indicateurs_hud()`.
3. Dans `scripts/verifier-ville.sh` : ajouter `run_godot --headless --path prototypes/ville_3d --script conduite/test_conduite.gd`.

## Lancer le test dédié

```bash
"$GODOT" --headless --path prototypes/ville_3d --script conduite/test_conduite.gd --quit-after 3000
```

## Limites connues

- Vérifié en mode `--headless` avec événements `InputEventKey`, `InputEventJoypadButton` et `InputEventJoypadMotion` injectés dans `InputMap` ; un essai sur vraie manette physique Windows et rendu GPU reste à faire lors de `T-104` / `T-228`.
- Le branchement dans `world.gd` et `reglages/registre.gd` appartient au lot dédié `T-228`.
