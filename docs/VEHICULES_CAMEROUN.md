# Véhicules fidèles à ceux qui roulent à Douala (T-200)

Règle de Merveil (27 décembre 2026) : s'inspirer des vrais véhicules sans les recopier exactement. Aucun logo, aucun nom de marque.

Les sections « Fait » et les huit vues dans Akwa décrivent la PR 59 au commit `bfedfbf`. La branche de contrôle ne contient pas toute son intégration au jeu.

## Sept véhicules détaillés à caméra fixe

Le 29 décembre 2026, `python tools/vehicules/comparer.py --complete --rendu`
a produit les deux captures suivantes avec Godot 4.8 Compatibility sur Intel Iris Xe.

| Flotte | Appels visibles | Triangles visibles |
|---|---:|---:|
| [Base ece8d4b](visuels/vehicules-cameroun/sept-base.jpg) | 594 | 1 421 774 |
| [Assemblage des trois révisions](visuels/vehicules-cameroun/sept-assemblage.jpg) | 592 | 989 659 |
| Écart | −2 | −432 115 |

De gauche à droite, les quatre voitures de la comparaison ci-dessous
(`bfedfbf`), les 125 taxi et route (`7fac51b`) et le minibus (`94a6769`).
La base emploie trois berlines après le taxi, deux exemplaires de la moto-taxi
puis un camion. Les quatre voitures économisent 172 231 triangles et les
deux motos en ajoutent 21 800. Le passage du camion au minibus explique
281 684 triangles de moins à lui seul. Ces deux véhicules ont des usages
différents et le minibus nu compte seulement 2 576 triangles sans conducteur.
Ce bilan ne prédit donc pas le coût de la circulation en ville.

Les centres sont espacés de 3,2 m sur X. Caméra en (4, 9, 20) vers
(0, 0,8, 0), champ vertical 42°, 1 600 × 900, 60 Hz fixes, sans ombres.
Le banc charge directement les GLB détaillés sans occupants ajoutés.
Les cinq relevés des images 11 à 15 sont identiques pour chaque flotte.
Le banc rejette tout écart entre primitives visibles et triangles comptés
par Python. Sans `--rendu`, seul le comptage des GLB est exécuté.

### Contrôle du minibus après séparation de la bande de peinture

Le 30 décembre 2026, `python tools/vehicules/comparer.py --car-local --rendu`
a repris le protocole à sept véhicules avec le seul minibus remplacé dans
l’assemblage. Le fichier `car.glb` du dossier de travail à la révision
`57a9bd1` a pour SHA-256
`981699f7ada0993bdbcd7349081f36ba36d3ab61ca262856432105cd65f2f541`.

| Godot 4.8 Compatibility, cinq images stables | Appels visibles | Triangles visibles |
|---|---:|---:|
| [Base rejouée](visuels/vehicules-cameroun/sept-base-car-local.jpg) | 594 | 1 421 774 |
| [Assemblage avec le minibus local](visuels/vehicules-cameroun/sept-assemblage-car-local.jpg) | 592 | 989 659 |

Le JPEG de base est identique octet par octet à celui du 29 décembre.
L’image de l’assemblage change, mais les deux compteurs restent identiques
à ceux du 29. Ce contrôle porte sur les GLB nus. Le banc du minibus en
circulation vérifie séparément la peinture et les plaques dynamiques.

## Mesure isolée des quatre voitures détaillées

| Révision | Appels de dessin visibles | Triangles visibles |
|---|---:|---:|
| [Base ece8d4b](visuels/vehicules-cameroun/flotte-ece8d4b.jpg) | 438 | 1 003 382 |
| [PR 59 bfedfbf](visuels/vehicules-cameroun/flotte-bfedfbf.jpg) | 445 | 831 151 |
| Variation | +7 (+1,6 %) | −172 231 (−17,2 %) |

De gauche à droite, taxi, berline, citadine et monospace. Sur la base, deux berlines supplémentaires remplacent les deux derniers modèles. La berline témoin reste à 250 066 triangles. Le gain de géométrie s’accompagne de sept appels supplémentaires. Ces chiffres ne permettent pas de conclure sur la fluidité en ville.

Depuis la racine, avec les deux révisions disponibles localement et GODOT défini, lancer `python tools/vehicules/comparer.py --rendu`. Sans option, Python compte seulement les triangles par instance dans la scène active des GLB.

Godot 4.8 stable, Compatibility OpenGL 3.3, Intel Iris Xe, 1 600 × 900, pas fixe 60 Hz. Scène statique, caméra (7, 6, 12) vers (0, 0,8, 0), champ vertical 42°, sans ombres. Les compteurs visibles du viewport sont identiques sur les images 11 à 15 et les primitives concordent avec le comptage Python. Capture à la dernière image. Chargement direct des GLB sans ville, conducteur, habillage dynamique ni changement de niveau de détail.

## Six modèles de près et de loin

Captures Godot 4.8 de la révision locale `7fac51b` (T-219), qui contient aussi les voitures de T-200. Chaque lien ouvre le JPEG original de 1 600 × 900.

| Modèle | GLB détaillé, avant à 6 m | Maillage éloigné, arrière à 25 m |
|---|---|---|
| berline | [Avant](visuels/vehicules-cameroun/controle-berline-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-berline-loin.jpg) |
| taxi | [Avant](visuels/vehicules-cameroun/controle-taxi-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-taxi-loin.jpg) |
| citadine | [Avant](visuels/vehicules-cameroun/controle-citadine-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-citadine-loin.jpg) |
| monospace | [Avant](visuels/vehicules-cameroun/controle-monospace-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-monospace-loin.jpg) |
| moto_route_125 | [Avant](visuels/vehicules-cameroun/controle-moto_route_125-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-moto_route_125-loin.jpg) |
| moto_taxi_125 | [Avant](visuels/vehicules-cameroun/controle-moto_taxi_125-pres.jpg) | [Arrière](visuels/vehicules-cameroun/controle-moto_taxi_125-loin.jpg) |

Pour reproduire ces vues depuis la racine, lancer `python tools/vehicules/familles.py` avec Python 3.12, GODOT et la révision en local. Le script extrait les ressources dans un projet temporaire, vérifie le GDScript et charge directement les GLB et les figures .res en mode Compatibility. Le champ de vision se resserre à 25 m pour examiner les détails.

Les six modèles possèdent les matières de plaque et de feux de près et les attributs de peinture, plaque, stop et phare de loin. Les deux motos n’ont aucune forme de déformation.

