# Tenues des habitants de Douala (T-193, T-214)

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

- Douze tenues d'adultes seulement pour les passants : deux personnes peuvent encore porter la même, avec d'autres couleurs.
- À valider par des Camerounais : tenue de Papa Eboa hors cérémonie, couleurs du primaire (non vérifiées), jupe marine d'Aïcha (seule la longueur est sourcée), écritures des tee-shirts.
- Réseaux sociaux non consultables depuis l'atelier. Les photos ont plusieurs années et ne prouvent pas la fréquence de ces tenues aujourd'hui.

## Pièces de métier et de pluie (T-214)

Ces pièces s'ajoutent par-dessus la tenue. Elles sont à part dans `apparence/accessoires/` (environ 3 Mo) : les modèles ne sont pas réécrits.

| Qui | Pièces | Modèles |
|---|---|---|
| Maçons et manutentionnaires, du lundi au samedi | gilet orange ou jaune à bandes claires, casque, bottes ou chaussures montantes | Armand, Rodrigue, Barthélemy, Nadine ; Joël sans bottes |
| Trois conducteurs de moto-taxi sur quatre, du lundi au samedi | blouson léger à fermeture ; les autres restent en maillot ou tee-shirt | Rodrigue, Joël, Barthélemy, Nadine |
| Environ sept adultes sur dix, sous l'averse et sans parapluie ouvert | imperméable à capuche | les mêmes, plus Estelle et M. Tchoumi |

- L'imperméable se met quand la pluie dépasse 0,20 et s'enlève sous 0,03 : personne ne se change à chaque goutte.
- Le sac, la casquette ou le foulard qui se trouve dessous disparaît, puis revient.
- Aucune pièce d'adulte sur un mineur. Aucun logo, aucun nom d'entreprise.
- F2, page « Peau, yeux et tissus » : habits de travail et habits de pluie se coupent séparément.
- Refaire une pièce : `tools/modeles/accessoires.py <modele> <sortie.glb>`, puis `apparence/assembler_accessoires.gd -- <dossier> <modele>`.

Sources : gilets, casques, chemisettes et blousons viennent du relevé de l'[issue 10](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8114811670). Le relevé montre des parapluies sous la pluie, mais ne décrit pas les vêtements : **la forme et les couleurs des imperméables sont une hypothèse**, à confirmer par des habitants.

Limites :

- Les femmes en kaba ou en pagne noué n'ont pas d'imperméable : elles gardent le parapluie ou l'abri.
- Les conducteurs assis sur les motos de la circulation ne portent encore ni blouson ni imperméable.
- La simulation place très peu de ces métiers à pied à Akwa. Sur les 620 habitants, neuf sont maçons, et les deux seuls conducteurs de moto-taxi qui y travaillent sont des femmes de 30 et 58 ans. À corriger dans la population, pas dans les tenues.
- Les personnes de 45 ans et plus reçoivent une tenue de leur âge, parfois sans pièce de métier taillée pour elle.
