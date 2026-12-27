# Relecture de T-162, seuils et obstacles du parcours Akwa Z0

- Branche : `devin/local`
- Commit relu : `497ac593e5ef2f650a42ef11bdcf7595b7e8d6ff`
- Relecteur : claude-code, le 27 décembre 2026
- **Verdict : refusé.** Les valeurs citées sont presque toutes exactes et la séparation « vérifié en source » / « à tester en jeu » est claire. Mais le recensement oublie les passages ouverts entre les immeubles, un accès à côté du portail, les murets de bout de rue et six lots sur dix-sept. Les textes à recopier sont fournis plus bas.

## Méthode

Lecture de `docs/AKWA_OBSTACLES.md`, puis comparaison avec le code du même commit. Les chemins du code partent de `prototypes/ville_3d/`. Les emprises sont calculées à partir des centres et des largeurs de `city.gd`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, donc ni Godot ni Python. La livraison ne modifie aucun fichier du jeu.

## Critère de la fiche

| Demande | Résultat |
|---|---|
| Accès rue, commerce et logement | **incomplet** (points 1 à 4) |
| Chemin de nœud | donné en général, **absent des tableaux d'accès** (point 5) |
| Obstacle | **deux oublis** (points 2 et 3) |
| Vérifié en source / à tester en jeu | oui, dans chaque partie |

## Corrections demandées

1. **Les passages entre les immeubles ne sont pas recensés.** Les lots ne se touchent pas : quatorze ouvertures de 2 à 8,5 m donnent accès à l'arrière des façades, sans collision en travers (`city.gd:256-268`). Le sol continue jusqu'aux murs `x=±34.6` (`city.gd:152,189-190`). Ce sont les seuls vrais seuils franchissables de la rue. Le document fait au contraire attendre un arrêt à `|x|≈9.55` partout (ligne 121).
2. **Le portail se contourne par le sud.** Le document le décrit comme fermé et ne donne que l'emprise de la grille (lignes 25, 42 et 100). Le muret sud finit à `z=24.15` (`city.gd:412`) et `AUDIO PHOTO` commence à `z=25`. Il reste 0,85 m, pour une capsule de 0,60 m de diamètre (`player.gd:42`). D'après les dimensions, le joueur peut donc entrer dans la cour. À confirmer en jeu.
3. **Les murets de bout de rue manquent** (lignes 24, 36 et 124). `_background()` pose des murets avec collision à `z=±88`, de `|x|=6.5` à `31.5`, hauts de 2,2 m (`city.gd:596-597`). Au-delà de `|x|=6.5`, on est donc arrêté à `|z|=87.8`, avant la borne `±89.6`. Les volumes du fond (`x=±29`, `city.gd:586-592`) et les palmiers (`city.gd:423,466-467,598-599`) ont aussi une collision et ne sont pas cités.
4. **Six lots sur dix-sept ne sont dans aucun tableau** : `IMMEUBLE K.`, `SNACK DU COIN`, `SERVICES`, `PRESSING`, `BUREAUX` et `TOUR BLEUE`. Seule la dernière est citée dans le texte. Au moins deux sont des commerces d'après leur enseigne, et la première étape de la mission se trouve dans ce secteur.
5. **Les tableaux d'accès n'ont ni nœud ni obstacle.** La fiche demande les deux pour chaque accès. Les formes de collision n'ont pas de nom, mais on peut donner le chemin du corps et la position qui identifie chaque forme.
6. **Le point 2 de la liste de contrôle est irréalisable** (ligne 120). Il demande de rejoindre les trois repères en restant dans `|x|≈6..7.5`. Or le départ est à droite et `tour` à gauche : il faut traverser la chaussée à l'aller et au retour.
7. **Le texte d'aide cité n'est pas visible en jeu** (ligne 108). « E Examiner le repère » appartient à l'ancien affichage, rendu transparent par `monde_interface.gd:20-22`. Le joueur voit « E » et « Examiner », et seulement si le repère n'est pas derrière la caméra (`monde_interface.gd:151-155`).

