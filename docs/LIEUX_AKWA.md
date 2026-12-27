# Lieux réels d'Akwa et leur emplacement — relevé pour l'îlot Z0

Relevé documentaire demandé par la tâche T-198, réalisé le 27 décembre 2026, sans réseau : seules les sources déjà présentes dans le dépôt sont utilisées. Chaque lieu indiqué précise type, rue, côté, carrefour ou repères, date, confiance, source et licence. Ce qui n'est pas vérifié est dit explicitement ; rien n'est inventé pour combler un trou.

## 1. Ce qu'est réellement l'îlot Z0

- La rue d'essai de `prototypes/ville_3d` est une **adaptation fictive inspirée d'Akwa, non géolocalisée** (`prototypes/ville_3d/README.md:28`). Ses enseignes et ses lots (`TÉLÉPHONIE`, `PAPETERIE`, `BOULANGERIE`, `PIÈCES ET SERVICES`, `IMMEUBLE K.`, `SNACK DU COIN`, `SERVICES`, `TOUR BLEUE`, `PRESSING`, `BUREAUX`, `AUDIO PHOTO`, `ATELIER BÉA`, `LIBRAIRIE`, `CAFÉ`, `CHEZ LOUISE`, `OPTICIEN`, `ALIMENTATION`) sont des noms inventés du projet (`docs/AKWA_OBSTACLES.md`, tableau des lots).
- Le nom « Z0 » est un nom de projet : **aucune source publique ne le connaît**. C'est la raison pour laquelle une version précédente de cette tâche était bloquée ; ce document le traite en définissant Z0 par son ancrage réel dans le dépôt.
- La rue fictive est néanmoins **positionnée sur la vraie carte** : `ORIGINE_CARTE := Vector2(-277,-553)` mètres depuis 9,70° E, 4,045° N (`prototypes/ville_3d/monde_interface.gd:6`), soit environ **9,6975° E, 4,0500° N**, dans le quartier d'Akwa. `interface/README.md:46` confirme : « `ORIGINE_CARTE` place la rue d'essai sur la vraie carte ; cette rue est fictive. » Le même point sert d'origine aux itinéraires de la carte (`prototypes/ville_3d/interface/outils/generer_carte.py:152`).
- Ce point d'ancrage tombe **à l'intérieur de l'îlot de 800 m** du banc de rendu, centré sur 9,6955° E, 4,049° N (`prototypes/banc_rendu/README.md:3`, `prototypes/banc_rendu/donnees/akwa.json`, `centre_wgs84`). Le décalage calculé est d'environ +222 m à l'est et −111 m au nord du centre de cet îlot (est/sud en mètres locaux ; calcul issu des coordonnées du dépôt, pas un relevé de terrain).
- Les repères de mission (`tour`, `portail`, `boutique`, `taxi`, `voiture`) sont fictifs (`prototypes/akwa/contenu/akwa.json:6-11`, `docs/AKWA_TAXI.md:13`). « Le taxi jaune » est un repère de jeu, pas un point de stationnement relevé.

**Conséquence** : « type de lieu, rue, côté, carrefour » n'ont de sens réel qu'aux **abords** du point d'ancrage, pas pour la rue elle-même, qui ne coïncide avec aucune voie nommée du dépôt.

## 2. Sources utilisées, dates et licences

| Réf. | Contenu | Date | Licence / crédit |
|---|---|---|---|
| SRC-A | `interface/carte/carte.json` (noms de divisions, rues nommées, itinéraires) + `residents/data/routines.json` (centres de quartiers) + `interface/outils/generer_carte.py` | release Overture **2026-12-16.0**, accès déclaré **2026-12-25** (`ressources/registre.json`, fiche `overture:akwa-800m`) | **ODbL-1.0**, © contributeurs OpenStreetMap, Overture Maps Foundation ; la carte affiche déjà « © contributeurs OpenStreetMap » (`interface/ecrans/carte.gd:99`) |
| SRC-B | `prototypes/banc_rendu/donnees/akwa.json` : îlot de 800 m aux rues réelles d'Akwa, 1 016 bâtiments, noms de voies | release **2026-12-16.0**, accès **2026-12-25** | **ODbL-1.0**, `LICENCE-DONNEES.txt` : « © OpenStreetMap contributors, Overture Maps Foundation » ; le README signale aussi Google Open Buildings, Microsoft ML Buildings et quelques tronçons TomTom dans la provenance d'ensemble (`interface/README.md:64`) — la répartition exacte par tronçon n'est pas documentée, point à faire vérifier |
| SRC-C | `docs/VEILLE_DOUALA.md` : notices de vidéos publiques S1–S6 (descriptions indexées, aucun plan visionné), doc. Banque mondiale P167795 p. 186 (2022), JICA | consulté **2026-12-25** | pages publiques ; aucun média repris ; niveau de preuve = description, pas observation |
| SRC-D | `docs/DIRECTION_ARTISTIQUE_DOUALA.md` : densités bâties mesurées sur la carte Overture, repères sourcés (Wikipédia, Vinci, AFD), climat | **2026-12-25** | mesure ODbL pour la carte ; repères cités via sources publiques nommées |
| SRC-E | `docs/TARIFS_ET_NEGOCIATION.md` : sources datées 2016–2026 (presse, blogs, arrêtés) | recherche **2026-12-25** | pages publiques citées une à une |
| SRC-F | `tools/importer_douala.py` : même release Overture, mentionne que « aucun nom de commerce, téléphone ou personne n'est extrait » | version **2026-12-16.0** | ODbL-1.0 (`importer_douala.py:32,174-175`) |

