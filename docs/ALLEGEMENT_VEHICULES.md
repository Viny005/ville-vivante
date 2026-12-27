# Véhicules légers à distance (T-155)

Un véhicule détaillé compte de 22 à 117 pièces, et chacune est un appel de dessin, compté une seconde fois pour les ombres. Dès que l'œil s'éloigne, le jeu affiche maintenant le même véhicule en **une seule pièce**, avec deux matières : l'une opaque, l'autre transparente.

## Ce que voit le joueur

| Distance à l'œil | Véhicule | Conducteur |
| --- | --- | --- |
| moins de 13 m | modèle détaillé, inchangé ; la figure en une pièce porte seulement son ombre | personnage animé |
| 13 à 22 m | figure en une pièce | personnage animé |
| 22 m à la distance réglée dans F2 (40 m) | figure en une pièce | figé dans les voitures, animé sur les deux-roues |
| au-delà | figure en une pièce | figé dans sa pose |

Avant, au-delà de 40 m, le véhicule devenait un assemblage de boîtes et son conducteur disparaissait ou devenait trois volumes. Ces boîtes ne servent plus que si les modèles détaillés sont désactivés dans F2.

La figure garde la peinture et la plaque réglées dans F2, les inscriptions du taxi, les feux de stop, de nuit et de détresse, les roues et le pédalier qui tournent, les quatre tôles enfoncées, les rayures et les vitres brisées. Un véhicule au capot ouvert reste détaillé jusqu'à la distance F2, et un conducteur tombé ou descendu reste un vrai personnage.

## Mesures

Même rue, même instant, 11 véhicules, 1280 × 720, mode Compatibility. La part de la circulation est la différence entre l'image avec et sans elle.

| Vue | Appels de la circulation, avant | après | Baisse | Appels de toute l'image |
| --- | --- | --- | --- | --- |
| le long du trottoir | 1 610 | 113 | 93 % | 4 318 → 2 821 |
| en travers de la rue | 1 794 | 205 | 89 % | 4 510 → 2 921 |

Le nombre de triangles de la circulation change peu : de 236 000 à 261 000 et de 243 000 à 258 000 dans ces deux vues, car les boîtes lointaines ont laissé place à de vrais véhicules. Les images par seconde ne se mesurent pas dans ce conteneur, sans carte graphique : elles restent à relever sur le PC de Merveil avec `mesurer_fluidite.gd` (PR 30).

![Six véhicules abîmés, avant et après](visuels/personnages-vehicules/vehicules-loin-degats.jpg)

![La rue, avant et après, agrandie](visuels/personnages-vehicules/vehicules-loin-rue.jpg)

Captures réelles de Godot 4.8 : la première dans un banc d'essai, la seconde dans la rue du jeu.

## Refaire les figures

À relancer quand un modèle de `modeles/vehicules` ou un conducteur change (15 secondes environ) :

```
godot --headless --path prototypes/ville_3d --script res://vehicules_loin/assembler.gd
godot --headless --path prototypes/ville_3d --script res://vehicules_loin/assembler.gd -- taxi
```

Un nouveau conducteur ajouté à `traffic.gd` doit y passer aussi : `test_vehicules_loin.gd` signale ceux qui manquent.

- `vehicules_loin/assembler.gd` simplifie chaque pièce selon ce que l'œil en voit à 13 m, puis les réunit.
- `vehicules_loin/figure_vehicule.gd` choisit entre pièces et figure. `SEUIL`, `SEUIL_OCCUPANTS` et `MARGE` sont en tête du fichier. Ils ne sont pas encore dans F2, dont les fichiers sont réservés par d'autres lots.
- `carrosserie.gdshader` et `vitrage.gdshader` lisent le rôle de chaque pièce dans `CUSTOM0`. La formule des rayures est celle de `rayures.gdshader` : changer les deux ensemble.

Les figures dérivent des modèles du projet et des personnages déjà décrits dans `modeles/LICENCES.md`, sans nouvelle source.

Côté processeur, les roues, le pédalier et les jambes du cycliste ne sont plus recalculés tant qu'ils sont cachés ; leur angle est repris au retour. Pour les 11 véhicules au loin, `animate` passe de 41 à 26 µs par pas dans le conteneur. C'est la seule partie mesurée, pas la fluidité du jeu.

## Limites

- La galerie garde toujours le modèle détaillé.
- La distance se compte depuis la caméra, sans tenir compte d'un zoom.
- Une panne avec capot ouvert garde le coût du modèle détaillé, pour un véhicule à la fois par défaut.
