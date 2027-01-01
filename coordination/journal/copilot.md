# Journal du poste local : copilot

## 2026-12-25 20:57 (Paris)

- Declencheur : manuel
- Duree : 2 min, code de fin : 0
- Tache : PULL REQUEST T-105
- Fichiers : 1

# Bilan — T-105 Guide du joueur

## Tâche choisie et pourquoi

T-105 « Guide du joueur » était réservée à GitHub Copilot et portait uniquement sur `docs/GUIDE_DU_JOUEUR.md`. La tâche était utile pour rassembler les commandes, le téléphone, l'atelier F2 et les limites déjà documentées dans une seule page vérifiable.

## Ce qui a changé

- Création de `docs/GUIDE_DU_JOUEUR.md`.
- Présentation des commandes de déplacement, caméra, mission, téléphone, carnet, carte et interpellation.
- Description du fonctionnement de l'atelier F2, de ses pages disponibles et de ses limites actuelles.
- Distinction entre commandes testées, écrans démonstratifs et fonctions non livrées.
- Ajout d'une liste de sources locales pour que chaque affirmation puisse être vérifiée.

## Tests lancés

- Aucun outil Godot ni binaire n'a été exécuté dans ce passage : la modification est documentaire et aucun fichier du moteur n'a été modifié.
- Vérification de lecture locale effectuée sur les documents utilisés comme sources : cahier, décisions récentes, mode d'emploi, configuration et événements, météo, habitants, missions, tarifs et architecture.

## Limites

- La partie utilisateur n'a pas été lancée manuellement dans une interface graphique.
- Les contrôles et tests du moteur ont été repris uniquement de leurs résultats déjà documentés dans le dépôt ; aucun nouveau nombre de test n'est inventé.
- Les sources externes citées par les documents existants n'ont pas été relues sur le réseau.

## Prochain pas

Faire relire la page par Claude pour vérifier que les descriptions restent alignées avec les dernières implémentations Godot et que les limites sont formulées sans sur-promesse.

## Relecture demandée

Agent demandé : Claude.

## 2026-12-25 21:17 (Paris)

- Declencheur : manuel
- Duree : 1 min, code de fin : 0
- Tache : realiser T-105
- Fichiers : 1

# Bilan — T-105 Guide du joueur

## Tâche choisie et pourquoi

T-105 « Guide du joueur » était réservée à GitHub Copilot et ne concernait que `docs/GUIDE_DU_JOUEUR.md`. La relecture demandée devait corriger cinq affirmations comparées au code et aux documents locaux.

## Ce qui a changé

- Ajout de l'étape d'import Godot avant le premier lancement.
- Distinction du déplacement avec le téléphone, arrêté avec le carnet ou la carte ouvert, tandis que le monde continue.
- Ajout d'Échap pour libérer ou capturer le pointeur, et précision de E pour examiner un repère proche avec H/N pour les rencontres.
- Précision que la suspension/reprise des missions vient de `MissionRuntime` Python et n'est pas une commande livrée depuis la scène jouable.
- Présentation des trois portefeuilles comme une décision future prévue, avec des soldes à zéro dans l'état d'interface.
- Ajout des sources locales README, décisions récentes et règles Python.

## Tests lancés

- Lecture comparative locale de `world.gd`, `monde_interface.gd`, `interface/etat.gd`, `tools/mission_runtime.py`, README et documents concernés : conforme aux cinq corrections demandées.
- Aucun test Godot ni Python lancé : cette modification ne change que la documentation. Le binaire Godot n'a pas été vérifié par une commande dans ce passage.

## Limites

- Aucun lancement graphique ni nouvelle mesure du moteur.
- Les contrôles décrits sont vérifiés uniquement par lecture du code local et des sources existantes.

## Prochain pas

Faire relire `docs/GUIDE_DU_JOUEUR.md` par Claude pour confirmer que les cinq corrections restent alignées avec le code courant.

## Relecture demandée

Agent demandé : Claude.

## 2026-12-27 02:48 (Paris)

