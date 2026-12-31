# Rendu réaliste de la ville

Le rendu Forward+ étudié dans `prototypes/banc_rendu` tourne maintenant dans le vrai jeu, `prototypes/ville_3d`, avec la météo, l'heure et les coupures déjà en place.

Captures réelles du moteur, sans retouche : [avant](visuels/ville-rendu-avant.jpg), [jour](visuels/ville-rendu-jour.jpg), [nuit d'orage](visuels/ville-rendu-nuit.jpg). Les personnages, les véhicules et les volumes d'immeubles sont ceux du prototype.

## Fonctionnement

`rendu.gd` est une couche posée par-dessus la ville. `city.gd` garde ses matériaux et ses instances ; la couche les recouvre avec `material_override` ou les masque. Décocher « Rendu réaliste » dans F2 rend l'ancien aspect immédiatement.

| Élément | Avant | Maintenant |
|---|---|---|
| Moteur | Compatibility | Forward+ : lumière indirecte, reflets d'écran, brume volumétrique, FSR 2 |
| Sols et murs | couleur et relief | couleur, relief, occlusion, rugosité, usure, coulures, arêtes adoucies |
| Eau | polygones sombres | chaussée mouillée et flaques réfléchissantes, impacts de gouttes |
| Vitres | aplat bleu | reflets, pièce visible derrière, éclairage nocturne coupé en cas de panne |
| Arbres | boules vertes | rameaux découpés, vent, lumière à travers les feuilles |
| Ciel | dégradé | nuages, course réelle du soleil à Douala, lune |

`weather.gd` décide toujours la météo et `world.gd` l'heure. `rendu.actualiser(minute)` les lit et recalcule tout : rien n'est cumulé d'une minute à l'autre.

## Réglages dans F2

La page « Graphismes » contient 19 réglages : qualité, résolution interne, images par seconde, exposition, contraste, saturation, halo, brume, nuages, usure, relief des façades, fenêtres éclairées, lampadaires, feuillage, et cinq cases à cocher. Tous s'appliquent sans relancer. Le champ de vision est dans « Déplacement et caméra ».

Pour en ajouter un, écrire une ligne dans `CHAMPS` ou `OPTIONS` de `rendu.gd` : la valeur par défaut, la validation, la sauvegarde et le champ de l'atelier en découlent. Un ancien fichier de configuration est complété sans perte.

## Façades, boutiques et feuillages

[Avant et après](visuels/akwa-facades-avant-apres.jpg) : captures réelles du moteur, qualité « moyenne », mêmes heures et mêmes places.

| Élément | Shader dans `architecture/` | Ce qui change |
|---|---|---|
| Murs | `facade.gdshader` | peinture plus lisse, répétition cassée, grands pans passés au soleil, relief qui s'efface au loin |
| Fenêtres | `vitre_facade.gdshader` | rideaux, jalousies et pièce en profondeur, tirés au sort par logement ; la tour suit une trame |
| Boutiques | `interieur.gdshader` | murs peints, sol carrelé, étagères garnies, tube au plafond |
| Enseignes | `enseigne.gdshader` | cadre, bandeau, couleur passée, coulures |
| Arbres | `feuille.gdshader` | lumière prise par le houppier, teinte propre à chaque feuille, vent |
| Petites pièces | `menu.gdshader` | garde-corps, linge, articles et climatiseurs réunis en une surface |

Fenêtres, intérieurs, enseignes et feuilles d'arbres lisent leur rang avec `VERTEX_ID / 4` : chaque élément est un quadrilatère de quatre sommets consécutifs. `test_architecture.gd` le vérifie pour chaque modèle ; un GLB retouché qui l'enfreint fait échouer le test.

Rideaux, jalousies, couleurs et contenu des étagères sont des propositions, à valider par un habitant de Douala.

## Fluidité

L'outil de mesure commun du projet est `mesure_performances.gd` (tâche T-101, branche `antigravity/propositions`). Celui-ci sert seulement à comparer vite les quatre qualités entre elles, fenêtre au premier plan :

```sh
godot --path prototypes/ville_3d --script res://mesurer_fluidite.gd -- --verify
```

L'outil essaie les quatre qualités de jour et sous la pluie de nuit, puis écrit `user://fluidite.txt` : images par seconde, pire image, temps du processeur et de la carte graphique, appels, triangles, mémoire vidéo. Les réglages du joueur ne sont pas touchés. Passants, circulation et pluie continuent pendant la mesure ; appels et triangles varient donc un peu d'un passage à l'autre.

Travail demandé, rue de jour en 1280 × 720, scène figée pour comparer à l'identique :

| Qualité | Appels avant | Appels maintenant | Triangles avant | Triangles maintenant | Mémoire vidéo |
|---|---|---|---|---|---|
| Basse | 2 436 | 1 765 | 1,28 M | 0,90 M | 1,5 Go |
| Moyenne (défaut) | 3 648 | 3 320 | 2,17 M | 1,96 M | 1,9 Go |
| Élevée | 4 064 | 3 706 | 2,44 M | 2,44 M | 2,0 Go |
| Ultra | 4 344 | 3 941 | 2,57 M | 2,57 M | 2,0 Go |

### Ce qui pèse dans la rue animée

```sh
godot --path prototypes/ville_3d --script res://mesurer_fluidite.gd -- --verify --postes
```

L'outil laisse la rue s'animer cinq images, la fige, puis masque chaque poste tour à tour. Qualité moyenne, rue de jour, 26 décembre 2026 :

| Poste | Appels de dessin |
|---|---|
| Habitants | 1 500 |
| Passants | 1 036 |
| Circulation | 970 |
| Protagonistes | 483 |
| Toute la ville, sans eux | 792 |
| Total | 4 781 |

Personnages et véhicules font plus de 80 % du total : c'est le prochain poste à alléger. Le résultat change à peine avec la taille de la fenêtre (4 783 en 320 × 180). La mesure des quatre qualités donne d'autres totaux, car la rue y reste en mouvement.

La qualité basse coupe l'occlusion, la lumière indirecte, les détails calculés des façades et les ombres des petites pièces, et remplace FSR 2 par un agrandissement simple. Ses murs sont plus plats et plus clairs.

## Matières

`materiaux/generer.py` fabrique sept matières originales de 1024 pixels (bitume, béton, enduit, métal peint, tôle, terre, écorce), un rameau et une carte de taches. Aucune photo ni ressource tierce. Même graine, mêmes images. La tôle n'est pas encore employée dans la rue.

Pour passer à des photos libres (Poly Haven, ambientCG), remplacer les fichiers en gardant les noms et mettre à jour `MOYENNES` dans `rendu.gd` : couleur moyenne linéaire de la nouvelle texture.

## Pièges

- **Un seul soleil et un seul `WorldEnvironment`**, ceux de `world.gd`. La nuit, la même lumière sert de lune.
- **Surfaces reconnues par leur couleur.** `Rendu.classer()` déduit la matière de la couleur donnée par `city.gd`. Une nouvelle couleur reçoit par défaut de l'enduit ou du métal peint : vérifier le résultat et ajouter une règle si besoin.
- **Tests sans affichage.** Godot n'y rend pas les matrices des MultiMesh : le feuillage détaillé n'est donc contrôlé que par les captures.
- **`--export-geometry`** n'installe pas la couche : l'export Blender lit les matériaux d'origine.
- **Version web** : elle reste en Compatibility, sans lumière indirecte ni reflets d'écran. Elle n'a pas été testée avec cette couche.

## Limites

- Images par seconde non mesurées : aucune carte graphique ici. En rendu par le processeur, les durées varient trop d'un passage à l'autre pour conclure. Les nouveaux shaders demandent plus de calcul par pixel en qualité moyenne et au-delà : mesurer sur la machine cible.
- Repère pour choisir la qualité par défaut : une carte intégrée Intel Iris Xe. Mesure à venir ; la valeur « moyenne » reste provisoire.
- La mémoire vidéo dépasse 1,4 Go même en qualité basse, surtout à cause des textures : les cartes de 2 Go sont à la limite.
- Les textures sont procédurales. Des photographies de vraies rues de Douala apporteraient davantage de vérité.
