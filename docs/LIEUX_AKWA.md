# Akwa Z0 — relevé des deux côtés de l’avenue King Akwa

Contrôle local du 30 décembre 2026 · T-198 · **Aucune activité confirmée à une adresse.**
Les cinq bâtiments repérés ci-dessous servent à orienter une vérification sur place
ou sur des documents publics datés. Leur forme ne permet pas de choisir une enseigne,
un étal ou un intérieur pour le jeu.

## Du carrefour Castelnau au carrefour Boué de Lapeyrère

L’ancrage de Z0 (9,6975° E, 4,0500° N) se trouve à environ 3 m de l’axe
de l’avenue, dans le carré de 800 m centré sur 9,6955° E, 4,0490° N
(environ 9,6919–9,6991° E et 4,0454–4,0526° N). La rue fictive du jeu
suit un axe nord-sud. Ses lots ne permettent pas de localiser des commerces réels.

En allant de Castelnau vers Boué de Lapeyrère, on parcourt environ 100 m
vers le nord-est. Le nord-ouest est à gauche, le sud-est à droite.
Les distances longitudinales partent de Castelnau. Les écarts sont mesurés
depuis l’axe de l’avenue, sans présumer la position des entrées.

| Côté de King Akwa | Depuis Castelnau | Écart à l’axe | Repère le plus proche sur l’axe | Usage réel |
|---|---:|---:|---|---|
| Nord-ouest | 13,5 m | 7,1 m | Castelnau | inconnu |
| Nord-ouest | 18,3 m | 16,4 m | Castelnau | inconnu |
| Nord-ouest | 42,7 m | 23,8 m | Castelnau | inconnu |
| Sud-est | 64,9 m | 26,5 m | Boué de Lapeyrère | inconnu |
| Nord-ouest | 73,0 m | 21,8 m | Boué de Lapeyrère | inconnu |

**Reproduction du calcul.** Dans [akwa.json](../prototypes/banc_rendu/donnees/akwa.json),
prendre pour chaque contour le milieu de sa boîte englobante alignée sur x et z.
Soit P ce milieu, A le carrefour Castelnau et B le carrefour Boué de Lapeyrère.
Avec (u, v) le vecteur unitaire de A vers B et (i, j) = P − A, conserver
0 ≤ ui + vj ≤ longueur AB et |uj − vi| ≤ 30 m. Le signe négatif indique
le nord-ouest. Ce seuil de recherche peut inclure une seconde rangée ou
exclure un grand bâtiment qui touche la rue. Les décimales servent à retrouver
les contours dans le fichier. La précision sur le terrain reste inconnue.

## Abords à recouper

Coordonnées en mètres depuis le centre du carré, x vers l’est et z vers le sud.
Chaque ligne indique un sommet commun aux axes des deux voies. Les deux
chaussées d’un boulevard peuvent donner deux sommets distincts.

| Axe | Voie croisée | x | z |
|---|---|---:|---:|
| King Akwa | Ernest Betote Akwa | 84,39 | 62,47 |
| King Akwa | Castelnau | 181,57 | −66,52 |
| King Akwa | Boué de Lapeyrère | 246,12 | −142,84 |
| King Akwa | Rue 1.388 | 298,61 | −209,12 |
| King Akwa | Sylvani | 373,59 | −308,59 |
| King Akwa | Boulevard du Président Ahmadou Ahidjo | 28,25 | 179,25 |
| Boulevard de la Liberté | Castelnau | 9,81 | −201,83 |
| Boulevard de la Liberté | Boué de Lapeyrère | 83,31 | −287,51 |

Le fichier contient 94 tronçons portant 15 noms distincts et 16 sans nom.
Les autres voies nommées sont le boulevard de la République et les rues
Alfred Saker, Brazza, Gallieni, Joffre, Joss et Prince des Galles.
Les 1 016 contours ne comportent aucun champ d’activité.

## Sources et confiance