## Textes à recopier

### Points 1 et 2 : nouvelle partie, après « Accès rue »

```md
## Passages entre les immeubles

**Vérifié en source** : emprises calculées avec `city.gd:256-268`, les mêmes en
décor détaillé et léger. Aucune collision ne ferme ces ouvertures.

| Côté | Entre | z | Largeur | À noter |
|---|---|---:|---:|---|
| droit | IMMEUBLE K. / SNACK DU COIN | -68.5 à -64.5 | 4 m | |
| droit | SNACK DU COIN / SERVICES | -47.5 à -44.5 | 3 m | |
| droit | SERVICES / TÉLÉPHONIE | -30.5 à -26.5 | 4 m | palmier en `x=13`, `z=-27` |
| droit | TÉLÉPHONIE / PAPETERIE | -9.5 à -6.5 | 3 m | |
| droit | muret du portail / AUDIO PHOTO | 24.15 à 25 | 0,85 m | capsule de 0,60 m |
| droit | AUDIO PHOTO / ATELIER BÉA | 35 à 37 | 2 m | |
| droit | ATELIER BÉA / LIBRAIRIE | 49 à 52.5 | 3,5 m | |
| droit | LIBRAIRIE / CAFÉ | 67.5 à 70 | 2,5 m | arbre devant, en `x=8.5`, `z=68` |
| gauche | PRESSING / BUREAUX | -67 à -63.5 | 3,5 m | |
| gauche | BUREAUX / TOUR BLEUE | -46.5 à -38 | 8,5 m | arbre devant, en `x=-8.5`, `z=-39` |
| gauche | TOUR BLEUE / BOULANGERIE | -22 à -18.5 | 3,5 m | |
| gauche | BOULANGERIE / PIÈCES ET SERVICES | -1.5 à 1.5 | 3 m | arbre devant, en `x=-8.5`, `z=-2` |
| gauche | PIÈCES ET SERVICES / CHEZ LOUISE | 16.5 à 21.5 | 5 m | |
| gauche | CHEZ LOUISE / OPTICIEN | 38.5 à 41.5 | 3 m | |
| gauche | OPTICIEN / ALIMENTATION | 58.5 à 63 | 4,5 m | palmier en `x=-12`, `z=61.5` |

On peut aussi passer derrière les lots aux deux bouts de la rue, entre le
dernier immeuble et le muret `|z|=87.8`.

**À tester en jeu** : entrer dans chaque passage, vérifier que la caméra reste
utilisable et qu'on peut ressortir. Essayer d'entrer dans la cour du portail
par l'ouverture de 0,85 m.
```

### Point 2 : remplacer la ligne 25

```md
| Portail noir | `_gate(1.0,15.5)` : grille fermée en `x≈9.8`, `z≈11.6..19.4`, piliers en `z=11.2` et `19.8`, murets `x≈9.85..10.55` en `z≈5.95..10.85` et `z≈20.45..24.15`, mur de fond `x≈15.75..16.25`, `z≈10..21`. **La grille est fermée, mais une ouverture de 0,85 m reste au sud**, entre le muret et `AUDIO PHOTO`. | `city.gd:408-423`, `city.gd:256-257` |
```

À la ligne 42, remplacer « sans passage vérifié » par « contournable au sud d'après les dimensions, à confirmer en jeu ».

### Point 3 : ligne à ajouter sous « Bornes de l'îlot »

