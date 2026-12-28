# Alléger la ville d'Akwa : préparation de la suite (T-223)

Écrit sur la branche `claude-code/local`, à partir de `5a44863`. La mesure du commit `97929a60` n'est pas sur cette branche : elle n'est ni reprise ni vérifiée ici. À la fusion, réunir cette note avec `docs/ALLEGEMENT_VILLE.md`.

**Nature des chiffres.** Les surfaces et triangles viennent de l'en-tête des GLB. Le nombre de poses vient de `city.gd`, déroulé à la main. Ce sont les totaux de la rue entière, sans simplification automatique ni ombres. Ce n'est **pas une mesure d'image** : rien n'a été lancé.

## Ce que coûte le décor

| Modèle | Poses | Surfaces chacun | Triangles chacun | Triangles en tout |
| --- | ---: | ---: | ---: | ---: |
| `manguier_a` | 4 | 2 | 22 576 | 90 304 |
| `manguier_b` | 6 | 2 | 26 576 | 159 456 |
| `palmier_a` et `palmier_b` | 8 + 7 | 2 | 15 168 | 227 520 |
| **Végétation** | **25** | | | **477 280** (50 surfaces) |
| `immeuble_b_4t_r3` | 3 | 23 | 7 016 | 21 048 |
| `immeuble_c_4t_r4_carrele` | 4 | 24 | 8 774 | 35 096 |
| `immeuble_d_5t_r5` | 2 | 23 | 11 898 | 23 796 |
| `immeuble_e_3t_r1` | 1 | 19 | 1 758 | 1 758 |
| `immeuble_f_4t_chantier` | 2 | 21 | 4 260 | 8 520 |
| `immeuble_g_5t_r3` | 3 | 23 | 9 076 | 27 228 |
| `commerce_galerie_ancien` | 2 | 6 | 3 822 | 7 644 |
| `tour_bureaux_vitree` | 1 | 9 | 3 096 | 3 096 |
| **Bâtiments** | **18** | | | **128 186** (362 surfaces) |

Deux problèmes différents, donc deux remèdes :

- **Les arbres portent les triangles** : 79 % du total ci-dessus, pour 50 surfaces.
- **Les immeubles portent les appels de dessin** : 362 surfaces pour 128 000 triangles. Chacune peut être redessinée dans chaque tranche d'ombre du soleil, jusqu'à quatre dès la qualité moyenne (`rendu.gd:402`).

`badamier` et `immeuble_a_3t_r2` sont prévus dans `city.gd`, mais aucune position ne les choisit aujourd'hui. Les étals, les piétons et le reste du décor ne sont pas comptés ici.

## Étape 1 : arbres légers dès 25 m

Une feuille de manguier est un carré isolé : 44 000 sommets pour 11 000 feuilles, aucun sommet partagé. L'import active déjà la simplification automatique (`generate_lods=true`), mais elle a peu de prise sur des pièces détachées. À confirmer par la mesure.

Depuis la place de départ (6,5 ; 0), 8 arbres sur 10 et 14 palmiers sur 15 sont à plus de 25 m. Ils représentent 408 960 des 477 280 triangles de la végétation, soit 86 %.

`arbres_legers.gd` garde 18 % des feuilles et les agrandit jusqu'à 2,2 fois. Le tronc et les grandes pièces restent intacts. Il contrôle les triangles, les surfaces, la silhouette et la répétabilité, puis photographie les deux versions à 25 et 45 m. Il n'écrit rien dans le jeu.

**Jamais exécuté.** À lancer d'abord :

```powershell
$o = "$PWD\tools\allegement_ville\arbres_legers.gd"
& $env:GODOT --headless --path prototypes/ville_3d --script $o --quit-after 3000
& $env:GODOT --path prototypes/ville_3d --script $o --quit-after 3000 -- "$PWD\.godot\arbres_legers"
```

Sans ligne « BILAN ARBRES LEGERS », c'est un échec. À regarder sur les images :

- les palmiers d'abord : leurs folioles agrandies peuvent se décoller de la nervure. Si cela se voit, monter `PART` pour eux seuls ;
- la densité du houppier devant le ciel, puis l'ombre au sol.

Branchement ensuite, dans `architecture.gd`, fonction `poser()` : ajouter la version légère à côté de l'originale, avec les mêmes matières. L'originale reçoit `visibility_range_end`, la légère `visibility_range_begin`, avec une marge pour éviter le clignotement. Fabriquer chaque version légère une seule fois par modèle. Distance et densité vont dans F2.

## Étape 2 : façades réunies

`architecture.gd` partage déjà ses matières entre immeubles : même nom, même matière, sauf `mur` (teinte), `panneau` (six couleurs) et les vitrages (secteur). On peut donc réunir les surfaces de même matière **sans rien changer à l'image**, par côté de rue et par secteur :

| Groupe | Surfaces aujourd'hui | Même matière réunie, au plus |
| --- | ---: | ---: |
| Droite, bureaux | 50 | 27 |
| Droite, commerces | 47 | 26 |
| Droite, cour | 87 | 31 |
| Gauche, bureaux et tour | 61 | 27 |
| Gauche, commerces | 47 | 26 |
| Gauche, cour | 70 | 28 |
| **Total** | **362** | **165** |

C'est 54 % de surfaces en moins si toute la rue est visible. Le gain à l'écran sera plus faible : un groupe réuni est dessiné entier dès qu'une partie est visible.

Une seconde passe peut réunir les matières unies (`fer`, `alu`, `clim`, `porte`, `reservoir`, `produit_*`, `linge_*`, `panneau`) en une seule, colorée par sommet. Le total tomberait vers 90, mais le brillant et le métal de chaque matière doivent être conservés. À faire seulement si la première passe ne suffit pas.

Points à respecter :

1. `facade.gdshader:15` lit la hauteur dans le monde : écrire les sommets réunis dans le repère de la rue, avec un nœud sans transformation.
2. `COLOR.r` place les coulures sous les dalles (`facade.gdshader:29`) : le conserver.
3. `lot()` étire chaque immeuble en largeur : recalculer les normales obliques et les remettre à la longueur 1.
4. Garder les vitrages séparés par secteur, sinon une coupure éteint toute la rue (`architecture.gd:166`).
5. Lire les repères `enseigne_*` avant de retirer les nœuds d'origine (`architecture.gd:143`).
6. Un maillage réuni pendant le jeu perd la simplification et le maillage d'ombre créés à l'import.

## Étape 3 : ombres

À décider après les deux premières mesures. Candidats : `produit_*`, `linge_*`, `interieur` et `panneau`, dont l'ombre se confond avec celle du mur. `cast_shadow` se règle par nœud, pas par surface : il faut d'abord les réunir dans un nœud à part.

## Critère de fin restant

- [ ] mesure par groupe de `97929a60` relue sur la version fusionnée ;
- [ ] `arbres_legers.gd` lancé et images acceptées ;
- [ ] arbres branchés, puis façades réunies ;
- [ ] mêmes places avant et après : triangles, appels de dessin, captures ;
- [ ] suite complète réussie.
