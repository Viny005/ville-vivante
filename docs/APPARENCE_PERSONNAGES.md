# Peau, yeux, cheveux et tissus

Matières détaillées des 21 personnages, dans `prototypes/ville_3d/apparence/`. Elles se posent par-dessus les matières des
modèles et s'enlèvent dans F2, page « Peau, yeux et tissus ». Aucune règle du jeu n'en dépend.

![Avant et après au soleil, à l'ombre et le soir](visuels/personnages-vehicules/visages-soleil-ombre-soir.jpg)

Vraies captures Godot 4.8 en Forward+, sur un banc d'essai : même caméra, même lumière, même exposition avant et après.

![Avant et après dans la rue](visuels/personnages-vehicules/visages-rue.jpg)

Vraie rue du jeu en mode Compatibility, passants placés pour la photo, exposition réduite pour ce mode.

![Yeux, tête droite puis penchée à 45°](visuels/personnages-vehicules/yeux-tete-penchee.jpg)

L'ombre de la paupière suit la tête quand elle penche. Le reflet du ciel, lui, reste orienté vers le ciel. Lumière du
banc volontairement forte sur cette image. « Avant » y désigne la première version de cette même pull request.

![Yeux dans les deux modes de rendu](visuels/personnages-vehicules/yeux-deux-modes.jpg)

Même banc, version précédente de cette pull request puis version actuelle. En mode Compatibility, l'iris était noir et le blanc
trop clair : ce mode calcule sur les couleurs affichées, Forward+ sur la lumière réelle. `couleurs.gdshaderinc` convertit pour
les yeux, la peau, les tissus et les figures éloignées.

![Costumes dans les deux rendus](visuels/personnages-vehicules/costumes-deux-rendus.jpg)

Vraies captures Godot 4.8 sur un banc d'essai. Sur les tailleurs et les pantalons, l'écart de couleur entre les deux rendus
passe de 23 à 4 au plus, sur 255.

| Élément | Avant | Maintenant |
|---|---|---|
| Sourcils, chignon | Formes noires pleines : la transparence des poils était perdue à la fabrication | Poils découpés, peau légèrement ombrée dessous |
| Barbes | Taches ou mousse | 8 000 à 11 000 poils plantés dans la peau, qui suivent les expressions |
| Peau | Lisse de près | Pores, sillons et marbrures, brillance plus faible dans les creux |
| Yeux | Iris gris, blanc uniforme | Pupille, fibres et bord sombre de l'iris dessinés par le programme (la texture d'origine n'en a pas), blanc adouci, ombre de la paupière, reflet de la cornée |
| Tissus | Surface unie | Jersey, toile ou serge selon le vêtement, léger duvet en lumière rasante |

- `matieres.gd` choisit la matière d'après la fin du nom : `_peau`, `_yeux`, `_sourcils`, `_cheveux` ou le vêtement. Une
  matière inconnue garde son aspect d'origine.
- Chaque matière est créée une seule fois et partagée par tous les personnages identiques.
- Au-delà de 8 m (réglable dans F2), dents, langue et cils ne sont plus dessinés, et une barbe allégée (dix fois moins de
  poils, plus larges ; quatre fois moins pour une barbe grise, qui sinon disparaîtrait) remplace la barbe complète.
- Les pores et les fils s'effacent dès qu'ils sont plus fins qu'un pixel, pour éviter le moirage.
- Fabrication : `tools/modeles/grains.py` (textures), `poils.py` (barbes), `char.py` et `cast.py` (modèles).

## Peau moite, sueur et pluie

![Peau sèche, chaleur, course, averse](visuels/personnages-vehicules/peau-moite.jpg)

Vraies captures Godot 4.8 sur un banc d'essai, même cadre et même lumière.

- La chaleur du moment fait briller la peau, le plus vers 14 h par ciel dégagé. Courir plus de 2,2 m/s fait transpirer en
  une demi-minute ; la sueur sèche en deux minutes environ. La pluie mouille en quinze secondes et sèche en trois minutes.
- Un film brillant apparaît d'abord par plaques, puis des perles, les petites avant les grosses. Un parapluie protège.
- Aucune matière ni appel de dessin en plus : une valeur propre à chaque personne, `moiteur`. Au loin, les perles s'effacent.
- F2, page « Peau, yeux et tissus » : « Sueur et peau mouillée », de 0 (coupée) à 2.
- Durées choisies pour le jeu, sans source médicale. Les gouttes ne coulent pas ; vêtements et cheveux restent secs.


## Cheveux crépus et nattes

- De près, 8 modèles aux cheveux ras portent 6 500 petites touffes en ressort, plus courtes et plus rares aux tempes. Au-delà
  de la distance F2 « détails », les coques d'origine prennent le relais.
- Sous les nattes de 5 modèles, 4 000 touffes couchées tirent les cheveux vers le départ de chaque natte. Les raies restent visibles.
- Les nattes partent couchées, suivent le crâne vers l'arrière et les côtés, puis pendent ; le visage reste dégagé (`hair.py`, `braids()`).
- Leur bout suit la tête avec un léger retard, 5 cm au plus. Un ressort par personne proche, aucun os ni triangle de plus.
  F2 : « Balancement des tresses », 0 pour les figer. Au-delà de deux fois la distance des détails, elles ne bougent pas.
- Coût par tête : un appel d'affichage. Cheveux ras : 13 000 triangles, à la place des 18 090 des coques. Nattes : 8 000 de plus,
  seulement de près. La fluidité n'est pas mesurée sur une vraie carte graphique.
- Tout est calculé, sans photo : `tools/modeles/coiffure.py` place les touffes et dessine `boucles.png`, puis
  `apparence/assembler_coiffures.gd` range le résultat dans `modeles/coiffures/` (3,6 Mo).
- Les cheveux ombrent la peau : une petite image par modèle (`modeles/coiffures/*_ombre.res`, 256 × 256) dit où les racines sont
  serrées. La peau y est plus sombre et ne brille plus, ce qui supprime le point blanc à la lisière du front vu de profil. Aucun
  appel de dessin de plus. À refaire avec `apparence/assembler_ombres.gd` si les boucles changent.
- F2 : « Reflets des cheveux » et la distance des détails s'appliquent aussi aux boucles.

![Lisière du front, avant et après](visuels/personnages-vehicules/ombre-cheveux.jpg)

Vraies captures Godot 4.8 sur un banc d'essai, soleil de face, volontairement fort.

## Des habitants différents

Un même modèle sert à plusieurs habitants. Chacun reçoit une graine tirée de son numéro, donc toujours la même apparence :
taille, nuance de peau, couleur, usure et clarté des vêtements. Les uniformes, les agents et les trois protagonistes ne
changent pas. Tout passe par des valeurs propres à chaque personne dans les programmes de matière : aucune matière en plus.
Réglage « Différences entre habitants » dans F2, page « Peau, yeux et tissus » (0 : tous identiques).

![Même modèle, habitantes différentes](visuels/personnages-vehicules/habitants-varies.jpg)

Vraie capture Godot 4.8 sur un banc d'essai.

Rang de 24 personnes, mode Compatibility : 545 appels de dessin sans ces différences, de 540 à 549 avec.

Quatre modèles ajoutés : `mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`, `mami_rose`.

## Gestes et expressions en continu

`a_la_parole()` donne la parole à tour de rôle entre deux interlocuteurs connus du jeu (`interlocuteur` dans `player.gd`),
même si un troisième habitant est plus proche. La personne qui parle fait des gestes et des phrases ; l'autre écoute,
sourit et hoche la tête. Téléphone en main, le regard descend vers l'écran.

![Images de la séquence](visuels/personnages-vehicules/sequence-gestes.jpg)

Vidéo : `visuels/personnages-vehicules/sequence-gestes.mp4`, vraies images du jeu en mode Compatibility, 15 images par
seconde calculées une à une. Ce n'est pas une mesure de fluidité. Les deux moitiés ont été rendues en deux passages.

`sequence_gestes.gd` joue 25 secondes dans la vraie rue : téléphone, marche, arrêt, salut, conversation, au revoir, départ.
Les deux personnes sont placées et dirigées pour la prise ; les passants trop proches sont masqués.

    godot --path prototypes/ville_3d --fixed-fps 24 --write-movie sortie.avi --script res://sequence_gestes.gd

## Coût mesuré

Vingt personnages dont seize barbus, un soleil avec ombres, mode Compatibility, sans carte graphique :

| Distance | Avant | Maintenant |
|---|---|---|
| 4 m | 450 appels de dessin, 786 000 triangles | 461 appels, 520 000 triangles |
| 14 m | 588 appels, 490 000 triangles | 428 appels, 266 000 triangles |
| 30 m | 588 appels, 415 000 triangles | 428 appels, 228 000 triangles |

Les quatre modèles ajoutés dans la vraie rue, 14 habitants, sans affichage (relecture de claude-fabrice sur `664a7ce`) :

| Heure | Maillages | Triangles | Mémoire |
|---|---|---|---|
| 7 h 30 | 122 puis 149 | 620 738 puis 749 822 | 1 185 puis 1 309 Mo |
| 17 h | 134 puis 152 | 734 976 puis 834 426 | 1 232 puis 1 360 Mo |

Chaque modèle arrête le jeu 0,6 à 0,75 s à son premier affichage, comme les modèles déjà présents. À traiter avec l'allègement.

## Allègement au loin

- Au-delà de 10 m de la caméra (F2 « Personnages allégés au-delà de »), une figure d'une seule pièce et d'une seule image
  de 512 points remplace les 10 à 25 pièces du modèle. Même squelette, mêmes gestes, mêmes couleurs propres à chaque personne.
- Elle remplace aussi la silhouette simple au bout de la rue, faite d'une trentaine de pièces. La distance d'affichage de la
  page des modèles ne règle donc plus que les véhicules et les regards.
- Au-delà de 20 m, le corps prend 15 poses par seconde, puis 8 au-delà de 45 m. Les expressions s'arrêtent.
- Dents, langue, cils, sourcils et yeux ne projettent plus d'ombre.
- Pour refaire les figures après un changement de modèle : `apparence/assembler_silhouettes.gd`, puis un import. 7,5 Mo en tout.

Mesure dans la rue complète, de jour, mode Compatibility, même vue :

| | Avant | Maintenant |
|---|---|---|
| Appels de dessin, toute la scène | 4 394 | 2 875 |
| Triangles | 2 554 000 | 2 034 000 |
| Appels dus aux personnes | environ 1 640 | environ 120 |

Le reste vient surtout de la circulation (environ 1 460 appels) et de la ville (environ 1 070), ombres comprises.
Images par seconde à mesurer sur le PC de référence.

## Limites

- Ourlets et bas de jupe de la figure éloignée légèrement irréguliers si on l'affiche de près.

- Uniformes scolaires provisoires : les filles portent la chemise et le pantalon du modèle garçon. Coupe et couleurs à faire
  valider par des habitants de Douala.
- Les visages restent en dessous d'un scan : la forme vient de MakeHuman et l'éclairage du banc est simple.
- Les nattes ne se heurtent pas entre elles ; au freinage, un simple plafond les empêche d'entrer dans le dos.
- Les agents de patrouille, coiffés d'un calot, gardent les coques.
- Une barbe complète ajoute jusqu'à 33 000 triangles et 5 Mo par modèle. Images par seconde non mesurées.
- La lumière diffusée sous la peau n'existe qu'en Forward+. En mode Compatibility, le reste s'affiche.
- Défauts visibles dans la vidéo : cuir chevelu apparent entre les tresses vu de dessus, et départ d'Estelle trop près de Joël.
- Les vêtements suivent le corps mais ne flottent pas : aucune simulation de tissu.
- Les lèvres bougent pendant la parole sans suivre des mots précis. Aucune voix enregistrée.
