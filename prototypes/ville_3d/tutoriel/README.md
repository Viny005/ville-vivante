# Conseils de départ (T-133)

**État : code écrit, jamais exécuté, pas encore branché dans le jeu.** Le poste qui l'a écrit n'avait pas de terminal.

Le joueur apprend en jouant. Un conseil s'affiche en haut à gauche ; la rue continue, le personnage reste libre, aucun menu ne s'ouvre.

| Étape | Apprise quand | Touche affichée |
|---|---|---|
| Marcher | 6 m parcourus par le joueur | ZQSD ou WASD, selon l'écran Réglages |
| Téléphone | sorti, puis rangé | TAB |
| Carte | ouverte | M |
| Première rencontre | une personne répond à un salut, même par un refus, ou le joueur répond à quelqu'un qui l'aborde | G |

Un geste fait en avance compte. Si la personne saluée est occupée, le conseil propose de réessayer.

| Action | Clavier | Manette |
|---|---|---|
| Passer ce conseil | T, appui court | croix vers le bas (autre direction dans F2) |
| Tout passer | T, maintenu 1 s | croix, maintenue 1 s |
| Tout revoir, une fois fini | T, maintenu 1 s | croix, maintenue 1 s |

- **F2, page « Conseils de départ »** : tous les conseils et messages, étapes à montrer, distance, quand les montrer, bouton. Seules les lignes « Passer » et « Maintenir » sont écrites dans le code.
- **Effacé** pendant la carte, le carnet, F2, le mode photo et la conduite.
- **Mémoire** : un petit fichier `user://tutoriel_vu`, écrit quand les conseils sont finis ou passés. Ce n'est pas une sauvegarde de partie. Quitter au milieu les fait reprendre du début.

| Fichier | Rôle |
|---|---|
| `tutoriel.gd` | observation du jeu, touches, affichage |
| `regles.gd` | avancement, sans affichage |
| `reglages.gd` | page F2 |
| `test_tutoriel.gd` | règles, réglages, partie jouée dans la vraie scène |

## Branchement

Trois fichiers hors de la réservation de T-133. Les `.gd` ci-dessous sont indentés par **quatre espaces**.

### `reglages/registre.gd`

Après `var chemin := "res://reglages/%s.gd" % domaine`, ajouter ceci. C'est le même ajout que pour `interieurs/`, `evenements/`, `mode_photo/` et `conduite/` : ne le faire qu'une fois.

```gdscript
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
```

Puis ajouter `"tutoriel"` à `DOMAINES`, après `"joueur"`.

### `world.gd`

Avec les autres constantes et variables :

```gdscript
const Tutoriel = preload("res://tutoriel/tutoriel.gd")
var tutoriel: Node
```

Dans `_ready()`, après `camera.current = true` :

```gdscript
    tutoriel = Tutoriel.new()
    add_child(tutoriel)
    tutoriel.installer(self)
```

Dans `apply_modules()`, à la fin :

```gdscript
    tutoriel.regler(m.get("tutoriel",Tutoriel.Reglages.defaults()))
```

### `scripts/verifier-ville.sh`

```bash
run_godot --headless --fixed-fps 60 --quit-after 6000 --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd -- --verify
```

## Vérifier

1. Lancer cette ligne **avant** le branchement : le test installe lui-même le module. Sans ligne `BILAN TUTORIEL`, c'est un échec.
2. Brancher, relancer, puis la suite complète.
3. Jouer dans une vraie fenêtre, aux trois tailles de texte : le conseil ne doit toucher ni l'objectif, à droite, ni les alertes, à gauche. Le test ne contrôle pas la mise en page.

## À regarder

- **PR 15 (manette)** : son code n'est pas sur cette branche. Les boutons du téléphone et du salut sont lus dans les actions `phone` et `greet`. La carte n'a pas d'action ici : le conseil affichera « M » même à la manette. Vérifier aussi que la croix vers le bas est libre.
- **Écran de départ (T-188)** : appeler `commencer()` pour une nouvelle partie, si les conseils doivent y revenir.
- **Premier chapitre (T-190)** : vérifier que ses textes ne s'affichent pas au même endroit.
