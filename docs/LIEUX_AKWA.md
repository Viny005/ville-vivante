# Lieux réels d'Akwa et leur emplacement — relevé pour l'îlot Z0

Relevé documentaire demandé par la tâche T-198, réalisé le 27 décembre 2026, sans réseau : seules les sources déjà présentes dans le dépôt sont utilisées. Chaque lieu indiqué précise type, rue, côté, carrefour ou repères, date, confiance, source et licence. Ce qui n'est pas vérifié est dit explicitement ; rien n'est inventé pour combler un trou.

## 1. Ce qu'est réellement l'îlot Z0

- La rue d'essai de `prototypes/ville_3d` est une **adaptation fictive inspirée d'Akwa, non géolocalisée** (`prototypes/ville_3d/README.md:28`). Ses enseignes et ses lots (`TÉLÉPHONIE`, `PAPETERIE`, `BOULANGERIE`, `PIÈCES ET SERVICES`, `IMMEUBLE K.`, `SNACK DU COIN`, `SERVICES`, `TOUR BLEUE`, `PRESSING`, `BUREAUX`, `AUDIO PHOTO`, `ATELIER BÉA`, `LIBRAIRIE`, `CAFÉ`, `CHEZ LOUISE`, `OPTICIEN`, `ALIMENTATION`) sont des noms inventés du projet (`docs/AKWA_OBSTACLES.md`, tableau des lots).
- Le nom « Z0 » est un nom de projet : **aucune source publique ne le connaît**. C'est la raison pour laquelle une version précédente de cette tâche était bloquée ; ce document le traite en définissant Z0 par son ancrage réel dans le dépôt.
- La rue fictive est néanmoins **positionnée sur la vraie carte** : `ORIGINE_CARTE := Vector2(-277,-553)` mètres depuis 9,70° E, 4,045° N (`prototypes/ville_3d/monde_interface.gd:6`), soit environ **9,6975° E, 4,0500° N**, dans le quartier d'Akwa. `interface/README.md:46` confirme : « `ORIGINE_CARTE` place la rue d'essai sur la vraie carte ; cette rue est fictive. » Le même point sert d'origine aux itinéraires de la carte (`prototypes/ville_3d/interface/outils/generer_carte.py:152`).
- Ce point d'ancrage tombe **à l'intérieur de l'îlot de 800 m** du banc de rendu, centré sur 9,6955° E, 4,049° N (`prototypes/banc_rendu/README.md:3`, `prototypes/banc_rendu/donnees/akwa.json`, `centre_wgs84`). Le décalage calculé est d'environ +222 m à l'est et 111 m au nord du centre de cet îlot (calcul issu des coordonnées du dépôt, pas un relevé de terrain).
- Les repères de mission (`tour`, `portail`, `boutique`, `taxi`, `voiture`) sont fictifs (`prototypes/akwa/contenu/akwa.json:6-11`, `docs/AKWA_TAXI.md:13`). « Le taxi jaune » est un repère de jeu, pas un point de stationnement relevé.

**Conséquence** : le point d'origine de la rue d'essai tombe à environ 3 m de
l'axe de l'**Avenue King Akwa (N° 1.401)**, entre la Rue Castelnau (au
sud-ouest) et la Rue Boué de Lapeyrère (au nord-est). Les itinéraires de
`carte.json` partent de cette avenue. La rue d'essai reste fictive : son axe
nord-sud ne suit pas celui de l'avenue, et ses lots ne correspondent à aucun
immeuble réel. Le relevé porte donc sur l'avenue et ses carrefours.

## 2. Sources utilisées, dates et licences