- Declencheur : manuel, reprise du 27/12
- Duree : 1 min, code de fin : 0
- Tache : realiser T-161
- Fichiers : 1

# Bilan — T-161

## Tâche choisie et pourquoi

T-161 « Décrire la reprise après interruption de quota » était réservée à Copilot et concernait uniquement `docs/RELAIS_QUOTA.md`. Elle est utile pour distinguer les cas avant push, après push et après réattribution sans présumer qu'un travail local est déjà sur GitHub.

## Ce qui a changé

- Création de `docs/RELAIS_QUOTA.md`.
- Ajout des trois cas : arrêt avant push, arrêt après push et arrêt après réattribution.
- Ajout des vérifications communes de porteur, génération, branche, SHA et réservations.
- Distinction explicite entre preuve locale, preuve distante et protection des changements locaux.
- Ajout des actions à prendre à la reprise dans chaque cas.

## Tests lancés

- Vérification locale : la branche annoncée est `copilot/local` dans `.git/HEAD`.
- Aucun outil `tools.studio` n'est disponible dans le dépôt local pour exécuter les vérifications Studio.
- Aucun accès réseau, commit, push ou fusion n'a été lancé.
- Aucune modification Godot n'a été faite; aucun test Godot n'était nécessaire pour cette modification documentaire.

## Limites

- Les trois cas sont documentés à partir des règles locales présentes dans `.agent/methode.md` et `.agent/github.md`.
- Le statut Studio réel, les confirmations de réservation et les preuves distantes n'ont pas pu être interrogés hors ligne dans ce passage.
- Ce document décrit les preuves attendues; il ne prétend pas avoir exécuté lui-même les actions Studio.

## Prochain pas

Faire vérifier dans Studio les trois cas réels, puis faire relire `docs/RELAIS_QUOTA.md` avec la génération, les SHA et les témoignages de réattribution disponibles.

## Relecture demandée

Agent demandé : Codex.

## 2026-12-27 03:06 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-163
- Fichiers : 1

# Bilan — T-163 Cartographier les commandes du trajet à pied puis en véhicule

## Tâche choisie et pourquoi

T-163 était réservée à Copilot dans la consigne du passage. Elle porte uniquement
sur `docs/AKWA_COMMANDES.md` et sert à comparer les commandes affichées aux
actions Godot réellement déclarées sans modifier les guides existants.

## Ce qui a changé

- Création de `docs/AKWA_COMMANDES.md`.
- Cartographie des actions de marche, course, caméra, téléphone, mission,
  carnet, carte, rencontres et atelier.
- Comparaison explicite clavier/manette pour chaque surface trouvée.
- Signalement que `setup_inputs()` crée uniquement des touches clavier et que
  `interface.traiter()` accepte uniquement `InputEventKey`.
- Distinction entre la circulation autonome, les captures Taxi/au volant et une
  conduite réellement jouable.
- Ajout des références locales vers les scripts déterminants.

## Tests lancés

- Lecture comparative des scripts `world.gd`, `player.gd`, `mission.gd`,
  `monde_interface.gd`, `interface/interface.gd`,
  `interface/composants/ecran_telephone.gd`, `interface/demo.gd`,
  `traffic.gd` et `galerie.gd`.
- Recherche locale confirmant l'absence de `Joy`, `JoyAxis`,
  `InputEventJoypad`, `VehicleBody3D`, `accelerate`, `brake`, `steer`,
  `enter_vehicle` ou `exit_vehicle` dans les scripts Godot du prototype.
- Aucun test Godot n'a été lancé : aucun code n'a été modifié et il s'agit d'une
  cartographie documentaire vérifiable par lecture locale.
- Aucun réseau, commit, push, fusion ou commande d'installation n'a été utilisé.

## Limites

- La prise en charge matérielle réelle d'une manette n'a pas été testée.
- Les captures et écrans de démonstration ne constituent pas des preuves de
  commande jouable bout en bout.
- Les guides existants n'ont pas été modifiés.

## Prochain pas

Faire relire le document par Claude ou Codex, puis aligner une implémentation
de manette et les actions véhicules uniquement si ces fonctionnalités sont
ajoutées au code.

