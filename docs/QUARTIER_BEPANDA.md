# Bépanda, deuxième quartier d'essai

Scène séparée : `prototypes/ville_3d/quartiers/bepanda.tscn`. Elle n'est reliée ni à la scène
principale, ni à un chargement de secteurs, ni à une sauvegarde. Ces deux derniers points
restent à ChatGPT.

Vraies captures du jeu, prises dans Godot 4.8 sans carte graphique :

![Canal](visuels/bepanda-canal.jpg)
![Ruelle, 16 h](visuels/bepanda-ruelle.jpg)
![Orage](visuels/bepanda-pluie.jpg)
![Nuit](visuels/bepanda-nuit.jpg)

## Lancer

Ouvrir `prototypes/ville_3d` dans Godot 4.8, ouvrir `quartiers/bepanda.tscn`, puis F6. En ligne de commande :

```
godot --path prototypes/ville_3d res://quartiers/bepanda.tscn
```

Les touches, la météo, l'heure, les habitants, l'interface et F2 sont ceux de la scène principale.
Les réglages F2 sont partagés avec elle : la page « Quartier Bépanda » s'ajoute aux autres.

## Ce qui est réel, ce qui est inventé

| Élément | Origine |
| --- | --- |
| Rues, ruelles, canal, fossés | Carte réelle, secteur de 220 m centré sur 4.052921 N, 9.725820 E |
| Emprise et orientation des bâtiments (434) | Carte réelle, simplifiée en rectangles ; les blocs de plus de 420 m² sont découpés en parcelles |
| Largeur du canal, profondeur, relief, goudron, passerelles (une tous les 46 m) | Estimation |
| Façades, toits, étages, commerces, clôtures, étals, arbres, poteaux | Invention plausible, d'après 13 photos de Douala, dont une seule à Bépanda |
| Enseignes | Fictives et modifiables dans F2 |

Données : © OpenStreetMap contributors, Overture Maps Foundation, licence ODbL. Ce crédit doit figurer
dans le jeu. Voir `quartiers/donnees/LICENCE-DONNEES.txt`.

## Réglages F2, page « Quartier Bépanda »

- En direct : nom du quartier, lieu affiché près du canal et ailleurs, douze enseignes, nombre d'habitants.
  Quand ce nombre baisse, les habitants hors du champ partent aussitôt, les autres s'éloignent à pied.
- Avec reconstruction du décor (le jeu se fige une à deux secondes) : part de maisons en parpaing nu, d'immeubles à étages
  et de commerces, nombre d'étals, végétation, lampadaires, variante du décor.
- Les horaires et les coupures de courant suivent le secteur « Habitat » déjà présent dans F2.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `quartiers/bepanda.gd` | Assemble la scène à partir de `monde_interface.gd` |
| `quartiers/quartier.gd` | Terrain, canal, poteaux, étals, végétation, réseau de marche |
| `quartiers/maisons.gd`, `batisseur.gd` | Maisons, regroupées par matière et par case de 48 m |
| `quartiers/habitants_quartier.gd` | Trajets des habitants dans les ruelles et sur les passerelles |
| `quartiers/*.gdshader` | Latérite et goudron, eau du canal, herbe |
| `reglages/bepanda.gd` | Champs de l'atelier F2 |
| `tools/quartiers/extraire.py` | Extrait un secteur de la carte ; sert aussi pour d'autres quartiers |
| `test_quartier.gd` | 29 contrôles, inclus dans `scripts/verifier-ville.sh` |

`quartier.gd` offre les mêmes fonctions que `city.gd` (`set_wetness`, `update_street_lighting`, `lit_at`).
Un gestionnaire de secteurs peut donc l'instancier, appeler `build()` puis le libérer.

## Changements dans les fichiers communs

- `world.gd` : la variable `quartier` remplace le texte « akwa » écrit en dur.
- `world.gd` : `secteur_courant` choisit le secteur dont les coupures touchent les habitants (commerces à Akwa, habitat ici).
- `interface/ecrans/carte.gd` : la carte s'ouvre aussi quand aucun trajet n'est tracé.
- `residents/street_cast.gd` : baisser le nombre d'habitants visibles fait partir les personnes en trop, à Akwa aussi.
- `monde_interface.gd` : l'origine de la carte devient une variable.
- `architecture/` : une option adapte les salissures et le relief des murs à un terrain en pente. Akwa ne l'utilise pas.
- `reglages/registre.gd` : une liste `QUARTIERS` pour la nouvelle page.

## Limites

- Fluidité non mesurée : aucune carte graphique ici. La vue la plus chargée relevée demande environ
  4 100 appels de dessin et 2,2 millions de primitives. À mesurer avant d'agrandir le secteur.
- Construction du quartier au lancement : plusieurs secondes, écran figé.
- Un protagoniste qui se retrouve au fond du canal est ramené sur la berge après deux secondes. Il n'y a ni échelle ni animation.
- Pas de circulation ni de motos dans les ruelles, pas d'intérieurs, pas de mission.
- Pas de patrouille : celles de la pull request 7 suivent les trottoirs droits d'Akwa. Le module est branché mais n'envoie aucun agent ici.
- Murs invisibles au bord des 220 m jouables ; au-delà, 60 m de décor.

## Corrections d'après des photos réelles

Écarts relevés dans la pull request 33 (`REFERENCES_PHOTOS_DOUALA.md`, à fusionner avant celle-ci). Aucune photo n'est dans le jeu ; elles ont servi à regarder.

Une seule photo est située à Bépanda. Les autres viennent d'autres quartiers de Douala, et celle des passerelles à parapets pleins n'a pas de lieu renseigné : ces choix restent à confirmer par des habitants.

![Avant et après, captures du prototype Godot](visuels/bepanda-avant-apres-photos.jpg)

| Avant | Maintenant |
| --- | --- |
| Sol orange vif | Terre beige à ocre clair, ocre vif par endroits |
| Garde-corps rouillés le long du canal | Paroi de béton nu qui dépasse de 30 à 50 cm, tuyaux d'écoulement |
| Passerelles à tubes | Dalle à parapets pleins |
| Murs bleus, verts et roses fréquents | Surtout ciment, blanc et crème, avec coulures noires verticales |
| Toits très rouillés et pentus | Tôle grise à faible pente, quelques rouges et bruns, panneaux dépareillés |
| Poteaux droits à traverse | Poteaux de bois penchés sans traverse, plus de branchements |
| Parasols rayés rouge et blanc | Toiles unies et passées |
| Pas de paraboles, peu de baraques | Paraboles, baraques en planches près du canal |

La part de baraques près du canal se règle dans F2, page « Quartier Bépanda ». Une petite barrière invisible, un peu plus haute que le muret, ferme la berge jusqu'aux parapets des passerelles. Le test essaie 304 passages autour des quatre passerelles.

Restent à faire : poteaux de béton en échelle sur les grands axes, clôtures à poteaux moulés, papayers, sacs et bouteilles en tas. La fluidité n'est pas mesurée sur carte graphique.