**Obligations ODbL vérifiées avant réutilisation** (demande du critère) : la licence imposée par le projet est ODbL-1.0 pour les données OSM ; l'attribution « © contributeurs OpenStreetMap » est déjà affichée à l'écran et dans les fichiers de licence ; toute base dérivée publiée (`carte.json`, `batiments.bin`, `akwa.json`, et toute extraction future comme celle-ci) reste sous ODbL et doit être partagée avec la même licence (`interface/README.md:64`, `LICENCE-DONNEES.txt`). Les noms de rues et de quartiers sont des faits : les reprendre avec attribution suffit. **Aucun nom de commerce, logo ni visuel protégé n'est repris ici** : l'importateur ne conserve que les noms de voies publiques (`importer_douala.py:11-13`), et les enseignes du jeu sont inventées. Le jeu doit par ailleurs éviter « La Nouvelle Liberté » (rond-point Deïdo) : reproduction à but lucratif subordonnée à l'accord de l'auteur, signalé dans `docs/DIRECTION_ARTISTIQUE_DOUALA.md:88`.

## 3. Quartiers réels aux abords (échelle quartier)

Coordonnées = centres utilisés par le jeu, issues des données Overture/OSM (SRC-A ; `docs/HABITANTS.md:116` précise « © contributeurs OpenStreetMap, ODbL, via Overture Maps »). « Rive » = côté du Wouri selon `routines.json`. Caractère = colonne « Caractère » de SRC-D, qui est une **proposition artistique** à valider sur place.