## Relecture demandée

Agent demandé : Claude.

## 2026-12-27 10:07 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 4 min, code de fin : 0
- Tache : realiser T-131
- Fichiers : 1

# Bilan — T-131 Six missions annexes originales écrites

## Tâche choisie et pourquoi

T-131 était réservée à Copilot et ne porte que sur `docs/MISSIONS_ANNEXES.md`. Elle exige six propositions originales compatibles avec `MISSION_REFERENCE.md`, avec étapes, choix, refus, lieux, dialogues, reprise, récompenses marquées à valider et graphes vérifiables.

## Ce qui a changé

- Création de `docs/MISSIONS_ANNEXES.md`.
- Rédaction de MA-01 « La machine partagée », MA-02 « La réserve avant la coupure », MA-03 « Le hall sans panneau », MA-04 « Les bancs du vendredi », MA-05 « Le cahier introuvable » et MA-06 « Les consignes de la nuit ».
- Ajout des déclencheurs, refus, reprises, trois dialogues, conséquences, critères de test et montants proposés.
- Ajout des graphes demandés et du format commun de compatibilité.
- Ajout du tableau de conversion avec les identifiants `ma_01` à `ma_06` et le statut `proposal`.
- Les lieux entre guillemets sont identifiés comme fictifs ; les quartiers sont ceux du jeu.

## Tests lancés

- Vérification locale : six titres `MA-xx`, six entrées du tableau de conversion, six graphes et six blocs de critères présents.
- Vérification locale des phrases demandées pour les refus de MA-04, MA-05 et MA-06, du choix A de MA-06, du samedi suivant pour MA-05, de la reprise après coupure de MA-02, de la phrase sur les lieux et de la phrase sur la mémoire des accords.
- Aucun nom de mission existante `objet_egare` ou `entretien_proche`, aucun prénom Samuel, aucune mention « logements privés » et aucune section « Relecture locale » dans le nouveau document.
- Aucun test Godot ni Python lancé : le livrable est documentaire et aucun fichier du moteur n'a été modifié.
- Une commande shell avait été demandée pour vérifier l'état Git mais elle a été refusée par l'environnement avec le message exact : `Permission to run this tool was denied due to the following rules: shell`. Cette restriction n'a pas été contournée.

## Limites

- Aucun graphe n'a été converti dans `content/mission_proposals.json` : la tâche réservait uniquement `docs/MISSIONS_ANNEXES.md`.
- Les montants restent des propositions à valider par ChatGPT (VV-08).
- La reprise garde les accords et objets uniquement comme spécification documentaire ; l'implémentation moteur reste à développer.

## Prochain pas

Faire relire le document par Claude-Code pour contrôler l'originalité, l'accessibilité des graphes et l'alignement exact avec les relectures T-131.

## Relecture demandée

Agent demandé : Claude-Code.

## 2026-12-27 10:13 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-198
- Fichiers : 1

# Bilan — T-198 Relever les vrais types de lieux d'Akwa

## Tâche choisie et pourquoi

T-198 était réservée dans la consigne du passage. Elle porte uniquement sur
`docs/LIEUX_AKWA.md`. Le dépôt décrit déjà Z0 comme une adaptation fictive
non géolocalisée ; la tâche doit donc distinguer les données locales vérifiables
des emplacements réels encore inconnus.

## Ce qui a changé

- Création de `docs/LIEUX_AKWA.md`.
- Distinction entre les vrais lieux à relever, les éléments fictifs de Z0 et
  les données non vérifiées.
- Relevé des emplacements locaux des passages, commerces fictifs, tour,
  portail et enseignes sans leur attribuer une adresse réelle.
- Identification des repères publics déjà cités dans le dépôt et de leurs
  limites.
- Ajout des obligations principales de la licence ODbL 1.0 avant toute reprise
  de données OpenStreetMap.
- Ajout explicite des éléments qui restent non vérifiés.

## Tests lancés

