# Maquis du soir à Akwa (T-208)

Un maquis ouvre le soir dans le passage entre deux immeubles : gril à poisson, tables en plastique, comptoir sous un auvent de tôle, guirlande d'ampoules et clients.
**Le lieu, son nom et son emplacement sont fictifs.** Aucune marque : les étiquettes des bouteilles sont unies.

![Le maquis dans le jeu](visuels/maquis-du-soir.jpg)

*Captures du prototype Godot, qualité moyenne, rendu logiciel : 21 h depuis la rue, l'entrée, la salle ; puis 10 h, fermé.*

## Ce qui se passe

- Ouvert de 18 h à minuit, et de 18 h à 2 h les vendredis et samedis. Une nuit après minuit appartient au soir de la veille.
- Les tables se remplissent par groupes, sont pleines en milieu de soirée, puis se vident.
- Les habitants de la simulation dont la soirée se passe dans un bar ou un snack d'Akwa prennent une chaise en premier. Un habitant déjà visible dans la rue n'est pas invité ; s'il apparaît dans la rue pendant qu'il est assis, sa chaise se libère hors de la vue du joueur.
- Clients de 21 ans et plus seulement, et uniquement des modèles d'adultes.
- Personne ne s'assoit ni ne disparaît sous les yeux du joueur. À l'heure de fermeture les lampes s'éteignent ; le mobilier se range quand le joueur est à plus de 24 m.
- Fermé : chaises empilées, tables repliées, panneaux de bois sur le comptoir.
- Forte pluie : gril éteint et peu de clients. Coupure de courant : lampes éteintes, seules les braises éclairent.
- De près, six personnes au plus sont animées. Les autres sont des figures d'une seule pièce.

## Réglages F2

Page « Maquis du soir » : présence, nom et ligne de l'enseigne, soirs d'ouverture, deux séries d'horaires, grands soirs, affluence, habitants, lampes, fumée. L'ouverture se fait à partir de 16 h et la soirée dure de 1 à 12 heures.

## Sources

| Élément | Source | Ce qu'elle dit |
| --- | --- | --- |
| Restaurants de nuit à Akwa | [camer.be, 21 octobre 2016](https://www.camer.be/actualites/societe/cameroun-les-restaurants-de-nuit-prosperent-a-douala-cameroon.html) | Installés devant des magasins fermés, à la tombée de la nuit ; table à nappe plastique et bancs ; jusqu'à l'aube |
| Poisson braisé, viande et cigarettes vendus la nuit près des bars, avec musique | [camer.be, quartiers chauds de Douala](https://camer.be/amp/actualites/societe/cameroun-petites-balades-dans-les-quartiers-chauds-de-la-ville-de-douala) | Récit d'un samedi soir, de 20 h à 3 h |
| Espèces braisées | [afrik.com, 9 mai 2015](https://www.afrik.com/cameroun-le-poisson-braise-ce-mets-qui-fait-l-unanimite) | Maquereau, sole ou bar |
| Fermeture légale | [camer.be, 2 juin 2020](https://www.camer.be/80626/11:1/cameroun-debits-de-boisson-le-casse-tete-des-heures-de-fermeture-cameroon.html) et [lefisk.cm](https://lefisk.cm/blog/licence-exploitation-debit-boissons-cameroun) | Minuit pour la consommation sur place, d'après le décret de novembre 1990. Texte du décret non lu directement |

Choix de jeu, sans source : l'ouverture à 18 h, les grands soirs jusqu'à 2 h (plus tard que l'heure légale citée), l'âge de 21 ans, le mobilier exact, les couleurs et la disposition. Aucune photo datée d'un maquis de Douala n'a pu être consultée. **À faire relire par un habitant de Douala**, y compris le mot « maquis » : l'enseigne dit « Snack-bar ».

Modèles originaux, créés par `tools/maquis/modeles.py`. Police Ojuju, licence OFL, déjà dans le projet. Rien n'est copié.

## Musique (T-201)

`get_node("Maquis").musique()` rend `{"position", "joue"}` : l'enceinte du comptoir, et si la musique doit jouer (ouvert, avant la fermeture, avec du courant). Aucun son n'est joué pour l'instant.

## Régénérer

1. `pip install bpy numpy`, puis `python3 tools/maquis/modeles.py [nom]`.
2. Import Godot.
3. Si un personnage change : `xvfb-run -a godot --path prototypes/ville_3d --script res://maquis/assembler_clients.gd`.
4. Captures : `maquis/capturer.gd`, contrôles : `test_maquis.gd`.

## Coût

Même image, rue figée, avec puis sans le maquis (qualité moyenne, `capturer.gd -- --cout`) :

| Vue | Appels de dessin | Triangles |
| --- | --- | --- |
| Depuis la rue, 21 h | 841 contre 749 | 0,88 million contre 0,56 |
| À l'entrée, 21 h | 738 contre 416 | 0,88 million contre 0,36 |
| Dans la salle, 21 h | 445 contre 287 | 0,79 million contre 0,18 |
| À l'entrée, fermé | 504 contre 480 | 0,69 million contre 0,59 |

Cinq lumières sans ombre. Le recensement des habitants est étalé : 24 personnes toutes les 0,2 seconde.

## Limites

- Images par seconde non mesurées sur une vraie carte graphique.
- Le joueur ne peut ni s'asseoir, ni commander : prix et achats appartiennent au module économique.
- Les clients restent assis, sans geste pour manger ou boire. La braiseuse évente dès que le geste « Braiser » (PR 56) existe.
- Les habitants arrivent hors de vue ; ils ne marchent pas encore jusqu'à leur chaise.
- L'étal de vivres devant le passage part à 18 h 30 : une demi-heure de voisinage, entrée libre.