Avec `python tools/vehicules/familles.py --verifier`, les captures restent temporaires. Après les vues fixes, le banc exécute le vrai `figure_vehicule.gd` de `7fac51b` sur un support de test qui avance de 25 cm par étape. La caméra s’éloigne de 6 à 25 m puis revient. À 12,5 m, la carrosserie doit conserver le niveau de détail précédent selon le sens du trajet. À 21,5 m, le même contrôle porte sur les occupants des voitures. Les motos gardent leurs occupants détaillés. À 17 m, une voiture déclarée ouverte doit rester détaillée puis repasser en figure à la fermeture.

Les 62 étapes ont réussi sous Godot 4.8 (11 par voiture, 9 par moto). Le banc vérifie aussi la position de la figure, celle des doublures assises, la texture de plaque et les valeurs des feux. Il simule l’état des portes et utilise des poses fixes. La conduite, les collisions et les animations en circulation restent à tester sur la branche intégrée.

À 6 et 25 m, le banc éteint les phares puis les stops dans leurs vues respectives. Il efface aussi les caractères sur fond orange (arrière seul pour les motos) et masque chaque occupant séparément de trois quarts côté conducteur. Sous Godot 4.8 Compatibility, les 24 extinctions, 20 effacements et 14 masquages ont tous changé les pixels. Chaque vue a retrouvé son rendu initial après restauration. Ces essais sur scène fixe avec poses et plaque de test ne mesurent ni la lisibilité à taille réelle ni la commande des feux en circulation.

Le banc vérifie aussi les rayures des six modèles, y compris les motos 125. À 6 m, il superpose le shader de peinture endommagée de `7fac51b` aux pièces peintes du GLB placé à l’origine. À 25 m, il active les dégâts du matériau de la figure. Le banc active chaque zone seule au maximum, sans déformation. Il regarde l’avant de trois quarts, l’arrière de face et les flancs de profil. Sous Godot 4.8 Compatibility, les quatre voitures changent dans les 32 vues et retrouvent exactement leurs pixels après réparation.

Sur les motos, les shaders de cette révision utilisent les demi-dimensions de collision (0,42 × 1,02 m). Seules 6 vues sur 16 changent. Les deux flancs des deux motos et l’avant de la moto-taxi restent inchangés aux deux distances. Le banc signale chaque absence et exige au moins une zone visible par moto et par distance avec ces dimensions. À caméra identique, avec des demi-dimensions expérimentales de peinture de 0,16 × 0,52 m, il exige et obtient 16 changements sur 16 puis 16 restaurations exactes. Le banc contrôle ensuite la position sur les deux motos à 6 et 25 m. Il regarde de profil pour séparer avant et arrière, puis de face pour séparer les flancs. Pour chaque impact isolé, il projette la direction attendue à l’écran et compte les pixels modifiés de chaque côté de la ligne médiane. Les 16 cas présentent au moins un pixel modifié et aucun du côté opposé. Sur la moto-taxi, la rayure avant ne change que cinq pixels de profil à chaque distance en 1 600 × 900, avec cadrage ajusté. Ce contrôle ne garantit donc ni une localisation précise sur la pièce ni une bonne lisibilité en circulation.

Pour la moto-taxi, le banc compare aussi deux demi-longueurs de peinture à demi-largeur constante (0,16 m). Il exige davantage de pixels modifiés à l’avant, sans diminution sur chacune des trois autres zones et sans débordement du côté opposé.

| Distance | Demi-longueur | Avant | Arrière | Droite | Gauche |
|---|---|---:|---:|---:|---:|
| 6 m | 0,52 m | 5 | 980 | 15 | 15 |
| 6 m | 0,36 m | 141 | 1 026 | 15 | 15 |
| 25 m | 0,52 m | 5 | 970 | 29 | 27 |
| 25 m | 0,36 m | 131 | 1 038 | 29 | 27 |

Conserver 0,52 m pour la moto de route dans le banc. Lors de l’essai à 0,36 m, le flanc droit est passé de 233 à 109 pixels à 6 m et de 239 à 118 à 25 m. Ces comptages mesurent la surface touchée à cadrage ajusté. Ils ne mesurent pas le contraste.

Les demi-dimensions de peinture restent expérimentales. Sur la branche intégrée, harmoniser le paramètre `demi` dans `vehicule_realiste.gd` et `vehicules_loin/figure_vehicule.gd` sans réduire la collision.

Pendant les 62 étapes du trajet, le banc vérifie séparément les quatre niveaux transmis à la figure par `Figure.degats`, y compris lors des deux chocs simulés et de la réparation des motos.

Pour tester sans remplacer les douze JPEG, lancer `python tools/vehicules/familles.py --verifier`. Sur les quatre voitures, le banc active séparément chaque déformation (avant, arrière, gauche, droite) à 6 m puis à 25 m. À caméra fixe pour chaque cas, il compare les pixels bruts après trois images de stabilisation par état. Les 32 essais sous Godot 4.8 Compatibility sur Intel Iris Xe ont donné une image différente au poids 1 puis une image identique à l’original au poids 0. Ce contrôle détecte une forme sans effet à l’écran. Il ne vérifie ni la localisation exacte de la déformation ni son déclenchement lors d’une collision.

Le banc applique la plaque fictive VV 0200 et allume les feux. Il utilise les poses fixes du conducteur et du client de la moto-taxi aux deux distances. Les vues ne permettent donc pas de juger les animations, le contact des mains avec le guidon, le passage automatique entre modèles ni le comportement en circulation. Le chargement direct de l’atlas PNG est réservé à cet outil local.

Pendant le trajet, le banc coupe successivement les feux stop puis les phares et active les feux de détresse sur les six figures. Sur les quatre voitures, il injecte des dégâts à 12,5 m puis à 25 m et les efface au retour à 6 m. À chaque étape, il compare les quatre déformations et les paramètres de rayures et de bris de verre aux niveaux demandés. Le seuil de test de 0,5 permet de vérifier le cas exact d’égalité. Les niveaux latéraux distincts permettent de détecter une inversion. Ces vérifications portent sur l’état de la figure éloignée, y compris quand elle ne porte que l’ombre. Elles ne déclenchent pas de collision physique.

## Fait : le taxi

![Taxi, avant](visuels/vehicules-cameroun/taxi-akwa-avant.jpg)
![Taxi, arrière](visuels/vehicules-cameroun/taxi-akwa-arriere.jpg)
![Taxi, hayon ouvert](visuels/vehicules-cameroun/taxi-akwa-hayon.jpg)