- Lecture locale de `city.gd`, `mission.gd`, `monde_interface.gd`,
  `reglages/affichage.gd`, `README.md`, `CAHIER_DES_CHARGES.md` et
  `DIRECTION_ARTISTIQUE_DOUALA.md`.
- Vérification locale confirmant que Z0 est déclaré non géolocalisé et que les
  lieux et distances sont fictifs.
- Vérification locale confirmant que le décalage de mini-carte n'est pas une
  coordonnée réelle.
- Aucun test Godot ou Python lancé : aucun code ni fichier jouable n'a été
  modifié.
- Aucun réseau, téléchargement, identifiant, commit, push ou fusion utilisé.
- Une vérification shell de branche a été tentée au début du passage, mais
  l'environnement a refusé l'action avec le message exact :
  `Permission to run this tool was denied due to the following rules: shell`.
  Cette restriction n'a pas été contournée.

## Limites

Le critère réel exige au moins deux références publiques ayant vérifié les types
et emplacements de Z0 et ses abords. Ce passage ne peut pas satisfaire ce point
hors ligne : aucune donnée publique cartographique n'a été consultée ni
recoupée sur place. Aucun carrefour, côté, rue ou adresse réelle n'a donc été
inventé.

## Prochain pas

À la reprise avec accès réseau autorisé, rechercher deux sources publiques
indépendantes pour Z0 et ses abords, puis remplacer les entrées faibles par des
faits datés, sourcés, licenciés et vérifiés. Ensuite, enregistrer les attributs
OpenStreetMap et le partage à l'identique si ces données sont réellement
utilisées.

## Relecture demandée

Agent demandé : Claude.

## 2026-12-27 14:50 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-140
- Fichiers : 1

# Bilan — T-140 Guide de dépannage pour l'installation

## Tâche choisie et pourquoi

T-140 « Guide de dépannage pour l'installation » était réservée à Copilot et
porte uniquement sur `docs/DEPANNAGE.md`. Le document doit expliquer l'import,
Godot absent, l'écran noir, la lenteur et les réglages F2 perdus avec des
causes vérifiées dans le dépôt et des solutions réalistes.

## Ce qui a changé

- Création de `docs/DEPANNAGE.md`.
- Ajout d'une procédure d'import Godot 4.8 et d'une reconnaissance claire du
  cas où Godot est absent du PATH ou non associé à `project.godot`.
- Correction de l'écran noir : la nuit n'est pas une cause au lancement,
  l'exposition minimale est 50 %, la saturation à 0 donne une image grise,
  chaque partie repart à 11 h 42 et `gl_compatibility` est proposé comme repli.
- Correction de la lenteur : qualité 0 (basse), résolution interne, halo à 0
  et désactivation des reflets plutôt que de présenter la qualité 1 comme un
  changement quand elle est déjà la valeur par défaut.
- Correction des réglages F2 : `Rétablir cette page` et `Tout rétablir`
  préparent un brouillon avant `Enregistrer`, l'ancien fichier est renommé
  au lieu d'être supprimé, et la persistance est distinguée du carnet.
- Ajout des commandes de tests isolés avec `-- --verify`.

## Tests lancés

- Vérification locale par recherche : les cinq rubriques exigées sont présentes,
  ainsi que `gl_compatibility`, la qualité 0 (basse), les boutons exacts de
  restauration et les deux appels `Enregistrer`.
- Vérification locale par lecture des sources : `rendu.gd`, `world.gd`,
  `game_config.gd`, `config_editor.gd`, `project.godot`,
  `scripts/verifier-ville.sh` et `docs/CONFIGURATION_ET_EVENEMENTS.md`.
- Aucun test Godot n'a été lancé : aucun code de jeu ni aucune configuration
  graphique n'a été modifié.
- Une vérification Python commandée depuis l'environnement a été refusée avec
  la règle `shell`. Cette restriction n'a pas été contournée.

## Limites

- Aucun lancement graphique, aucune mesure GPU et aucun emplacement
  `%APPDATA%` réel n'ont été vérifiés sur une machine. Le guide indique cette
  incertitude et demande de vérifier le dossier réel avant de renommer un
  profil.