```md
| Murets de bout de rue | Collision à `z=±88`, épaisseur 0,4 m, hauteur 2,2 m, de `|x|=6.5` à `31.5` : sur cette largeur, on est arrêté à `|z|=87.8`. La borne `±89.6` ne s'atteint qu'entre les deux murets. | `city.gd:596-597` |
| Arrière des lots | Volumes du fond : `|x|≈25.75..32.25`, 11 m de long, tous les 24 m de `z=-72` à `72` (sauf `z=-24` à gauche). Palmiers : `(13.4,19)`, `(13,-27)`, `(-12,61.5)` et, à `z=±85`, `|x|=12.5`, `18.8`, `25.1`. | `city.gd:423,466-467,586-592,598-599` |
```

### Point 4 : tableau à ajouter, secteur « Bureaux »

```md
| Côté | Enseigne | Centre z | Emprise z | Remarque |
|---|---|---:|---:|---|
| droit | IMMEUBLE K. | -75 | -81.5 à -68.5 | |
| droit | SNACK DU COIN | -56 | -64.5 à -47.5 | commerce d'après l'enseigne |
| droit | SERVICES | -37.5 | -44.5 à -30.5 | |
| gauche | PRESSING | -74 | -81 à -67 | commerce d'après l'enseigne |
| gauche | BUREAUX | -55 | -63.5 à -46.5 | |
| gauche | TOUR BLEUE | -30 | -38 à -22 | proche du repère `tour` |
```

### Point 5 : phrase à placer avant les tableaux de lots

```md
**Nœud et obstacle de chaque lot** : une forme `CollisionShape3D` sans nom,
enfant de `world.city.get_node("CollisionsVille")`. En décor détaillé, le
réglage par défaut (`game_config.gd:35`), on la reconnaît à sa position :
`(14.6, 8, centre z)` à droite, `(-14.6, 8, centre z)` à gauche
(`city.gd:358`). L'obstacle est cette boîte pleine : aucune porte.
```

### Point 6 : remplacer la ligne 120

```md
2. À pied depuis le départ `(6.5,0.12,0)` : traverser vers `tour`, à gauche,
   puis retraverser vers `portail` et `boutique`, à droite. Noter les
   véhicules rencontrés, tout blocage et tout détour.
```

À la ligne 121, ajouter : « Cet arrêt ne vaut que devant un immeuble, pas devant un passage. »

### Point 7 : remplacer la ligne 108

```md
- Vérifier que l'aide « E Examiner » disparaît hors du rayon ou quand le repère
  est derrière la caméra (`monde_interface.gd:151-155`), et que `rayon` F2
  change bien le seuil.
```

## Remarques non bloquantes

1. **T-128, T-166 et T-167 ne sont pas « en revue »** (ligne 133). Le registre de ce passage les donne prêtes et libres. Écrire « tâches à venir ».
2. **Les véhicules ont une boîte de collision, pas une capsule** (ligne 114). La ligne 26 le dit bien.
3. **La chaussée va de `z=-87` à `87`** (`city.gd:153`), pas de `-85` à `85` (ligne 34).

## Points vérifiés et exacts

- Scène, script et ordre de construction (`main.tscn`, `world.gd:80-85`) ; nom `CollisionsVille` (`city.gd:43`).
- Façades à `|x|=9.55`, boîte détaillée de 9,55 à 19,65 m, tour en retrait.
- Capsule du joueur, couches de collision des passants, habitants et véhicules.
- Repères de mission, rayon de 2,4 m réglable de 1 à 6, validation par distance.
- Positions des lampadaires, arbres, poteaux, poubelles et bancs.
- Emprises des onze lots déjà listés ; limites des secteurs.
- Aucun `Area3D` dans les scripts du prototype ; pas d'intérieur accessible (`docs/ARCHITECTURE_DOUALA.md:45`).

## Limites de cette relecture

- Les passages et l'ouverture du portail sont établis par calcul, pas par un essai en jeu.
- Les modèles GLB n'ont pas été ouverts : un détail visuel peut dépasser dans un passage sans avoir de collision.
- Seul `docs/AKWA_OBSTACLES.md` est jugé. Les autres documents du diff relèvent de T-135 et T-140.