Captures réelles de Godot 4.8, mode Compatibility, exposition réduite à 0,45, caméra placée pour la photo.

- Voiture à hayon incliné des années 1990, forme vue sur plusieurs photos de taxis au Cameroun : pare-chocs noirs, étoiles blanches, pastille ronde numérotée, jantes en tôle, baguettes fines, petite enseigne.
- Plaques orange à caractères noirs pour tous les véhicules (`FOND_PLAQUE` et `plaque_caracteres.png`). Texte « VV » toujours fictif.
- 181 058 triangles de près au lieu de 253 184 (28 % de moins), en 121 pièces au lieu de 117 ; 57 276 en version éloignée, en une pièce.
- Mêmes noms de pièces : dégâts, vitres, portes, feux et conducteur gardés.

Contrôles : tous ceux de `scripts/verifier-ville.sh`, lancés un par un, sans échec. **Fluidité non mesurée**, faute de carte graphique.

## Fait : la petite voiture de ville

![Petite voiture, avant](visuels/vehicules-cameroun/citadine-akwa-avant.jpg)
![Petite voiture, arrière](visuels/vehicules-cameroun/citadine-akwa-arriere.jpg)

Même façon de photographier ; la voiture est posée dans la rue pour l'image.

- Genre `citadine` dans `gabarits.gd` : environ 3,5 m, cinq portes, hayon droit, peinture au choix. 194 842 triangles de près, 55 442 en version éloignée.
- Elle apparaît dans F2, « Véhicules et circulation », champ « Genre de véhicule ». **Elle ne roule pas encore d'elle-même** : la flotte de départ est dans `reglages/vehicules.gd`, tenu par la PR 9.
- Pas encore de bruit de moteur (demandé au fil des sons), ni de place dans la galerie.
- Contrôles concernés réussis (dix scripts, dont `test_vehicules_loin` et `test_realisme`).

À ajouter dans `VEHICULES` de `reglages_visuels.gd` après la fusion de la PR 38 : `"citadine":"Petite voiture de ville",`

## Fait : le monospace familial

![Monospace, avant](visuels/vehicules-cameroun/monospace-akwa-avant.jpg)
![Monospace, arrière](visuels/vehicules-cameroun/monospace-akwa-arriere.jpg)
![Monospace, hayon ouvert](visuels/vehicules-cameroun/monospace-akwa-hayon.jpg)

- Genre `monospace` dans `gabarits.gd` : environ 4,25 m, pare-brise couché, longue vitre arrière, feux hauts, barres de toit. Silhouette de la même famille que les petits monospaces japonais vus dans les annonces, dessin original.
- 205 185 triangles de près en 109 pièces, 65 479 en version éloignée, en une pièce.
- Même situation que la petite voiture : dans F2, pas encore dans la flotte de départ ni dans la galerie. Deux rangées de sièges seulement.
- Tous les contrôles de `scripts/verifier-ville.sh` sur `ville_3d`, Akwa et les outils réussis, avec les trois modèles en place. Banc de rendu, non modifié, pas relancé.

À ajouter dans `VEHICULES` après la fusion de la PR 38 : `"monospace":"Monospace familial",`

## Fait : le caractère de chaque modèle

Page F2 « Caractère des modèles » (`reglages/modeles_vehicules.gd`) : vitesse, accélération, freinage, stabilité et solidité de chaque modèle, en pourcentage de la fiche du véhicule. Un changement agit sur les véhicules qui roulent, sans les replacer.

| Modèle | Vitesse | Accélération | Freinage | Stabilité | Solidité |
|---|---|---|---|---|---|
| Petite voiture de ville | 92 | 95 | 105 | 90 | 80 |
| Monospace familial | 97 | 85 | 95 | 85 | 115 |
| Tous les autres | 100 | 100 | 100 | 100 | 100 |

- Les autres modèles gardent exactement leur comportement d'avant ; le 4x4, le camion, la moto-taxi et le vélo diffèrent déjà par leur fiche. Ces écarts sont des choix de jeu, pas des mesures.
- Stabilité : un modèle peu stable ralentit davantage sous la pluie et s'écarte plus lentement d'un obstacle. La carrosserie ne penche pas encore dans les écarts.
- Une ligne dans `world.gd` transmet la page à `traffic.gd`. Contrôles dans `test_traffic.gd` et `test_atelier.gd`.

## Refaire un modèle

Depuis `tools/vehicules` (`pip install bpy scipy shapely pillow`, dossiers `/tmp/work/tex` et `/tmp/work/glb` créés) :

```
python3 voiture.py taxi
python3 alleger.py /tmp/work/glb/taxi.glb ../../prototypes/ville_3d/modeles/vehicules/taxi.glb
```

Pour la petite voiture et le monospace : `voiture.py citadine` ou `monospace`, puis `alleger.py ... --teintable`. Le `.import` d'un nouveau modèle doit reprendre `embedded_image_handling=2` et `texture_map_mode=0`.

Puis réimporter le projet et lancer `vehicules_loin/assembler.gd -- taxi` (ou `citadine`, `monospace`). `capture.gd` refait les captures.
`voiture.py`, `cad.py`, `gltfx.py` et `alleger.py` partent de copies de `tools/modeles`.

## Sources observées, jamais copiées dans le dépôt

- Photos de Wikimedia Commons, catégories « Taxis in Cameroon », « Motorcycles in Cameroon », « Transport in Douala ».
- Annonces CoinAfrique et Bazarafrique. Voitures fréquentes : Corolla (plusieurs générations), Yaris, Yaris Verso, Corolla Verso, Avensis, RAV4, Vitz ; plus chères : Prado, Land Cruiser, Highlander. Motos : Nanfang, Haojue, TVS, Senke, Sanili, Lifan, Bajaj Boxer.
- « 5T » et « Family », cités à la voix par Merveil, n'ont pas été retrouvés dans ces annonces.
- Modèles 3D libres : `kayquer/rally-cars-low-poly-3d-models` (89 voitures, CC0) écarté, style de console 64 bits trop simple.

## Droit : ce qui reste incertain

Dans l'affaire Ferrari contre Take-Two (GTA 4), la justice française n'a pas retenu la contrefaçon, car la voiture du jeu avait une physionomie propre. La Cour de cassation (8 avril 2014) a en revanche censuré le rejet des demandes de concurrence déloyale, d'après le résumé public du Monde du Droit. Une ressemblance trop forte reste donc un risque, même sans logo. Aucun juriste n'a relu ce point.

## Car en cours de conception

