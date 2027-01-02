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

La page « Graphismes » contient 17 réglages : qualité, résolution interne, images par seconde, exposition, contraste, saturation, halo, brume, nuages, usure, fenêtres éclairées, lampadaires, feuillage, et quatre cases à cocher. Tous s'appliquent sans relancer. Le champ de vision est dans « Déplacement et caméra ».

Pour en ajouter un, écrire une ligne dans `CHAMPS` ou `OPTIONS` de `rendu.gd` : la valeur par défaut, la validation, la sauvegarde et le champ de l'atelier en découlent. Un ancien fichier de configuration est complété sans perte.

### Qualité au premier lancement selon la carte graphique

`reglages/rendu.gd` choisit automatiquement la qualité **basse (`0`)** au **premier lancement seulement** (quand `user://ville_vivante_config.json` n'existe pas encore, hors `--verify`) lorsque la carte graphique active est une carte intégrée :

- En rendu Forward+ / Vulkan / D3D12 / Metal, le type renvoyé par `RenderingServer.get_video_adapter_type()` fait foi (`RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU` → intégrée ; `DISCRETE_GPU`, `VIRTUAL_GPU` et `CPU` → non intégrée).
- En repli (`DEVICE_TYPE_OTHER`, par exemple en rendu Compatibility / OpenGL hors `--headless`), le nom de l'adaptateur distingue les cartes intégrées courantes (Intel Iris/UHD/HD/Arc intégrée, AMD Radeon Graphics/Vega/680M/780M, Apple M, Adreno, Mali) des cartes dédiées (GeForce RTX/GTX, Radeon RX/Pro, Intel Arc A/B) et des moteurs logiciels (`llvmpipe`, `lavapipe`, `SwiftShader`, `Microsoft Basic Render Driver`).
- En mode `--headless` ou `--verify`, la règle ne modifie pas la qualité par défaut (`1`, moyenne) pour garder des tests reproductibles.
- **Choix du joueur dans F2 toujours gardé** : dès que le joueur enregistre ses réglages dans F2 (`user://ville_vivante_config.json` créé), y compris s'il choisit « Moyenne (`1`) », « Élevée (`2`) » ou « Ultra (`3`) » sur une carte intégrée, les lancements suivants conservent sa valeur sans la réécraser.
- **Test sans carte graphique** : `ReglagesRendu.verifier()` dans `prototypes/ville_3d/reglages/rendu.gd` contrôle la détection et la règle de premier lancement de façon pure, sans carte graphique ni écriture sur disque.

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

- Images par seconde non mesurées dans `rendu.gd` lui-même : voir `docs/PROTOCOLE_PERFORMANCES.md` et `docs/PROFILAGE_AKWA.md`. Au premier lancement sans fichier F2, une carte intégrée démarre en qualité « basse » (`0`), et une carte dédiée en qualité « moyenne » (`1`).
- Les textures sont procédurales. Des photographies de vraies rues de Douala apporteraient davantage de vérité.
