# Peau, yeux, cheveux et tissus

Matières détaillées des 17 personnages, dans `prototypes/ville_3d/apparence/`. Elles se posent par-dessus les matières des
modèles et s'enlèvent dans F2, page « Peau, yeux et tissus ». Aucune règle du jeu n'en dépend.

![Avant et après, même cadrage](visuels/personnages-vehicules/banc-visages-avant-apres.jpg)

Vraies captures Godot 4.8 en Forward+, sur un banc d'essai : même caméra, même lumière. Ce n'est pas une vue de la rue.

| Élément | Avant | Maintenant |
|---|---|---|
| Sourcils, chignon | Formes noires pleines : la transparence des poils était perdue à la fabrication | Poils découpés, peau légèrement ombrée dessous |
| Barbes | Taches ou mousse | 8 000 à 11 000 poils plantés dans la peau, qui suivent les expressions |
| Peau | Lisse de près | Pores, sillons et marbrures, brillance plus faible dans les creux |
| Yeux | Iris gris, blanc uniforme | Iris brun, blanc adouci, ombre de la paupière, reflet de la cornée |
| Tissus | Surface unie | Jersey, toile ou serge selon le vêtement, léger duvet en lumière rasante |

- `matieres.gd` choisit la matière d'après la fin du nom : `_peau`, `_yeux`, `_sourcils`, `_cheveux` ou le vêtement. Une
  matière inconnue garde son aspect d'origine.
- Chaque matière est créée une seule fois et partagée par tous les personnages identiques.
- Les fils s'effacent dès qu'ils sont plus fins qu'un pixel, pour éviter le moirage.
- Fabrication : `tools/modeles/grains.py` (textures), `poils.py` (barbes), `char.py` et `cast.py` (modèles).

## Limites

- Les visages restent en dessous d'un scan : la forme vient de MakeHuman et l'éclairage du banc est simple.
- Les cheveux crépus courts gardent des coques, avec un bord irrégulier aux tempes.
- Les barbes ajoutent jusqu'à 33 000 triangles et 5 Mo par modèle. Coût sur une vraie carte graphique non mesuré.
- La lumière diffusée sous la peau n'existe qu'en Forward+. En mode Compatibility, le reste s'affiche.
