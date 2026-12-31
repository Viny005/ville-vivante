# Architecture de Douala : kit de modèles

Vingt-cinq modèles GLB et huit matières PBR, utilisés dans la rue d'Akwa de `prototypes/ville_3d` à la place des boîtes. L'ancien décor reste disponible (F2, « bâtiments détaillés » décoché, puis relancer).

## Provenance

Créations originales du projet, générées par les scripts de `tools/architecture/` (Python, NumPy, Blender). Aucune photo, aucun modèle ni aucune texture tiers. Aucun bâtiment réel n'est reproduit. Les proportions et détails sont des propositions : ils n'ont pas été comparés à des photos de rue et doivent être validés par une personne qui connaît Douala.

## Contenu de `prototypes/ville_3d/architecture/`

| Famille | Modèles | Triangles |
| --- | --- | --- |
| Immeubles à commerces | `immeuble_a` à `immeuble_g` (R+1 à R+5, un chantier, un carrelé) | 1 758 à 11 898 |
| Bâti ancien | `commerce_galerie_ancien`, `batiment_veranda_ancien` | 3 270 à 3 822 |
| Bureaux, villa | `tour_bureaux_vitree`, `villa_bonapriso` | 1 584 à 3 096 |
| Quartiers | `maison_enduit`, `maison_parpaing`, `maison_terrasse`, `kiosque_tole`, `caniveau_dalles` | 106 à 1 262 |
| Clôtures, Bonabéri | `cloture_portail`, `cloture_bougainvillier`, `hangar_bonaberi` | 78 à 1 082 |
| Végétation | `manguier_a/b`, `badamier`, `palmier_a/b`, `bananier` | 1 846 à 26 576 |

La rue actuelle utilise une partie des modèles. Maisons, villa, hangar, kiosque, clôtures et caniveau attendent les autres quartiers.

## Conventions

- Unité : le mètre. Façade sur l'axe X, côté rue vers +Z dans Godot, origine au pied gauche de la façade.
- Les GLB ne contiennent pas d'images. Le nom de la matière (`mur`, `beton`, `tole`, `rideau`, `vitre_a`…) est remplacé au chargement par `architecture.gd`. Garder ces noms si un modèle est retouché dans Blender.
- La couleur des sommets n'est pas une teinte : sa composante rouge indique la distance sous les dalles et place les coulures d'eau dans `facade.gdshader`. Ne pas l'utiliser comme albédo.
- Les collisions restent des boîtes simples posées par `city.gd`.

## Réglages dans F2

- textes des 17 enseignes et usure des façades : effet immédiat ;
- bâtiments détaillés ou décor léger : au prochain lancement ;
- jour de l'année et pluie selon la saison : dans la partie météo.

Les anciens profils version 2 sont complétés sans perte.

## Lien avec la météo existante

`weather.gd` reste la seule source de la pluie, des flaques et de l'humidité. `soleil.gd` ajoute seulement la position réelle du soleil à Douala, sa couleur basse et une probabilité mensuelle de pluie, désactivée par défaut. Les façades reçoivent l'humidité calculée par `weather.gd`, et les fenêtres suivent les coupures de `city_conditions.gd`.

## Limites connues

- Mesures sous rendu logiciel, sans carte graphique : aucune fréquence d'images n'a été vérifiée. Selon la vue, 3 400 à 6 300 appels de dessin, contre 2 700 à 3 500 avec l'ancien décor. Il faudra des niveaux de détail avant d'agrandir la ville.
- `export_preview.gd` n'exporte que la première matière de chaque modèle : ses illustrations hors moteur seront incomplètes.
- Les boutiques n'ont pas encore d'intérieur accessible.

## Régénérer

```
pip install bpy numpy pillow
A=prototypes/ville_3d/architecture
python tools/architecture/textures.py $A/textures
python tools/architecture/kit.py $A/modeles $A/textures kit_architecture_douala.blend
python tools/architecture/vegetation.py $A/modeles
```

Une modification faite à la main dans un GLB est perdue si le script est relancé.