- **Emplacement** — confiance élevée pour retrouver les points dans le fichier,
  non vérifiée sur le terrain. Source unique pour les deux tableaux et les calculs,
  Overture Maps 2026-12-16.0, © OpenStreetMap contributors, Overture Maps Foundation,
  [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).
  Les autres extraits du même fond ne constituent pas une confirmation indépendante.
- **Type de lieu** — confiance insuffisante pour les deux côtés. La
  [veille locale](VEILLE_DOUALA.md) cite une douche municipale à Akwa
  (S2, 25 décembre 2022) et un hôtel avec piscine et salle de sport
  (page de présentation non datée). Ces mentions concernent des lieux différents.
  Aucune ne situe une entrée sur le tronçon. Licences des contenus non vérifiées.
- **Droits** — la [notice locale](../prototypes/banc_rendu/donnees/LICENCE-DONNEES.txt)
  demande l’attribution dans les crédits et le maintien sous ODbL de toute base
  dérivée publiée. Le texte intégral de la licence et les
  [conditions OpenStreetMap](https://www.openstreetmap.org/copyright/fr)
  restent à contrôler avant diffusion, notamment pour le crédit affiché,
  le statut des tableaux et la mise à disposition des données dérivées.

Pour valider une activité, consigner deux références publiques indépendantes
pour la même entrée, avec URL, date d’observation ou de publication, licence
et indice visible permettant de déterminer la rue, le côté et le carrefour.
Si seule la position est corroborée, conserver « usage inconnu ».

## Annexe T-212 — retrouver Z0 dans les deux extraits

Depuis la racine, lancer python tools/extraction_lieux.py pour obtenir le JSON
UTF-8 sur la sortie standard. L’export couvre les deux fichiers entiers.
Les coordonnées sont en mètres vers l’est (x) et le sud (z).

| Section | Origine WGS84 | Contenu vérifié dans les fichiers |
|---|---|---|
| [carte](../prototypes/ville_3d/interface/carte/carte.json) | 9,7000° E, 4,0450° N | 128 divisions et 98 repères de rues |
| carte.itineraires | même origine | 8 étapes vers Bonapriso et 7 vers Deïdo, dans l’ordre du trajet depuis Akwa |
| [akwa](../prototypes/banc_rendu/donnees/akwa.json) | 9,6955° E, 4,0490° N | 94 tronçons nommés, 15 noms distincts et 37 sommets communs à plusieurs noms |

Dans la carte, l donne la longueur cumulée en mètres et classe: null
signale une classe absente. Dans chaque étape,  est la distance en mètres
depuis le départ. Dans Akwa, chaque tronçon conserve sa classe et tous les
couples [x, z] de son axe. Les 16 tronçons anonymes sont exclus.
Les carrefours sont repérés par égalité exacte des sommets. Une intersection
sans sommet partagé échappe au calcul. La possibilité de tourner reste à vérifier.

### De quel côté de King Akwa se trouve l’ancrage ?

Avec les facteurs de carte.metres_par_degre, le point 9,6975° E, 4,0500° N
vaut environ (−277,6 m, −552,9 m) dans la carte et (222,1 m, −110,6 m)
dans Akwa. Sa projection sur le tronçon de l’avenue King Akwa n° 1.401
se trouve à 59,8 m du carrefour Castelnau (rue n° 1.378) et à 40,2 m
du carrefour Boué de Lapeyrère (rue n° 1.382).

En regardant vers Boué de Lapeyrère, l’ancrage est à droite, environ 2,5 m
au sud-est de l’axe. Le relevé ci-dessus compte un centre de contour de ce
côté et quatre à gauche, au nord-ouest. **Seule la géométrie des extraits
est vérifiée.** Les accès, les activités et les côtés des entrées restent
non vérifiés sur place.

Overture Maps 2026-12-16.0, © OpenStreetMap contributors, Overture Maps Foundation.
[ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) pour le banc Akwa
et les données OSM de la carte. La [notice de la carte](../prototypes/ville_3d/interface/README.md)
mentionne aussi des tronçons TomTom dont les droits restent à vérifier.
