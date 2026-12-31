# Marché de rue d'Akwa (T-194)

La rue d'Akwa a maintenant des étals, des vendeuses, des vendeurs et des enseignes peintes.
**Tous les commerces, noms et emplacements sont fictifs.** Les emplacements se changent dans F2.

![Le marché dans le jeu](visuels/marche-akwa.jpg)

*Captures du prototype Godot, qualité moyenne, rendu logiciel.*

## Ce qu'on voit

| Étal | Horaires par défaut | Emplacement |
| --- | --- | --- |
| Charrettes de fruits, tables de fruits | 7 h à 19 h | bord de la chaussée |
| Kiosques MoniSawa (service fictif du téléphone du jeu) | 7 h 30 à 20 h 30 | bord de la chaussée |
| Accessoires de téléphone | 8 h 30 à 20 h | bord de la chaussée |
| Vivres sur bâche, paniers de tomates | 6 h 30 à 18 h 30 | façades |
| Arachides | 8 h à 20 h | les deux |
| Friperie et pagnes | 8 h 30 à 18 h 30 | façades |
| Livres d'occasion | 8 h 30 à 18 h | façades |
| Beignets et haricots | 5 h 30 à 12 h | façades |
| Plantains et prunes braisés | 15 h à 22 h 30 | façades |

- Les horaires sont des choix de jeu, pas un relevé.
- Un étal s'installe ou s'en va seulement à plus de 24 m du joueur.
- Un kiosque fermé reste en place. Sous une forte pluie, ce qui est posé par terre est remballé.
- Le soir, une lampe éclaire chaque étal ouvert.
- De près, la personne est animée et regarde le joueur. Au-delà de 11 m, une figure immobile d'une seule pièce la remplace.
- Aucun prix ni achat : l'économie appartient au module de ChatGPT. Point de branchement : `etals` dans `marche/marche.gd` (identifiant, marchandise, ouvert ou non).

## Réglages F2

Page « Affichage et marché de rue » : marché, vendeurs et lampes à activer ; étals et enseignes à ajouter, déplacer ou supprimer (marchandise, côté, façade ou chaussée, position, horaires). L'atelier refuse une place déjà prise par un arbre, un banc ou un poteau, et deux étals qui se touchent, vendeur compris. Un chevalet ne peut être posé ni dans un étal de façade, ni dans un arbre, un banc ou un poteau, ni à moins de 50 cm d'un autre chevalet du même trottoir. Deux étals peuvent partager une place à des heures différentes, sauf avec un kiosque, qui reste en place une fois fermé.

Le texte des enseignes peintes fait partie de l'image : il se change dans `tools/marche/atlas.py`, pas dans F2.

## Fichiers

- `prototypes/ville_3d/marche/marche.gd` : pose, horaires, vendeurs. Branché par `rendu.gd`.
- `prototypes/ville_3d/reglages/marche.gd` : réglages, inclus par `reglages/affichage.gd`.
- `tools/marche/atlas.py`, puis `tools/marche/etals.py` (`pip install bpy`) : matières, enseignes et modèles, créés par calcul. Aucune photo, aucune marque. Polices Ojuju et Mynerve (OFL), déjà dans le jeu.
- `marche/assembler_vendeurs.gd` : figures lointaines. **À relancer si un personnage change de tenue (T-193).**
- `marche/capturer.gd` : captures et appels de dessin. `test_marche.gd` : contrôles.

## Comparaison avec le relevé des lieux (T-198)

Source : `docs/LIEUX_AKWA.md`, branche `codex/qualite-integration`, commit `ab885e0`, pas encore validé. Il repère cinq bâtiments sur l'avenue King Akwa, entre les rues Castelnau et Boué de Lapeyrère, et ne confirme **aucune activité à une adresse**. La rue du jeu est fictive : on ne sait pas quel côté du jeu serait le nord-ouest ou le sud-est.

| Étals du jeu | Côté et place dans F2 | Ce que dit le relevé | Statut |
| --- | --- | --- | --- |
| Fruits (2), arachides, téléphonie, kiosque | Droite, chaussée | Rien sur la vente au bord de la chaussée | Fictif |
| Vivres, tomates, friperie, arachides, beignets, livres | Droite, façades | Bâtiments sans usage connu | Fictif |
| Fruits (2), téléphonie, kiosque | Gauche, chaussée | Rien sur la vente au bord de la chaussée | Fictif |
| Plantains braisés, friperie, vivres, tomates | Gauche, façades | Bâtiments sans usage connu | Fictif |