Premier essai original de minibus à toit haut, sans marque. Longueur de caisse de 5,43 m et empattement de 3,24 m. Les proportions sont des choix de dessin provisoires. Aucune photo individuelle datée et licenciée ne les valide encore.

| Variante | Triangles du GLB seul | Triangles visibles avec conducteur | Appels avec conducteur |
| --- | ---: | ---: | ---: |
| [Car détaillé](visuels/vehicules-cameroun/car.jpg) | 2 576 | 54 136 | 25 |
| [Car éloigné](visuels/vehicules-cameroun/car_loin.jpg) | 956 | 956 | 16 |

Depuis la racine, lancer `python tools/vehicules/car.py` avec GODOT défini. Le script régénère les deux GLB et les deux JPEG dans un projet temporaire. Godot 4.8 Compatibility importe les modèles et utilise `vehicule_realiste.gd` pour installer le conducteur animé de près et une silhouette générique fixe de loin. Le banc relève les compteurs visibles après cinq images à 1 600 × 900, à cadrage identique. Le prototype fixe de `829327d` comptait 2 044 et 680 triangles avec un seul appel chacun, sans conducteur. La comparaison avec ce prototype inclut donc un changement de contenu.

L’avant pointe vers +Z. Le banc vérifie la rotation d’une roue arrière, les textures des deux plaques et l’allumage des phares et des feux stop. Après chaque capture, il applique 90 % de dégâts sur les quatre côtés, contrôle les déformations de caisse et les matériaux des six vitrages, puis vérifie l’extinction des feux. Les deux variantes restent hors circulation. À cadrage identique, la vue éloignée passe de 52 364 triangles et 25 appels (3155aa5) à 956 triangles et 16 appels. Aux 804 triangles du véhicule s’ajoutent les 152 de la silhouette, masquée avant installation. Le banc contrôle sa visibilité et impose un plafond de 1 000 triangles et 16 appels. Le banc effectue ensuite un aller-retour sur un seul minibus via `vehicules_loin/minibus.gd`. Il relève 956 triangles après éloignement et 54 136 au retour. Les deux modèles restent en mémoire. Seul le modèle actif est visible et traité. Appeler les méthodes du véhicule sur `actif`. Le test compare les pixels de la plaque avant, la rotation et le braquage, les niveaux de dégâts, une vitre latérale brisée et les intensités des feux dans les deux sens. Le conducteur détaillé reste installé pendant que sa silhouette prend le relais. Le test se déroule hors circulation.

Après installation, le minibus mesure à chaque image la distance entre son origine et la caméra active du viewport en coordonnées mondiales. Il passe au modèle éloigné au-delà de 13 m et revient au modèle proche à 12 m ou moins, ou en l’absence de caméra. Ces seuils reprennent ceux de la carrosserie de `figure_vehicule.gd` dans `7fac51b`. La silhouette du conducteur suit la caisse du minibus.

Le banc déplace le minibus en (3, 0, −4) et place la caméra successivement à 6, 12,5, 13 et 13,01 m à l’aller, puis à 25, 13, 12,5 et 12 m au retour. À 12,5 et 13 m, le modèle attendu dépend du sens du trajet. Les deux JPEG du tableau restent des vues à cadrage identique des variantes séparées. Le gabarit actuel de 4,36 m dans `traffic_vehicle.gd` est trop court pour cette caisse de 5,43 m.

### Visibilité des équipements du minibus

Comparer les vues arrière du [modèle détaillé](visuels/vehicules-cameroun/car_arriere.jpg) et du [modèle éloigné](visuels/vehicules-cameroun/car_loin_arriere.jpg). Le banc place séparément les deux modèles devant la même caméra en (3, 2,4, −9), feux stop allumés.

Pour chaque variante, le banc fige le conducteur et compare les pixels avant compression JPEG. À l’avant, il éteint les phares, puis les rétablit et efface temporairement le texte de la plaque. Il masque aussi le conducteur seul. À l’arrière, il relâche le frein en gardant les feux de nuit, puis teste l’inscription arrière. Chaque intervention doit modifier l’image et chaque vue restaurée doit retrouver exactement ses pixels initiaux. Ce contrôle détecte une absence d’effet visible sans garantir la lisibilité des caractères en circulation.

### Dégâts visibles du minibus

Depuis la racine, `python tools/vehicules/car.py --verifier` reconstruit les deux modèles dans un projet temporaire sans remplacer les GLB ni les JPEG du dépôt. Le banc place la caméra face à chaque côté, à 10 m horizontalement, pour les deux niveaux de détail. Il compare les pixels après trois images de stabilisation.

Sous Godot 4.8 Compatibility sur Intel Iris Xe, les huit déformations à 80 % du seuil de bris ont changé l’image. À 90 % de dégâts, retirer séparément le matériau brisé de chacune des six vitres a changé les pixels dans les douze cas. Les huit remises à zéro ont reproduit exactement la vue intacte. Ce test contrôle le rendu sur véhicule immobile. Il reste à vérifier le déclenchement des dégâts en circulation.

### Feux et roues en mouvement

Avec le mode `--verifier` de `tools/vehicules/car.py`, le minibus parcourt 10 m puis recule de 10 m devant une caméra fixe en position. Le banc contrôle les quatre roues et les intensités des phares et des feux stop tous les 50 cm. Le frein et les feux de nuit restent commandés pendant tout le trajet. Un choc avant et arrière à 12 m éteint les feux avant le passage au modèle éloigné. Une réparation à 17 m les rallume avant le retour au modèle détaillé. Les 41 positions ont réussi sous Godot 4.8 Compatibility. Le déplacement et le braquage sont imposés séparément, sans simulation de collision.

## Rayures des 125 sans zoom

Avec `python tools/vehicules/familles.py --verifier`, lire les lignes `CHAMP70`. Le banc reprend les 70° de `world.gd` dans `7fac51b`, avec les demi-longueurs expérimentales de 0,52 m sur la moto de route et 0,36 m sur la moto-taxi. Chaque case donne le nombre de pixels modifiés puis le nombre dont au moins un canal RVB varie de 16 niveaux ou plus sur 255. Ce seuil descriptif ne prédit pas la perception du joueur.

| Modèle et distance | Avant | Arrière | Droite | Gauche |
| --- | ---: | ---: | ---: | ---: |
| Route à 6 m | 145 / 93 | 152 / 128 | 23 / 14 | 23 / 12 |
| Route à 25 m | 9 / 8 | 10 / 9 | 2 / 1 | 2 / 1 |
| Taxi à 6 m | 14 / 7 | 92 / 77 | 2 / 2 | 2 / 2 |
| Taxi à 25 m | 0 / 0 | 5 / 5 | 0 / 0 | 0 / 0 |