| Réf. | Contenu | Date | Licence / crédit |
|---|---|---|---|
| SRC-A | `interface/carte/carte.json` (noms de divisions, rues nommées, itinéraires) + `residents/data/routines.json` (centres de quartiers) + `interface/outils/generer_carte.py` | release Overture **2026-12-16.0**, accès déclaré **2026-12-25** (`ressources/registre.json`, fiche `overture:akwa-800m`) | **ODbL-1.0**, © contributeurs OpenStreetMap, Overture Maps Foundation ; la carte affiche déjà « © contributeurs OpenStreetMap » (`interface/ecrans/carte.gd:99`) |
| SRC-B | `prototypes/banc_rendu/donnees/akwa.json` : îlot de 800 m aux rues réelles d'Akwa, 1 016 bâtiments, noms de voies | release **2026-12-16.0**, accès **2026-12-25** | **ODbL-1.0**, `LICENCE-DONNEES.txt` : « © OpenStreetMap contributors, Overture Maps Foundation » ; le README signale aussi Google Open Buildings, Microsoft ML Buildings et quelques tronçons TomTom dans la provenance d'ensemble (`interface/README.md:64`) — la répartition exacte par tronçon n'est pas documentée, point à faire vérifier |
| SRC-C | `docs/VEILLE_DOUALA.md` : notices de vidéos publiques S1–S6 (descriptions indexées, aucun plan visionné), doc. Banque mondiale P167795 p. 186 (2022), JICA, reportages Pages Jaunes | consulté **2026-12-25** | pages publiques ; aucun média repris ; niveau de preuve = description, pas observation |
| SRC-D | `docs/DIRECTION_ARTISTIQUE_DOUALA.md` : densités bâties mesurées sur la carte Overture, repères sourcés (Wikipédia, Vinci, AFD), climat | **2026-12-25** | mesure ODbL pour la carte ; repères cités via sources publiques nommées |
| SRC-E | `docs/TARIFS_ET_NEGOCIATION.md` : sources datées 2016–2026 (presse, blogs, arrêtés) | recherche **2026-12-25** | pages publiques citées une à une |
| SRC-F | `tools/importer_douala.py` : même release Overture, mentionne que « aucun nom de commerce, téléphone ou personne n'est extrait » | version **2026-12-16.0** | ODbL-1.0 (`importer_douala.py:32,174-175`) |

**Obligations ODbL, d'après les notices du dépôt** (`LICENCE-DONNEES.txt`,
`interface/README.md:64`) : garder l'attribution et partager sous ODbL toute
base dérivée publiée. **Le texte de la licence n'a pas été relu ici, faute de
réseau.** Restent à vérifier sur https://opendatacommons.org/licenses/odbl/1-0/ :
la mention de la licence à côté du crédit affiché en jeu, la mise à disposition
de la base dérivée, et le statut des listes de rues de ce document. En
attendant, ces listes sont créditées et traitées comme des données ODbL.

**Aucun nom de commerce, logo ni visuel protégé n'est repris ici** : l'importateur ne conserve que les noms de voies publiques (`importer_douala.py:11-13`), et les enseignes du jeu sont inventées. Le jeu doit par ailleurs éviter « La Nouvelle Liberté » (rond-point Deïdo) : reproduction à but lucratif subordonnée à l'accord de l'auteur, signalé dans `docs/DIRECTION_ARTISTIQUE_DOUALA.md:88`.

## 3. Quartiers réels aux abords (échelle quartier)

Coordonnées = centres utilisés par le jeu, issues des données Overture/OSM (SRC-A ; `docs/HABITANTS.md:116` précise « © contributeurs OpenStreetMap, ODbL, via Overture Maps »). « Rive » = côté du Wouri selon `routines.json`. Deux confiances distinctes : **emplacement** = solidité des coordonnées et de la division reprises du dépôt ; **type de lieu** = solidité de la fonction urbaine, qui repose souvent sur une seule référence publique — la colonne « Caractère » de SRC-D est une proposition artistique, pas une mesure de terrain.

