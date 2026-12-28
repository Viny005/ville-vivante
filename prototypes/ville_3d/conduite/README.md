# Conduite d'une voiture (T-127)

**État : code écrit, jamais exécuté, pas encore branché dans le jeu.** Le poste qui l'a écrit n'avait pas de terminal.

Une berline est garée au bord de la rue d'Akwa. Le joueur s'approche, monte, conduit, puis descend où il veut.

| Action | Clavier | Manette |
|---|---|---|
| Monter, descendre | F | Y (X ou B au choix dans F2) |
| Accélérer | Z, W ou flèche haut | RT |
| Freiner, puis reculer | S ou flèche bas | LT |
| Tourner | Q D, A D ou flèches | stick gauche |
| Frein à main | Espace | A |
| Remettre sur la route | R | Select |
| Regarder autour | souris, ou I J K L | stick droit |

## Comportement

- **Descendre** : à l'arrêt seulement, du côté du conducteur si la place est libre, sinon de l'autre côté, derrière ou devant. Jamais à travers un mur.
- **Blocage** : après 2 s à pousser sans avancer, le jeu propose R. La voiture est posée sur la place libre la plus proche, dans le sens de sa voie. R marche aussi à l'arrêt.
- **Dégâts** : ceux de la circulation (`vehicle_damage.gd`). Même très abîmée, la voiture garde 35 % de ses moyens : le joueur n'est jamais coincé.
- **Passants** : la voiture freine d'elle-même et ne blesse personne. Ils n'ont pas de collision et certains sont mineurs. Les délits routiers relèvent de T-203.
- **Pluie** : freinage et virages plus longs.
- **Carte ou carnet ouvert** : la voiture s'arrête. **F2** : tout est figé, comme la ville.
- **Téléphone, saluts, missions** : indisponibles au volant.

| Fichier | Rôle |
|---|---|
| `conduite.gd` | voiture, touches, collisions, sortie, reprise, affichage |
| `regles.gd` | vitesse, volant et distances, sans affichage ni physique |
| `reglages.gd` | page F2 « Conduire » |
| `test_conduite.gd` | règles, réglages, essai dans la vraie scène |

## Branchement

Trois fichiers hors de la réservation de T-127. Les `.gd` ci-dessous sont indentés par **quatre espaces**.

### `reglages/registre.gd`

Après `var chemin := "res://reglages/%s.gd" % domaine`, ajouter ceci. C'est le même ajout que pour `interieurs/`, `evenements/` et `mode_photo/` : ne le faire qu'une fois.

```gdscript
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
```

Puis ajouter `"conduite"` à `DOMAINES`, après `"vehicules"`.

### `world.gd`

Avec les autres constantes et variables :

```gdscript
const Conduite = preload("res://conduite/conduite.gd")
var conduite: Node3D
```

Dans `_ready()`, après `camera.current = true` :

```gdscript
    conduite = Conduite.new()
    add_child(conduite)
    conduite.installer(self)
```

Dans `apply_modules()`, à la fin :

```gdscript
    conduite.regler(m.get("conduite",Conduite.Reglages.defaults()))
```

Dans `_physics_process()`, la circulation doit voir la voiture, même vide :

```gdscript
    traffic.tick(delta,actor().global_position,characters+pedestrians.people+residents.people+conduite.obstacles(),conditions,game_minute())
```

### `scripts/verifier-ville.sh`

```bash
run_godot --headless --fixed-fps 60 --quit-after 9000 --path prototypes/ville_3d --script conduite/test_conduite.gd -- --verify
```

## Vérifier

1. Lancer cette ligne **avant** le branchement : le test installe lui-même le module. Sans ligne `BILAN CONDUITE`, c'est un échec.
2. Brancher, relancer, puis la suite complète.
3. Conduire dans une vraie fenêtre, au clavier puis avec une vraie manette. Les seuils du test ne disent pas si la conduite est agréable.

## À regarder

- **PR 15** (manette dans la rue) : son code n'est pas sur cette branche. Vérifier que Y ne salue pas quelqu'un en même temps qu'il fait monter, et que A et Select n'agissent pas dans ses menus.
- **Taxi (T-191), poursuites (T-207)** : `monter()`, `descendre(true)`, `au_volant` et `vitesse` suffisent en principe.
- **Virage au ras d'un passant** : la distance est contrôlée dans l'axe de la voiture. Le flanc peut frôler ou traverser quelqu'un pendant un virage serré.
- **Phares** : ceux de la berline s'allument la nuit mais n'éclairent pas la chaussée, comme pour la circulation.
- **Autre quartier** : `PLACES`, `VOIE` et `BOUT` décrivent la rue d'essai d'Akwa.
- **Sauvegarde** : la position et les dégâts de la voiture ne sont pas enregistrés. Domaine de ChatGPT.