Godot 4.8 Compatibility, 1 600 × 900, motos immobiles. À champ fixe le test impose la restauration exacte et rejette tout pixel du mauvais côté. Il consigne les absences sans faire échouer le banc. À 25 m, seule la rayure arrière de la moto-taxi modifie l’image dans ces vues. Vérifier la couverture de peinture du modèle éloigné avant de reprendre ces dimensions en jeu.

### Essai sur la peinture de la moto-taxi

Dans le même banc, les lignes `ESSAI` précèdent la deuxième série de chaque distance. Le témoin utilise des demi-dimensions de 0,16 × 0,36 m. Avec 0,10 × 0,26 m seules, les trois absences persistent à 25 m. Ajouter un minimum de tôle apparente proportionnel à la force locale (coefficient 0,45) rétablit l’avant, mais laisse les deux côtés à zéro. Les extensions latérales jusqu’à 65 cm puis 1,10 m du centre n’ont rien changé et ont été retirées.

| Essai à 70° | Avant | Arrière | Droite | Gauche |
| --- | ---: | ---: | ---: | ---: |
| Taxi à 6 m | 31 / 15 | 93 / 78 | 2 / 2 | 3 / 3 |
| Taxi à 25 m | 14 / 2 | 16 / 5 | 0 / 0 | 0 / 0 |

À 25 m de face, passer la peinture du noir au blanc ne modifie aucun pixel (`PEINTURE_FACE`). Cette vue ne permet donc pas de juger les rayures latérales. Le banc exige une différence pour les flancs si la peinture apparaît et pour les autres impacts dans tous les cas. Il rejette toute baisse du nombre de pixels modifiés par rapport au témoin. Les dimensions et le shader modifié restent dans le projet temporaire extrait de `7fac51b`.

Les vues de trois quarts à 25 m et 70° montrent une différence sur les quatre flancs observés. Chaque ligne OBLIQUE compare une rayure isolée à la peinture intacte, puis le banc exige une restauration exacte. Il exige au moins un pixel modifié par vue pour la variante. Le second nombre donne les pixels dont au moins un canal RVB varie de 16 niveaux ou plus.

| Vue | Témoin | Variante |
| --- | ---: | ---: |
| Avant droit | 1 / 0 | 16 / 6 |
| Avant gauche | 0 / 0 | 16 / 3 |
| Arrière droit | 0 / 0 | 5 / 2 |
| Arrière gauche | 0 / 0 | 5 / 3 |

À l’arrière, seuls deux à trois pixels franchissent le seuil de contraste. Vérifier la lisibilité en mouvement et la transition entre les deux modèles avant intégration.

## Reste à faire

1. Taxi : la rouille et les éraflures se voient peu en plein soleil.
2. Fusionner la PR après la 48.
3. Mettre la petite voiture et le monospace dans la flotte de départ après la PR 9. Contrôler la berline et intégrer le car après validation de sa silhouette. Reprendre les deux motos 125 de T-219 (PR 62, voir `docs/MOTOS_DOUALA.md` à la révision `7fac51b`). Vérifier chaque famille en circulation de près et de loin, plaques, occupants, dégâts et feux compris. Le taxi éloigné de la base manque dans la copie locale.
   Pour chaque silhouette, retrouver auprès des auteurs les clichés réellement consultés, leur URL individuelle, auteur, date et licence. Les catégories et annonces ci-dessus et celles de T-219 ne suffisent pas.
4. Bruit de moteur propre à chaque modèle, avec le fil des sons (PR 51).

## Freinage en circulation

Depuis la racine, lancer `python tools/vehicules/circulation.py` avec GODOT défini.
Le banc reprend les deux premières fiches F2 par défaut et avance de 30 pas
à 60 Hz sur route dégagée. Il vérifie la présence des conducteurs et la rotation
des roues, puis commande le freinage et alterne nuit, jour et nuit. Les stops
doivent rester à 2,2. Deux impacts arrière en vue simplifiée éteignent les feux
endommagés. Au retour en vue détaillée, la réparation rétablit les stops et le
relâchement du frein ramène les feux de position à 0,6. La plaque simplifiée
est contrôlée par son texte et sa couche de rendu. Ce test sans affichage
ne mesure ni la lisibilité à distance ni le coût du rendu.

Avec `python tools/vehicules/circulation.py --pr59`, le banc extrait les quatre
GLB de `bfedfbf` depuis Git hors ligne dans un projet temporaire. Il utilise
les scripts locaux et les quatre premières fiches F2. Il appelle directement
`habiller` en alternant deux conducteurs. La sélection des modèles par F2 et
les maillages éloignés de la PR restent à vérifier séparément. La bascule
manuelle utilise la représentation simplifiée locale. Le test exige deux
plaques et vérifie que le conducteur redevient visible après les impacts.

Essai Godot 4.8 du 29 décembre 2026 réussi dans les deux modes. En mode
`--pr59`, le taxi, la berline, la citadine et le monospace atteignent chacun
1,1 m/s après 30 pas et passent les contrôles de freinage et de réparation.

### Transitions de distance de la PR 59

Le mode autonome `python tools/vehicules/circulation.py --loin` extrait aussi
les scripts, les figures et les conducteurs de `bfedfbf`. Il renseigne les
quatre premières fiches avant la création du trafic. Après 30 pas, la caméra
passe de 6 à 15 puis 25 m. Le retour par 22, 21, 13 et 12 m teste la marge
de bascule des conducteurs et des carrosseries. À 25 m, le banc contrôle la
texture de plaque, les feux et la rotation des roues, puis applique deux chocs
arrière. Au retour, il vérifie les stops avant et après réparation.

Le 29 décembre 2026, l’import éditeur a dépassé 160 secondes. Le banc
autonome charge les huit GLB avec GLTFDocument, transforme les animations
suffixées `-loop` en boucles sans ce suffixe et charge les deux PNG en mémoire
dans la copie temporaire. Il ne valide ni l’import éditeur ni la lisibilité
des plaques à l’écran.

Sous Godot 4.8, `--loin` échoue dès le taxi. Dans `bfedfbf`, le changement
jour/nuit appelle `regler_feux(false,nuit)` et annule le freinage en cours.
Pour tester la correction, lancer `python tools/vehicules/circulation.py --correctif`.
Ce mode transpose dans la copie temporaire la mémorisation du freinage
de la branche locale et le recalcul des feux après dégâts ou réparation.
La logique de distance reste celle de la PR 59.

