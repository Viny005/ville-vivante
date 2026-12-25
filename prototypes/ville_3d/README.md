# Akwa en 3D

Essai technique original du monde ouvert Ville Vivante, réalisé avec Godot 4.8 (mode de rendu Compatibility). Il teste les décisions de gameplay du 25 décembre. La carte et l'histoire complète restent à construire.

## Lancer

Depuis la racine du dépôt avec Godot 4 installé :

```sh
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --path prototypes/ville_3d
```

- **ZQSD / WASD ou flèches** : marcher ; **Maj** : courir.
- **Souris** ou **IJKL** : faire tourner la caméra ; **Échap** : libérer ou capturer le pointeur.
- **Tab** : sortir/ranger le téléphone. Le monde continue de tourner.
- **E** : accepter l'appel de Béa lorsque le téléphone est ouvert ou examiner un repère proche.
- **R** : remettre l'appel à plus tard ou ranger le téléphone.
- **1 / 2** : choisir une solution depuis le téléphone.
- **G** : saluer un passant proche ou tenter de rejoindre une conversation. Les réactions ne bloquent pas le déplacement.
- **C** : passer au protagoniste suivant. La mission reste liée au personnage qui l'a acceptée.

L'appel peut rester en attente pendant toute l'exploration. Pour « Je suis devant. », le joueur traverse la rue jusqu'à la tour vitrée, trouve le portail puis choisit entre transmettre un repère photographique ou corriger les tickets au commerce. Le jeu reste contrôlable pendant ces décisions. Les trois personnages Maya, Idriss et Nadia et leurs rôles sont des propositions fictives, non canoniques.

Le décor d'un axe de 180 m est construit à partir de géométrie et textures originales (asphalte, enduit, béton et feuillage), avec façades, vitrages, silhouettes humaines articulées et végétation. C'est une adaptation fictive inspirée d'Akwa, non géolocalisée. Dix passants autonomes, dont deux groupes de conversation, saluent, discutent, continuent leur trajet ou réagissent à l'approche du joueur. Selon le contexte, un salut peut recevoir une réponse, une invitation, un refus ou rester sans réponse. Un modèle de conditions urbaines différencie trois secteurs, la demande de trafic et les interruptions temporaires d'eau et d'électricité. L'interface affiche les événements de test ; ils ne sont pas la reproduction d'événements réels.

Les véhicules sont stationnés : trafic physique, intérieurs, horaires complets des activités, effets visuels des coupures et richesse de la population restent à construire. Les personnages sont stylisés. La sauvegarde Python existe séparément ; l'intégration de la sauvegarde persistante dans cette scène reste à faire. Aucun fichier de jeu tiers ou média issu du web n'est embarqué.

## Contrôles automatisés

```sh
godot --headless --path prototypes/ville_3d --script verify.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_pedestrians.gd
godot --headless --path prototypes/ville_3d --script test_city_conditions.gd
```

Le test lance la scène et la physique réelles, simule les commandes de déplacement et de téléphone, vérifie les changements de protagoniste, les collisions et les deux solutions sans second paiement. Les trajets jusqu'aux repères sont positionnés directement dans le test pour accélérer la vérification des interactions. Le rendu graphique interactif, les performances et le confort de la caméra en jeu doivent encore être examinés sur une machine disposant d'un affichage.

Pour obtenir la géométrie de la scène sous forme de données pour un rendu hors moteur :

```sh
godot --headless --path prototypes/ville_3d --script export_preview.gd -- --verify --export-geometry /tmp/ville-scene.json
blender -b --python prototypes/ville_3d/render_preview.py -- /tmp/ville-scene.json /tmp/ville-rendus
```

Les rendus utilisent la géométrie effective, les maillages et les textures de la scène Godot, avec un éclairage et une caméra Blender. Les textures peuvent être régénérées avec Python, NumPy et Pillow via `textures/generate.py`. Ils ne constituent pas des captures du jeu en exécution.

La documentation de recherche est disponible dans [la veille de Douala](../../docs/VEILLE_DOUALA.md) et les activités prévues dans [la conception de la vie urbaine](../../docs/VIE_URBAINE.md).

[Vue à hauteur du joueur](../../docs/visuels/akwa-3d-rue-amelioree.jpg) · [Vue générale de l'îlot](../../docs/visuels/akwa-3d-ilot-ameliore.jpg).