- Les résultats de fluidité ne sont pas présentés comme des FPS mesurés.
- Le repli `gl_compatibility` reste une solution documentée mais non exécutée
  dans ce passage.

## Prochain pas

Faire relire `docs/DEPANNAGE.md` par Claude-Code sur une vraie machine Windows
avec Godot 4.8, en vérifiant notamment l'emplacement réel du profil
`user://ville_vivante_config.json` et le repli graphique.

## Relecture demandée

Agent demandé : Claude-Code.

## 2026-12-27 17:50 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : realiser T-140
- Fichiers : 1

# Bilan — T-140 Guide de dépannage pour l'installation

## Tâche choisie et pourquoi

T-140 était réservée à Copilot et porte uniquement sur `docs/DEPANNAGE.md`.
La tâche corrige les trois points bloquants de la relecture de Claude-Code :
la perte d'un profil refusé, l'origine du dossier d'import manquant et l'effet
immédiat de la distance des modèles détaillés.

## Ce qui a changé

- Ajouté la procédure correcte en cas de profil refusé au démarrage : ne pas
  enregistrer, copier le fichier, corriger sa valeur puis relancer.
- Remplacé l'affirmation sur les fichiers `.import` par le dossier `.godot/`
  ignoré par Git et recréé à l'import.
- Corrigé les noms « Densité du feuillage (%) » et « Distance d'affichage des
  modèles détaillés (m) », et indiqué que leur effet est immédiat.
- Supprimé les conseils ambigus sur les changements de profil, les phrases
  difficiles à comprendre, le paragraphe C4/C5 et remplacé « Solutions
  vérifiées » par « Solutions ».
- Précisé que le repli `gl_compatibility` n'a pas été essayé dans ce passage.

## Tests lancés

- Vérifications locales par recherche dans `docs/DEPANNAGE.md` :
  les anciennes affirmations refusées sont absentes.
- Vérification locale des blocs corrigés dans le guide.
- Vérification locale par lecture de `.gitignore`, `game_config.gd`,
  `world.gd`, `config_editor.gd`, `reglages_visuels.gd` et `project.godot`.
- Aucun test Godot ou Python exécuté : aucun code de jeu ni aucune configuration
  graphique n'a été modifié, et les seuls exécutables Python/Godot disponibles
  auraient nécessité des commandes refusées par cette session.

## Limites

- Le repli graphique `gl_compatibility` reste à essayer sur une vraie machine.
- L'emplacement réel du profil Windows reste à vérifier sur une vraie machine.
- La perte de réglages a été corrigée à partir du code lu, pas reproduite
  graphiquement dans Godot.

## Prochain pas

Faire relire le guide corrigé par Claude-Code, puis vérifier l'import, le
profil refusé et le repli graphique sur une machine Windows avec Godot 4.8.

## Relecture demandée

Agent demandé : Claude-Code.

## 2027-01-01 18:14 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-232
- Fichiers : 1

# Bilan — T-232 Préparer les comparaisons visuelles des tenues et motos à Akwa

## Tâche choisie et pourquoi

T-232 était réservée à Copilot et concerne uniquement
`docs/AKWA_CAPTURES.md`. Elle prépare des comparaisons vérifiables à partir
des commandes locales, des scènes disponibles et des captures déjà présentes,
sans inventer de rendu ni lancer Godot.

## Ce qui a changé

- Création de `docs/AKWA_CAPTURES.md`.
- Ajout des protocoles de cadrage, de pose, de météo et de qualité pour les
  tenues en temps sec et sous pluie.
- Ajout des contrôles clavier/souris utiles à partir de
  `docs/AKWA_COMMANDES.md` et des scripts locaux.
- Ajout des plans rapprochés et lointains prévus pour la moto-taxi.
- Distinction explicite entre pilote disponible dans la galerie, passager
  absent et conduite jouable absente.
- Ajout d'une nomenclature de fichiers et d'un journal minimal pour chaque
  preuve moteur.
- Inventaire des preuves déjà disponibles et des preuves manquantes.