Résultat avec correction, `CIRCULATION_OK` pour les quatre voitures aux sept
distances. Après 30 pas, le taxi et la berline roulent à 1,1 m/s, la citadine
à 1,045 m/s et le monospace à 0,935 m/s. À 25 m, les deux impacts font
passer les stops de 2,2 à 0 sans modifier les phares à 5. Au retour à 12 m,
les stops restent éteints jusqu’à la réparation qui rétablit 2,2.

### Coût des motos 125 de T-219

Le 29 décembre 2026, `python tools/vehicules/motos.py` a comparé chaque
125 de `7fac51b` à la seule moto de `ece8d4b`, utilisée pour les deux rôles.
Godot 4.8, OpenGL Compatibility, 1 600 × 900. Chaque lien ouvre la capture
du moteur. Les nombres indiquent les appels de dessin puis les primitives
visibles, identiques sur les cinq dernières images de chaque série de dix.

| Moto | Modèle proche | Modèle éloigné |
| --- | ---: | ---: |
| Ancienne moto-taxi | [45 / 67 066](visuels/vehicules-cameroun/moto-base-pres.jpg) | [2 / 15 652](visuels/vehicules-cameroun/moto-base-loin.jpg) |
| Moto-taxi 125 | [68 / 83 906](visuels/vehicules-cameroun/moto-taxi-pres.jpg) | [2 / 19 138](visuels/vehicules-cameroun/moto-taxi-loin.jpg) |
| Routière 125 | [64 / 72 026](visuels/vehicules-cameroun/moto-route-pres.jpg) | [2 / 17 446](visuels/vehicules-cameroun/moto-route-loin.jpg) |

Les deux 125 coûtent davantage de près. De loin, elles conservent deux
appels malgré la hausse du nombre de triangles. Le comptage indépendant
des triangles des GLB confirme les trois valeurs proches. La caméra reste
fixe pour isoler le coût du maillage. Le banc charge directement les GLB
et les figures .res sans conducteur, personnalisation ni trafic. Il ne
déclenche pas la transition automatique en jeu.

### Circulation des motos 125 de T-219

Depuis la racine, avec GODOT défini, lancer `python tools/vehicules/circulation.py --motos`.
Le banc extrait les sources de `7fac51b` et leurs GLB et figures sans les fichiers
d’import de l’éditeur. Il applique le correctif local de freinage à la copie
temporaire. Ce résultat ne valide donc pas la révision brute.

Avec deux motos vers le nord et 50 % de motos particulières, après 30 pas à
60 Hz, Godot 4.8 a relevé 1,1 m/s pour la moto-taxi et 1,265 m/s pour la
particulière. Aux distances 6, 15, 25, 22, 21, 13 et 12 m, les conducteurs
restent visibles. Seule la moto-taxi transporte un client, visible à chaque
étape. La figure remplace les pièces de 15 à 13 m sur ce trajet aller-retour.
À 25 m, le banc vérifie la présence de la texture de plaque et la rotation des
roues. Deux impacts arrière coupent les stops sans éteindre le phare. Au retour
à 12 m, la réparation efface les dégâts et rétablit les stops à 2,2.
Résultat sans affichage `CIRCULATION_OK`. La visibilité des nœuds ne garantit
ni la lisibilité de la plaque ni la bonne posture des occupants à l’écran.

### Occupants et plaques après 30 pas de circulation

Avec GODOT défini, lancer depuis la racine les deux commandes suivantes.

```sh
python tools/vehicules/circulation.py --motos --captures
python tools/vehicules/circulation.py --correctif --captures
```

Godot 4.8, OpenGL Compatibility, 1 280 × 720. Les motos proviennent de
`7fac51b`, les voitures de `bfedfbf`, avec le correctif de freinage dans
chaque copie temporaire. Après les impacts et la réparation, le banc arrête
les pas de trafic et vérifie le changement de modèle à chaque prise.
Le champ de vision se resserre à 25 m pour examiner les détails du modèle
simplifié. Ces vues ne mesurent donc pas la lisibilité à la distance de jeu.

| Véhicule | Avant proche | Avant loin | Arrière proche | Arrière loin |
|---|---|---|---|---|
| taxi | [6 m](visuels/vehicules-cameroun/circulation_taxi_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_taxi_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_taxi_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_taxi_arriere_25m.jpg) |
| berline | [6 m](visuels/vehicules-cameroun/circulation_berline_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_berline_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_berline_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_berline_arriere_25m.jpg) |
| citadine | [6 m](visuels/vehicules-cameroun/circulation_citadine_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_citadine_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_citadine_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_citadine_arriere_25m.jpg) |
| monospace | [6 m](visuels/vehicules-cameroun/circulation_monospace_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_monospace_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_monospace_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_monospace_arriere_25m.jpg) |
| moto_taxi_125 | [6 m](visuels/vehicules-cameroun/circulation_moto_taxi_125_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_moto_taxi_125_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_moto_taxi_125_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_moto_taxi_125_arriere_25m.jpg) |
| moto_route_125 | [6 m](visuels/vehicules-cameroun/circulation_moto_route_125_avant_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_moto_route_125_avant_25m.jpg) | [6 m](visuels/vehicules-cameroun/circulation_moto_route_125_arriere_6m.jpg) | [25 m](visuels/vehicules-cameroun/circulation_moto_route_125_arriere_25m.jpg) |

### Encombrement du minibus avant intégration

Le banc `python tools/vehicules/car.py --verifier` mesure les pièces fixes
dans le repère du véhicule. Les deux variantes atteignent 5,58 m avec les
pare-chocs et 2,31 m de haut depuis le sol. La largeur hors roues passe de
2,385 m avec rétroviseurs à 2,02 m de loin. La lecture directe des sommets
des deux GLB du dépôt confirme ces dimensions.

Pour les roues, la distance maximale d’un sommet au moyeu borne le débord
horizontal quel que soit le braquage. Godot 4.8 relève au plus 0,3781 m.
Avec les moyeux à 0,93 m de l’axe, prévoir jusqu’à 1,3081 m de chaque côté.
Le rayon dans le plan de roulement sert à vérifier le contact au sol à 1 mm près.

