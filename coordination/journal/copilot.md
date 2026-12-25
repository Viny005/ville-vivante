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
