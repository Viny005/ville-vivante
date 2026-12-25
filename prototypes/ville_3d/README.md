# Akwa en 3D

Essai technique original du monde ouvert Ville Vivante, réalisé avec Godot 4.8 (mode de rendu Compatibility). Il teste les décisions de gameplay du 25 décembre. La carte et l'histoire complète restent à construire.

## Lancer

Depuis la racine du dépôt avec Godot 4 installé :

```sh
godot --path prototypes/ville_3d
```

- **ZQSD / WASD ou flèches** : marcher ; **Maj** : courir.
- **Souris** ou **IJKL** : faire tourner la caméra ; **Échap** : libérer ou capturer le pointeur.
- **Tab** : sortir/ranger le téléphone. Le monde continue de tourner.
- **E** : accepter l'appel de Béa lorsque le téléphone est ouvert ou examiner un repère proche.
- **R** : remettre l'appel à plus tard ou ranger le téléphone.
- **1 / 2** : choisir une solution depuis le téléphone.
- **C** : passer au protagoniste suivant. La mission reste liée au personnage qui l'a acceptée.

L'appel peut rester en attente pendant toute l'exploration. Pour « Je suis devant. », le joueur traverse la rue jusqu'à la tour vitrée, trouve le portail puis choisit entre transmettre un repère photographique ou corriger les tickets au commerce. Le jeu reste contrôlable pendant ces décisions. Les trois personnages Maya, Idriss et Nadia et leurs rôles sont des propositions fictives, non canoniques.

Le décor d'un axe de 180 m est construit à partir de géométrie originale et de matériaux simples. Ce secteur est une adaptation fictive inspirée d'Akwa. Il n'est pas géolocalisé. Aucun fichier de jeu tiers ou média issu du web n'est embarqué. Les véhicules sont stationnés. Le décor n'a pas encore de circulation simulée, de foule autonome ni d'intérieur visitable. Les personnages sont des mannequins stylisés articulés. La sauvegarde Python existe séparément ; l'intégration de la sauvegarde persistante dans cette scène reste à faire.

## Contrôles automatisés

```sh
godot --headless --path prototypes/ville_3d --script verify.gd -- --verify
```

Le test lance la scène et la physique réelles, simule les commandes de déplacement et de téléphone, vérifie les changements de protagoniste, les collisions et les deux solutions sans second paiement. Les trajets jusqu'aux repères sont positionnés directement dans le test pour accélérer la vérification des interactions. Le rendu graphique interactif, les performances et le confort de la caméra en jeu doivent encore être examinés sur une machine disposant d'un affichage.

Pour obtenir la géométrie de la scène sous forme de données pour un rendu hors moteur :

```sh
godot --headless --path prototypes/ville_3d --script export_preview.gd -- --verify --export-geometry /tmp/ville-scene.json
blender -b --python prototypes/ville_3d/render_preview.py -- /tmp/ville-scene.json /tmp/ville-rendus
```

Les rendus utilisent la géométrie effective de la scène Godot, avec un éclairage et une caméra Blender. Ils ne constituent pas des captures du jeu en exécution.

La documentation de recherche est disponible dans [la veille de Douala](../../docs/VEILLE_DOUALA.md).

[Vue à hauteur du joueur](../../docs/visuels/akwa-3d-rue.jpg) · [Vue générale de l'îlot](../../docs/visuels/akwa-3d-ilot.jpg).
