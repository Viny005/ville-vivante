# Animaux de rue et oiseaux (T-138)

Quatre espèces présentes dans les rues de Douala : chien de rue, chèvre naine, poule, milan noir. Peu d'espèces, chacune avec ses poils ou ses plumes, son squelette et ses gestes. Tout est dans `prototypes/ville_3d/animaux/` ; le jeu n'est pas encore modifié.

![Portraits](../prototypes/ville_3d/animaux/images/portraits.jpg)
![Dans la rue d'Akwa : le jour et la nuit](../prototypes/ville_3d/animaux/images/rue.jpg)

Captures réelles du moteur Godot 4.8 en mode Compatibility, rendu logiciel. Les portraits viennent d'un banc neutre, les autres images de la vraie rue du jeu.

## Voir et contrôler

```
godot --path prototypes/ville_3d res://animaux/rue_vivante.tscn
godot --headless --fixed-fps 60 --path prototypes/ville_3d --script res://animaux/test_animaux.gd
```

La première commande lance le jeu habituel avec les animaux. La seconde fait 56 contrôles, en moins d'une minute. `scripts/verifier-ville.sh` la lance aussi.

## Ce qu'ils font

| | Jour | Nuit | Pluie |
|---|---|---|---|
| Chien | marche, renifle, se couche ; dort davantage de 11 h à 15 h 30 | environ deux sur trois restent actifs, les autres dorment | se couche contre les façades |
| Chèvre | broute, marche en petit groupe, se couche | dort contre les façades | se couche contre les façades |
| Poule | picore et marche en groupe | dort | s'accroupit contre les façades |
| Milan noir | plane en cercles au-dessus des toits, bat parfois des ailes | absent | absent |

- **Gens** : l'animal s'écarte d'une personne qui vient vers lui, et part au trot devant une personne qui court.
- **Véhicules** : il ne va jamais sur la chaussée. Si un véhicule monte sur le trottoir, il fuit avant son passage.
- Il n'a pas de collision : il ne peut ni bloquer ni faire tomber un passant, et il n'est jamais blessé.
- Marges les plus faibles, de bord à bord (rayon de l'animal et de la personne retirés), dans le test d'une minute avec les passants et la circulation du jeu : 0,22 m pour une personne, 1,01 m pour un véhicule, sans aucun chevauchement. Le test affiche l'espèce et le pas. Sur dix-huit autres parties de 150 secondes, de jour et de nuit : 0,10 m et 0,51 m au minimum.
- Il quitte le chemin de la personne par le côté, trotte si elle est à moins de 0,40 m, et fait un pas de côté sous 0,10 m.

## Coût

- Un appel de dessin par animal visible, plus ses ombres. Mesuré dans une vue de la rue avec les 11 animaux au sol : 42 appels de plus sur 3 844 le jour, 30 sur 3 428 la nuit, et environ 290 000 et 230 000 triangles.
- Trois finesses par espèce (chien : 69 834, 4 596 et 1 396 triangles). Trois animaux au plus portent leur détail complet à la fois.
- Calcul de leur vie : environ 1,2 ms par pas de jeu dans le conteneur de test. Les images par seconde sur le PC de Merveil restent à mesurer.

## Provenance et licence

Modèles, plumes, pelages et gestes sont originaux, calculés par les scripts de `animaux/fabrique/` (Python, numpy, scikit-image, fast-simplification). Aucun modèle, texture ou mouvement extérieur n'est utilisé. Les modèles libres trouvés étaient trop simplifiés pour le niveau demandé. Ils suivent la licence du projet. Les quatre fiches, avec l'empreinte de chaque fichier, sont dans `ressources/registre.json` ; `tests/test_animaux.py` les compare aux modèles livrés. Après une nouvelle fabrication, mettre ces empreintes à jour.

Pour refaire les modèles :

```
python prototypes/ville_3d/animaux/fabrique/fabriquer.py
godot --headless --path prototypes/ville_3d --script res://animaux/assembler.gd -- /tmp/animaux
```

## Branchement, après la fusion de la PR 15

1. Copier `animaux/reglages_animaux.gd` vers `reglages/animaux.gd`, faire pointer `faune.gd` et `test_animaux.gd` dessus, puis ajouter `"animaux"` à `DOMAINES` dans `reglages/registre.gd`. La page F2 apparaît seule : nombres, heures, crainte, distances d'affichage, couleurs de chaque pelage.
2. Dans `world.gd`, créer `faune = Faune.new()` et l'ajouter comme enfant.
3. Appeler `faune.regler(...)` avec les réglages du domaine à chaque application des modules. Le premier appel place les animaux : il doit venir après une première frame physique, sinon les murs ne sont pas encore connus.
4. Appeler `faune.tick(...)` après `traffic.tick`, comme dans `animaux/rue_vivante.gd`.
5. Ajouter le test à `scripts/verifier-ville.sh`. Si le mobilier change pendant la partie, appeler `faune.oublier_lieux()`.

## Limites

- À moins d'un mètre, le poil ressemble à un velours court. Au-delà de 1,5 m l'effet tient.
- À l'ombre et en mode Compatibility, les pattes n'ont pas d'ombre de contact au sol. À revoir en Forward+ sur une vraie machine.
- Pas de sons, ni d'interaction avec le joueur.
- Les races et le nombre d'animaux à Akwa restent à valider par des habitants.