| Quartier | lon / lat | Rive | Type de lieu (fonction) | Date | Confiance (emplacement) | Confiance (type) | Recoupement |
|---|---|---|---|---|---|---|---|
| **Akwa** | 9,6963 / 4,0525 | est | centre de commerces et services, immeubles mixtes (47 % du sol bâti mesuré) | 2026-12 | fort | moyen | SRC-A (coordonnées + division `macrohood` dans `carte.json`) + SRC-D (densité, caractère = proposition) + SRC-C S2 (douche municipale, faible) |
| **Bonanjo** | 9,6865 / 4,0430 | est | centre administratif et des affaires, plateau historique (22 % bâti) ; SRC-D le décrit « administratif, sans port » | 2026-12 | fort | moyen-fort | SRC-A + SRC-D + repères La Pagode et cathédrale cités via sources publiques nommées (§4) |
| **Bonapriso** | 9,6930 / 4,0256 | est | résidentiel aisé, mixité à documenter | 2026-12 | fort | faible-moyen | SRC-A + SRC-D ; « résidentiel aisé » = proposition du document, pas un recensement |
| **Deïdo** | 9,7152 / 4,0638 | est | quartier dense historique, carrefour de correspondances (48 % bâti) | 2026-12 | fort | moyen | SRC-A + SRC-D + SRC-C S2, S6 (carrefour école publique, rond-point, points de correspondance moto-taxi) |
| **New Bell** | 9,7058 / 4,0315 | est | pôle marchand, très dense (48 % bâti) ; Marché Central | 2026-12 | fort | moyen-fort | SRC-A + SRC-D + SRC-C S3 (journée au marché), S4 (« une visite au marché » seulement) + SRC-E [23] (reportage 2022) |
| **Bépanda** | 9,7227 / 4,0565 | est | populaire et étudiant (37 % bâti) | 2026-12 | fort | moyen | SRC-A + SRC-D + SRC-C S1 (Bepanda Omnisport) |
| **Makepe** | 9,7410 / 4,0638 | est | résidentiel intermédiaire (39 % bâti) | 2026-12 | fort | moyen | SRC-A + SRC-D + division `locality` dans `carte.json` |
| **Ndokoti** | 9,7437 / 4,0434 | est | axe routier et marché de gros (embouteillages documentés) | 2026-12 | fort | moyen-fort | SRC-A + SRC-C (S1 itinéraire ; reportage Pages Jaunes, `VEILLE_DOUALA.md`) + SRC-D |
| **Logpom** | 9,7712 / 4,0769 | est | résidentiel en croissance | 2026-12 | fort | faible-moyen | SRC-A + SRC-D (« en croissance » = lecture du document) |
| **Lendi** | 9,7753 / 4,1248 | est | périphérie nord, végétation haute | 2026-12 | fort | faible-moyen | SRC-A + SRC-D + division `locality` dans `carte.json` |
| **Bonabéri** | 9,6650 / 4,0822 | **ouest** | industriel et populaire, rive droite du Wouri (35 % bâti) | 2026-12 | fort | moyen | SRC-A + SRC-D + `routines.json` (`rive: ouest`, `passage_pont: deido`) ; SRC-E ne le cite que dans un exemple de tarif (§ tableau des trajets), pas comme type de lieu |
| **PK12 à PK30** | 9,7937 / 4,0788 | est | route nationale et marché de bord de route | 2026-12 | moyen | moyen | SRC-A + SRC-D ; fourchette de repères PK, limites exactes à mesurer (`DECISIONS_RECENTES.md:7`) |

La carte du jeu (`interface/ecrans/carte.gd:4`) affiche ces quartiers et d'autres noms de divisions Overture (`Bali`, `Koumassi`, `Youpwè`, `Nkololoun`, `Camp Yabassi`, `Bassa`, `Bessengué`, `Logbaba`, `Bonamoussadi`, `New Deïdo`, `Nylon`, `Congo`, `Besséké`…) : ces noms viennent de `carte.json` (types observés : `macrohood`, `microhood`, `locality`), où « Akwa » (`macrohood`, x = -407, z = -834) et « Lendi » (`locality`) figurent bien ; **la liste complète n'a pas été extraite** (§6).

## 4. Rues et repères réels dans l'emprise de l'îlot de 800 m

Emprise : 9,6919–9,6991° E, 4,0454–4,0526° N (800 m de côté autour de
9,6955 / 4,049). Le point d'ancrage de Z0 (9,6975 / 4,0500) y est inclus.

**Voies nommées dans `akwa.json` (SRC-B)** — les quinze noms relevés, classes
telles qu'exportées :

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

Relevé par comptage des tronçons dans `akwa.json` : **94 tronçons nommés** se
répartissent sur ces quinze noms — Boulevard du Président Ahmadou Ahidjo (17),
Boulevard de la Liberté (13), Avenue King Akwa et Rue Ernest Betote Akwa (11
chacun), Rue Joffre (8), Boulevard de la République (6), Rue Castelnau et Rue
Boué de Lapeyrère (5 chacun), Rue Alfred Saker, Rue Gallieni (4 chacun), Rue
Joss et Rue Sylvani (3 chacun), Rue Brazza (2), Rue Prince des Galles et Rue
1.388 (1 chacun) ; **16 tronçons de voies n'ont pas de nom** (`"nom":null`).
Aucun autre nom de voie n'apparaît dans le fichier.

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

