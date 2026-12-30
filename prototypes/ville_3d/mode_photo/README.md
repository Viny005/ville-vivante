# Mode photo (T-136)

F9 ou clic du stick droit pour entrer et sortir. Échap ou B pour revenir.
ZQSD ou WASD et stick gauche pour voler, E/C ou RB/LB pour monter et descendre.
Souris, flèches ou stick droit pour cadrer. Entrée ou A enregistre un PNG dans
`user://photos`. Le rayon part de la caméra de jeu et ne gère pas les collisions.

## Raccordement T-220

Ajouter le script `res://mode_photo/reglages.gd` aux modules du registre F2
avant le calcul des valeurs par défaut. La clé stable est `mode_photo`.
Dans world.gd, après création du HUD, conserver cette instance enfant du monde.

```gdscript
var photo := preload("res://mode_photo/mode_photo.gd").new()
photo.interfaces.assign([hud])
add_child(photo)
photo.configurer(m.mode_photo)
```

Passer toutes les couches CanvasLayer à masquer. Rappeler configurer à chaque
application des réglages. Désactiver les entrées du module pendant les menus
avec set_process_input(false), puis les réactiver à la fermeture. Le module
met l'arbre en pause et émet capture_finie(chemin, erreur) après le rendu.

Depuis le dossier du projet, lancer `godot --quit-after 90 --script res://mode_photo/test_mode_photo.gd`.
Attendre la ligne T-136 avec zéro erreur et la ligne PNG. Avec --headless,
l'essai ignore la capture. La scène de test affiche un fond vert sous un HUD rouge.
