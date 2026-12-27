# Akwa Z0 — seuils et obstacles du parcours

Recensement statique des accès de la rue d'essai, demandé pour préparer les contrôles de seuil et de sortie. Le critère demande de distinguer ce qui est **vérifié en source** de ce qui reste **à tester en jeu** : ce document ne remplace pas une traversée réelle sous Godot.

## Repérage des nœuds

- Scène jouable : `prototypes/ville_3d/main.tscn`, racine `VilleVivante` (`Node3D`) avec `res://monde_interface.gd`, qui étend `world.gd`.
- Les autres `.tscn` du prototype (`galerie.tscn`, `interface/demo.tscn`) ne sont pas le parcours Akwa Z0.
- Le décor est construit au runtime : `world.gd` charge `city.gd`, ajoute l'enfant `city`, copie `configuration.data.architecture`, puis appelle `city.build()` (`world.gd:80-85`). Les enfants `city`, `architecture`, `pedestrians`, `residents` et `traffic` sont créés sans nom explicite ; les tests les repèrent par les propriétés `world.city`, `world.city.architecture`, `world.pedestrians`, `world.residents` et `world.traffic`, pas par un `NodePath` absolu stable.
- `city.build()` nomme explicitement le corps de collisions `CollisionsVille` (`city.gd:42-44`). C'est le nœud qui porte les `CollisionShape3D` du décor.
- Les modèles GLB détaillés sont posés sous `world.city.architecture` par `architecture.poser()` / `architecture.lot()` (`architecture.gd:125-159`). Leur nom de nœud dépend de l'instance GLB ; pour un test, chercher par modèle ou par `find_children`, pas par position dans l'arbre.
- Le protagoniste actif est `world.actor()` = `world.characters[world.player_index]` (`world.gd:225-226`). Les trois corps sont nommés d'après les noms par défaut `Maya`, `Idriss`, `Nadia` à la création (`player.gd:38-41`, `world.gd:106-114`) ; `identity` peut afficher un autre nom F2 sans changer le nom de nœud.
- Les repères de mission sont des données, pas des zones de déclenchement : `world.mission.lieux` et `world.mission.TARGETS`, avec marqueur visuel `world.marker` (`mission.gd:4-17`, `world.gd:211-223`, `world.gd:623-629`). L'interaction se fait par la distance et la touche `interact`, pas par un `Area3D` (`world.gd:242-247`, `world.gd:265-266`, `mission.gd:53-69`).

## Seuils vérifiés en source