**Repères réels documentés aux abords d'Akwa** (chacun avec ses propres sources publiques citées par SRC-D, sauf mention) :

| Repère | Type de lieu | Localisation | Date | Confiance | Source / licence |
|---|---|---|---|---|---|
| Cathédrale Saints-Pierre-et-Paul | édifice religieux, limite Akwa/Bonanjo | entre Akwa et Bonanjo | construite 1925–1930 | moyen-fort : une référence publique (Wikipédia) citée par SRC-D ; pas de seconde source indépendante dans le dépôt | SRC-D ; fait historique public |
| Temple du Centenaire | édifice commémoratif | Akwa | 1947 | moyen-fort : idem | SRC-D ; fait historique public |
| La Pagode (palais de Manga Ndumbe Bell) | édifice historique | Bonanjo | 1905 | moyen-fort : idem — **droits non vérifiés** (SRC-D la propose comme repère, `DIRECTION_ARTISTIQUE_DOUALA.md:95`) | SRC-D ; fait historique public |
| Ponts sur le Wouri (premier ~1950, second ~760 m) | infrastructure, vue depuis Bonabéri/Deïdo | traversée Wouri | ~1950 / récent (Vinci, AFD) | moyen-fort | SRC-D (Vinci, AFD) ; silhouettes à prévoir, pas de copie |
| Douche municipale d'Akwa | équipement municipal | Akwa | signalé 2022 (description vidéo) | **faible** : une notice YouTube indexée, non vérifiée | SRC-C S2 |
| Marché Central (New Bell) | marché de gros et détail | New Bell | visites documentées 2020–2023 | moyen-fort | SRC-C S3 (journée au marché) + SRC-E [23] (reportage 2022) ; S4 ne mentionne qu'« une visite au marché » |
| Rond-point Deïdo, École Publique, Ndokoti | carrefours et points de correspondance moto-taxi | Deïdo / Ndokoti | diagnostic 2022 | moyen | SRC-C S6 (Banque mondiale) + SRC-C S2 ; **La Nouvelle Liberté** (même rond-point, 1996) : ne pas reproduire, sculpture originale exigée |
| Hôtel avec piscine et salle de sport, Akwa ; restaurant au bord du fleuve | loisirs | Akwa / bord du Wouri | pages de présentation actuelles | **faible** : auto-descriptions d'établissements, aucun nom à reprendre dans le jeu | SRC-C (seconde veille, `VEILLE_DOUALA.md:47-48`) — exemples documentaires seulement |
| IUC Douala (étudiants) | enseignement supérieur | Akwa | 2021–2024 | faible | SRC-C (troisième veille) |

