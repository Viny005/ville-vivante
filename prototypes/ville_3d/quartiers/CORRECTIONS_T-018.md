# Corrections à appliquer à Bépanda (T-018, pull request 18)

Ce document répond aux trois points du refus (`coordination/relectures/T-018-claude-code.md`).

**Rien n'est encore appliqué ni exécuté.** Le quartier se trouve sur `claude/quartier-populaire-douala` (`9681809`), pas sur `claude-code/local`. Les textes ci-dessous ont été écrits d'après les fichiers communs de `claude-code/local` et la relecture de la PR. Les numéros de ligne peuvent donc différer.

À faire sur la branche de la PR 18, puis à reporter dans la 34. Les fichiers `interface/ecrans/carte.gd`, `world.gd`, `residents/street_cast.gd` et `scripts/verifier-ville.sh` manquent dans la fiche T-018 : les réserver d'abord.

Chemins depuis `prototypes/ville_3d/`. Les extraits sont indentés avec quatre espaces ; garder l'indentation du fichier modifié, car Godot refuse le mélange avec des tabulations.

## 1. Carte sans itinéraire tracé

`interface/ecrans/carte.gd`, dans `construire()`, remplacer :

```gdscript
    var pts: Array = maquette.donnees.itineraires[trajet.itineraire].points
```

par :

```gdscript
    # Un quartier peut proposer des prix sans itinéraire dessiné.
    if not maquette.donnees.itineraires.has(trajet.itineraire):
        return
    var pts: Array = maquette.donnees.itineraires[trajet.itineraire].points
```

Dans `dessiner()`, remplacer la condition du repère d'arrivée (la première des deux, juste après `var reperes`) :

```gdscript
    if not trajet.is_empty():
        var fin: Array
```

par :

```gdscript
    if not trajet.is_empty() and maquette.donnees.itineraires.has(trajet.itineraire):
        var fin: Array
```

Garder la fin de la ligne `var fin` telle quelle. La seconde condition, qui affiche les prix, ne change pas. Le crédit OpenStreetMap redevient visible.

## 2. Secteur électrique des habitants

`world.gd`, avec les autres variables :

```gdscript
var secteur_courant := "commerces"   ## secteur dont les habitants suivent les coupures
```

Dans `_physics_process()`, remplacer `"commerces"` par la variable. La PR 18 utilise déjà `quartier` à cet endroit :

```gdscript
    residents.sim.set_power(quartier,conditions.conditions(secteur_courant,game_minute()).power)
```

`quartiers/bepanda.gd` : ajouter `secteur_courant = "cour"` là où `quartier` reçoit sa valeur, avant l'appel à `super()`. Supprimer ensuite le `set_power` placé après `super(delta)` (vers la ligne 137) et son commentaire.

Akwa garde « commerces » : son comportement ne change pas.

## 3. Baisse du nombre d'habitants

`residents/street_cast.gd`, dans `tick()`, juste avant `for id in cast.keys():` :

```gdscript
    if cast.size() > limit:
        _retirer_en_trop(player.global_position)
```

Puis, après `_release()` :

```gdscript
## La limite a baissé : retirer du monde, mais jamais sous les yeux du joueur.
func _retirer_en_trop(player_position: Vector3) -> void:
    for id in cast.keys():
        if cast.size() <= limit:
            return
        var body: CharacterBody3D = cast[id].body
        if body.condition.mobility() > 0.0 and _flat(player_position, body.global_position) >= HIDE_DISTANCE and not _visible(body.global_position):
            _release(id)

func _visible(at: Vector3) -> bool:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return false
    var side := camera.global_basis.x
    return [Vector3.ZERO, side, -side].any(func(gap): return camera.is_position_in_frustum(at+Vector3.UP+gap))
```

Les personnes proches ou visibles restent jusqu'à ce que le joueur s'éloigne ou se retourne ; celles à terre attendent les secours. À écrire dans `docs/QUARTIER_BEPANDA.md` : « La hausse est progressive. La baisse retire d'abord les habitants hors de vue. »

À vérifier : si `habitants_quartier.gd` remplace `tick()`, y ajouter le même appel. La relecture ne signale que `_drive`.

Akwa garde sa limite fixe de 14, jamais dépassée : cet ajout n'y retire personne.

## 4. Contrôles

`quartiers/test_corrections.gd` couvre les trois points. Ajouter à `scripts/verifier-ville.sh`, après `test_quartier.gd` :

```bash
run_godot --headless --path prototypes/ville_3d --script quartiers/test_corrections.gd -- --verify
```

1. Lancer ce test **avant** les corrections. Attendu : `SCRIPT ERROR` à l'ouverture de la carte et échec des deux contrôles de coupure. L'échec sur les habitants dépend de leurs positions à ce moment.
2. Appliquer les corrections, puis relancer toute la suite avec Godot 4.8.
3. Ouvrir la carte à l'écran : prix, noms et crédit OpenStreetMap visibles. Le mode sans affichage ne prouve pas ce point.
