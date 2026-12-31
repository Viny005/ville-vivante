# Tenues des habitants de Douala (T-193)

But : que la rue ressemble à Douala par ses habits ordinaires, et que deux personnes proches ne soient pas habillées pareil.

## Ce qui a été observé

| Observation | Source |
|---|---|
| Marché : tee-shirt, pagne noué, foulard de tête, tablier ; robes en tissu imprimé ; sandales et tongs | Wikimedia Commons, catégories « People of Douala » et « Markets in Douala » |
| Hommes : tee-shirts imprimés, maillots, shorts en jean, casquettes, jeans délavés, chemises de travail bleues, salopettes tachées | mêmes catégories |
| Chantier, moto-taxis, marché central, lycée : relevé fait par ChatGPT, avec dates et droits | [issue 10](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8114811670) |
| Écoles publiques : pantalon kaki et haut bleu ciel ; jupe longue sous le genou pour les filles | [Cameroon Tribune](https://www.cameroon-tribune.cm/article.html/28217/fr.html/douala-lucrative-business-of-school) |
| Pagne porté le dimanche et aux cérémonies ; kaba usé au marché et à la maison | [article sur le pagne, AJOL](https://ajol.info/index.php/echanges/article/view/249200/235642) |
| Hommes du littoral : chemise blanche et pagne noué à la taille | [Vikidia](https://fr.vikidia.org/wiki/V%C3%AAtements_traditionnels_au_Cameroun) |

Les photos ont servi à observer. Aucune n'est dans le dépôt, aucun visage n'est repris.

## Qui porte quoi

| Modèle | Tenue |
|---|---|
| Mama Ngo | tee-shirt, pagne noué, tablier, foulard, tongs |
| Claudine | kaba et foulard assorti |
| Mami Rose | kaba indigo, foulard d'un autre tissu, tongs |
| Estelle | robe droite à pois |
| Sandrine | chemisier et jupe droite |
| Nadine | tee-shirt rayé, jean, sac à dos |
| Joël | casquette, tee-shirt imprimé, short en jean, claquettes |
| Rodrigue | maillot numéroté sans écusson, jean, tongs |
| Armand | salopette tachée |
| Barthélemy | chemise bleue rayée à manches courtes, sandales |
| Papa Eboa | chemise blanche, pagne noué, chapeau |
| M. Tchoumi | costume (inchangé) |
| Boris, Aïcha | chemise bleu ciel ; pantalon kaki ou jupe longue marine ; sac |
| Junior, Mireille | tenues d'école primaire ; sac |
| Maya, Idriss, Nadia | tee-shirt « Douala », chemise en pagne, veste en pagne sur jupe |

Les huit motifs de pagne (`tools/modeles/vetements.py`), les écritures et les coupes ajoutées sont des créations du projet, sans marque. Les vêtements de base viennent de MakeHuman (CC0).

## Répartition dans la rue

`apparence/garde_robe.gd` choisit selon l'âge, le métier et le jour. Une personne garde sa tenue de semaine ; une partie des adultes en change le dimanche. Un arrivant dont personne ne porte déjà la tenue passe d'abord. La couleur varie ensuite d'une personne à l'autre, sauf pour les uniformes.

Réglages : F2, page « Peau, yeux et tissus » : tableau des tenues par métier, part du dimanche, éviter deux tenues pareilles.

## Refaire les modèles

`tools/modeles/tenues.py` décrit les tenues. Pour chaque personnage : `cast.py`, puis `alleger.py`, puis `apparence/assembler_silhouettes.gd` et un import Godot.

## Limites

- Avec « Éviter deux tenues pareilles » dans F2, deux modèles identiques peuvent coexister au-delà de six mètres (réglable de 1 à 15 m). La distance au sol inclut la limite. Deux mécaniciens en salopette à dix mètres sont admis. Au même atelier, le second attend même si son collègue l’attend.
- Un marcheur n'entre pas dans la rue si quelqu'un y porte déjà sa tenue, car ils finiraient par se croiser. Si deux personnes arrêtées se rapprochent en repartant, la dernière arrivée quitte la rue et reste simulée. Cela peut se voir : 6 fois en 12 minutes de jeu simulées à trois heures différentes, dont 2 à moins de 24 m du joueur. L'effectif moyen passe de 13,8 à 12,6 personnes.
- À valider par des Camerounais : tenue de Papa Eboa hors cérémonie, couleurs du primaire (non vérifiées), jupe marine d'Aïcha (seule la longueur est sourcée), écritures des tee-shirts.
- Réseaux sociaux non consultables depuis l'atelier. Les photos ont plusieurs années et ne prouvent pas la fréquence de ces tenues aujourd'hui.
- Il manque les bottes et gilets de chantier, le blouson de moto-taxi et les habits de pluie.
