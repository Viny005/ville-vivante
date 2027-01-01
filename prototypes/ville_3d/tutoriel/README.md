# Module `tutoriel` — Conseils de départ sans menu bloquant (T-133)

Module autonome livré dans `prototypes/ville_3d/tutoriel/`, prêt à être branché dans la scène principale par la tâche `T-229` (`world.gd`, `reglages/registre.gd`, `scripts/verifier-ville.sh`). Aucun fichier hors de ce dossier n'est modifié ici.

## Objectif et principe

Apprendre les quatre bases du jeu **en jouant**, sans écran modal ni mise en pause :

1. **Prendre la rue (`marche`)** : parcourir quelques mètres sur l'avenue (`distance_marche` réglable dans F2, sans faux positif lors d'un changement de personnage avec `C`).
2. **Le téléphone (`telephone`)** : ouvrir le téléphone (`TAB` ou croix haut) sans arrêter le monde.
3. **La carte d'Akwa (`carte`)** : ouvrir la carte (`M` ou `Vue / Select`) ; validée même pendant l'affichage plein cadre de la carte.
4. **Première rencontre (`rencontre`)** : saluer un passant (`G`) ou répondre à une interpellation spontanée (`H` / `N`).

Si le joueur réalise une étape en avance (par exemple ouvrir le téléphone ou la carte avant d'avoir fini de marcher), l'acquis est mémorisé et n'a pas besoin d'être répété.

## Contenu

- `reglages.gd` : page de réglages F2 (`CLE = "tutoriel"`, `TITRE = "Conseils de départ"`) conforme à `res://reglages/schema.gd` et `res://reglages/registre.gd`. Tous les textes affichés (titres, consignes, aides clavier/manette, confirmations, libellés passer/rejouer, messages de fin) et les seuils (activation, distance de marche, durées d'affichage) sont modifiables et validés dans F2.
- `parcours.gd` : machine d'états pure (`RefCounted`, sans dépendance de rendu) gérant les 4 étapes, la mémorisation des acquis hors ordre, le passage (`passer()`), le rejeu (`rejouer()`), l'application à chaud des réglages F2 (`regler()`) et la sérialisation (`instantane()` / `restaurer()`).
- `affichage.gd` : bandeau HUD discret en haut à gauche (`Control`, `MOUSE_FILTER_IGNORE`, `FOCUS_NONE`) dessiné avec `res://interface/style.gd`. Respecte l'échelle de texte, le contraste fort, le mode AZERTY/QWERTY et clavier/manette, sans chevaucher la mini-carte (bas gauche), les sous-titres (bas centre), le téléphone / notifications d'appel (bas droite) ni l'objectif (haut droite). Se masque automatiquement quand F2 ou un écran plein cadre (`Carte`, `Carnet`, `Réglages`) est ouvert.
- `tutoriel.gd` : contrôleur `CanvasLayer` (calque `3`, au-dessus de l'interface `2` et sous l'atelier F2 `5`) exposant `observer_monde(world, delta)`, les raccourcis non conflictuels (`F8` / croix gauche pour passer, `F9` / croix bas pour rejouer), et les méthodes directes `passer()`, `rejouer()`, `regler()`, `signaler_*()`.
- `test_tutoriel.gd` : suite dédiée Godot 4.8.

## Raccourcis (sans conflit avec `world.gd` ni `conduite/`)

| Action `InputMap` | Clavier | Manette | Effet |
|---|---|---|---|
| `tutoriel_passer` | `F8` | Croix gauche (`JOY_BUTTON_DPAD_LEFT`) | Met les conseils de côté sans bloquer |
| `tutoriel_rejouer` | `F9` | Croix bas (`JOY_BUTTON_DPAD_DOWN`) | Relance les 4 étapes depuis le début |

Les méthodes `tutoriel.passer()` et `tutoriel.rejouer()` sont également directement appelables depuis un futur bouton de menu `Réglages`.

## Branchement prévu (`T-229`)

1. Dans `prototypes/ville_3d/reglages/registre.gd` : charger `res://tutoriel/reglages.gd` dans `modules()` (ou ajouter son chemin dans la découverte des modules).
2. Dans `prototypes/ville_3d/world.gd` (ou `monde_interface.gd`) :
   - instancier `tutoriel = preload("res://tutoriel/tutoriel.gd").new()` et `add_child(tutoriel)` dans `setup_hud()` ;
   - transmettre `configuration.data.modules.tutoriel` dans `apply_modules()` via `tutoriel.regler(m.tutoriel)` ;
   - appeler `tutoriel.observer_monde(self, delta)` dans `_physics_process(delta)` (avant le retour anticipé de `config_editor.visible` afin que le bandeau se masque dès l'ouverture de F2) ;
   - optionnel : appeler `tutoriel.signaler_rencontre()` lors d'un salut réussi (`greet`) ou d'une réponse à une rencontre (`answer_encounter`), en complément de la détection automatique de `observer_monde()`.
3. Dans `scripts/verifier-ville.sh` : ajouter `run_godot --headless --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd`.

## Lancer le test dédié

```bash
"$GODOT" --headless --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd --quit-after 3000
```

## Limites connues

- Vérifié en mode `--headless` sous Godot 4.8 avec événements `InputEventKey` et `InputEventJoypadButton` et sur la vraie scène `main.tscn` (Akwa) ; un contrôle visuel sur écran GPU réel et manette physique reste à faire lors de `T-229` / `T-104`.
- Le branchement dans `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh` appartient au lot dédié `T-229`.
