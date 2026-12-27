# Commerce avec intérieur accessible (T-128)

**État : code écrit, jamais exécuté, pas encore branché dans le jeu.** Le poste qui l'a écrit n'avait pas de terminal.

Une petite boutique fictive occupe le passage libre du trottoir gauche, entre `PIÈCES ET SERVICES` et `CHEZ LOUISE` (façade en `x=-9.55`, centre en `z=19`). `city.gd` ne change pas. La boutique ferme ce passage ; les autres restent ouverts.

## Ce que fait le module

- **Entrée** : rideau levé aux heures d'ouverture, on entre en marchant. Aucune scène chargée.
- **Horaires** : ceux du secteur Commerces, ou des horaires propres. Fermé, un panneau donne la prochaine ouverture.
- **Coupure de courant** : lampe de secours, noir, ou fermeture, au choix. **Coupure d'eau** : le robinet de la cour est à sec.
- **Personne n'est enfermé** : le rideau ne descend pas sur quelqu'un, et `E` le relève depuis l'intérieur.
- **Arrière-cour** par la porte du fond : robinet, réserve d'eau, casiers, banc, linge.
- **Aucun achat** : l'argent appartient à T-ECO.

| Fichier | Rôle |
|---|---|
| `commerce.gd` | bâtiment, portes, lumières, interactions |
| `regles.gd` | ouverture et coupures, sans affichage |
| `reglages.gd` | page F2 « Commerce avec intérieur » |
| `test_interieurs.gd` | règles, réglages et parcours à pied |

## Branchement

Quatre fichiers hors de la réservation de T-128. Les fichiers `.gd` ci-dessous sont indentés par **quatre espaces**.

### `reglages/registre.gd`, dans `modules()`

Après `var chemin := "res://reglages/%s.gd" % domaine`, ajouter :

```gdscript
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
```

Puis ajouter `"interieurs"` à la fin de `DOMAINES`. La page F2, la validation et l'enregistrement suivent.

### `world.gd`

Avec les autres constantes et variables :

```gdscript
const Commerce = preload("res://interieurs/commerce.gd")
var commerce: Node3D
```

Dans `_ready()`, après `characters[0].active = true` :

```gdscript
    commerce = Commerce.new()
    add_child(commerce)
    commerce.installer(conditions)
```

Dans `apply_modules()`, après `conditions.regler(m.secteurs)` :

```gdscript
    commerce.regler(m.get("interieurs",Commerce.Reglages.defaults()))
```

Dans `apply_visuals()` :

```gdscript
    commerce.habiller(visuals.people)
```

Dans `_physics_process()`, après `residents.tick(...)` :

```gdscript
    commerce.tick(delta,game_minute(),actor(),characters)
```

Dans `action_use()`, remplacer la branche `else`. La mission passe d'abord, et un appui ne sert qu'une fois (utile à T-166) :

```gdscript
    elif not mission.interact(player_index,actor().global_position):
        var action: Dictionary = commerce.interagir(actor().global_position)
        if action.fait and not action.texte.is_empty():
            social_reply = action.texte
            social_time = 4.0
```

Dans `update_rain()`, remplacer la dernière ligne, sinon la pluie tombe dans la boutique :

```gdscript
    var pluie: float = 0.0 if commerce.abrite(actor().global_position) else weather_state.rain
    rain_visual.update_rain(delta,actor().global_position,pluie,weather_state.wind,settings.max_drops,settings.rain_visible)
```

### `monde_interface.gd`

Dans `update_hud()`, après `_rencontre(donnees,p)` :

```gdscript
    var aide: Dictionary = commerce.indication(p)
    # Une seule aide « E » : celle de la mission reste prioritaire.
    if not aide.is_empty() and not camera.is_position_behind(aide.point) and not donnees.actions.any(func(a): return a.touche=="E"):
        donnees.actions.append({"touche":"E","verbe":aide.verbe,"ecran":_ecran(aide.point)})
```

### `scripts/verifier-ville.sh`

```bash
run_godot --headless --path prototypes/ville_3d --script interieurs/test_interieurs.gd -- --verify
```

## Vérifier

1. Lancer la ligne ci-dessus **avant** le branchement : le test installe lui-même la boutique, et le bilan dit « module non branché ».
2. Brancher, relancer ce test, puis la suite complète.
3. En jeu : entrer, parler, ouvrir la cour, attendre 20:00 à l'intérieur, sortir. Refaire avec la coupure de midi du premier jour.
4. Dans F2 : changer l'enseigne, les horaires et le choix pendant une coupure.

## À regarder en jeu

- Un balcon ou une corniche des immeubles voisins peut toucher la boutique : les modèles GLB n'ont pas été mesurés.
- À l'abri, la pluie disparaît aussi de la rue vue par la porte.
- Les couleurs et la puissance des lampes n'ont été vues sur aucune image. Aucune référence photo ne justifie l'aménagement : c'est une proposition.
- Le coût en images par seconde n'est pas mesuré.
