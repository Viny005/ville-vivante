# Banc de rendu Forward+

Projet Godot 4.8 séparé de `ville_3d`. Il sert à régler la lumière, les matériaux et la météo sur un îlot aux **rues réelles d'Akwa** (800 m de côté, 1 016 bâtiments, boulevard du Président Ahmadou Ahidjo et boulevard de la Liberté).

```sh
godot --headless --editor --path prototypes/banc_rendu --import --quit
godot --path prototypes/banc_rendu                                        # visite libre
godot --headless --path prototypes/banc_rendu --script test_banc.gd       # 10 contrôles
godot --path prototypes/banc_rendu --script capture.gd -- /tmp/captures 1600 900
```

ZQSD ou WASD : se déplacer ; clic droit : regarder ; T : avancer d'une heure ; P : pluie ; F : qualité.

| Fichier | Rôle |
|---|---|
| `atmosphere.gd` | soleil, lune, ciel, pluie, brouillard, trois niveaux de qualité, repli Compatibility |
| `ilot.gd` | construit rues, trottoirs, bâtiments, câbles et lampadaires depuis le JSON |
| `shaders/chaussee.gdshader` | sol sec, mouillé, flaques et ronds de pluie |
| `shaders/facade.gdshader` | façade paramétrique : baies en retrait, rideaux, coulures, fenêtres allumées |
| `shaders/ciel.gdshader` | ciel nuageux relié à la couverture nuageuse |

**Ce qui est réel :** le tracé des rues, leurs noms, les emprises des bâtiments. **Ce qui est inventé :** les hauteurs (1 015 sur 1 016 sont estimées), les largeurs de chaussée, les couleurs, les enseignes et la position des lampadaires. Les façades sont des façades d'arrière-plan et non les vrais immeubles. Il n'y a ni habitants, ni véhicules, ni végétation.

Les données de `donnees/` sont sous ODbL : voir `LICENCE-DONNEES.txt`.