| Seuil | Valeur / règle | Source |
|---|---|---|
| Sol et rue | Boîte de base collisionnée centrée en `y=-0.5`, hauteur 1 m : le dessus est à `y=0`. Chaussée, trottoirs, lignes et passages piétons sont dessinés sans collision propre. | `city.gd:149-190` |
| Bande piétonne libre | Commentaire de code : les trois lieux de mission gardent un accès public dans la bande `x=6` à `7.5`. Les marcheurs utilisent `WALK_X=6.35`, les personnes immobiles `STAND_X=7.55`. | `city.gd:254-256`, `residents/street_cast.gd:9-11` |
| Façades | `front=9.55` : les bâtiments commencent à `|x|=9.55`. En mode détaillé, la collision est une boîte `x≈9.55..19.65`, `y=0..16`, `z=centre±largeur/2`. En mode léger, la profondeur varie (`9 + rng 0..3`) mais la face rue reste à `|x|=9.55`. Hors ouvertures entre lots, listées plus bas. | `city.gd:274-283`, `city.gd:345-358` |
| Capsule joueur | Rayon 0.30 m, hauteur 1.76 m, `collision_layer=2`, `collision_mask=1`, `floor_snap_length=0.25`, `floor_max_angle=48°`. | `player.gd:41-51` |
| Interaction mission | Rayon par défaut 2.4 m, réglable F2 de 1.0 à 6.0 m. `E` appelle `action_use()` puis `mission.interact()` ; la distance est mesurée en XZ jusqu'à `mission.target_position()`. | `reglages/mission.gd:8`, `reglages/mission.gd:24`, `mission.gd:48-69`, `world.gd:242-247` |
| Bornes de l'îlot | Murs invisibles : `z=±89.6` sur 70 m de large, `x=±34.6` sur 180 m. Les routes sont présentées comme encore fermées. | `city.gd:183-190`, `README.md:30-32` |
| Murets de bout de rue | Collision à `z=±88`, épaisseur 0,4 m, hauteur 2,2 m, de `|x|=6.5` à `31.5` : sur cette largeur, on est arrêté à `|z|=87.8`. La borne `±89.6` ne s'atteint qu'entre les deux murets. | `city.gd:596-597` |
| Arrière des lots | Volumes du fond : `|x|≈25.75..32.25`, 11 m de long, tous les 24 m de `z=-72` à `72` (sauf `z=-24` à gauche). Palmiers : `(13.4,19)`, `(13,-27)`, `(-12,61.5)` et, à `z=±85`, `|x|=12.5`, `18.8`, `25.1`. | `city.gd:423,466-467,586-592,598-599` |
| Portail noir | `_gate(1.0,15.5)` : grille fermée en `x≈9.8`, `z≈11.6..19.4`, piliers en `z=11.2` et `19.8`, murets `x≈9.85..10.55` en `z≈5.95..10.85` et `z≈20.45..24.15`, mur de fond `x≈15.75..16.25`, `z≈10..21`. **La grille est fermée, mais une ouverture de 0,85 m reste au sud**, entre le muret et `AUDIO PHOTO`. | `city.gd:408-423`, `city.gd:256-257` |
| Véhicules | Voies à `x=±2.15`, recyclage aux extrémités `EDGE=82`, boîte collision `1.84×1.42×4.36` m. Ils sont sur la couche 1 et peuvent heurter le joueur comme le décor. | `traffic.gd:5`, `traffic.gd:22-34`, `traffic_vehicle.gd:114-123` |
| Piétons et habitants | Passants et résidents ont `collision_layer=0`, `collision_mask=1` : ils heurtent le décor mais ne font pas obstacle physique au joueur. Une bousculade en courant reste un incident social, pas une collision. | `pedestrians.gd:77-90`, `residents/street_cast.gd:128-139`, `residents/street_cast.gd:358-368` |
| Caméra | Le rayon caméra utilise le masque 1 (décor/couche 1) et recule de 0.22 m après un impact ; les personnages couche 2 ne masquent pas la caméra par ce test. | `world.gd:404-416` |

## Accès rue

**Vérifié en source**

- L'axe est une rue nord-sud ; la chaussée principale va de `z=-87` à `87` (`city.gd:152-153`), avec bandes visuelles d'extrémité en `z=±85` (`city.gd:183-184`). Trottoirs visuels jusque vers `|x|≈9.18`. Les détails de trottoir sont volontairement presque affleurants pour ne pas créer de marche bloquante (`city.gd:149-161`).
- Les passages piétons en `z=-47` et `z=64` sont des lignes blanches sans collision ni feux piétons dédiés (`city.gd:179-182`). La circulation freine devant les personnes par anticipation, pas par un passage réservé (`traffic.gd:74-97`, `traffic.gd:130-139`).
- Les extrémités `z=±85` ont des bandes routières visuelles ; les murs de collision sont un peu plus loin, à `z=±89.6`, avec aussi des murs latéraux à `x=±34.6` (`city.gd:183-190`).
- Le joueur peut viser les trois repères de mission sur les trottoirs : `tour=(-6.7,0,-30)`, `portail=(6.7,0,12)`, `boutique=(6.7,0,-18)` (`mission.gd:4-8`, `reglages/mission.gd:15-17`). Le marqueur `world.marker` n'apparaît que pour l'étape active du propriétaire (`world.gd:623-629`).

**Obstacles de la rue à surveiller en test**

- Bâtiments : face à `|x|=9.55`, boîte de collision décrite ci-dessus.
- Portail : grille fermée en face du repère `portail` ; contournable au sud d'après les dimensions, à confirmer en jeu.
- Mobilier : lampadaires à `x=±4.97` pour `z∈{-75,-53,-25,3.5,29,56,78}` ; arbres à `x=±8.5` pour `z∈{-69,-39,-2,26,68}` ; poteaux à `x=±5.05` pour `z∈{-33,48}` ; poubelles à `x=±8.6`, `z∈{-59.5,36}` ; bancs à `x=±8.3`, `z∈{-62,53}` (`city.gd:452-468`, `city.gd:470-485`, `city.gd:504-520`, `city.gd:523-563`, `city.gd:566-578`).
- Véhicules : obstacles dynamiques sur la chaussée, pas sur la bande piétonne.

