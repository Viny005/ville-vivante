# Mode photo (T-136)

**État : code écrit, jamais exécuté, pas encore branché dans le jeu.** Le poste qui l'a écrit n'avait pas de terminal.

La caméra se libère autour du personnage, l'interface disparaît et l'image est enregistrée sur l'ordinateur du joueur. Rien n'est envoyé en ligne.

| Action | Clavier et souris | Manette |
|---|---|---|
| Ouvrir | P | les deux sticks enfoncés |
| Bouger | ZQSD, WASD ou flèches | stick gauche |
| Regarder | souris, ou I J K L | stick droit |
| Monter, descendre | Espace, X | RT, LT |
| Plus vite | Maj | |
| Zoom | molette, ou Page préc. et Page suiv. | RB, LB |
| Photographier | Entrée ou clic gauche | A |
| Cacher l'aide | H | Y |
| Quitter | Échap ou P | B |

## Comportement

- **Bornes** : 12 m autour du personnage et 6 m de haut par défaut, jamais hors de l'îlot. La caméra glisse le long des murs et des voitures. Elle traverse les personnes.
- **Ville figée** par défaut. Dans F2, « Figer la ville » sur Non laisse la ville vivre pendant que le personnage attend.
- **Masqués** : toutes les couches d'interface et le repère de mission. L'aide du mode photo est retirée avant chaque capture.
- **Refusé** quand un menu ou l'atelier F2 est ouvert.
- **F2** ne répond pas quand la ville est figée : quitter d'abord. Sinon, F2 ferme le mode et ouvre l'atelier.
- **Fichiers** : `VilleVivante_date_heure.png` ou `.jpg`, à la taille de la fenêtre. Une photo n'en écrase jamais une autre. Dossier `user://photos`, ou « Mes images/Ville Vivante » au choix.
- Sous Windows, sans réglage contraire du projet, `user://` est `%APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D`.

| Fichier | Rôle |
|---|---|
| `mode_photo.gd` | entrée, sortie, touches, caméra, capture |
| `regles.gd` | bornes et noms de fichiers, sans affichage |
| `reglages.gd` | page F2 « Mode photo » |
| `test_mode_photo.gd` | règles, réglages et essai dans la vraie scène |

## Branchement

Trois fichiers hors de la réservation de T-136. Les `.gd` ci-dessous sont indentés par **quatre espaces**.

### `reglages/registre.gd`

Après `var chemin := "res://reglages/%s.gd" % domaine`, ajouter ceci. C'est le même ajout que pour `interieurs/` et `evenements/` : ne le faire qu'une fois.

```gdscript
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
```

Puis ajouter `"mode_photo"` à la fin de `DOMAINES`.

### `world.gd`

Avec les autres constantes et variables :

```gdscript
const ModePhoto = preload("res://mode_photo/mode_photo.gd")
var mode_photo: Node
```

Dans `_ready()`, après `camera.current = true` :

```gdscript
    mode_photo = ModePhoto.new()
    add_child(mode_photo)
    mode_photo.installer(self)
```

Dans `apply_modules()`, après `camera.fov = m.joueur.champ` :

```gdscript
    mode_photo.regler(m.get("mode_photo",ModePhoto.Reglages.defaults()))
```

### `scripts/verifier-ville.sh`

```bash
run_godot --headless --fixed-fps 60 --quit-after 10000 --path prototypes/ville_3d --script mode_photo/test_mode_photo.gd -- --verify
```

## Vérifier

1. Lancer la ligne ci-dessus **avant** le branchement : le test installe lui-même le module. Sans ligne `BILAN MODE PHOTO`, c'est un échec.
2. Relancer la même commande **sans `--headless`** : c'est la seule qui contrôle une vraie capture.
3. Brancher, relancer les deux, puis la suite complète.
4. Ouvrir une photo et vérifier qu'aucun texte d'interface n'y figure.

## À regarder

- **Manette et PR 15** : cette PR ajoute la manette à la rue, avec des boutons réglables. Vérifier que les deux sticks enfoncés n'y servent pas déjà.
- **Autre quartier** : `LIMITES` décrit l'îlot d'Akwa. Pour Bépanda, affecter `mode_photo.limites` après `installer()`.
- **Façades détaillées** : la caméra suit les collisions, pas les modèles. Un balcon ou un auvent sans collision peut être traversé.
- **Navigateur** : l'image reste dans le stockage du navigateur, sans téléchargement.
