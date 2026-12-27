# Relecture de T-198, vrais types de lieux d'Akwa et leur emplacement

- Branche : `devin/local`
- Commit relu : `b8b4b42c43f7145b8dda4bcb19d0e5f838b29cf9`
- Relecteur : claude-code, le 27 décembre 2026
- **Verdict : refusé.** Le document dit honnêtement ce qu'il n'a pas pu lire, et la plupart de ses citations sont justes. Mais il ne donne aucun lieu avec rue, côté et carrefour, il affirme à tort que Z0 ne touche aucune rue nommée, et l'emprise de l'îlot est fausse d'un facteur 8. Les rues et carrefours manquants sont déjà dans le dépôt : ils sont fournis plus bas.

## Méthode

Lecture de `docs/LIEUX_AKWA.md`, puis comparaison avec les sources du même commit. `carte.json` et `akwa.json` tiennent sur une seule ligne : je les ai lus par recherche de motifs, sans interpréteur. Les distances sont calculées à la main à partir des coordonnées trouvées.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal. Aucune page web n'a été ouverte. Seul `docs/LIEUX_AKWA.md` est jugé ; les autres documents du diff relèvent d'autres tâches.

## Critère de la fiche

| Demande | Résultat |
|---|---|
| Type de lieu, rue, côté, carrefour pour Z0 et ses abords | **non rempli** : types par quartier entier, aucun carrefour ni côté (points 1 à 3) |
| Repères, date, confiance, source | présents, mais plusieurs niveaux de confiance sont trop hauts (point 4) |
| Deux références publiques au moins | **non rempli** pour la plupart des lignes (point 4) |
| Aucun nom protégé repris | **contredit** par deux noms d'établissements (point 5) |
| Dire ce qui n'est pas vérifié | oui, §5 et §6, à corriger sur deux points (points 1 et 3) |
| Obligations OpenStreetMap vérifiées | **partiel** : résumé du dépôt, texte de la licence non consulté (point 6) |

## Corrections demandées

1. **Z0 touche bien une rue nommée** (ligne 13). Le document conclut que la rue d'essai « ne coïncide avec aucune voie nommée du dépôt ». Or `ORIGINE_CARTE` tombe à environ 3 m de l'axe de l'**Avenue King Akwa**, entre la Rue Castelnau et la Rue Boué de Lapeyrère. Les deux itinéraires de `carte.json`, qui partent de ce point, commencent d'ailleurs par « Avenue King Akwa ». C'est l'information centrale de la tâche. La rue d'essai reste fictive : seul son point d'origine est sur l'avenue, et son axe nord-sud ne suit pas celui de l'avenue.
2. **L'emprise de l'îlot est fausse** (ligne 51). « 9,6655–9,7255° E » fait environ 6,7 km de large, pas 800 m. La bonne emprise est 9,6919–9,6991° E, 4,0454–4,0526° N.
3. **Les rues et carrefours pouvaient être relevés** (lignes 53 à 61, 83, 85, 93). `akwa.json` contient quinze voies nommées ; le document en donne cinq. La Rue Brazza n'y figure que par deux bouts de moins de 10 m, à plus de 600 m de l'ancrage, tandis que l'Avenue King Akwa est absente. Le Boulevard de la Liberté, donné sans classe, est `primary` et `paved` sur presque tous ses tronçons. Les rues se rejoignent sur des points communs, ce qui donne les carrefours. Enfin, la division « Akwa » existe dans `carte.json` (`macrohood`, x=-407, z=-834), tout comme « Lendi » (`locality`) : les lignes 43 et 85 les disent non trouvées.
4. **« Fort » n'est pas justifié au tableau des quartiers** (lignes 34 à 45).
   - Les coordonnées de `routines.json` et les densités de SRC-D viennent toutes de la même carte Overture/OpenStreetMap. C'est une seule référence, pas deux.
   - La colonne « Caractère » de SRC-D est une proposition artistique : la ligne 30 le dit elle-même. Elle ne prouve pas un type de lieu.
   - Akwa est « fort » grâce à la douche municipale, que la ligne 71 classe « faible ».
   - Bonabéri est « fort » grâce à SRC-E, où ce quartier n'apparaît que dans un exemple de prix de trajet (`TARIFS_ET_NEGOCIATION.md:37`).
   - Le reportage Pages Jaunes sur Ndokoti (ligne 41) est dans `VEILLE_DOUALA.md:50`, donc SRC-C et non SRC-E.
   - Séparer deux notes : confiance dans l'**emplacement** et confiance dans le **type de lieu**.