## Passages entre les immeubles

**Vérifié en source** : emprises calculées avec `city.gd:256-268`, les mêmes en
décor détaillé et léger. Aucune collision ne ferme ces ouvertures. Le sol de
base continue jusqu'aux murs `x=±34.6` (`city.gd:152,189-190`).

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

## Accès commerce

**Vérifié en source**

- Le secteur `commerces` est défini par la position du joueur : `-28 ≤ z ≤ 27` (`city_conditions.gd:16-21`, `reglages/secteurs.gd:6-13`). Côté décor, `architecture.lot()` reçoit la zone `"commerces"` pour les lots dont le centre n'est ni `< -28` ni `> 27` (`city.gd:354-357`).
- Aucun intérieur, aucune porte et aucune zone `Area3D` de commerce n'a été trouvé dans la scène. Les vitrines, rideaux et enseignes du décor léger sont des `_box` sans collision propre ; la collision reste la boîte du bâtiment (`city.gd:317-342`, `docs/ARCHITECTURE_DOUALA.md:27`, `docs/ARCHITECTURE_DOUALA.md:45`).
- Le repère `boutique` de la mission est « Téléphonie » à `(6.7,0,-18)`, en face du lot droit `TÉLÉPHONIE` centré en `z=-18`, largeur 17 (`z≈-26.5..-9.5`) (`reglages/mission.gd:16-17`, `city.gd:256-262`).

**Nœud et obstacle de chaque lot** : une forme `CollisionShape3D` sans nom,
enfant de `world.city.get_node("CollisionsVille")`. En décor détaillé, le
réglage par défaut (`game_config.gd:35`), on la reconnaît à sa position et à
sa taille : centre `(14.6, 8, centre z)` à droite, `(-14.6, 8, centre z)` à
gauche, taille `(10.1, 16, largeur)` (`city.gd:358`). L'obstacle est cette
boîte pleine : aucune porte.

Lots du secteur commerces, par centre et emprise `z` (la face rue est à `|x|=9.55`) :

| Côté | Enseigne | Centre z | Emprise z | Remarque |
|---|---:|---:|---:|---|
| droit | TÉLÉPHONIE | -18 | -26.5 à -9.5 | repère `boutique` de la mission |
| droit | PAPETERIE | 1 | -6.5 à 8.5 | avant le portail, sans mission propre |
| gauche | BOULANGERIE | -10 | -18.5 à -1.5 | accès trottoir uniquement |
| gauche | PIÈCES ET SERVICES | 9 | 1.5 à 16.5 | accès trottoir uniquement |

**À tester en jeu**

- Approcher chaque façade depuis `|x|≈6..7.5` et vérifier qu'aucune entrée n'est proposée : seul le repère `boutique` peut être validé, et seulement à l'étape `boutique` de la mission.
- Tenter de traverser une vitrine ou une enseigne : elles ne doivent pas être des obstacles séparés ; le mur de la boîte de bâtiment doit bloquer.
- Vérifier le lot `TÉLÉPHONIE` avec la caméra proche : enseigne et vitrine tournées vers la rue, sans percer la façade.

## Accès bureaux / immeubles

**Vérifié en source**

- Le secteur `bureaux` est `z < -28` côté joueur (`city_conditions.gd:16-21`) ; côté lots, la zone est choisie par le centre du lot (`city.gd:356`). La première étape de la mission, `tour=(-6.7,0,-30)`, se trouve dans ce secteur, près de `TOUR BLEUE`.

Lots du secteur bureaux, par centre et emprise `z` :

| Côté | Enseigne | Centre z | Emprise z | Remarque |
|---|---|---:|---:|---|
| droit | IMMEUBLE K. | -75 | -81.5 à -68.5 | |
| droit | SNACK DU COIN | -56 | -64.5 à -47.5 | commerce d'après l'enseigne |
| droit | SERVICES | -37.5 | -44.5 à -30.5 | |
| gauche | PRESSING | -74 | -81 à -67 | commerce d'après l'enseigne |
| gauche | BUREAUX | -55 | -63.5 à -46.5 | |
| gauche | TOUR BLEUE | -30 | -38 à -22 | proche du repère `tour` |

