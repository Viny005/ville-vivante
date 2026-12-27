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
