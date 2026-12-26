# Rendu réaliste de la ville

Le rendu Forward+ étudié dans `prototypes/banc_rendu` tourne maintenant dans le vrai jeu, `prototypes/ville_3d`, avec la météo, l'heure et les coupures déjà en place.

Captures réelles du moteur, sans retouche : [avant](visuels/ville-rendu-avant.jpg), [jour](visuels/ville-rendu-jour.jpg), [nuit d'orage](visuels/ville-rendu-nuit.jpg). Les personnages, les véhicules et les volumes d'immeubles sont ceux du prototype.

## Qualité au premier lancement

Au premier lancement avec affichage, sans fichier de configuration F2, le jeu choisit « Basse » si Godot identifie la carte active comme intégrée. Il conserve « Moyenne » pour les autres types, y compris les cartes non identifiées. Il enregistre ce premier choix même si le joueur n’ouvre pas F2.

Pour changer de niveau, ouvrir **F2 → Graphismes → Qualité graphique** puis enregistrer. Un fichier existant empêche tout ajustement automatique, même après un changement de carte. Si la première écriture échoue, le jeu émet un avertissement et réessaie au prochain lancement sans fichier.

Depuis la racine, lancer `godot --headless --path prototypes/ville_3d --script reglages/rendu.gd --quit-after 60`. Ce test simule trois types de cartes et recharge les quatre niveaux F2 dans un fichier temporaire.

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

- La vue de rue demande environ 3 100 appels de dessin, comme avant. Mesurer les images par seconde sur la machine cible avec le niveau initial puis comparer les niveaux dans F2.
- Les textures sont procédurales. Des photographies de vraies rues de Douala apporteraient davantage de vérité.