**À tester en jeu**

- Longer les façades bureaux depuis le trottoir ; aucun accès n'est prévu hors passages entre lots.
- Vérifier que `tour` se valide depuis `(−6.7,0,−30)` sans entrer dans `TOUR BLEUE` ni dans la tour de bureaux en retrait.

## Accès logement / habitat

**Vérifié en source**

- Le secteur `cour` est affiché « Habitat » dans les réglages et défini par `z > 27` (`city_conditions.gd:16-21`, `reglages/secteurs.gd:6-13`). Les modèles `maison_*`, `villa_bonapriso`, `kiosque_tole`, clôtures et hangar existent dans le kit, mais le bâti d'Akwa ne les choisit pas : `city.gd` sélectionne des familles d'immeubles, une galerie de commerce et la tour, plus les arbres et palmiers (`city.gd:345-358`, `city.gd:426-449`, `city.gd:523-563`, `docs/ARCHITECTURE_DOUALA.md:20`).
- Les domiciles des habitants sont des données de simulation (`domicile`, `travail`, lieux abstraits), pas des nœuds de porte dans la scène (`residents/data/routines.json:19-25`, `residents/resident_sim.gd:115-127`). Les corps visibles se placent par `anchor()`/`_spot()` sur les bandes `WALK_X`/`STAND_X`, pas à l'intérieur des lots (`residents/street_cast.gd:93-111`).
- Comme pour les commerces, il n'y a pas d'intérieur de logement accessible ; la matière `interieur` des modèles ne sert qu'à éclairer certaines surfaces vitrées (`architecture.gd:59-71`, `architecture.gd:166-178`).

Lots du secteur habitat, par centre et emprise `z` :

| Côté | Enseigne | Centre z | Emprise z | Remarque |
|---|---:|---:|---:|---|
| droit | AUDIO PHOTO | 30 | 25 à 35 | enseigne commerciale, secteur habitat par `z` |
| droit | ATELIER BÉA | 43 | 37 à 49 | idem |
| droit | LIBRAIRIE | 60 | 52.5 à 67.5 | idem |
| droit | CAFÉ | 76 | 70 à 82 | proche de la borne `z=82` des véhicules |
| gauche | CHEZ LOUISE | 30 | 21.5 à 38.5 | idem |
| gauche | OPTICIEN | 50 | 41.5 à 58.5 | idem |
| gauche | ALIMENTATION | 70 | 63 à 77 | idem |

**À tester en jeu**

- Longer les façades habitat sans entrer : l'accès attendu est le trottoir, pas une porte.
- Vérifier qu'aucun PNJ ne reste collé dans une boîte de bâtiment : les marcheurs doivent rejoindre `WALK_X≈6.35` ou `STAND_X≈7.55`, et le contournement d'obstacle est le repli `bloque` de `street_cast.gd:314-323`.
- Contrôler le cas limite `CAFÉ`/`ALIMENTATION` vers `z≈76..82` : la rue se termine vers `z≈85..89`, les véhicules recyclent à `EDGE=82`, les murs de collision sont à `z=±89.6`.

## Autres seuils du parcours

**Vérifié en source**

- `tour=(-6.7,0,-30)` : repère côté gauche, près du lot `TOUR BLEUE` (`z≈-38..-22`) et de la tour de bureaux en retrait (`_tower(-1,-30)`, collision `x≈-32.5..-19.5`, `z≈-36.75..-23.25`, hauteur 25 m) (`city.gd:264-271`, `city.gd:426-449`).
- `portail=(6.7,0,12)` : repère côté droit dans l'intervalle entre `PAPETERIE` (fin `z=8.5`) et `AUDIO PHOTO` (début `z=25`), devant la grille `_gate` (`city.gd:256-263`, `city.gd:408-423`).
- Secteur `bureaux` : `z < -28` côté joueur ; côté lots, la zone est choisie par le centre du lot (`city.gd:356`, `city_conditions.gd:16-21`). Le lot `TOUR BLEUE` centré à `z=-30` est donc classé bureaux bien que son emprise dépasse vers `z=-22`.
- La caméra peut être arrêtée par les collisions de décor, mais pas traverser un mur : le test existant vérifie déjà qu'un joueur lancé vers une façade reste sous `x<10.5` et `y<1` (`verify.gd:85-92`).