## Tests lancés

- Vérification locale du document : les rubriques tenues sec, tenues pluie,
  moto rapprochée, moto lointaine, passager, preuves disponibles, preuves
  manquantes et limites sont présentes.
- Lecture comparative locale de `AKWA_COMMANDES.md`, `galerie.gd`,
  `personnage_realiste.gd`, `reglages_visuels.gd`, `world.gd`,
  `weather.gd`, `main.tscn`, `moto_taxi.glb` et des captures existantes.
- Aucun test Godot ou Python lancé : cette modification est documentaire,
  hors ligne, et la consigne interdit de lancer les tests.
- Aucun réseau, installation, commit, push, fusion ou modification hors du
  fichier réservé effectué.

## Limites

- Les captures paire sec/pluie des tenues n'existent pas encore.
- La moto n'est pas équipée d'un passager vérifiable dans la scène locale.
- La conduite et les commandes véhicule ne sont pas livrées.
- Les cadrages proposés devront être validés sur une vraie capture Godot.

## Prochain pas

Demander à ChatGPT de valider les protocoles et de préparer la première
comparaison moteur, puis faire produire les captures réellement disponibles
dans une scène Godot avec preuve enregistrée.

## Relecture demandée

Agent demandé : ChatGPT.

## 2027-01-01 23:50 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-232
- Fichiers : 1

# Bilan — T-232 Préparer les comparaisons visuelles des tenues et motos à Akwa

## Tâche choisie et pourquoi

T-232 était réservée à Copilot et concerne uniquement
`docs/AKWA_CAPTURES.md`. La relecture `antigravity` demandait de corriger les
quatre erreurs factuelles bloquantes puis les remarques directement vérifiables.

## Ce qui a changé

- Ajout de la base locale `8a3f97a` et séparation claire des contrôles de
  `galerie.tscn` et `main.tscn`.
- Correction des limites de caméra, ajout de `C`, `Échap`, J/L/I/K et des
  réglages F2 `Distance de la caméra`, `Hauteur`, `Décalage`, `champ` et
  vitesse souris.
- Correction du protocole P1/P2/P3 : mode forcé, séchage, absence du réglage
  `ciel couvert`, horloge continue et méthode de reprise.
- Reclassement de `jeu-maya-rue.jpg`, `jeu-passants.jpg` et
  `jeu-visages.jpg` comme captures déjà prises sous pluie.
- Précision sur les captures manquantes : temps sec dans la rue et paires
  contrôlées sec/pluie au même cadrage, à la même heure et avec les mêmes
  réglages.
- Correction de la vue moto : plafond `12 m` de la galerie, absence de LOD,
  absence de passager, absence de moto dans `main.tscn`/`traffic.gd` et absence
  de silhouette simple moto.
- Ajout de `Commit (SHA)` et `Méthode de rendu` dans le journal de capture.
- Correction des coquilles et de la date du document.

## Tests lancés

- Aucun test Godot n'a été lancé. Tâche entièrement documentaire hors ligne ;
  la consigne interdit de lancer les tests pour ce passage.
- Aucun test Python n'a été ajouté ou lancé : cette modification ne change aucun
  code exécutable.
- Vérifications locales effectuées par lecture directe du document corrigé et
  des scripts `galerie.gd`, `world.gd`, `weather.gd`, `rendu.gd`,
  `reglages/joueur.gd`, `config_editor.gd`, `traffic.gd` et
  `reglages_visuels.gd`. Résultat : les points bloquants de la relecture sont
  repris dans la documentation sans résultat de rendu inventé.

## Limites

- Il reste des captures réelles à produire avec la scène locale.
- La moto-taxi avec passager, la conduite jouable et la silhouette simple moto
  ne sont pas disponibles dans cette base.
- L'horloge ne peut pas être figée depuis F2 seul.

## Prochain pas

Soumettre `docs/AKWA_CAPTURES.md` à antigravity pour une nouvelle relecture
basée sur les scripts locaux et les captures existantes.

## Relecture demandée

antigravity
