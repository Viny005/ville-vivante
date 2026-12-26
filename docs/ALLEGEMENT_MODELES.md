# T-158 — Allègement hors du jeu

La moto-taxi est celle de `claude/visages-realistes` à `40124e1` (objet Git `9fb8bead718100b72f94a8c5c069150da340e0fa`). Les six passants de cette révision sont absents du clone partiel. Armand local (`b3c5d9bf1b68bb4972c3f44aa2613ed76055cc5b`) sert d’essai provisoire. L’objet attendu est `4ae41a82471061ac67bae8c035139fbaaa649285`. La validation du passant reste ouverte.

## Mesures

Godot 4.8 stable, OpenGL Compatibility, Intel Iris Xe. Chaque cellule donne les surfaces puis les triangles comptés dans les MeshInstance3D après chargement du GLB. Les comptages Python concordent.

| Modèle | Original | Proche | Loin, grille de 12 mm |
|---|---:|---:|---:|
| Moto-taxi | 45 / 67 066 | 24 / 67 066 | 24 / 25 115 |
| Armand local | 10 / 85 810 | 9 / 85 810 | 9 / 19 417 |

| Original | Proche | Loin vu de près |
|---|---|---|
| ![Moto avant](../tools/allegement/moto_taxi_avant.png) | ![Moto proche](../tools/allegement/moto_taxi_proche.png) | ![Moto simplifiée](../tools/allegement/moto_taxi_loin.png) |
| ![Armand avant](../tools/allegement/passant_armand_avant.png) | ![Armand proche](../tools/allegement/passant_armand_proche.png) | ![Armand simplifié](../tools/allegement/passant_armand_loin.png) |

À caméra fixe, 337 pixels RVB sur 409 600 changent entre les deux premières vues de la moto, 2 pour Armand. La grille dégrade les rayons, les yeux et la barbe. Réserver cette géométrie à la distance et vérifier la transition en mouvement avant T-155. Aucun gain de débit mesuré.

| Octets GLB | Original | Proche | Loin |
|---|---:|---:|---:|
| Moto-taxi | 1 910 144 | 2 001 452 | 628 476 |
| Armand local | 10 113 724 | 12 717 864 | 6 579 972 |

Les GLB proches grossissent. L’outil développe les expressions éparses en tableaux complets et conserve les textures sources en plus de l’atlas.

## Reproduire depuis la racine

Utiliser Python 3.10 ou plus récent avec NumPy et Pillow, puis Godot 4.8 avec affichage. Partir d’un dossier `essai/glb` vide. Les GLB sont créés en mode exclusif. Les captures remplacent les six PNG du banc.

```powershell
python -B tools/allegement/allegement.py prototypes/ville_3d/modeles/personnages/passant_armand.glb tools/allegement/essai/glb
python -B tools/allegement/allegement.py prototypes/ville_3d/modeles/vehicules/moto_taxi.glb tools/allegement/essai/glb
python -B tools/allegement/test_allegement.py -v
& $env:GODOT --path tools/allegement --log-file essai/capture.log --audio-driver Dummy --quit-after 150 --script captures.gd
```

Pour valider la révision demandée, lancer ce banc dans une copie isolée contenant les deux sources de 40124e1 aux chemins indiqués. Vérifier les empreintes avec `git hash-object` avant la génération. Conserver les originaux du jeu.

## Périmètre

- GLB autonomes à triangles indexés, matières PBR et attributs non normalisés. Les nœuds frères sans transformation propre partagent un maillage si leur squelette et leurs métadonnées concordent. Les roues et la direction gardent leurs transformations. Les nœuds vidés restent présents. Vérifier les scripts qui pilotent des pièces individuellement avant intégration.
- Les primitives de même matière et de mêmes attributs sont réunies. Pour les cils et sourcils, un atlas avec bord de quatre pixels réunit les couleurs compatibles dont les UV restent dans le carré unité. Les autres cartes restent séparées.
- Le paramètre hors jeu `--pas 0.012` donne la taille de cellule en unités du modèle. Chaque cellule conserve un sommet avec ses attributs. Les triangles à indices répétés et les doublons sont retirés. Des coutures peuvent apparaître. Aucun réglage du jeu ajouté.
- Les tests vérifient les comptes, les indices, les tailles des attributs et des cibles, les nœuds et les données des animations. Les expressions et les 18 animations d’Armand restent à examiner en mouvement.