**À tester en jeu**

- Faire le parcours `tour → portail → boutique` à pied, sans téléportation, en notant si un meuble, un véhicule ou une façade oblige à un détour.
- Vérifier que le repère `portail` se valide sans franchir la grille : l'interaction est à distance, pas un passage.
- Vérifier que l'aide « E Examiner » disparaît hors du rayon ou quand le repère
  est derrière la caméra (`monde_interface.gd:151-155`), et que `rayon` F2
  change bien le seuil.

## Ce qui n'est pas un obstacle vérifié

- Vitrines, rideaux, enseignes, balcons, climatisations, poutres d'auvent : dessinés sans collision dédiée dans le décor léger ; en mode détaillé, seule la boîte de bâtiment compte (`city.gd:317-342`, `city.gd:361-392`, `docs/ARCHITECTURE_DOUALA.md:27`).
- Trottoir, bitume, caniveaux, passages piétons, flaques : pas de collision propre ; la flaque ne change pas les collisions (`city.gd:193-201`, `city.gd:227-240`).
- Passants, résidents, silhouettes de véhicules détaillés : les corps socialux sont couche 0 ; les véhicules gardent leur boîte de collision couche 1 même quand le modèle détaillé est affiché (`pedestrians.gd:87-90`, `residents/street_cast.gd:134`, `traffic_vehicle.gd:114-123`, `traffic_vehicle.gd:233-242`).
- Marqueur de mission, étiquettes `Label3D`, lumières : aucun impact sur la physique.

## À tester en jeu — checklist de reprise

1. `godot --headless --path prototypes/ville_3d --script verify.gd -- --verify` : contrôle existant de mission et d'une façade (`verify.gd:96-117`, `verify.gd:85-92`). Non lancé dans ce passage.
2. À pied depuis le départ `(6.5,0.12,0)` : traverser vers `tour`, à gauche,
   puis retraverser vers `portail` et `boutique`, à droite. Noter les
   véhicules rencontrés, tout blocage et tout détour.
3. Depuis chaque côté, tenter de traverser les façades commerce et habitat ; attendu : arrêt à `|x|≈9.55` devant un immeuble, pas d'entrée. Cet arrêt ne vaut que devant un immeuble : un passage entre lots reste franchissable.
4. Devant `portail`, vérifier que la grille est fermée, que `E` valide le repère depuis le trottoir et, si possible, si l'ouverture sud de 0,85 m permet d'atteindre la cour.
5. Longer les passages `z=-47` et `z=64` pendant qu'un véhicule approche : vérifier l'arrêt anticipé et l'absence de feu piéton.
6. Tester le mobilier listé ci-dessus un par un, les passages entre immeubles du tableau dédié, puis les bornes `z=±89.6` / `x=±34.6` et les murets `z=±88`.
7. Comparer décor léger et détaillé (F2 « Bâtiments et arbres détaillés », effet au prochain lancement, `config_editor.gd:570-576`) : la face rue doit rester `|x|=9.55`, la profondeur de collision peut changer.
8. Vérifier qu'aucun « logement » ne propose d'entrée : les modèles `maison_*` ne sont pas posés dans Akwa Z0.

## Limites de ce recensement

- Lecture statique uniquement : aucun lancement Godot ni parcours réel n'a été fait ici.
- Les nœuds créés sans nom (`city`, `architecture`, `pedestrians`, `residents`, `traffic`) n'ont pas de `NodePath` absolu garanti ; le document donne les propriétés utilisées par les tests.
- Les GLB n'ont pas été décompilés : les dimensions exactes des portes ou seuils *visuels* à l'intérieur des modèles ne sont pas connues. La source garantit seulement que les collisions sont les boîtes de `city.gd`.
- Les tâches à venir (intérieurs T-128, tests T-166/T-167) peuvent ajouter des seuils réels ; ce document décrit la branche courante.