`Minibus.GABARIT` réserve donc 2,64 × 2,32 × 5,60 m (X, Y, Z) aux deux
variantes. Cette enveloppe prudente évite un changement de taille au passage
à distance. Le banc la vérifie hors circulation. Le gabarit générique de
4,36 m laisse dépasser 61 cm à chaque bout. Le corps en circulation doit encore
recevoir cette boîte lors de la sélection du minibus.

### Espacement du minibus dans le trafic local

Depuis la racine, lancer `python tools/vehicules/circulation.py` sans option.
Le banc attribue temporairement la boîte de `Minibus.GABARIT` à un des deux
corps de circulation. Il mesure les écarts sur les deux voies, avec le car
devant puis derrière. Pour 10 m entre centres, il reste 5,64 m entre deux
voitures et 5,02 m entre voiture et car. À la réapparition, le banc vérifie
les deux côtés des seuils de 6,98 m en longueur et 2,30 m en largeur, y
compris quand la collision du véhicule en attente est désactivée.

Un piéton à 1,75 m de l’axe et 5,50 m devant le centre du car empêche sa
réapparition et laisse 2,35 m avant la marge piéton. À 2,10 m de l’axe,
il libère la place. Godot 4.8 a produit `GABARITS_OK` puis `CIRCULATION_OK`.
Ces essais vérifient les calculs du trafic. Le minibus visible et ses
collisions en mouvement restent à intégrer dans la flotte.

### Choc frontal sur les modèles livrés

Depuis la racine, `python tools/vehicules/car.py --verifier` compare chaque
GLB du dépôt octet par octet à celui que produit le générateur puis importe
la copie du dépôt. Avec `--chocs` seul, le même contrôle renouvelle aussi
les deux captures après réussite du banc. Sans argument, le script régénère
les modèles et les vues intactes.

[Modèle proche après impact](visuels/vehicules-cameroun/car_choc.jpg) et
[modèle éloigné après impact](visuels/vehicules-cameroun/car_loin_choc.jpg)
sont photographiés à cadrage identique dans Godot 4.8 Compatibility,
à 10 m devant le véhicule et 2,4 m de hauteur, dégâts avant à 0,9.
Le banc impose chaque modèle pour comparer le pare-brise et la tôle.
Il vérifie ensuite le retour aux pixels initiaux après réparation.

### Arrêt du minibus en mouvement dans le banc local

Avec `python tools/vehicules/circulation.py`, le banc monte les deux GLB livrés
et leur conducteur sur le premier corps du trafic, avec la boîte du minibus.
Il démarre à 6 m/s devant un piéton immobile à 18 m. Le piéton sans collision
permet d’isoler le freinage anticipé. Sur 300 pas de 1/60 s par sens, le banc
place la caméra à 6 m, puis à 25 m au pas 30, à 12,5 m au pas 120 et à 10 m
au pas 240. Il appelle le traitement de distance à chaque pas et vérifie que
la vue éloignée reste active à 12,5 m jusqu’au retour à 10 m. Il contrôle
la visibilité du conducteur, la rotation des roues, les phares et les stops.

Le banc vérifie aussi le cas où le nom du conducteur est vide, convention
du réglage F2 qui masque les conducteurs. Après un aller-retour entre les
deux modèles, le siège reste vide et la silhouette éloignée reste cachée.

Godot 4.8 a mesuré 12,85 m dans les deux sens, soit 18 m moins le demi-gabarit
de 2,80 m, les 35 cm du piéton et la marge de 2 m. Le montage est propre
au banc. La sélection du minibus dans la flotte F2 reste à intégrer.

### Collision physique du minibus en circulation

Le même banc local place un mur à 8 m du centre initial, hors de la liste
des obstacles anticipés. Le minibus part à 8,5 m/s. Dans chaque sens,
il revient au départ après le premier choc et conserve ses dégâts pour
le second. Le modèle proche reçoit le premier choc et le modèle éloigné
le second. Après chaque contact, le banc contrôle les deux vues.

Godot 4.8 a arrêté le centre à 5,1996 puis 5,1997 m du départ dans les deux
sens (8 m moins 2,80 m à un centimètre près). Les dégâts avant passent de
0,62 à 0,99014. Les phares de nuit restent allumés au premier choc,
s’éteignent au second et se rallument après réparation. L’arrière reste
intact. Ces valeurs décrivent la simulation du jeu.

### Montage du minibus dans le trafic

Le banc local `python tools/vehicules/circulation.py` appelle désormais
`traffic.monter_minibus(i, visuels)` après `setup()` sur un corps sans
habillage. Le montage reprend la peinture et la plaque de la flotte,
le choix des conducteurs et le seuil de bris. Il ajuste la boîte de
collision avant la recherche de place et réapplique les dégâts du corps.
Le banc vérifie le refus du montage quand les véhicules détaillés sont
désactivés, le refus d’un doublon et la conservation des dégâts arrière
et du seuil de 0,42 sur un aller-retour sans conducteur.

Seul le banc choisit ce montage. Pour le raccorder à F2, il reste à
ajouter le choix du modèle dans la flotte. En mode détaillé, `configurer()` conserve le minibus et son gabarit.
Le passage en mode simple ou `demonter_minibus(i)` restaure la voiture simple.
Appeler ensuite `configurer()` en mode détaillé pour retrouver sa version détaillée.
Le banc active puis masque deux fois le conducteur depuis la vue éloignée.
Il alterne les seuils de bris de 0,55 et 0,42 et vérifie aux deux distances
la visibilité du conducteur, les dégâts et les commandes de nuit et de freinage.
Godot 4.8 a validé `MINIBUS_REGLAGES_OK` sans affichage.
Le montage mémorise le centre et la taille de la boîte d’origine avant
de l’agrandir. Au retour, le trafic restaure ces valeurs et masque le
minibus dès la demande de suppression, y compris en mode simplifié.

Le contrôle `MINIBUS_REHABILLAGE_OK` teste les deux modes sur un véhicule
endommagé mis en attente. Il vérifie que la collision reste désactivée
pendant le changement et que les dégâts arrière et le statut de taxi
correspondent à ceux attendus.

### Changement de modèle de nuit

Le trafic mémorise la dernière commande de nuit et la transmet après la reprise
des dégâts. Le banc de circulation commande la nuit avant la création de la
flotte. Sans répéter la commande, il vérifie l’émission des phares à 5 sur
le minibus proche, éloigné puis proche, et sur la voiture détaillée après
un passage en mode simple. Le retour au jour ramène l’émission à zéro.
Godot 4.8 a confirmé ce scénario avec MINIBUS_NUIT_OK.

### Feux stop au changement de modèle

