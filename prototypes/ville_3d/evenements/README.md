# Événements de quartier (T-137)

**État : code écrit, jamais exécuté, pas encore branché dans le jeu.** Le poste qui l'a écrit n'avait pas de terminal.

Quatre événements facultatifs à Akwa. Aucun ne bloque une mission, ne met le jeu en pause ni ne touche à l'argent.

| Événement | Où | Quand, par défaut | Pluie |
|---|---|---|---|
| Match de rue | passage à gauche, `z=-42` | mercredi, samedi, dimanche, 16:00 à 17:45 | annulé ou interrompu |
| Soir de match | `SNACK DU COIN` et `CAFÉ` | mercredi, jeudi, samedi, dimanche, 20:00 à 21:45 | continue |
| Fête | cour derrière la façade gauche, `z=60` | samedi, 20:30 à 23:50 | annulée, ou musique arrêtée |
| Marché du matin | trottoir gauche, `z=28` à `33` | lundi au samedi, 05:45 à 09:30 | bâches, moins de clients |

Un jour possible, l'événement a lieu selon la fréquence réglée dans F2. Même graine : mêmes jours, mêmes buts.

## Soir de match

- Après un but de l'équipe soutenue : cris, sauts, vuvuzelas, puis klaxons des voitures présentes.
- But adverse : déception, sans klaxon.
- Coupure de courant dans le secteur du snack : écran noir. Un but marqué pendant ce temps n'est découvert qu'au retour du courant. Les voitures klaxonnent quand même.
- Au choix dans F2 : attendre, suivre au téléphone, ou démarrer un groupe électrogène.

## Présence

- Seuls les lieux proches sont animés. Le nombre total de personnes est plafonné (12 par défaut).
- Près du joueur, les gens arrivent et repartent à pied par un passage. Rien ne se monte à moins de 14 m de lui.
- Le joueur peut taper dans le ballon en marchant dessus.

| Fichier | Rôle |
|---|---|
| `regles.gd` | calendrier, météo, buts, coupures, sans affichage |
| `evenements.gd` | lieux, personnes, ballon, décor, réactions |
| `sons.gd` | cinq sons originaux calculés au lancement |
| `reglages.gd` | page F2 « Événements de quartier » |
| `test_evenements.gd` | règles, réglages et mise en scène à graine fixe |

## Branchement

Quatre fichiers hors de la réservation de T-137. Les `.gd` ci-dessous sont indentés par **quatre espaces**.

### `reglages/registre.gd`

Après `var chemin := "res://reglages/%s.gd" % domaine`, ajouter ceci. C'est le même ajout que pour `interieurs/` : ne le faire qu'une fois.

```gdscript
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
```

Puis ajouter `"evenements"` à la fin de `DOMAINES`.

### `world.gd`

Avec les autres constantes et variables :

```gdscript
const Evenements = preload("res://evenements/evenements.gd")
var evenements: Node3D
```

Dans `_ready()`, après `characters[0].active = true` :

```gdscript
    evenements = Evenements.new()
    add_child(evenements)
    evenements.installer(conditions,func(m): return weather_model.rain_at(m,configuration.data.weather))
```

Dans `apply_modules()`, après `conditions.regler(m.secteurs)` :

```gdscript
    evenements.regler(m.get("evenements",Evenements.Reglages.defaults()))
```

Dans `apply_visuals()` :

```gdscript
    evenements.habiller(visuals.people,visuals.distance)
```

Dans `_physics_process()`, après `residents.tick(...)` :

```gdscript
    evenements.tick(delta,game_minute(),actor().global_position,traffic.vehicles)
```

Dans l'appel à `traffic.tick(...)`, ajouter `+evenements.personnes()` à la liste des personnes.

### `monde_interface.gd`

Dans la fonction qui déclare `var parole: String`, juste après cette ligne :

```gdscript
    if parole.is_empty():
        parole = evenements.phrase(p)
```

### `scripts/verifier-ville.sh`

```bash
run_godot --headless --fixed-fps 60 --quit-after 30000 --path prototypes/ville_3d --script evenements/test_evenements.gd -- --verify
```

## Vérifier

1. Lancer la ligne ci-dessus **avant** le branchement : le test installe lui-même le module. Sans ligne `BILAN EVENEMENTS`, c'est un échec.
2. Brancher, relancer ce test, puis la suite complète.
3. En jeu, dans F2 : fréquence du soir de match à 100 %, puis une coupure du secteur Bureaux entre 20:30 et 21:00. Attendre devant `SNACK DU COIN`.

## À regarder en jeu

- **Sons provisoires** : ils sont synthétiques. T-195 remplace les sons générés par de vrais enregistrements libres ; il faudra faire de même ici.
- **Équipes du match de rue** : les couleurs de maillot ne se voient que sur les silhouettes simples. Les modèles détaillés gardent leur tenue.
- **T-194 (étals d'Akwa)** : vérifier que ses étals ne tombent pas au même endroit que `ETALS`, ni devant l'écran du snack.
- Une façade détaillée peut toucher l'écran du snack ou un étal : les modèles GLB n'ont pas été mesurés.
- Le coût en images par seconde n'est pas mesuré. Lieux, horaires et décor sont des propositions, sans référence photo.
