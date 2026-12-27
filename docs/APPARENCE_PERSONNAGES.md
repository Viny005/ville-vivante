# Peau, yeux, cheveux et tissus

Matières détaillées des 17 personnages, dans `prototypes/ville_3d/apparence/`. Elles se posent par-dessus les matières des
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
trop clair : ce mode calcule sur les couleurs affichées, Forward+ sur la lumière réelle. `oeil.gdshader` tient compte des deux.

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

## Coût mesuré

Vingt personnages dont seize barbus, un soleil avec ombres, mode Compatibility, sans carte graphique :

| Distance | Avant | Maintenant |
|---|---|---|
| 4 m | 450 appels de dessin, 786 000 triangles | 461 appels, 520 000 triangles |
| 14 m | 588 appels, 490 000 triangles | 428 appels, 266 000 triangles |
| 30 m | 588 appels, 415 000 triangles | 428 appels, 228 000 triangles |

## Limites

- Les visages restent en dessous d'un scan : la forme vient de MakeHuman et l'éclairage du banc est simple.
- Les cheveux crépus courts gardent des coques, avec un bord irrégulier aux tempes.
- Une barbe complète ajoute jusqu'à 33 000 triangles et 5 Mo par modèle. Images par seconde non mesurées.
- La lumière diffusée sous la peau n'existe qu'en Forward+. En mode Compatibility, le reste s'affiche.
- Expressions, gestes et vêtements en mouvement : pas encore montrés par une séquence continue.