Le trafic mémorise le freinage de chaque corps jusqu’à la prochaine commande
ou à la recréation de la flotte. Le banc de circulation déclenche un arrêt
en bout de voie avant le montage du minibus. Sans nouveau pas de simulation,
il vérifie la commande de près, de loin et de près à nouveau. Après retour
à la voiture et réparation de l’arrière, les feux stop émettent à 2,2.
Après relâchement et reconfiguration de jour, ils reviennent à 0,03.
Godot 4.8 a confirmé ce scénario avec `MINIBUS_FREINAGE_OK`.

### Minibus après 30 pas de circulation

Depuis la racine, `python tools/vehicules/circulation.py --captures` avec
`GODOT` défini reproduit ces vues Godot 4.8 en 1 280 × 720.
Le banc monte le minibus sur le premier corps de la flotte, seul en piste.
Après 30 pas à 60 Hz, il vérifie la vitesse et la rotation des roues,
puis commande les phares et le freinage pour les quatre prises.

| Distance | Face | Trois quarts arrière |
|---|---|---|
| 6 m | [Conducteur détaillé](visuels/vehicules-cameroun/circulation_car_avant_6m.jpg) | [Feux stop](visuels/vehicules-cameroun/circulation_car_arriere_6m.jpg) |
| 25 m | [Silhouette](visuels/vehicules-cameroun/circulation_car_avant_25m.jpg) | [Feux stop](visuels/vehicules-cameroun/circulation_car_arriere_25m.jpg) |

La caméra déclenche les bascules de distance. Le banc contrôle à chaque
prise le modèle actif, la visibilité du conducteur et les émissions des
phares (5) et des feux stop (2,2). La plaque VV 0001 se lit sur les quatre
images avec ce zoom. Le champ se resserre à 25 m pour examiner les détails.
À 6 m, la caméra basse laisse voir seulement le haut du visage du conducteur.

### Entrée en file mixte

Le placement initial, le retour en bout de voie et la sortie d’attente
utilisent désormais la distance entre véhicules de F2, comme le freinage.
Avec le minibus et la voiture, les demi-longueurs totalisent 4,98 m.
La distance minimale entre centres sur la même voie est donc de 5,98 m
au réglage de 1 m et de 12,98 m au réglage de 8 m. Elle reste de 6,98 m
par défaut.

Sous Godot 4.8, `python tools/vehicules/circulation.py` a vérifié la sortie
d’attente dans les deux sens, avec chaque véhicule à tour de rôle en tête.
Aux deux extrêmes du réglage, le véhicule attend encore 1 cm sous le seuil
et apparaît à l’entrée 1 cm au-dessus. Le banc modifie la valeur en mémoire.

### Piéton devant le minibus à l’insertion

Le centre du minibus doit rester à au moins 5,62 m du piéton devant lui.
Si la distance F2 augmente, le seuil avant atteint 2,80 m de demi-longueur
plus 0,35 m de rayon du piéton et la marge réglée, soit 11,15 m à 8 m.
Le seuil arrière reste à 5,62 m. Le banc de circulation Godot 4.8 a vérifié
les deux sens à 1 cm de part et d’autre des seuils pour les réglages de
1 et 8 m, avec un piéton immobile.

### Freinage en bout de rue

Le trafic déduit la marge F2 de chaque obstacle avant de limiter la course
au bout de la rue. À 10 m de cette limite, si le nez du minibus y arriverait
à 50 cm du piéton, la course autorisée vaut 9,5 m pour une marge de 1 m
et 2,5 m pour 8 m. Sans piéton, elle reste de 10 m. Le banc
`tools/vehicules/circulation.py` vérifie ce calcul dans les deux sens
(`MINIBUS_FIN_RUE_OK`).

### Peinture et plaques du minibus en circulation

Le 30 décembre, le banc `python tools/vehicules/circulation.py --captures`
a produit les quatre vues du minibus à 6 et 25 m. La couleur de la fiche
teinte la bande sous le filet orange. Le toit, les sièges et les pneus
gardent leur couleur. Sur un autre véhicule du banc, déjà endommagé et
au freinage de nuit, le test applique `#b34826` et `LT 842 VV` depuis la
fiche et compare la couleur et les pixels de plaque sur les deux modèles.

La bande séparée ajoutait un appel de dessin. Les plaques avant et arrière
partagent désormais une surface avec deux jeux de sommets. Le banc
`python tools/vehicules/car.py --verifier` retrouve les coûts précédents
avec conducteur, soit 54 136 triangles et 25 appels de près, 956 triangles
et 16 appels de loin. Le choix du minibus dans F2 reste à raccorder.


### Encombrement au changement de niveau de détail

Depuis la racine, lancer `python tools/vehicules/proportions.py` avec GODOT défini.
Le banc Godot 4.8 parcourt les sommets au repos dans le repère commun des deux
modèles de chaque véhicule (révision 7fac51b et minibus local). Il inclut
les accessoires et les éventuelles doublures intégrées, sans les occupants
ajoutés en circulation. Les dimensions sont en mètres, arrondies au millimètre.

| Véhicule | Longueur proche | Hauteur proche | Largeur proche | Largeur éloignée | Écart maximal sur une face (mm) |
|---|---:|---:|---:|---:|---:|
| Taxi | 4,279 | 1,538 | 2,015 | 2,015 | 0 |
| Berline | 4,318 | 1,452 | 2,015 | 2,015 | 0,34 |
| Citadine | 3,532 | 1,522 | 1,944 | 1,944 | 0,70 |
| Monospace | 4,270 | 1,634 | 2,045 | 2,045 | 0,72 |
| Moto-taxi 125 | 2,152 | 2,045 | 1,016 | 1,016 | 2,47 |
| Moto de route 125 | 1,981 | 1,309 | 0,794 | 0,762 | 17,26 |
| Minibus | 5,580 | 2,310 | 2,385 | 2,130 | 127,50 |

Le banc compare séparément les deux extrémités de chaque axe pour détecter
aussi un décalage à dimensions constantes. Il accepte 3 mm par face, avec
deux exceptions latérales calées sur le relevé du 30 décembre, 18 mm pour
la moto de route et 128 mm pour le minibus. Dans `car.py`, les rétroviseurs
à 1,14 m de l’axe, larges de 105 mm, sont réservés au modèle proche.
Leur bord extérieur atteint donc 1,1925 m contre 1,065 m de demi-largeur
au loin. Ces limites servent à détecter une régression. La fidélité des
contours intérieurs à cette enveloppe reste à vérifier sur photos datées.