**Types de lieux attestés par les sources ci-dessus** : voirie nommée et
hiérarchisée (`primary`, `secondary`, `tertiary`, `residential`,
`unclassified`, SRC-B) ; commerce de rue, boutiques et marchés (densité mesurée
d'Akwa dans SRC-D, visites au Marché Central dans SRC-C) ; transport collectif,
taxis et points de correspondance moto-taxi (SRC-C S5, S6 ; SRC-E) ;
administration et plateau historique (Bonanjo, SRC-D) ; édifice religieux
(cathédrale, SRC-D) ; enseignement supérieur (IUC, SRC-C, faible) ; loisirs
(hôtel avec piscine et salle de sport, restaurant au bord du fleuve — SRC-C,
faible) ; habitat dense d'immeubles mitoyens (SRC-D). **Non confirmés** :
« palais de sport » (aucune source du dépôt ne le mentionne) ; « port et
industrie » à Bonanjo ou Bonabéri (SRC-D décrit Bonanjo comme administratif,
sans port ; la colonne « Caractère » de SRC-D est une proposition artistique) ;
« École publique » comme type de lieu (c'est le nom d'un carrefour, SRC-C S6) ;
les types `hopital`, `mosquee`, `gare_taxi`, `universite` du jeu
(`routines.json:19-25`), qui restent des **types abstraits de simulation**, pas
des lieux réels relevés. Aucun commerce réel n'est nommé (par conception de
l'importateur, SRC-F) : le jeu ne doit pas en inventer en les faisant passer
pour réels.

## 5. Ce qui n'est pas vérifié — à dire clairement

- **Le type de lieu de chaque côté de rue** autour de l'ancrage n'est pas dans
  le dépôt : les données ne donnent que le tracé et la classe des voies. Les
  « côtés » du §4 (nord-ouest / sud-est pour l'avenue) sont des positions
  géométriques, pas des relevés de ce qui y est construit — la demande de la
  fiche reste à couvrir par une source publique extérieure.
- Un carrefour du tableau §4 est un **point commun à deux voies** dans
  `akwa.json` ; les boulevards à deux chaussées en ont plusieurs et un seul
  est donné. Leur statut (giratoire, feux, simple croisement) n'est pas dans
  les données.
- Les **noms de divisions** de `carte.json` n'ont été lus que partiellement :
  « Akwa » (`macrohood`, x = -407, z = -834) et « Lendi » (`locality`)
  y figurent bien, mais la liste complète n'a pas été extraite (§6).
- **Dates** : les « dates » des tableaux sont des dates de publication/mesure des sources, pas des dates de terrain ; aucune observation sur place n'a été faite.
- Les **types `macrohood`/`microhood`/`locality`** sont des sous-types de division Overture, pas des « types de lieux » au sens commercial : ne pas les confondre avec les fonctions urbaines du tableau §3.
- Hauteurs de bâtiments et largeurs de rues des données Overture sont **inventées ou par défaut** (`importer_douala.py:12-13,35-42`, `banc_rendu/README.md:22`) : ne pas les présenter comme des mesures.
- La notice « douche municipale d'Akwa », les pages de l'hôtel avec piscine et du restaurant au bord du fleuve, et les vlogs YouTube sont des **indices de conception**, pas des relevés : confiance faible, à recouper avant tout usage dans le scénario.

## 6. Limites de ce passage et suite possible

- Lecture statique uniquement : aucun script, aucun Godot, aucun réseau.
  `carte.json` (~19 700 car.) et `akwa.json` (~472 000 car.) sont des JSON
  d'une seule ligne ; les noms de voies du §4 sont désormais **exhaustifs**
  (comptage des 111 champs `"nom"` : 1 nom d'ensemble `akwa` + 94 tronçons
  nommés + 16 sans nom), mais les carrefours restent un échantillon
  pertinent relevé par recherche de motifs. Une extraction exhaustive
  (toutes les divisions avec types, toutes les étapes des itinéraires
  `akwa_bonapriso`/`akwa_deido`) demande un petit script Python —
  déjà proposé dans `coordination/propositions.json`.
- **Types de lieux** : la fiche demande le type réel des lieux autour des
  carrefours, avec deux références publiques. Cela exige le réseau ; selon
  `.agent/methode.md`, ChatGPT fait la recherche sur Douala. À défaut, le
  coordinateur peut scinder la fiche : rues et carrefours (relevés ici) d'un
  côté, types de lieux de l'autre.
- **Licence ODbL** : le texte de la licence n'a pas été relu (pas de réseau) ;
  les obligations du §2 viennent des notices du dépôt.

## 7. Sources primaires à citer dans le dépôt

- `ressources/registre.json` (fiche `overture:akwa-800m`), `prototypes/banc_rendu/donnees/LICENCE-DONNEES.txt`, `interface/README.md:64`, `tools/importer_douala.py:1-13,32-42,174-175`, `interface/outils/generer_carte.py:1-7,118-159`.
- `docs/VEILLE_DOUALA.md` (S1–S6), `docs/DIRECTION_ARTISTIQUE_DOUALA.md` (§ Quartiers, § Repères réels et droits, § Sources), `docs/TARIFS_ET_NEGOCIATION.md` (§ Sources), `docs/HABITANTS.md:116`, `prototypes/ville_3d/residents/data/routines.json`, `prototypes/ville_3d/monde_interface.gd:6`, `prototypes/ville_3d/interface/README.md:46`, `prototypes/ville_3d/README.md:28-30`, `docs/CAHIER_DES_CHARGES.md:44`, `docs/DECISIONS_RECENTES.md:7`.