5. **Deux noms d'établissements sont repris** (lignes 74 et 89), alors que la ligne 26 affirme qu'aucun nom de commerce ne l'est. Écrire « hôtel avec piscine et salle de sport, Akwa » et « restaurant au bord du fleuve », avec un renvoi à `VEILLE_DOUALA.md:47-48`.
6. **Les obligations de la licence ne sont pas vraiment vérifiées** (ligne 26). Le document s'appuie sur `LICENCE-DONNEES.txt` et `interface/README.md:64`, pas sur le texte de l'ODbL. La phrase « les reprendre avec attribution suffit » est un avis juridique sans source, et elle contredit la phrase précédente sur le partage sous la même licence. Texte de remplacement plus bas.
7. **Des types « confirmés » n'ont pas de source** (ligne 77). Aucun autre document du dépôt ne parle de palais de sport. SRC-D décrit Bonanjo comme administratif, sans port. « École publique » est ici le nom d'un carrefour. Retirer ces exemples ou les passer en « non confirmé ».
8. **La Pagode est confondue avec La Nouvelle Liberté** (ligne 69). « Ne pas reproduire (droits, §2) » renvoie à un paragraphe qui ne parle que de la sculpture. SRC-D propose au contraire La Pagode comme repère (`DIRECTION_ARTISTIQUE_DOUALA.md:95`). Écrire « droits non vérifiés ».

## Textes à recopier

### Point 1 : remplacer la ligne 13

```md
**Conséquence** : le point d'origine de la rue d'essai tombe à environ 3 m de
l'axe de l'**Avenue King Akwa (N° 1.401)**, entre la Rue Castelnau (au
sud-ouest) et la Rue Boué de Lapeyrère (au nord-est). Les itinéraires de
`carte.json` partent de cette avenue. La rue d'essai reste fictive : son axe
nord-sud ne suit pas celui de l'avenue, et ses lots ne correspondent à aucun
immeuble réel. Le relevé porte donc sur l'avenue et ses carrefours.
```

### Point 2 : remplacer la ligne 51

```md
Emprise : 9,6919–9,6991° E, 4,0454–4,0526° N (800 m de côté autour de
9,6955 / 4,049). Le point d'ancrage de Z0 (9,6975 / 4,0500) y est inclus.
```

### Point 3 : remplacer le tableau des rues, lignes 55 à 61

```md
Source commune : `akwa.json`, Overture 2026-12-16.0, ODbL-1.0,
© contributeurs OpenStreetMap, Overture Maps Foundation. Une seule référence :
le nom et le tracé restent à recouper avec une seconde source publique.

| Voie nommée | Classe |
|---|---|
| Avenue King Akwa (N° 1.401) | `tertiary`, `residential` au sud de la Rue Gallieni |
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

Carrefours les plus utiles, en mètres depuis le centre de l'îlot (x vers l'est,
z vers le sud). L'ancrage de Z0 est à environ (223, -111).

| Carrefour | x, z | Distance à l'ancrage |
|---|---|---:|
| Avenue King Akwa / Rue Boué de Lapeyrère | 246, -143 | 40 m, nord-est |
| Avenue King Akwa / Rue Castelnau | 182, -67 | 60 m, sud-ouest |
| Avenue King Akwa / Rue 1.388 | 299, -209 | 124 m, nord-est |
| Avenue King Akwa / Rue Ernest Betote Akwa | 84, 62 | 222 m, sud-ouest |
| Boulevard de la Liberté / Rue Boué de Lapeyrère | 83, -288 | 225 m, nord-ouest |
| Boulevard de la Liberté / Rue Castelnau | 10, -202 | 232 m, ouest |
| Avenue King Akwa / Rue Sylvani | 374, -309 | 249 m, nord-est |
| Avenue King Akwa / Boulevard Ahmadou Ahidjo | 28, 179 | 349 m, sud-ouest |

Près de l'ancrage, l'avenue va du nord-est au sud-ouest : ses deux côtés sont
donc le côté nord-ouest et le côté sud-est. **Le type de lieu de chaque côté
n'est pas dans le dépôt** : il demande une source publique extérieure.
```

