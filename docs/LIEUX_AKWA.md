# Types et emplacement des lieux d'Akwa

## Portée et conclusion

Le passage Z0 du jeu est un **prototype fictif inspiré d'Akwa**, pas une
géolocalisation mesurée de rues ou de bâtiments. [S1] [S2] Il ne faut donc pas
présenter ses enseignes, ses boutiques, ses bureaux ou ses passages piétons
comme des lieux réels. L'emplacement réel des commerces, la rue exacte, les
côtés, les carrefours et les repères publics autour de Z0 ne sont pas vérifiés
dans les sources locales disponibles.

Cette fiche distingue explicitement :

- les éléments **réels à confirmer** dans Akwa ;
- les éléments **fictifs** du prototype Z0 ;
- les éléments **non vérifiés** et à reprendre avec une étude cartographique.

## Vérité géographique exigée pour Z0

| Sujet | État | Date | Confiance | Source | Licence |
|---|---|---|---|---|---|
| Type réel de lieu | Non relevé | 27/12/2026 | Faible | Aucun relevé de terrain ni carte locale | Sans objet |
| Rue réelle | Non relevée | 27/12/2026 | Faible | Aucune source cartographique disponible hors ligne | Sans objet |
| Côté réel | Non relevé | 27/12/2026 | Faible | Aucune source cartographique disponible hors ligne | Sans objet |
| Carrefour réel | Non relevé | 27/12/2026 | Faible | Aucune source cartographique disponible hors ligne | Sans objet |
| Repères publics | Non recoupés autour de Z0 | 27/12/2026 | Faible | [S3] cite plusieurs repères doualaques seulement | Sources tierses citées dans le dépôt |
| Échelle 1:1 | N'est pas revendiquée | 27/12/2026 | Haute | [S1] [S2] | Licence du dépôt |

## Éléments vérifiables du prototype Z0

Le relevé suivant est **interne au jeu** et ne décrit pas des adresses réelles.

| Élément | Type dans le prototype | Emplacement local | Côté | Repère local | Confiance | Source |
|---|---|---|---|---|---|---|
| Axe principal | Rue rectiligne fictive | x = 0, axe Z, 180 m de long | Deux trottoirs | 70 m de largeur totale | Haute | [S1] |
| Trottoir EST | Bande piétonne fictive | x positif | Droit en vue du monde | 4,65 m de largeur | Haute | [S1] |
| Trottoir OUEST | Bande piétonne fictive | x négatif | Gauche en vue du monde | 4,65 m de largeur | Haute | [S1] |
| Passage piéton fictif | Traversée peinte | z = -47 et z = 64 | Traversée de la chaussée | Deux positions sur l'axe | Haute | [S1] |
| Tour vitrée | Bureau fictif | cible (-6,7 ; 0 ; -30) | Ouest | Repère de hauteur de la mission | Haute | [S4] |
| Portail | Entrée fictive | cible (6,7 ; 0 ; 12) | Est | Limite ouverte entre bâtiments | Haute | [S4] |
| Commerce de mission | Commerce fictif | cible (6,7 ; 0 ; -18) | Est | Étape finale d'une mission | Haute | [S4] |

### Enseignes fictives de l'axe

Ces textes sont des données originales modifiables dans l'atelier. Ils ne sont
pas des enseignes vérifiées à Douala : aucune enseigne réelle n'a été ajoutée
ni aucune marque tierce ni aucun logo protégé repris.

| Côté | Rang Z local | Enseignes du modèle |
|---|---|---|
| Est | -75 à 76 | IMMEUBLE K., SNACK DU COIN, SERVICES, TÉLÉPHONIE, PAPETERIE, AUDIO PHOTO, ATELIER BÉA, LIBRAIRIE, CAFÉ |
| Ouest | -74 à 70 | PRESSING, BUREAUX, TOUR BLEUE, BOULANGERIE, PIÈCES ET SERVICES, CHEZ LOUISE, OPTICIEN, ALIMENTATION |

Les catégories sont plausibles pour une rue commerciale [S5], mais elles restent
une adaptation du jeu. Les noms individuels n'ont pas été vérifiés sur le
terrain.

## Repères publics mentionnés près d'Akwa, sans emplacement Z0 établi

Les éléments suivants sont publiés comme repères de Douala, mais **aucune
géométrie, aucune rue ni aucun côté du prototype ne les relie à Z0** :

