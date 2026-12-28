# Brancher la règle « pas deux tenues pareilles côte à côte » (T-193)

`voisinage.gd` répond au refus de Codex sur la PR 53 (`a9438d6`). **Ni la règle ni son test n'ont été exécutés, et rien n'est branché.** Ce branchement se fait sur la branche de la PR 53. Il est écrit d'après le `street_cast.gd` d'avant cette PR et l'avis de Codex : les noms sont à adapter.

## La règle

- Rayon : 8 m par défaut. Les deux trottoirs sont à plus de 12 m, la même tenue reste donc permise en face.
- Un arrivant est comparé aux autres sur **tout son trajet**. En conflit, il prend une variante, sinon il attend et le suivant de la file passe.
- Une personne attendue par un partenaire garde sa place en tête de file, sans dispense.
- Une personne déjà visible ne change pas de vêtements : elle part du côté libre ou attend sur place.

## Dans `residents/street_cast.gd`

1. Chaque entrée de `cast` reçoit `tenue` et `zone`. `cast` se passe alors directement comme `presents`. `tenue` est le nom du modèle réellement porté, vide pour une silhouette simple.
2. **Arrivée** (`setup` et `tick`) : calculer le but et le départ avant de créer le corps, donc sortir ce calcul de `_embody`. Puis, au lieu de prendre `waiting[0]` :

   ```gdscript
   var file := waiting.map(func(id): return {"id":id, "variantes":variantes(id),
       "zone":Voisinage.trajet(departs[id], buts[id], _is_walker(id), WALK_X, EDGE)})
   var choix := Voisinage.arrivee(file, cast, rayon)
   ```

   `{}` : personne n'entre cette fois. Dans `setup`, sortir alors de la boucle. `variantes(id)` renvoie les tenues de `garde_robe.gd` admises pour cette personne, la préférée d'abord. Habiller le corps avec `choix.tenue`, sans refaire le choix ensuite.
3. **Changement de trajet** (`_drive`) : départ, nouveau lieu ou début de marche passent par `Voisinage.depart`. Pour un départ, proposer les deux bouts de la rue. Résultat `-1` : garder l'ancien but et redemander plus tard. Sinon, enregistrer la zone et le bout choisis.
4. **Demi-tour près du joueur** : `_drive` inverse aujourd'hui `end_z` à chaque image. Pour une personne qui part, ce changement doit aussi passer par `Voisinage.depart`.
5. **Personne arrivée et immobile** : réduire sa zone à `Voisinage.zone([body.position])`.
6. **Règle activée en cours de partie, ou dimanche qui commence** : recalculer les tenues hors de la vue du joueur seulement, ou attendre le départ des personnes concernées.

## Dans F2, `reglages/apparence.gd`

À côté de `tenues_voisines`, valeur par défaut `"rayon_tenues":8.0` et champ :

```gdscript
{"id":"rayon_tenues","titre":"Distance entre deux tenues pareilles (m)","type":"nombre","min":2.0,"max":12.0,"pas":.5,"entier":false},
```

Quand `tenues_voisines` est décoché, passer un rayon de `0.0`.

## Tests

```
godot --headless --path prototypes/ville_3d --script apparence/test_voisinage.gd
```

Le test joue le cas des deux mécaniciens, avec et sans partenaire, le rapprochement, le témoin éloigné, puis une rue calculée de 6000 pas. À ajouter à `scripts/verifier-ville.sh`.

Il ne contrôle pas les corps du jeu. Dans `test_tenues.gd`, remplacer la tolérance de quatre exemplaires par ce contrôle, répété pendant que la vraie rue tourne :

```gdscript
var visibles := {}
for id in rue.cast:
    visibles[id] = {"tenue":rue.cast[id].body.modele, "position":rue.cast[id].body.global_position}
check(Voisinage.paires(visibles, 8.0).is_empty(), "aucune tenue pareille à moins de 8 m")
```

## Limites

- Une fuite pendant un incident n'est pas contrôlée : deux tenues pareilles peuvent alors se rapprocher.
- Un marcheur réserve son trottoir entier. Avec peu de tenues par métier, la rue peut se vider un peu : comparer le nombre de passants avec et sans la règle.
- La couleur n'entre pas dans la comparaison : même modèle, même tenue.