Aux lignes 83, 85 et 93, retirer l'idée que ces données ne pouvaient pas être lues, et garder la limite réelle : le type des lieux n'y figure pas.

### Point 6 : remplacer « Obligations ODbL vérifiées » et la phrase « Les noms de rues… suffit »

```md
**Obligations ODbL, d'après les notices du dépôt** (`LICENCE-DONNEES.txt`,
`interface/README.md:64`) : garder l'attribution et partager sous ODbL toute
base dérivée publiée. **Le texte de la licence n'a pas été relu ici, faute de
réseau.** Restent à vérifier sur https://opendatacommons.org/licenses/odbl/1-0/ :
la mention de la licence à côté du crédit affiché en jeu, la mise à disposition
de la base dérivée, et le statut des listes de rues de ce document. En
attendant, ces listes sont créditées et traitées comme des données ODbL.
```

## Ce que ce poste ne peut pas fournir

Le type réel des lieux de l'Avenue King Akwa, avec deux références publiques, demande le réseau. Ce n'est pas un défaut de l'auteur, mais la fiche ne peut pas être acceptée sans cela. Selon `.agent/methode.md`, ChatGPT fait la recherche sur Douala. Je propose donc :

1. devin applique les huit points ci-dessus, tous faisables hors réseau ;
2. ChatGPT, ou un agent avec accès web, relève les types de lieux autour des quatre premiers carrefours et lit le texte de l'ODbL ;
3. sinon, le coordinateur sépare la fiche en deux : rues et carrefours d'un côté, types de lieux de l'autre.

## Remarques non bloquantes

1. « À dire plainly » (ligne 81) : écrire « À dire clairement ».
2. « −111 m au nord » (ligne 10) se lit comme « vers le sud ». Écrire « 111 m au nord ».
3. La ligne 72 cite S4 pour le Marché Central, mais cette notice parle seulement d'« une visite au marché ».

## Points vérifiés et exacts

- `ORIGINE_CARTE` et sa conversion en 9,6975° E, 4,0500° N ; ce point est bien dans l'îlot de 800 m.
- Coordonnées et rive des douze quartiers (`routines.json:5-16`).
- Densités bâties d'Akwa, Bonanjo, Deïdo, New Bell, Bépanda, Bonabéri et Makepe (SRC-D).
- Version Overture 2026-12-16.0, date d'accès et licence ODbL-1.0 (`ressources/registre.json`).
- Crédit OpenStreetMap affiché sur la carte (`interface/ecrans/carte.gd:99`).
- Alerte sur La Nouvelle Liberté (`DIRECTION_ARTISTIQUE_DOUALA.md:88`).
- Dates de la cathédrale, du Temple du Centenaire et de La Pagode, conformes à SRC-D.

## Limites de cette relecture

- Les noms et tracés viennent des données du dépôt. Je ne les ai pas comparés au terrain ni à une autre carte.
- Un carrefour est ici un point commun à deux voies dans `akwa.json`. Les boulevards à deux chaussées en ont plusieurs : un seul est donné.
- Les sources web citées par le document n'ont pas été rouvertes.
