# Ressources Blender

Créations originales du projet, générées par des scripts Blender. Aucune photo, aucun modèle ni aucune texture tiers.

| Dossier | Contenu |
| --- | --- |
| `architecture/kit_architecture_douala.blend` | Bibliothèque des 19 bâtiments, textures incluses, à ouvrir dans Blender 5.3 |
| `accessoires-glb/` | Chaise, table de bar, parasol, étal de fruits, poteau électrique, pirogue ; chaise, table, parasol et étal servent à Bépanda en version allégée (`prototypes/ville_3d/quartiers/accessoires/`) ; poteau et pirogue pas encore placés dans le jeu |

## Images de concept

`docs/visuels/direction-artistique/concept-*.jpg` sont des rendus Blender, pas des captures du jeu. Les fichiers `capture-godot-*.jpg` sont de vraies captures de l'intégration de l'architecture, avant l'ajout du nouveau rendu et des nouveaux personnages.

Refaire un concept ou les accessoires :

```
pip install bpy numpy pillow OpenEXR
cd tools/concepts_blender
python akwa.py final          # aussi wouri, deido, ruelle ; sans « final » : essai rapide
python accessoires.py ../../ressources/accessoires-glb
```

`VV_RENDUS` choisit le dossier de sortie des images. Compter 4 à 11 minutes par image finale sur quatre cœurs sans carte graphique.