Soit 19 étals, plus six enseignes, fictives aussi. Aucun n'a été déplacé, car rien dans le relevé ne le justifie. Les photos citées plus bas documentent l'aspect des étals, pas leur adresse.

## Implantation

- Façades à x = ±9,55 m, étals de façade centrés à 8,56 m, étals de chaussée à 5,2 m.
- Le test vérifie une bande libre d'au moins 1,5 m sur toute la longueur des deux trottoirs, les trajets des passants et les lieux de mission.

## Foyer pour la personne qui braise dans la rue

`marche/foyer.gd` donne le demi-fût seul : `Foyer.creer()`, 94 cm le long de Z, 69 cm de haut, sans collision.
À brancher après la fusion de la PR 56, qui modifie ces fichiers :

1. Dans `residents/street_props.gd` : `const Foyer = preload("res://marche/foyer.gd")` et `static func brazier() -> Node3D: return Foyer.creer()`.
2. Dans `residents/street_cast.gd`, retirer `"braiser"` de `SELLING`, puis traiter `actor.foyer` comme `actor.etabli` : créé au premier besoin, à `-signf(body.position.x)*.62`, visible quand la personne est immobile, que `sim.life.etals` est vrai et que l'activité vaut `"braiser"`.

Ne pas remplacer `stall()` : l'étal d'un habitant est gardé d'une activité à l'autre, et la même personne peut vendre puis braiser.

## Coût

Même image, rue figée, avec puis sans le marché (qualité moyenne, `capturer.gd -- --cout`) :

| Vue | Appels de dessin | Triangles |
| --- | --- | --- |
| Tronçon principal (7) | 4 703 contre 4 434 | 2,70 millions contre 2,27 |
| Vue 1 | 4 125 contre 4 026 | 2,23 millions contre 1,97 |
| Près du portail (8) | 1 822 contre 1 655 | 1,05 million contre 0,88 |

Tous les étals partagent une seule matière et un seul atlas.

## Limites

- Images par seconde non mesurées sur une vraie carte graphique.
- Les passants ne s'arrêtent pas encore pour acheter, et les vendeurs ne parlent pas.
- Les vendeurs reprennent les personnages existants ; leurs tenues viendront de T-193.
- Rien n'a été relu par un habitant de Douala.
- La PR 52 change le trottoir : à recontrôler en image après la fusion des deux.

## Photos observées

Wikimedia Commons, licence CC BY-SA 4.0 indiquée sur chaque page. Observation seulement : aucune image copiée, les marques visibles ne sont pas reprises. La ville n'est pas précisée pour toutes les photos.

| Fichier | Date | Auteur | Vu |
| --- | --- | --- | --- |
| `Commercante_ambulant1.jpg` | 2017-10-27 | Raoulgenius | Charrette à roues de vélo, plateau incliné, toile cirée à fleurs, fruits verts, tabouret en bois |
| `Commercantes_ambulant.jpg` | 2017-11-02 | Raoulgenius | Arachides sur plateaux posés sur des seaux, arachides en bouteilles, foulards et pagnes |
| `Femme_qui_grille_du_plantain_et_prunes.jpg` | 2017-10-22 | Minette Lontsie | Grille, plantains, prunes (safous), papier, panier |
| `Bayam_Sellam_woman_selling_green_banana_and_ripe_plantain.jpg` | 2017-10-22 | Minette Lontsie | Tas de plantains verts et mûrs, manioc, au sol |
| `Bayam_sellam.jpg` | 2016-09-19 | Joseph Lea Ngoula | Tomates en paniers tressés, carottes, sol mouillé |
| `Commercante_beignets.jpg` | 2017-09-06 | Nkvictor | Marmite d'huile sur feu de bois, seaux |
| `Gérant_de_kiosque_Mobile_Money.jpg` | 2017-03-31 | Minette Lontsie | Kiosque métallique grillagé, auvents relevés |
| `Commercant_ambulant2.jpg` | 2017-10-05 | Photokadaffi | Pile de couvertures et d'oreillers portée sur la tête |
| `Commerce_des_denrées_alimentaires_à_même_le_sol_-_Cameroun.jpg` | 2021-03-06 | Cyrille WOUPO | Bâche rayée bleu, blanc et rouge, maïs, tubercules ; ville non précisée |
| `Rue_du_marché_Mboppi_à_Douala.jpg` | 2020-04-15 | Johnkekam | Très nombreux parasols multicolores au bord de la chaussée |
| `DansMes100Pas_dans_la_ville_de_Douala._01.jpg` et `_08.jpg` | 2024-02-16 | ArnoBOUJIKA | Boulevard, quelques parasols groupés devant les boutiques |
