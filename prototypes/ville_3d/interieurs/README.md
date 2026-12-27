# Commerce où l'on entre (T-128)

Petite alimentation fictive au rez-de-chaussée de l'immeuble « ALIMENTATION »,
côté gauche de l'avenue, vers `z = 72`. On y entre à pied, sans chargement.
Repris du travail de Claude Code (branche `claude-code/local`) ; l'emplacement
prévu au départ, près de « CHEZ LOUISE », est occupé par le maquis du soir.

## Ce que l'on peut faire

- Entrer aux heures d'ouverture : le rideau métallique monte et descend tout seul.
- Appuyer sur `E` devant le comptoir pour parler à la vendeuse, ou devant le
  rideau baissé pour lire les horaires.
- Rester à l'intérieur à la fermeture : la lumière reste, et `E` fait relever le
  rideau pour sortir. Il ne descend jamais sur quelqu'un.
- Aucun achat : l'argent appartient au module économique.

La mission garde la priorité sur la touche `E` quand son repère est à portée.

## Horaires, coupures et réglages

Page F2 « Commerce avec intérieur » : nom de la vendeuse, horaires du secteur
Commerces ou horaires propres, jours, comportement pendant une coupure (lampe de
secours, noir ou fermé), éclairage, rayons garnis, distance d'affichage, phrases.
L'enseigne se change avec celles des autres immeubles, page Architecture.

Les horaires suivent le secteur « Commerces ». Le courant suit le secteur
« Habitat », celui de la rue à cet endroit, comme les fenêtres de l'immeuble.

## Fichiers

| Fichier | Rôle |
|---|---|
| `commerce.gd` | Local, portes, vendeuse, lumières, touche `E` |
| `rayonnages.gd` | Produits rangés par séries, un appel de dessin par forme |
| `produits.gdshader` | Emballages tirés au sort, écriture illisible, aucune marque |
| `reglages.gd`, `regles.gd` | Page F2 ; ouverture et courant, sans affichage |
| `test_interieurs.gd` | Parcours à pied dans la vraie scène |

`city.gd` vide la travée avec `architecture.percer()` et découpe la collision de
l'immeuble. Les autres copies du modèle ne changent pas. `rain_visual.gd` écarte
les gouttes du local, sans arrêter la pluie visible dans la rue. Bépanda et la
ville simple n'ont pas de local ouvert : `world.commerce` y reste nul.

Tout est créé par le code du projet, avec ses textures existantes : aucun
fichier extérieur, aucune photo.

## Limites

- Fluidité non mesurée sur une vraie carte graphique. L'intérieur n'est plus
  dessiné quand le rideau est baissé et que personne n'est dedans.
- L'agencement est une proposition à faire valider par un habitant de Douala.
- Un seul client possible : les passants n'entrent pas encore.

```
godot --headless --path prototypes/ville_3d --script interieurs/test_interieurs.gd -- --verify
```
