# Lieux réels autour d'Akwa Z0

T-198, relevé du 27 décembre 2026, fait hors réseau à partir des fichiers du dépôt.

**À retenir**

- Le point d'origine de la rue d'essai tombe à environ 3 m de l'axe de l'**Avenue King Akwa**, entre la Rue Castelnau et la Rue Boué de Lapeyrère.
- Les rues, les carrefours et les bâtiments des deux côtés sont relevés ci-dessous, d'après une seule source.
- **Aucun type de lieu n'est établi pour un immeuble, un côté de rue ou un carrefour.** Le recoupement par deux références publiques reste à faire (partie 6).

La rue d'essai reste fictive : son axe nord-sud ne suit pas celui de l'avenue, et ses lots ne correspondent à aucun immeuble réel.

## 1. Sources

| Réf. | Source | Date | Licence ou droits | Ce qu'elle établit |
|---|---|---|---|---|
| A | `prototypes/banc_rendu/donnees/akwa.json`, Overture Maps 2026-12-16.0 | accès le 25/12/2026 | ODbL 1.0, © contributeurs OpenStreetMap, Overture Maps Foundation | noms et tracés des rues, emprises bâties |
| B | `prototypes/ville_3d/interface/carte/carte.json`, même version d'Overture | même version | ODbL 1.0 pour les données OpenStreetMap, quelques tronçons d'une autre origine (T-213) | position du nom « Akwa », itinéraires |
| C | [Wikipédia, Douala](https://en.wikipedia.org/wiki/Douala), citée par `DIRECTION_ARTISTIQUE_DOUALA.md` | version non notée | CC BY-SA, à confirmer ; faits seulement | repères historiques |
| D | Notice S2 de `VEILLE_DOUALA.md:12`, trajet au départ d'Akwa | 25/12/2022 | droits réservés ; lien et fait seulement | une douche municipale à Akwa |
| E | `VEILLE_DOUALA.md:47` | consultée le 25/12/2026 | droits réservés ; fait seulement | un hôtel à Akwa |
| F | `VEILLE_DOUALA.md:61` | 24/11/2021 | droits réservés ; fait seulement | des étudiants à Akwa |

A et B viennent de la même carte : elles comptent pour **une seule référence**. Les pages C à F n'ont pas été rouvertes pour ce relevé.

**Confiance**

- **Moyenne** : une source précise, sans recoupement.
- **Faible** : une mention sans adresse, ou une source indirecte.
- **Forte** : deux références publiques indépendantes. Aucune ligne de ce document n'y arrive.

## 2. Repérage

Les positions sont en mètres depuis le centre de l'îlot de la source A (9,6955° E, 4,0490° N), x vers l'est, z vers le sud.

- Emprise de l'îlot : 9,6919 à 9,6991° E, 4,0454 à 4,0526° N, soit 800 m de côté.
- Ancrage de Z0 : `ORIGINE_CARTE` (`monde_interface.gd:6`), soit environ 9,6975° E, 4,0500° N, ou x = 223, z = -111.

## 3. Rues nommées

Source A. Confiance moyenne pour le nom et le tracé.

| Voie | Classe dans la source |
|---|---|
| Avenue King Akwa (N° 1.401) | `tertiary`, puis `residential` au sud de la Rue Gallieni |
| Boulevard du Président Ahmadou Ahidjo (N° 1352) | `primary` |
| Boulevard de la Liberté | `primary` |
| Boulevard de la République (Rue 1.729) | `primary` |
| Rue Joss | `secondary` |
| Rue Gallieni (N° 1.147) | `secondary` et `residential` |
| Rue Ernest Betote Akwa (N° 1.358) | `unclassified` |
| Rue Joffre (N° 1.387) | `unclassified` et `residential` |
| Rue Castelnau (N° 1.378) | `residential` |
| Rue Boué de Lapeyrère (N° 1.382) | `residential` |
| Rue Alfred Saker (N° 1.383) | `residential` |
| Rue Sylvani, Rue Prince des Galles, Rue 1.388, Rue Brazza | `residential` |

La classe décrit la voie, pas son activité : `residential` ne prouve pas l'absence de commerces. Les largeurs de `akwa.json` sont des valeurs par défaut, pas des mesures.

## 4. Carrefours

Un carrefour est ici un point commun à deux tracés de la source A. Sur les boulevards à deux chaussées, un seul point est donné. Confiance moyenne pour l'emplacement.

| Carrefour | x, z | Depuis l'ancrage | Type de lieu |
|---|---|---|---|
| Avenue King Akwa / Rue Boué de Lapeyrère | 246, -143 | 40 m, nord-est | non vérifié |
| Avenue King Akwa / Rue Castelnau | 182, -67 | 60 m, sud-ouest | non vérifié |
| Avenue King Akwa / Rue 1.388 | 299, -209 | 124 m, nord-est | non vérifié |
| Avenue King Akwa / Rue Ernest Betote Akwa | 84, 62 | 222 m, sud-ouest | non vérifié |
| Boulevard de la Liberté / Rue Boué de Lapeyrère | 83, -288 | 225 m, nord-ouest | non vérifié |
| Boulevard de la Liberté / Rue Castelnau | 10, -202 | 232 m, ouest-nord-ouest | non vérifié |
| Avenue King Akwa / Rue Sylvani | 374, -309 | 249 m, nord-est | non vérifié |
| Avenue King Akwa / Boulevard du Président Ahmadou Ahidjo | 28, 179 | 349 m, sud-ouest | non vérifié |

## 5. Les deux côtés de l'avenue devant Z0

Entre la Rue Castelnau et la Rue Boué de Lapeyrère, l'avenue mesure environ 100 m et va du sud-ouest au nord-est. L'ancrage est à 40 m de la Rue Boué de Lapeyrère et 60 m de la Rue Castelnau.

| Côté | Ce que montre la source A | Confiance, emplacement | Type de lieu |
|---|---|---|---|
| Nord-ouest | Pâté de maisons fermé par l'avenue, la Rue Boué de Lapeyrère, le Boulevard de la Liberté et la Rue Castelnau, environ 100 à 113 m sur 218 m. Trois grandes emprises près de l'avenue, d'environ 850, 485 et 410 m² | moyenne | non vérifié |
| Sud-est | Une grande emprise à redents longe l'avenue en face de l'ancrage. Une petite emprise de 35 m² se trouve près de l'angle de la Rue Boué de Lapeyrère | moyenne | non vérifié |

Cette liste n'est pas un recensement complet des bâtiments. Les étages et les hauteurs de `akwa.json` sont **estimés par une règle du projet** pour les emprises lues ici : ils ne décrivent pas les immeubles réels.

`CAHIER_DES_CHARGES.md:38` présente Akwa comme un quartier de commerces et de services, et `world.gd:306` le relie au secteur des commerces. C'est une intention de conception, pas une preuve pour ce tronçon.

## 6. Types de lieux connus à l'échelle du quartier

| Type de lieu | Rue, côté, carrefour | Source | Confiance, emplacement | Confiance, type |
|---|---|---|---|---|
| Temple protestant historique (Temple du Centenaire, 1947) | non trouvés | C | faible, « Akwa » seulement | moyenne |
| Cathédrale (Saints-Pierre-et-Paul, 1925 à 1930) | non trouvés, « limite d'Akwa et de Bonanjo » | C | faible | moyenne |
| Douche municipale, citée comme repère de trajet | non trouvés | D | faible | faible |
| Hôtel avec piscine et salle de sport | non relevés | E | faible | moyenne |
| Lieu d'études supérieures | non trouvés | F, déduit de la présence d'étudiants | faible | faible |

Aucun de ces lieux n'est placé dans l'îlot : ne pas les poser sur la carte du jeu à partir de ce tableau.

La Nouvelle Liberté (rond-point Deïdo) et La Pagode (Bonanjo) sont hors d'Akwa. La première demande un accord avant tout usage commercial (`DIRECTION_ARTISTIQUE_DOUALA.md:88`). Les droits sur la seconde n'ont pas été vérifiés.

### Relevé à compléter avec un accès au réseau

Chercher deux références publiques indépendantes par ligne. Une carte dérivée d'OpenStreetMap, Overture comprise, compte pour une seule. Noter le type de lieu, jamais l'enseigne. Ne pas recopier de données d'une carte dont les conditions l'interdisent.

| Priorité | Emplacement | Type | Référence 1, date | Référence 2, date |
|---|---|---|---|---|
| 1 | Avenue King Akwa, côté nord-ouest, de Castelnau à Boué de Lapeyrère | à relever | | |
| 2 | Avenue King Akwa, côté sud-est, même tronçon | à relever | | |
| 3 | Angles de l'avenue et de la Rue Boué de Lapeyrère | à relever | | |
| 4 | Angles de l'avenue et de la Rue Castelnau | à relever | | |
| 5 | Angles de l'avenue et de la Rue 1.388 | à relever | | |
| 6 | Angles de l'avenue et de la Rue Ernest Betote Akwa | à relever | | |
| 7 | Adresse du temple, de la cathédrale et de la douche municipale | à relever | | |

## 7. Licence OpenStreetMap

**Le texte de l'ODbL n'a pas été relu : cette partie du critère n'est pas remplie.** Les notices du dépôt (`LICENCE-DONNEES.txt` et `interface/README.md:64`) demandent de :

- garder l'attribution aux contributeurs OpenStreetMap et à Overture Maps Foundation ;
- laisser sous ODbL toute base dérivée publiée, dont `carte.json` et `batiments.bin`.

La carte du jeu affiche « Données © contributeurs OpenStreetMap » (`interface/ecrans/carte.gd:99`).

À vérifier dans le [texte de la licence](https://opendatacommons.org/licenses/odbl/1-0/) et les [consignes d'attribution d'OpenStreetMap](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) :

1. Le crédit affiché en jeu doit-il aussi nommer la licence ou y renvoyer ?
2. Comment proposer la base dérivée aux joueurs si le jeu est vendu ?
3. Les tableaux des parties 3 à 5 sont-ils une base dérivée ?
4. Que change l'origine différente de certains tronçons (T-213) ?

En attendant, les tableaux des parties 3 à 5 sont crédités « © contributeurs OpenStreetMap, Overture Maps Foundation » et traités comme des données ODbL 1.0.

## 8. Usage dans le jeu

- Permis dès maintenant, avec le crédit : noms de rues, tracés et carrefours.
- À garder fictif : commerces, enseignes, façades, intérieurs et numéros d'immeubles.
- Ne pas écrire « lieu réel » dans le jeu ou sa documentation pour un type de lieu marqué « non vérifié ».

Aucun nom de commerce, logo ou visuel n'est repris ici. Les noms du temple, de la cathédrale et des deux repères hors d'Akwa servent seulement à les identifier.

## 9. Limites

- Tracés et noms non comparés au terrain, à une photo ou à une autre carte.
- Distances calculées à la main depuis les coordonnées de `akwa.json`, arrondies au mètre.
- Aucune page web ouverte, aucun script lancé.