| Repère | Fait publié localement | Confiance | Portée |
|---|---|---|---|
| Cathédrale Saints-Pierre-et-Paul | Construite de 1925 à 1930 ; limite Akwa/Bonanjo | Moyenne | Ne pas la placer dans Z0 sans carte vérifiée |
| Temple du Centenaire | Daté de 1947 ; repère d'Akwa | Moyenne | Ne pas la placer dans Z0 sans carte vérifiée |
| Avenue King Akwa | Libellé d'affichage du prototype | Faible | Ce libellé vient d'une configuration interne [S6], pas d'une preuve cartographique |

## Deux références publiques minimales à croiser

L'accès réseau est interdit pour ce passage. Les liens suivants sont déjà cités
dans le dépôt et constituent des pistes de recoupement, pas des relevés
vérifiés de Z0 :

1. [La Cathédrale Saints-Pierre-et-Paul sur Wikipédia](https://en.wikipedia.org/wiki/Douala),
   vue comme repère à la limite d'Akwa et Bonanjo. [S3]
2. [Le Temple du Centenaire sur Wikipédia](https://en.wikipedia.org/wiki/Douala),
   cité comme repère d'Akwa. [S3]

Pour fermer la tâche, une reprise devra consulter au moins deux sources publiques
indépendantes portant réellement sur les rues et lieux autour des coordonnées
de Z0 : une fiche cartographique publiée avec licence compatible et une seconde
source cartographique, institutionnelle ou journalistique. Une simple page de
quartier ne suffit pas.

## Obligations OpenStreetMap

OpenStreetMap est distribué sous la licence
[ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Avant toute reprise
de données OSM :

- attribuer clairement OpenStreetMap et ses contributeurs ;
- fournir un lien vers la licence ODbL ;
- conserver les avis de licence des données utilisées ;
- publier séparément les éventuelles modifications sous licence compatible ;
- ne pas ajouter de données dérivées en les présentant comme privées ;
- vérifier la compatibilité des données surproduites avec les règles en vigueur ;
- enregistrer la date, la zone téléchargée, la méthode d'extraction et la licence
  dans la fiche source.

Même si OpenStreetMap permet une utilisation commerciale sous ses conditions,
la simple disponibilité publique ne dispense pas de citer la source et de
respecter le partage à l'identique pour une base de données contenant des
données OSM adaptées.

Aucune donnée cartographique OSM n'a été téléchargée, reprise ni ajoutée dans
ce passage.

## Ce qui n'est pas vérifié

- Aucun nom de rue réel n'est établi pour Z0.
- Aucun côté réel n'est établi.
- Aucun carrefour réel n'est établi.
- Aucun commerce réel, adresse, intérieur, enseigne ou licence commerciale
  n'est établi.
- Aucun lien géographique n'est établi entre les cibles de mission du moteur
  et des bâtiments réels.
- La position `ORIGINE_CARTE := (-277, -553)` est un décalage interne de
  rendu [S7] ; elle ne constitue pas une coordonnée WGS84 valide ni une preuve
  de localisation.
- Aucun nom, logo ou visuel protégé n'est repris dans Z0.

## Sources locales

[S1] `prototypes/ville_3d/city.gd` — axe 180 m, trottoirs, passages, blocs,
enseigne et géométrie originale. Commentaires déclarant explicitement que les
lieux et distances sont fictifs.

[S2] `prototypes/ville_3d/README.md` — déclaration que l'adaptation inspirée
d'Akwa est non géolocalisée.

[S3] `docs/DIRECTION_ARTISTIQUE_DOUALA.md` — Cathédrale
Saints-Pierre-et-Paul, Temple du Centenaire et liens publics cités.

[S4] `prototypes/ville_3d/mission.gd` — cibles de mission fictives `tour`,
`portail` et `boutique`.

[S5] `docs/CAHIER_DES_CHARGES.md` — Akwa décrit comme zone de commerces et
services, sans relevé de rue.

[S6] `prototypes/ville_3d/reglages/affichage.gd` — libellé fictif
« Avenue King Akwa » affiché dans l'interface.

[S7] `prototypes/ville_3d/monde_interface.gd` — origine de la mini-carte interne
`(-277, -553)`, sans revendication de coordonnées réelles.