| Quartier | lon / lat | Rive | Type de lieu (fonction) | Date | Confiance | Recoupement |
|---|---|---|---|---|---|---|
| **Akwa** | 9,6963 / 4,0525 | est | centre de commerces et services, immeubles mixtes (47 % du sol bâti mesuré) | 2026-12 | **fort** | SRC-A (coordonnées + division) + SRC-D (densité, caractère) + SRC-C S2 (douche municipale d'Akwa) |
| **Bonanjo** | 9,6865 / 4,0430 | est | centre administratif et des affaires, plateau historique (22 % bâti) | 2026-12 | **fort** | SRC-A + SRC-D + repères La Pagode et cathédrale (§4) |
| **Bonapriso** | 9,6930 / 4,0256 | est | résidentiel aisé, mixité à documenter | 2026-12 | moyen-fort | SRC-A + SRC-D ; « résidentiel aisé » = proposition du document, pas un recensement |
| **Deïdo** | 9,7152 / 4,0638 | est | ancien quartier dense et festif, carrefour (48 % bâti) | 2026-12 | **fort** | SRC-A + SRC-D + SRC-C S2, S6 (carrefour école publique, rond-point, points de correspondance moto-taxi) |
| **New Bell** | 9,7058 / 4,0315 | est | pôle marchand, très dense (48 % bâti) ; Marché Central | 2026-12 | **fort** | SRC-A + SRC-D + SRC-C S3, S4 (visites du marché) + SRC-E [23] |
| **Bépanda** | 9,7227 / 4,0565 | est | populaire et étudiant (37 % bâti) | 2026-12 | moyen-fort | SRC-A + SRC-D + SRC-C S1 (Bepanda Omnisport) |
| **Makepe** | 9,7410 / 4,0638 | est | résidentiel intermédiaire (39 % bâti) | 2026-12 | moyen | SRC-A + SRC-D ; division « Makepe » aussi dans `carte.json` (type `locality`) |
| **Ndokoti** | 9,7437 / 4,0434 | est | axe routier et marché de gros (embouteillages documentés) | 2026-12 | moyen-fort | SRC-A + SRC-C S1, S6 + SRC-E (reportage Pages Jaunes, pluies moto-taxis) |
| **Logpom** | 9,7712 / 4,0769 | est | résidentiel en croissance | 2026-12 | moyen | SRC-A + SRC-D (« en croissance » = lecture du document) |
| **Lendi** | 9,7753 / 4,1248 | est | périphérie nord, végétation haute | 2026-12 | moyen | SRC-A + SRC-D ; « Lendi » non listé dans les divisions lues de `carte.json` (fichier non entièrement lu, §6) |
| **Bonabéri** | 9,6650 / 4,0822 | **ouest** | industriel et populaire, rive droite du Wouri (35 % bâti) | 2026-12 | **fort** | SRC-A + SRC-D + `routines.json` (`rive: ouest`, `passage_pont: deido`) + SRC-E (budget Douala) |
| **PK12 à PK30** | 9,7937 / 4,0788 | est | route nationale et marché de bord de route | 2026-12 | moyen | SRC-A + SRC-D ; fourchette de repères PK, limites exactes à mesurer (`DECISIONS_RECENTES.md:7`) |

La carte du jeu (`interface/ecrans/carte.gd:4`) affiche ces quartiers et d'autres noms de divisions Overture (`Bali`, `Koumassi`, `Youpwè`, `Nkololoun`, `Camp Yabassi`, `Bassa`, `Bessengué`, `Logbaba`, `Bonamoussadi`, `New Deïdo`, `Nylon`, `Congo`, `Besséké`…) : ces noms viennent de `carte.json` (types observés : `macrohood`, `microhood`, `locality`), mais **la liste complète n'a pas pu être extraite ici** (§6).

## 4. Rues et repères réels dans l'emprise de l'îlot de 800 m

Emprise : 9,6655–9,7255° E, 4,045–4,053° N environ (800 m de côté autour de 9,6955 / 4,049). Le point d'ancrage de Z0 (9,6975 / 4,0500) y est inclus.

**Voies nommées relevées dans `akwa.json` (SRC-B)** — tronçons lus en tête de fichier, classes et revêtement tels qu'exportés :

| Rue | Classe Overture | Revêtement | Confiance |
|---|---|---|---|
| Boulevard du Président Ahmadou Ahidjo | `primary` | `paved` | fort (donnée cartographique + nommée dans le README du banc : « boulevard du Président Ahmadou Ahidjo et boulevard de la Liberté ») |
| Boulevard de la Liberté | — | — | moyen : cité par `banc_rendu/README.md:3`, tronçon non isolé dans la partie lue du JSON |
| Rue Brazza | `residential` | `paved` (et tronçon sans revêtement renseigné) | fort pour le nom, moyen pour l'emplacement exact |
| Rue Ernest Betote Akwa | `unclassified` | `paved` | fort pour le nom, moyen pour l'emplacement exact |
| Rue Alfred Saker | `residential` | `paved` | fort pour le nom, moyen pour l'emplacement exact |

**Repères réels documentés aux abords d'Akwa** (chacun avec ses propres sources publiques citées par SRC-D, sauf mention) :

| Repère | Type de lieu | Localisation | Date | Confiance | Source / licence |
|---|---|---|---|---|---|
| Cathédrale Saints-Pierre-et-Paul | édifice religieux, limite Akwa/Bonanjo | entre Akwa et Bonanjo | construite 1925–1930 | moyen-fort : une référence publique (Wikipédia) citée par SRC-D ; pas de seconde source indépendante dans le dépôt | SRC-D ; fait historique public |
| Temple du Centenaire | édifice commémoratif | Akwa | 1947 | moyen-fort : idem | SRC-D ; fait historique public |
| La Pagode (palais de Manga Ndumbe Bell) | édifice historique | Bonanjo | 1905 | moyen-fort : idem | SRC-D ; fait historique public — **ne pas reproduire** (droits, §2) |
| Ponts sur le Wouri (premier ~1950, second ~760 m) | infrastructure, vue depuis Bonabéri/Deïdo | traversée Wouri | ~1950 / récent (Vinci, AFD) | moyen-fort | SRC-D (Vinci, AFD) ; silhouettes à prévoir, pas de copie |
| Douche municipale d'Akwa | équipement municipal | Akwa | signalé 2022 (description vidéo) | **faible** : une notice YouTube indexée, non vérifiée | SRC-C S2 |
| Marché Central (New Bell) | marché de gros et détail | New Bell | visites documentées 2020–2023 | moyen-fort | SRC-C S3, S4 + SRC-E [23] (reportage 2022) |
| Rond-point Deïdo, École Publique, Ndokoti | carrefours et points de correspondance moto-taxi | Deïdo / Ndokoti | diagnostic 2022 | moyen | SRC-C S6 (Banque mondiale) + SRC-C S2 ; **La Nouvelle Liberté** (même rond-point, 1996) : ne pas reproduire, sculpture originale exigée |
| Bano Palace (piscine, fitness) ; The Wuri (restauration, bord du fleuve) | loisirs | Akwa / bord du Wouri | pages de présentation actuelles | **faible** : auto-descriptions d'établissements, aucun nom à reprendre dans le jeu | SRC-C (seconde veille) — exemples documentaires seulement |
| IUC Douala (étudiants) | enseignement supérieur | Akwa | 2021–2024 | faible | SRC-C (troisième veille) |

**Types de lieux réels confirmés aux abords**, adossés aux sources ci-dessus : voirie principale (`primary`/`residential`), commerce de rue et boutiques (densité Akwa + marchés), transport collectif et taxis/moto-taxis (points de correspondance), administration et édifices historiques (Bonanjo), culte (cathédrale), enseignement (école publique Deïdo, IUC), loisirs (palais de sport, berges), habitat dense (immeubles mitoyens), port et industrie (Bonanjo/Bonabéri, SRC-D + `routines.json`).

**Non confirmé** : aucun hôpital, mosquée nommée, gare routière ou aéroport n'est sourcé dans le dépôt pour les abords immédiats de Z0 ; les types `hopital`, `mosquee`, `gare_taxi`, `universite` du jeu (`routines.json:19-25`) restent des **types abstraits de simulation**, pas des lieux réels relevés. Aucun commerce réel n'est nommé (par conception de l'importateur, SRC-F) : le jeu ne doit pas en inventer en les faisant passer pour réels.

## 5. Ce qui n'est pas vérifié — à dire plainly

- **Aucun carrefour réel précis** autour du point d'ancrage n'est relevé : les coordonnées existent dans `akwa.json` (voies) et `carte.json` (rues, itinéraires), mais ces fichiers d'une seule ligne n'ont pas pu être transformés en liste exhaustive ici (pas d'interpréteur dans cet environnement ; §6).
- **Le « côté »** (rive ou côté de rue) des lieux n'a de sens qu'à l'échelle quartier (`rive` du tableau §3) ; pour les rues, le côté occupé par chaque bâtiment réel n'est pas relevé — seules les emprises existent dans les données.
- Les **noms de divisions** de `carte.json` au-delà du début du fichier n'ont pas été lus ; la présence d'« Akwa » comme division nommée dans cette liste n'est ni confirmée ni infirmée ici (les coordonnées du quartier, elles, sont sûres via `routines.json`).
- **Dates** : les « dates » du tableau sont des dates de publication/mesure des sources, pas des dates de terrain ; aucune observation sur place n'a été faite.
- Les **types `macrohood`/`microhood`/`locality`** sont des sous-types de division Overture, pas des « types de lieux » au sens commercial : ne pas les confondre avec les fonctions urbaines du tableau §3.
- Hauteurs de bâtiments et largeurs de rues des données Overture sont **inventées ou par défaut** (`importer_douala.py:12-13,35-42`, `banc_rendu/README.md:22`) : ne pas les présenter comme des mesures.
- La notice « douche municipale d'Akwa », les pages Bano Palace/The Wuri et les vlogs YouTube sont des **indices de conception**, pas des relevés : confiance faible, à recouper avant tout usage dans le scénario.

## 6. Limites de ce passage et suite possible

- Lecture statique uniquement : aucun script, aucun Godot, aucun réseau. `carte.json` (~19 700 car.) et `akwa.json` (~472 000 car.) sont des JSON d'une seule ligne ; seuls leurs débuts ont été lus. Une extraction complète (toutes les rues nommées, toutes les divisions avec types, les itinéraires `akwa_bonapriso`/`akwa_deido` et leurs étapes de rue) demande un petit script Python lisant ces fichiers — à proposer comme lot suivant.
- Pour un vrai « côté / carrefour » au niveau rue, il faudra soit exécuter ce script, soit une source complémentaire (relevé photo autorisé, ou export Overture `places`/`divisions` ciblé).

## 7. Sources primaires à citer dans le dépôt

- `ressources/registre.json` (fiche `overture:akwa-800m`), `prototypes/banc_rendu/donnees/LICENCE-DONNEES.txt`, `interface/README.md:64`, `tools/importer_douala.py:1-13,32-42,174-175`, `interface/outils/generer_carte.py:1-7,118-159`.
- `docs/VEILLE_DOUALA.md` (S1–S6), `docs/DIRECTION_ARTISTIQUE_DOUALA.md` (§ Quartiers, § Repères réels et droits, § Sources), `docs/TARIFS_ET_NEGOCIATION.md` (§ Sources), `docs/HABITANTS.md:116`, `prototypes/ville_3d/residents/data/routines.json`, `prototypes/ville_3d/monde_interface.gd:6`, `prototypes/ville_3d/interface/README.md:46`, `prototypes/ville_3d/README.md:28-30`, `docs/CAHIER_DES_CHARGES.md:44`, `docs/DECISIONS_RECENTES.md:7`.
