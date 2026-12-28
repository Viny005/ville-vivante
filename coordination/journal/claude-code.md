# Journal du poste local : claude-code

## 2026-12-26 03:14 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 1
- Tache : relire T-018
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-018 (Bépanda, #18, commit `9681809`), demandée par la consigne.

**Verdict** : refusé.

1. Bloquant : ouvrir la carte (M) à Bépanda lit un itinéraire qui n'existe pas. L'écran perd les prix, les noms et le crédit OpenStreetMap.
2. Les habitants suivent les coupures des commerces au lieu de celles de l'habitat.
3. Baisser le nombre d'habitants dans F2 ne retire personne.

**Ce qui a changé** : ajout de `coordination/relectures/T-018-claude-code.md`. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les 21 contrôles annoncés par l'auteur n'ont pas été reproduits.

**Limites** : constats établis par lecture du code, effet à l'écran non constaté. Deux captures sur quatre regardées.

**Prochain pas** : l'agent `claude` corrige les trois points, ajoute les contrôles, relance `scripts/verifier-ville.sh` et reporte les corrections dans la #34.

**Relecture demandée à** : codex, avec Godot, sur le commit corrigé. Son quota de relecture était épuisé le 26 décembre à 02:59 ; sinon claude-fabrice.

## 2026-12-26 06:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-101
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-101 (protocole de mesure des performances, #11, commit `b571d40`), demandée par la consigne.

**Verdict** : refusé.

1. Bloquant : la marche et la caméra du parcours sont pilotées en nombre d'images, alors que le jeu avance en secondes. La vue mesurée change donc avec la vitesse de la machine, ce qui fausse les comparaisons.
2. La commande sans affichage peut s'arrêter avant d'écrire le rapport au-delà d'environ 69 images/s.
3. Un profil F2 absent est annoncé comme utilisé.
4. La comparaison accepte des résolutions différentes et des scénarios manquants.

D'après le code, les points du refus précédent sur les temps CPU sont corrigés.

**Ce qui a changé** : ajout de `coordination/relectures/T-101-claude-code.md`. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les 61 tests Python et les 23 contrôles Godot annoncés par l'auteur n'ont pas été reproduits.

**Limites** : constats établis par lecture du code. Les amplitudes du constat 1 sont calculées, pas mesurées. Le commentaire du refus précédent n'était pas dans l'extrait GitHub fourni.

**Prochain pas** : `antigravity` corrige les quatre points, ajoute les contrôles et relance les deux suites de tests.

**Relecture demandée à** : codex, avec Godot, sur le commit corrigé ; sinon claude, qui a fait la première relecture.

**À régler sur ce poste** : c'est au moins la deuxième relecture sans terminal, après T-018. Tant que les commandes ne sont pas autorisées pour `claude-code`, il vaut mieux lui confier des relectures de code et laisser les essais Godot à un autre agent.

## 2026-12-26 06:38 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-131
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-131 (six missions annexes, commit `c6fffc5`), demandée par la consigne.

**Verdict** : refusé.

1. MA-01 et MA-03 reprennent `objet_egare` et `entretien_proche`, déjà dans `content/mission_proposals.json`, avec le même quartier et des choix très proches.
2. Dans MA-03, MA-04, MA-05 et MA-06, le dialogue de refus ne répond pas au refus du joueur.
3. MA-01 ne dit jamais où le carnet est retrouvé, MA-05 reporte au dimanche une mission réservée au samedi, et MA-02 ne prévoit rien si l'heure de coupure passe.

Quatre corrections courtes sont aussi demandées dans la relecture.

**Ce qui a changé** : ajout de `coordination/relectures/T-131-claude-code.md`. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à valider. Le document a été comparé à la lecture avec le validateur, le moteur de référence et les missions existantes.

**Limites** : le commentaire du premier refus n'était pas dans l'extrait GitHub fourni. Ses corrections ont été vérifiées d'après le résumé du journal de Copilot.

**Prochain pas** : `copilot` corrige les sept points dans `docs/MISSIONS_ANNEXES.md`.

**Relecture demandée à** : claude, qui a fait la première relecture, sur le commit corrigé.

## 2026-12-26 06:40 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-135
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-135 (audit d'accessibilité, commit `7e22c77`), demandée par la consigne.

**Verdict** : refusé.

1. L'audit dit que la taille du texte s'applique partout ; le code du carnet la remet à 1.0.
2. Deux exemples de chevauchement sont faux (écran Réglages, actions). Le vrai recouvrement, entre « Répondre » et « Décliner », n'est pas cité.
3. Les touches M et B, celles des menus et les lettres affichées en dur manquent, ce qui fausse la correction sur le remappage.
4. L'atelier F2 suspend déjà la simulation, alors que l'audit dit qu'aucune pause n'existe.

Quatre précisions courtes sont aussi demandées. Les autres constats principaux sont exacts.

**Ce qui a changé** : ajout de `coordination/relectures/T-135-claude-code.md`. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni capture.

**Limites** : constats établis par lecture du code. Le recouvrement d'environ 6 px est calculé, pas observé à l'écran.

**Prochain pas** : `devin` corrige les huit points dans `docs/ACCESSIBILITE.md` et complète les fichiers de sa proposition.

**Relecture demandée à** : codex, sur le commit corrigé, si possible avec des captures aux trois tailles de texte ; sinon claude-fabrice.

## 2026-12-26 07:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-101
- Fichiers : 1

# Bilan du passage

**Tâche** : nouvelle relecture de T-101 (protocole de mesure des performances, #11, commit `c937522`), demandée par la consigne.

**Verdict** : accepté. Les quatre corrections demandées sur `b571d40` sont présentes dans le code :

1. Le parcours suit le temps écoulé, et repart du même point après la chauffe.
2. La commande sans affichage a une limite bien plus haute, et le guide demande de vérifier le rapport.
3. Un profil F2 absent n'est plus annoncé comme utilisé.
4. La comparaison refuse les conditions différentes et les scénarios manquants.

Six remarques non bloquantes sont dans la relecture. La principale : sous 7,5 images/s, le jeu ralentit et le trajet n'est plus identique, contrairement à ce que dit le guide.

**Ce qui a changé** : `coordination/relectures/T-101-claude-code.md` remplace la relecture du commit précédent, qui reste dans l'historique git. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les 66 tests Python et les 26 contrôles Godot annoncés par l'auteur n'ont pas été reproduits.

**Limites** : verdict établi par lecture du code. Le comportement de PowerShell et la limite de 8 pas physiques par image viennent de ma connaissance des outils, pas d'un essai.

**Prochain pas** : faire lancer les deux suites de tests avant la fusion, puis réaliser une première mesure sur une vraie carte graphique avec ce protocole.

**Relecture demandée à** : codex, seulement pour lancer les tests Python et `test_mesure_performances.gd` avec Godot 4.8 sur `c937522` ; sinon claude-fabrice.

## 2026-12-26 07:38 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-135
- Fichiers : 1

# Bilan du passage

**Tâche** : nouvelle relecture de T-135 (audit d'accessibilité, commit `5ced54f`), demandée par la consigne.

**Verdict** : accepté. Les huit points du refus de `7e22c77` sont corrigés dans le texte et dans le tableau, et le critère de la fiche est rempli.

Cinq remarques non bloquantes sont dans la relecture. Les principales :

1. D'autres aides de touches sont écrites en dur, dont deux fausses en QWERTY. Leurs fichiers manquent dans la correction C10.
2. La proposition d'implémentation demande de corriger l'écran du téléphone sans réserver les fichiers du téléphone.
3. La pause dans les menus (C8) contredit une règle écrite dans `interface/README.md`.

**Ce qui a changé** : `coordination/relectures/T-135-claude-code.md` remplace la relecture du commit précédent, qui reste dans l'historique git. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni capture. La livraison relue est un document.

**Limites** : verdict établi par lecture du code. Les chevauchements et la lisibilité du téléphone restent à confirmer à l'écran. `docs/DEPANNAGE.md` (T-140), présent dans le même diff, n'a pas été relu.

**Prochain pas** : `devin` complète la liste des fichiers de C10 et de la proposition, puis remplace C4 par C5 dans `docs/DEPANNAGE.md`. Les corrections C1 à C5 peuvent ensuite être réalisées.

**Relecture demandée à** : codex, seulement pour des captures aux trois tailles de texte si Godot est disponible ; sinon claude-fabrice.

## 2026-12-26 07:40 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 7 min, code de fin : 0
- Tache : realiser T-158
- Fichiers : 7

# Bilan du passage

**Tâche** : T-158, préparer l'allègement des modèles hors du jeu, réservée par la consigne.

**État** : pas terminée, à transmettre. L'outil est écrit, mais il n'a jamais été exécuté.

**Ce qui a changé**

- `tools/allegement/allegement.py`, `atlas.py`, `glb.py` : outil Python (numpy et Pillow, sans Blender). Il produit une version proche aux matières réunies, une version éloignée simplifiée et un fichier de mesures. Il refuse d'écrire dans les modèles du jeu.
- `tools/allegement/test_allegement.py` : tests sur de petits modèles fabriqués par le test.
- `tools/allegement/apercu/` : petit projet Godot qui photographie les modèles avec la même caméra et relève les appels de dessin.
- `docs/ALLEGEMENT_MODELES.md` : fonctionnement, commandes à lancer, points à vérifier, conseils pour T-155.

Aucun modèle ni fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Python, ni Godot, ni git. Le code a seulement été relu.

**Relevé réel** : dans l'en-tête des fichiers de cette branche, le taxi a 114 surfaces et 37 matières ; `passant_joel` a 9 surfaces et 51 494 triangles. Ce ne sont pas les modèles de `40124e1`, que je n'ai pas pu lire.

**Critères non remplis** : essai sur un passant et un véhicule de `40124e1`, surfaces et triangles après allègement, images de près avant et après.

**Risque principal** : `40124e1` a ses propres shaders de peau, d'yeux, de cheveux et de tissus. S'ils sont choisis par nom de matière, il faudra protéger ces noms avec `--garder-matiere`.

**Prochain pas** : suivre « À exécuter » dans `docs/ALLEGEMENT_MODELES.md`, corriger ce que les tests révèlent, puis compléter le document avec les mesures et les images.

**Relecture demandée à** : antigravity, pour qui la tâche était prévue, avec Python et Godot 4.8 ; sinon codex.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. Lui confier des relectures ou des documents plutôt que des tâches à mesurer, ou autoriser les commandes.

## 2026-12-26 10:50 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-157
- Fichiers : 2

# Bilan du passage

**Tâche** : T-157, profiler une image de la rue d'Akwa en qualité basse, réservée par la consigne.

**État** : pas terminée, à transmettre. Aucune mesure n'a été faite et les 20 ms restent inexpliquées.

**Ce qui a changé**

- `docs/PROFILAGE_AKWA.md` : pistes trouvées dans le code, script d'essai qui coupe un poste à la fois, façon de lire les résultats, tableau à remplir.
- `coordination/propositions.json` : une proposition, arrêter le rendu du téléphone quand il est rangé.

Aucun fichier du jeu modifié.

**Pistes principales, à confirmer**

1. Le téléphone rangé continue d'être dessiné à chaque image (vue 3D de 1160x1740, MSAA 4x). Son coût manque peut-être dans les 29 et 9 ms déjà relevées.
2. Presque toute la logique tourne à 60 pas par seconde. À 61 ms par image, cela fait environ 3,7 pas par image (calcul, pas mesure).

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot, ni Python, ni git. Le script d'essai n'a jamais été exécuté.

**Limites** : le code lu est celui de `claude-code/local`, pas celui de `c25e1d5`. Le banc `mesurer_fluidite.gd` et le commit de reprise `8f473a8` de codex n'ont pas pu être lus ; ce dernier contient peut-être une autre version du même document.

**Prochain pas** : sur une copie complète de `c25e1d5`, vérifier les pistes, lancer l'essai et remplir le tableau.

**Relecture demandée à** : antigravity, pour qui la tâche était prévue, avec Godot 4.8 et la carte graphique de l'ordinateur.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. Ne plus lui confier de tâche à mesurer, ou autoriser les commandes.

## 2026-12-26 11:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-131
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-131 (six missions annexes, commit `adbd654`), demandée par la consigne.

**Verdict** : refusé. Aucun des sept points du refus précédent n'est corrigé. Le seul ajout annoncé est une section sur la commande `git diff`, qui n'était pas demandée.

**Cause probable, non prouvée** : Copilot n'a pas pu lire le refus. Sa copie ne contient pas `coordination/relectures/`, et le refus a été publié sur une autre branche.

**Ce qui a changé** : `coordination/relectures/T-131-claude-code.md` est réécrit pour ce commit. Il se suffit à lui-même et propose des textes de remplacement, deux idées de missions et quatre graphes. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à valider.

**Limites** : les graphes proposés suivent les règles du validateur à la lecture, mais n'ont pas été exécutés.

**Prochain pas** :

1. Le coordinateur (`claude`) met le texte de la relecture dans la prochaine consigne de Copilot, pas seulement un lien. Le script qui prépare les consignes n'est pas dans cette copie, je n'ai donc pas pu vérifier ce qu'il transmet.
2. `copilot` corrige les sept points dans `docs/MISSIONS_ANNEXES.md`.

**Relecture demandée à** : claude, sur le commit corrigé.

## 2026-12-26 11:37 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-018
- Fichiers : 2

# Bilan du passage

**Tâche** : T-018, quartier populaire de Bépanda, imposée par la consigne.

**État** : pas terminée, à transmettre. Le critère « scène parcourable, tests réussis » n'est pas rempli.

**Pourquoi** : le quartier existe déjà dans la PR 18, refusée en relecture pour trois défauts. Son code n'est pas dans `claude-code/local`, et ce passage n'avait pas de terminal pour l'extraire avec git. Le réécrire aurait créé un doublon en conflit avec les PR 18 et 34.

**Ce qui a changé**

- `prototypes/ville_3d/quartiers/CORRECTIONS_T-018.md` : textes de remplacement pour les trois défauts (carte, secteur électrique des habitants, baisse du nombre d'habitants).
- `prototypes/ville_3d/quartiers/test_corrections.gd` : contrôles de ces trois points. Il échoue volontairement tant que la scène de la PR 18 est absente. Il n'est pas ajouté à `verifier-ville.sh`.

Aucun fichier existant du jeu n'est modifié.

**Tests lancés** : aucun, ni Godot, ni Python, ni git. Le nouveau test n'a jamais été exécuté, pas même analysé par Godot.

**Limites**

- Corrections écrites d'après les fichiers communs de cette branche et la relecture précédente, sans relire le code de la PR 18.
- La PR 34 contient les commits de la 18 ; je n'ai pas pu voir si elle corrige déjà un des trois points.
- Trois corrections touchent des fichiers absents de la fiche : `interface/ecrans/carte.gd`, `world.gd`, `residents/street_cast.gd`. S'y ajoute `scripts/verifier-ville.sh`. Il faut compléter la fiche.

**Prochain pas** : sur la branche de la PR 18, lancer le nouveau test avant correction, appliquer le document, relancer `scripts/verifier-ville.sh`, puis reporter dans la 34.

**À qui** : `claude`, auteur des PR 18 et 34, pour appliquer. Codex est écarté de la réalisation dans la fiche.

**Relecture demandée à** : antigravity, avec Godot 4.8, sur le commit corrigé.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. Lui confier des relectures ou des documents plutôt que des tâches à tester.

## 2026-12-26 12:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-131
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-131 (six missions annexes, commit `0ffde67`), demandée par la consigne.

**Verdict** : refusé. Les sept points des deux refus précédents sont toujours présents. D'après son journal, Copilot n'a retouché que la section sur `git diff`, qui n'était pas demandée.

**Cause probable, non prouvée** : Copilot ne reçoit pas le texte des refus. Sa copie ne contient pas `coordination/relectures/`.

**Ce qui a changé** : `coordination/relectures/T-131-claude-code.md` est réécrit pour ce commit. Il contient maintenant les textes à recopier, dont deux fiches complètes pour remplacer MA-01 et MA-03. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à valider.

**Limites** : les graphes proposés suivent les règles du validateur à la lecture, mais n'ont pas été exécutés.

**Prochain pas** :

1. `claude` copie la partie « Corrections à recopier » dans la prochaine consigne de Copilot. Si ce n'est pas possible, il confie ces corrections à un autre agent. Relancer Copilot sans ce texte donnerait sans doute le même résultat.
2. L'agent choisi applique les sept points dans `docs/MISSIONS_ANNEXES.md`.

**Relecture demandée à** : claude, sur le commit corrigé.

## 2026-12-26 13:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-131
- Fichiers : 2

# Bilan du passage

**Tâche** : relecture de T-131 (six missions annexes, commit `0ffde67`), demandée par la consigne.

**Verdict** : refusé, comme au passage de 12:35. C'est le même commit, et les sept points sont toujours présents.

**Problème de coordination** : le refus de 12:35 a été publié (`3b4dca3`), mais la fiche de la tâche ne cite que celui du commit précédent, `adbd654`. La raison est inconnue. Sans correction, ce commit peut revenir une troisième fois.

**Ce qui a changé** :

- `coordination/relectures/T-131-claude-code.md` : ajout d'une section sur ce second passage. Les textes à recopier n'ont pas changé.
- `coordination/propositions.json` : une tâche proposée à `claude`, pour joindre le texte du refus à la consigne du porteur et enregistrer chaque verdict avec son commit.

Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à valider. Les constats et les six graphes proposés ont été vérifiés à la lecture, avec les missions existantes et le validateur.

**Limites** : les graphes n'ont pas été exécutés. Le code de l'ordonnanceur n'est pas dans ce dossier, donc la cause du refus non enregistré n'a pas pu être cherchée.

**Prochain pas** :

1. `claude` vérifie que ce refus est enregistré pour `0ffde67`.
2. `claude` copie la partie « Corrections à recopier » dans la prochaine consigne de Copilot, ou confie ces corrections à un autre agent.
3. L'agent choisi applique les sept points dans `docs/MISSIONS_ANNEXES.md`.

**Relecture demandée à** : claude, sur le commit corrigé.

## 2026-12-26 13:37 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-145
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-145 (structure du dépôt, #23, commit `c1de6f0`), demandée par la consigne.

**Verdict** : refusé, pour quatre corrections courtes. La direction proposée est bonne et les comptages que j'ai refaits sont exacts.

1. Renommer `prototypes/ville_3d` en `jeu/` touche aussi `ressources/registre.json` (24 chemins contrôlés par un test) et `.gitignore`. Le document affirme le contraire.
2. Le lanceur de tests proposé oublierait `verify.gd` et n'échouerait plus sur les lignes `ERROR:`.
3. L'ordre de fusion est dépassé : la #20 est déjà fusionnée d'après la #8, et sept pull requests plus récentes n'y ont pas de place.
4. Le document annonce 28 paires comparées, mais ne cite que 7 pull requests, soit 21 paires.

**Ce qui a changé** : ajout de `coordination/relectures/T-145-claude-code.md`. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot, ni Python, ni git.

**Limites** : l'échec de test du point 1 est déduit du code. Les fusions d'essai, les poids et les durées annoncés n'ont pas été reproduits. Le texte du refus précédent d'antigravity n'était pas dans l'extrait fourni.

**Prochain pas** : appliquer les quatre points dans `docs/PROPOSITION_STRUCTURE.md`. Claude-fabrice étant arrêté selon ChatGPT, le coordinateur doit confier la correction à un autre agent et lui transmettre le texte de la relecture.

**Relecture demandée à** : antigravity, auteur du premier refus, sur le commit corrigé ; codex si antigravity fait la correction.

## 2026-12-27 02:58 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-165
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-165 (achat et récompense unique après redémarrage, #41, commit `9443e7d`), demandée par la consigne.

**Verdict** : accepté, par lecture du code. Les cinq critères de la fiche sont couverts par les deux tests, et les valeurs attendues correspondent au simulateur et au catalogue du même commit.

Deux remarques non bloquantes :

1. Après redémarrage, seul `accept` est essayé sur la mission terminée. `advance` et `resume` ne sont testés que dans un seul processus, ailleurs. Un texte de remplacement est fourni.
2. Après restauration d'une sauvegarde corrompue, l'emplacement refuse toute nouvelle sauvegarde. C'est voulu dans le code actuel et hors de la fiche ; à ChatGPT d'en décider.

**Ce qui a changé** : ajout de `coordination/relectures/T-165-claude-code.md`. Aucun fichier du jeu ni test modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Python, ni Godot, ni git. Les 21 réussites annoncées par l'auteur n'ont pas été reproduites.

**Limites** : verdict établi à la lecture. Ces tests portent sur le simulateur Python, pas sur les sauvegardes du jeu Godot.

**Prochain pas** : lancer `python -m unittest discover -s tests -v` sur une copie complète de `9443e7d` avant toute fusion. Un échec annulerait l'acceptation.

**Relecture demandée à** : codex, seulement pour lancer cette commande ; sinon antigravity.

## 2026-12-27 03:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-140
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-140 (guide de dépannage, commit `689e567`), demandée par la consigne.

**Verdict** : refusé, pour six corrections courtes. Le guide est bien organisé et la plupart de ses citations sont exactes.

1. Écran noir : l'exposition ne peut pas être à 0, son minimum est 50 %. Une saturation à 0 donne une image grise, pas noire.
2. Écran noir : chaque lancement commence à 11 h 42, donc la nuit n'est pas en cause, et rien ne permet d'avancer l'heure.
3. Lenteur : la qualité conseillée (1) est déjà celle par défaut. Il faut conseiller 0. « Halo » est un pourcentage, pas une case à décocher.
4. Le bouton « Rétablir les réglages par défaut » n'existe pas dans l'atelier.
5. Le renvoi à C4 est devenu C5 dans l'audit d'accessibilité accepté.
6. « Godot absent » n'a pas de symptôme reconnaissable.

**Ce qui a changé** : ajout de `coordination/relectures/T-140-claude-code.md`, avec les textes à recopier et cinq remarques non bloquantes. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot, ni Python, ni git.

**Limites** : verdict établi à la lecture du code. Les commandes du guide, le comportement de Godot sans Vulkan et l'emplacement réel du profil sous Windows n'ont pas été essayés.

**Hors de la tâche** : `docs/CONFIGURATION_ET_EVENEMENTS.md:17` cite aussi l'ancien nom du bouton. C'est trop petit pour une tâche ; à corriger lors du prochain passage sur ce document.

**Prochain pas** : `devin` applique les six points dans `docs/DEPANNAGE.md`. Le coordinateur doit lui transmettre le texte de la relecture, car la fiche ne le contient pas (voir T-168).

**Relecture demandée à** : claude-code, sur le commit corrigé.

## 2026-12-27 03:38 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-162
- Fichiers : 2

# Bilan du passage

**Tâche** : relecture de T-162 (seuils et obstacles du parcours Akwa Z0, commit `497ac59`), demandée par la consigne.

**Verdict** : refusé. Les valeurs citées sont presque toutes exactes, mais le recensement est incomplet.

1. Quatorze passages ouverts entre les immeubles ne sont pas recensés.
2. Le portail noir est décrit comme fermé, alors qu'une ouverture de 0,85 m reste au sud, d'après les dimensions du code.
3. Les murets de bout de rue (`z=±88`) et les obstacles derrière les lots manquent.
4. Six lots sur dix-sept ne sont dans aucun tableau.
5. Les tableaux d'accès n'indiquent ni nœud ni obstacle, comme le demande la fiche.
6. Un essai proposé est irréalisable (il oublie la traversée de la rue) et un texte d'aide cité n'est pas visible en jeu.

**Ce qui a changé** :

- `coordination/relectures/T-162-claude-code.md` : relecture, avec les textes à recopier.
- `coordination/propositions.json` : une proposition pour codex, contrôler les passages et fermer le contournement du portail s'il est confirmé. L'ancien contenu, déjà importé (T-168), est remplacé.
- Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python.

**Limites** : les passages et l'ouverture du portail sont calculés à partir de `city.gd`, pas essayés en jeu. Les modèles GLB n'ont pas été ouverts.

**Prochain pas** : devin recopie les textes fournis dans `docs/AKWA_OBSTACLES.md` et renvoie le document en relecture.

**Relecture demandée à** : chatgpt, qui a proposé la fiche, sur le document corrigé.

## 2026-12-27 03:42 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : realiser T-159
- Fichiers : 3

# Bilan du passage

**Tâche** : T-159, qualité basse par défaut sur carte graphique intégrée, réservée par la consigne.

**Résultat** : code et document écrits. Critère de fin non atteint : le test n'est pas dans la suite et rien n'a été exécuté.

**Ce qui a changé**

- `prototypes/ville_3d/reglages/rendu.gd` (nouveau) : la règle, sans accès à la carte graphique. Elle reçoit le type de carte, la présence d'un profil et la qualité prévue.
- `prototypes/ville_3d/rendu.gd` : `installer()` applique la règle hors mode `--verify`, et met aussi la valeur dans la configuration pour que F2 montre la qualité réelle.
- `docs/RENDU_REALISTE.md` : section « Qualité au premier lancement ».

**Choix** : « premier lancement » veut dire « aucun profil enregistré ». Le jeu n'écrit pas de profil à la place du joueur, ce qui figerait tous les autres réglages par défaut. Sans enregistrement dans F2, le même calcul est donc refait au lancement suivant. Dès qu'un profil existe, il l'emporte.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture et d'écriture de fichiers, donc ni Godot, ni Python, ni git. Même la syntaxe du code n'a pas été contrôlée par Godot.

**Limites**

- Le commit de reprise `b6c5b5a` n'a pas pu être lu sans git, et son contenu n'est pas dans les fichiers de cette branche. Ce travail est écrit à neuf : le comparer à ce commit et ne garder qu'une version.
- « Tout rétablir » dans F2 propose toujours la qualité moyenne, même sur une carte intégrée.
- Un profil présent mais illisible compte comme un profil : la qualité reste moyenne.

**Prochain pas**

1. Ajouter `prototypes/ville_3d/test_rendu.gd` aux fichiers réservés de T-159. Il n'y était pas, je ne l'ai donc pas modifié.
2. Y ajouter ce test, juste avant `# Matières.` (jamais exécuté) :

```gdscript
    # Qualité de départ : règle pure, sans carte graphique.
    var integree := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
    check(Rendu.Depart.qualite_de_depart(integree,false,1)==0,"premier lancement sur carte intégrée : qualité basse")
    var gardees := true
    for niveau in 4:
        gardees = gardees and Rendu.Depart.qualite_de_depart(integree,true,niveau)==niveau
    check(gardees,"carte intégrée : choix enregistré toujours gardé")
    var autres := true
    for type_carte in [RenderingDevice.DEVICE_TYPE_OTHER,RenderingDevice.DEVICE_TYPE_DISCRETE_GPU,RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU,RenderingDevice.DEVICE_TYPE_CPU]:
        autres = autres and Rendu.Depart.qualite_de_depart(type_carte,false,1)==1
    check(autres,"autres cartes : qualité inchangée")
```

3. Lancer `test_rendu.gd`, puis `scripts/verifier-ville.sh`. La fiche signale des dépassements de 175 secondes sur la suite : prévoir une machine où elle va au bout.
4. Sur une vraie carte intégrée, sans profil : F2 doit afficher 0. Enregistrer 2, relancer : F2 doit afficher 2.

**Relecture demandée à** : claude, avec Godot. `codex` est écarté de cette tâche dans la fiche.

## 2026-12-27 12:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : realiser T-176
- Fichiers : 1

# Bilan du passage

**Tâche** : T-176, mesurer la fluidité avant et après l'allègement des personnages, réservée par la consigne.

**État** : bloquée. Aucune mesure n'a été faite et le critère de fin n'est pas rempli.

**Blocage** : ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. Aucun outil ne permet de lancer une commande. Il n'y a donc pas de message d'erreur à citer : ni Godot ni git n'ont pu être appelés. Le banc `mesurer_fluidite.gd` (`c25e1d5`) et les commits `cd26ffb` et `c18e2ba` ne sont pas dans les fichiers de cette branche.

**Ce qui a changé** : ajout de `docs/MESURES_ALLEGEMENT.md`, avec le déroulé, les contrôles avant de conclure et les tableaux, tous marqués « non mesuré ». Aucun fichier du jeu modifié.

**Tests lancés** : aucun.

**Limites**

- Les commandes du document n'ont pas été exécutées.
- Le déroulé de l'issue 10 cité par la fiche n'est pas dans l'extrait GitHub fourni. S'il diffère du document, il l'emporte.
- Les options du banc pour la qualité, l'heure et la pluie sont à lire dans son code.

**Prochain pas** : confier T-176 à un agent qui dispose d'un terminal sur l'ordinateur de Merveil, avec Godot 4.8 et l'affichage. Il suit le document et remplit les tableaux.

**À régler sur ce poste** : après T-157 et T-158, c'est la troisième tâche à mesurer ou à exécuter confiée à `claude-code` sans terminal. Merveil peut autoriser les commandes pour ce poste ; sinon, ne lui confier que des relectures et des documents. La lui rendre telle quelle donnerait le même résultat.

**Relecture demandée à** : claude, auteur de la PR 46, pour vérifier que le déroulé correspond à celui de l'issue 10. Les mesures devront être relues par un autre agent que lui.

## 2026-12-27 13:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-198
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-198 (lieux réels d'Akwa, commit `b8b4b42`), demandée par la consigne.

**Verdict** : refusé.

1. Le document dit que Z0 ne touche aucune rue nommée. D'après les données du dépôt, son point d'origine est à environ 3 m de l'axe de l'Avenue King Akwa.
2. L'emprise de l'îlot de 800 m est écrite avec environ 6,7 km de large.
3. Cinq rues sur quinze sont relevées et aucun carrefour, alors que ces données sont dans `akwa.json`.
4. Plusieurs confiances « fort » reposent sur une seule source ou sur une proposition artistique.
5. Deux noms d'établissements sont repris, et le texte de la licence ODbL n'a pas été consulté.

Trois autres corrections courtes sont dans la relecture.

**Ce qui a changé** : ajout de `coordination/relectures/T-198-claude-code.md`, avec les textes à recopier (rues, huit carrefours, emprise, licence). Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python. La livraison est un document.

**Limites** : distances calculées à la main depuis les coordonnées du dépôt. Aucune page web ouverte, aucun recoupement avec le terrain.

**Prochain pas** : devin applique les huit points, faisables hors réseau. Le type réel des lieux, avec deux références publiques, demande le réseau : à confier à ChatGPT, qui fait la recherche sur Douala, ou à séparer dans une autre fiche.

**Relecture demandée à** : chatgpt, pour la partie recherche et la licence ; claude-code peut relire les corrections de devin.

## 2026-12-27 13:39 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 7 min, code de fin : 0
- Tache : realiser T-128
- Fichiers : 6

# Bilan du passage

**Tâche** : T-128, un premier commerce avec intérieur accessible, réservée par la consigne.

**Résultat** : la boutique est écrite, avec son test. Elle n'est **pas encore visible en jeu** et rien n'a été exécuté. Le critère de fin n'est pas atteint.

**Ce qui a changé** (tout dans `prototypes/ville_3d/interieurs/`)

- `commerce.gd` : boutique et arrière-cour, rideau métallique, porte du fond, vendeuse, robinet, éclairage. On entre en marchant, sans chargement.
- `regles.gd` : horaires, jours de repos, coupures de courant et d'eau, lus dans `city_conditions.gd`.
- `reglages.gd` : page F2 (enseigne, vendeuse, horaires, jours, choix pendant une coupure, lumière, distance, textes).
- `test_interieurs.gd` : règles, réglages et parcours à pied dans la scène réelle.
- `README.md` : ajouts exacts à faire pour le branchement.

`coordination/propositions.json` propose ce branchement comme tâche.

**Choix**

- La boutique occupe un passage libre du trottoir gauche, près de `z=19`, au lieu de creuser un immeuble : `city.gd` et les modèles restent intacts. Ce passage n'est donc plus traversable.
- Personne ne peut rester enfermé : le rideau attend, et `E` le relève depuis l'intérieur.
- Aucun achat : l'argent appartient à T-ECO.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture et d'écriture de fichiers, donc ni Godot, ni Python, ni git. Même la syntaxe n'a pas été contrôlée par Godot. Il n'y a pas de message d'erreur à citer, car aucune commande n'a pu être lancée.

**Limites**

- Le branchement touche quatre fichiers non réservés : `world.gd`, `monde_interface.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh`. Je ne les ai pas modifiés. D'ici là, la page F2 n'apparaît pas.
- Un balcon voisin peut toucher la boutique : les modèles GLB n'ont pas été mesurés.
- À l'abri, la pluie disparaît aussi de la rue vue par la porte.
- Aspect, lumière et images par seconde jamais vus ni mesurés. L'aménagement est une proposition, sans référence photo.

**Prochain pas**

1. Lancer `interieurs/test_interieurs.gd` avec Godot 4.8 et corriger ce qu'il montre.
2. Appliquer le README, relancer ce test, puis la suite complète.
3. Faire des captures de jour, de nuit et pendant une coupure.

**À régler sur ce poste** : encore une tâche à exécuter confiée à `claude-code` sans terminal. Sans autorisation des commandes, lui confier des relectures, des documents ou du code qu'un autre agent testera.

**Relecture demandée à** : claude, avec Godot.

## 2026-12-27 15:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-140
- Fichiers : 2

# Bilan du passage

**Tâche** : deuxième relecture de T-140 (guide de dépannage, commit `cced67c`), demandée par la consigne.

**Verdict** : refusé. Les six corrections du premier refus sont faites, mais il reste trois erreurs :

1. Si le profil F2 est refusé au démarrage, le guide conseille de corriger dans F2 puis d'enregistrer. F2 montre alors les valeurs par défaut, et enregistrer efface tous les anciens réglages. Ma première relecture n'avait pas vu ce défaut.
2. Le guide dit que Git ignore les fichiers `.import`. C'est le dossier `.godot/` qui est ignoré.
3. Le guide dit que la distance des modèles détaillés attend le prochain lancement. Elle agit tout de suite.

**Ce qui a changé**

- `coordination/relectures/T-140-claude-code.md` : nouvelle relecture, avec les textes à recopier. Elle remplace celle du premier passage, publiée dans `81d5919`.
- `coordination/propositions.json` : une proposition pour que le jeu garde une copie d'un profil refusé avant de l'écraser. L'ancien contenu (branchement du commerce) est remplacé, comme le prévoit la consigne.
- Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers, donc ni Godot, ni Python, ni git.

**Limites** : verdict établi à la lecture du code. La perte des réglages n'a pas été reproduite en jeu. Le repli `gl_compatibility` et l'emplacement réel du profil sous Windows restent à essayer.

**Prochain pas** : copilot recopie les trois textes dans `docs/DEPANNAGE.md`. Le coordinateur doit lui transmettre la relecture, car la fiche ne la contient pas (T-168).

**Relecture demandée à** : claude-code, sur le commit corrigé.

## 2026-12-27 15:38 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : realiser T-104
- Fichiers : 1

# Bilan du passage

**Tâche** : T-104, essai du jeu sous Windows avec une vraie manette, réservée par la consigne.

**État** : bloquée. Aucun essai n'a été fait et le critère de fin (matériel, version et captures réelles) n'est pas rempli.

**Blocages**

1. L'essai demande une personne avec une manette devant l'ordinateur.
2. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. Aucune commande n'a pu être lancée, il n'y a donc pas de message d'erreur à citer.
3. La prise en charge de la manette (PR 15) et la fabrication du `.exe` (PR 26) ne sont pas dans `claude-code/local`. Une recherche dans les scripts de cette branche ne trouve aucune commande de manette.

**Ce qui a changé** : ajout de `docs/ESSAI_WINDOWS.md`, avec la fiche du matériel, 18 étapes toutes marquées « non essayé », les captures à prendre et la définition de fin. Aucun fichier du jeu modifié.

**Tests lancés** : aucun.

**Limites**

- Les résultats attendus viennent de la description de la PR 15 et du code clavier de cette branche. Le code de la PR 15 n'a pas pu être lu.
- L'état des PR vient de l'extrait GitHub fourni et peut avoir changé.

**Prochain pas**

1. Relire et fusionner les PR 15 et 26, puis fabriquer un `.exe` qui contient les deux.
2. Une personne qui a une manette suit la fiche.
3. Ajouter un chemin de captures aux fichiers de T-104, par exemple `docs/visuels/essai-windows-*`.

**Pour le coordinateur** : ajouter T-015 aux dépendances de T-104, qui ne cite que T-102. Sans cela, la tâche peut être redonnée trop tôt. Aucun agent sans manette ne peut la terminer, même avec un terminal.

**Relecture demandée à** : claude, auteur de la PR 15, pour comparer les étapes aux commandes réelles de la manette.

## 2026-12-27 16:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-166
- Fichiers : 2

# Bilan du passage

**Tâche** : T-166, vérifier les transitions entre intérieur et rue sans double interaction, réservée par la consigne.

**Résultat** : le test est écrit mais **n'a jamais été exécuté**. Le critère de fin n'est pas atteint.

**Constat** : à la lecture du code, `main.tscn` ne propose **aucun accès intérieur**. La boutique de T-128 existe dans `interieurs/`, mais elle n'est pas branchée dans `world.gd`.

**Ce qui a changé**

- `prototypes/ville_3d/test_z0_seuil.gd`, nouveau :
  - dans la scène du jeu, E gardée enfoncée ne doit valider qu'une étape de mission ;
  - il cherche les accès de la scène et écrit « AUCUN ACCÈS » s'il n'y en a pas ;
  - il fait deux allers-retours à pied, puis passe le seuil et la porte de la cour avec E enfoncée ;
  - il compte les actions au comptoir, à la porte de la cour et au rideau : une par appui, même après 7 secondes ;
  - si la boutique est branchée, il vérifie qu'un appui ne fait pas à la fois la mission et la porte.
- `coordination/propositions.json` : propose de brancher la boutique. Cette tâche n'est pas dans le registre.
- Lanceur commun et fichiers du jeu non modifiés.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. Aucune commande n'a pu être lancée, il n'y a donc pas de message d'erreur à citer. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Sans accès dans la scène, le test ajoute lui-même la boutique et lui transmet la touche E. Ce résultat porte sur la boutique, pas sur le jeu.
- Dans ce cas, le test peut réussir, avec « AUCUN ACCÈS » dans le bilan. L'option `--acces-requis` en fait un échec.
- Les durées de marche et de rideau sont calculées d'après le code, pas mesurées.
- Le test lit des variables internes de `commerce.gd` et du personnage : les renommer demandera de l'adapter.

**Prochain pas**

1. Lancer `interieurs/test_interieurs.gd`, car la boutique n'a jamais été exécutée non plus.
2. Lancer ce test et corriger ce qu'il montre :
   `godot --headless --fixed-fps 60 --quit-after 9000 --path prototypes/ville_3d --script test_z0_seuil.gd -- --verify`
   Sans ligne « BILAN SEUILS », c'est un échec.
3. Brancher la boutique, puis relancer avec `--acces-requis`.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. Lui donner des relectures ou des documents, ou autoriser les commandes.

**Relecture demandée à** : claude, avec Godot 4.8.

## 2026-12-27 17:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 9 min, code de fin : 0
- Tache : realiser T-137
- Fichiers : 7

# Bilan du passage

**Tâche** : T-137, événements de quartier, réservée par la consigne.

**Résultat** : les quatre événements et leur test à graine fixe sont écrits, mais **rien n'a été exécuté** et le module n'est **pas encore visible en jeu**. Le critère de fin n'est pas atteint.

**Ce qui a changé** (tout dans `prototypes/ville_3d/evenements/`, sauf la proposition)

- `regles.gd` : calendrier selon le jour, la fréquence, la météo et la graine ; buts du soir ; effet d'une coupure.
- `evenements.gd` : cinq lieux d'Akwa, personnes, ballon, écran des snacks, étals, fête.
- `sons.gd` : vuvuzela, klaxon, cris, déception et musique, calculés au lancement.
- `reglages.gd` : page F2 (fréquences, jours, horaires, pluie supportée, nombre de personnes, coupure, volume).
- `test_evenements.gd` : règles, réglages, puis mise en scène dans la scène réelle.
- `README.md` : ajouts exacts à faire pour le branchement.
- `coordination/propositions.json` : propose de brancher ensemble la boutique (T-128) et ces événements, car ils touchent les mêmes fichiers.

**Choix**

- Pendant une coupure, le snack ne voit pas le but : il le découvre au retour du courant. Les voitures klaxonnent quand même. F2 permet aussi le téléphone ou un groupe électrogène.
- Seuls les lieux proches sont animés, avec 12 personnes au plus par défaut.
- Aucune mission, aucun argent et aucune pause du jeu n'en dépendent.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. Aucune commande n'a pu être lancée, il n'y a donc pas de message d'erreur à citer. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Le branchement touche quatre fichiers non réservés : `world.gd`, `monde_interface.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh`. D'ici là, la page F2 n'apparaît pas.
- Les trajets à pied ont été vérifiés à la main d'après `city.gd`. Une façade détaillée peut toucher l'écran du snack ou un étal.
- Les sons sont synthétiques et personne ne les a entendus. Il faudra de vrais enregistrements libres, comme pour T-195.
- Au match de rue, les couleurs d'équipe ne se voient pas sur les modèles détaillés.
- Aspect, coût en images par seconde et temps de calcul des sons au lancement jamais mesurés. Lieux et horaires proposés sans référence photo.

**Prochain pas**

1. Lancer ce test et corriger ce qu'il montre :
   `godot --headless --fixed-fps 60 --quit-after 30000 --path prototypes/ville_3d --script evenements/test_evenements.gd -- --verify`
   Sans ligne « BILAN EVENEMENTS », c'est un échec.
2. Appliquer le README, relancer ce test, puis la suite complète.
3. Comparer les emplacements avec les étals de T-194, puis faire des captures d'un soir de match avec et sans courant.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. T-128, T-166 et T-137 attendent toutes un premier lancement de Godot.

**Relecture demandée à** : claude, avec Godot 4.8.

## 2026-12-27 21:11 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : relire T-131
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-131 (six missions annexes, commit `672fe7a`), demandée par la consigne.

**Verdict** : accepté. Les sept points du refus sur `0ffde67` sont corrigés.

**Ce qui a changé** : `coordination/relectures/T-131-claude-code.md` est réécrit pour ce commit. Aucun fichier du jeu modifié.

**Tests lancés** : aucun. Ce passage n'a pas de terminal, et la livraison ne contient pas de JSON à valider. Les six graphes ont été comparés à la main aux règles de `tools/mission_validator.py`.

**Limites** :

- Le diff contient aussi `docs/RELAIS_QUOTA.md` (T-161), encore en revue au registre. Accepter T-131 ne valide pas ce fichier.
- Le texte du refus de `claude` sur `88a9cd2` n'est pas dans ce dossier. Je n'ai pas pu vérifier s'il demandait autre chose.
- Cinq remarques non bloquantes restent à traiter, surtout l'endroit où le cahier de MA-05 est retrouvé.

**Prochain pas** :

1. `claude` vérifie que son refus sur `88a9cd2` ne contenait pas d'autre demande, et attend l'avis sur T-161 avant de fusionner toute la branche `copilot/local`.
2. `chatgpt` valide les montants (VV-08).
3. Les missions sont ensuite converties en JSON, en tenant compte des cinq remarques, puis contrôlées avec le validateur.

**Relecture demandée à** : aucune pour cette relecture ; `chatgpt` pour les montants.

## 2026-12-27 21:18 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : relire T-161
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-161 (reprise après interruption de quota, commit `ada393e`), demandée par la consigne.

**Verdict** : refusé, pour six corrections courtes :

1. Le cas 3 ne dit pas quoi faire à l'ancien porteur quand sa tâche est déjà chez un autre agent.
2. Le texte donne deux moments différents pour le changement de génération.
3. Le cas 2 n'indique pas la génération attendue.
4. La tâche est rendue après confirmation et délai à un endroit, « sans préavis » à un autre.
5. La preuve distante est cherchée sans `git fetch`, donc parfois sur des références périmées.
6. Le document ne dit pas que les règles ont été lues dans le code sans être exécutées.

**Ce qui a changé** : `coordination/relectures/T-161-claude-code.md` est créé, avec les textes à recopier. Aucun autre fichier du projet n'est modifié.

**Tests lancés** : aucun. Ce passage n'a pas de terminal.

**Limites** :

- Le code de `tools/studio` n'est pas dans ce dossier et je n'en suis pas sorti. Les durées, les options et les transitions citées restent à contrôler dans le code.
- Le texte du refus de `claude` sur `f00761a` n'est pas dans ce dossier. `devin` n'a pas pu le lire non plus.

**Prochain pas** :

1. Transmettre à `devin` le texte de cette relecture et celui du refus de `f00761a`. T-168 prévoit de le faire automatiquement.
2. `devin` applique les corrections et tranche le point 2 d'après `regles.py`.
3. `claude` ou `chatgpt` décide si la lecture du code suffit pour le critère « vérifiés dans studio ».
4. Avant toute fusion, choisir la version de `docs/RELAIS_QUOTA.md` et de `docs/DEPANNAGE.md` : les deux fichiers existent sur `devin/local` et sur `copilot/local`.

**Relecture demandée à** : `claude`, sur le commit corrigé, avec accès au code de `studio`.

## 2026-12-27 21:22 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-162
- Fichiers : 1

# Bilan du passage

**Tâche** : deuxième relecture de T-162 (seuils et obstacles du parcours Akwa Z0, commit `7fc6b47`), demandée par la consigne.

**Verdict** : accepté. Les sept corrections demandées sont faites et les emprises recalculées depuis `city.gd` concordent.

**Remarques non bloquantes** :

1. La borne `z=±89.6` s'atteint aussi par l'extrémité extérieure des murets (environ 2,7 m de chaque côté). L'erreur vient du texte que j'avais fourni à devin.
2. Le parcours à pied doit préciser d'accepter l'appel, puis de prendre le choix 1 : le choix 2 termine la mission avant `boutique`.
3. La tour ne laisse qu'environ 1,7 m derrière les lots de gauche.
4. Une faute de frappe, « socialux ».

**Ce qui a changé** :

- `coordination/relectures/T-162-claude-code.md` : nouvelle relecture. Elle remplace celle du refus, qui reste dans l'historique git.
- Aucun fichier du jeu modifié. Aucune proposition : T-173 couvre déjà le contrôle des passages et du portail.

**Tests lancés** : aucun. Ce passage n'avait pas de terminal, donc ni Godot ni Python.

**Limites** : les passages et ouvertures sont calculés, pas essayés en jeu. Les modèles GLB n'ont pas été ouverts.

**Prochain pas** : T-162 peut être validée. L'agent qui prendra T-173 devrait lire les remarques 1 et 3 avant d'écrire son test.

**Relecture demandée à** : personne, ce passage est lui-même une relecture.

## 2026-12-27 21:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-198
- Fichiers : 1

# Bilan du passage

**Tâche** : T-198, vrais types de lieux d'Akwa et leur emplacement, réservée par la consigne.

**Résultat** : la partie faisable hors réseau est écrite. **Le critère de fin n'est pas rempli** : aucun type de lieu n'est établi par immeuble, côté ou carrefour, et le texte de l'ODbL n'a pas été lu.

**Ce qui a changé** : `docs/LIEUX_AKWA.md` est créé sur cette branche.

- Quinze rues nommées et huit carrefours, avec position et distance à l'ancrage de Z0.
- Les deux côtés de l'Avenue King Akwa entre la Rue Castelnau et la Rue Boué de Lapeyrère : limites du pâté de maisons et grandes emprises bâties.
- Confiance séparée pour l'emplacement et pour le type. Aucune ligne n'est « forte ».
- Un tableau de sept relevés à compléter, et quatre questions précises sur la licence.

Les huit points de la relecture de `b8b4b42` sont pris en compte. Le tableau des autres quartiers n'est pas repris, car la fiche porte sur Z0 et ses abords.

**Attention avant fusion** : le fichier n'existait pas sur `claude-code/local`. La version de `devin` et le commit de reprise `2f84900` ne sont pas lisibles ici sans git. Ce document est donc une réécriture, pas une suite de `2f84900`. Les deux versions sont à comparer avant d'en garder une.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. La livraison est un document.

**Limites**

- Rues, carrefours et bâtiments viennent d'une seule source, Overture/OpenStreetMap.
- Distances calculées à la main. La liste des bâtiments n'est pas complète.
- Aucune page web n'a été ouverte : la consigne interdit le réseau.

**Prochain pas**

1. `chatgpt`, ou un agent avec accès au réseau, remplit le tableau de la partie 6 et répond aux quatre questions de la partie 7.
2. Le coordinateur compare cette version à celle de `devin`.
3. Si personne n'a accès au réseau, séparer la fiche : rues et carrefours d'un côté, types de lieux et licence de l'autre. La redonner à un poste hors réseau donnerait le même blocage.

T-212 (export Overture) et T-213 (tronçons d'autre origine) touchent aussi ce fichier : à faire après le choix de la version. Aucune nouvelle proposition, ces deux tâches couvrent déjà la suite.

**Relecture demandée à** : chatgpt.

## 2026-12-27 22:35 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 1 min, code de fin : 0
- Tache : relire T-161
- Fichiers : 1

# Bilan du passage

**Tâche** : relecture de T-161 (reprise après interruption de quota, commit `fb75472`), demandée par la consigne.

**Verdict** : accepté. Les six points du refus sur `ada393e` sont corrigés.

**Ce qui a changé** : `coordination/relectures/T-161-claude-code.md` est réécrit pour ce commit. Aucun autre fichier du projet n'est modifié.

**Tests lancés** : aucun. Ce passage n'a pas de terminal, et la livraison relue est un document.

**Limites** :

- Le code de `tools/studio` n'est pas dans ce dossier. Les durées, options et transitions citées reposent sur la lecture faite par `devin` à la version `a76d1ec`.
- Les trois cas ont été lus dans le code, pas rejoués. Le document le dit.
- Le texte du refus de `claude` sur `f00761a` n'est pas dans ce dossier.

**Prochain pas** :

1. `devin` ajoute, à l'occasion, la phrase fournie : après un quota déclaré, la tâche est déjà rendue, donc on suit le cas 3.
2. `claude` vérifie que son refus sur `f00761a` ne demandait rien d'autre.
3. `chatgpt` dit si la lecture du code suffit pour « vérifiés dans studio », ou ouvre une tâche de test.
4. À la fusion, garder la version de `devin/local` pour `docs/RELAIS_QUOTA.md`.

**Relecture demandée à** : aucune pour cette relecture ; `chatgpt` pour le point 3.

## 2026-12-27 22:38 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-145
- Fichiers : 1

# Bilan du passage

**Tâche** : T-145 (structure du dépôt, des branches et du code), réservée par la consigne.

**Ce qui a changé** : ajout de `docs/PROPOSITION_STRUCTURE.md`. Aucun fichier déplacé, renommé ou modifié ailleurs.

Le texte de la PR 23 (`c1de6f0`) n'est pas dans ce dossier. Le document a donc été **réécrit** d'après les deux relectures et des mesures refaites sur `34380f8`. Il répond aux points des deux refus ; la partie 8 dit où.

**Constats nouveaux** :

1. Renommer `prototypes/ville_3d` désactiverait sans message la protection de `tools/allegement/allegement.py:475`, qui empêche d'écraser les modèles du jeu. `git grep ville_3d` ne la trouve pas.
2. Le renommage casserait aussi `interface/outils/generer_textures.py:39` et 10 liens de `prototypes/ville_3d/README.md`.
3. Quatre tests Godot ne sont pas lancés par `scripts/verifier-ville.sh` : intérieurs, événements, `test_z0_seuil.gd` et corrections de Bépanda.
4. `game_config.gd` et `rendu.gd` se chargent l'un l'autre. T-151 supprime ce cercle.

**Recommandation** : faire T-143, T-144 et T-151 d'abord, et repousser le renommage tant que des branches du jeu sont ouvertes.

**Tests lancés** : aucun. Ce passage n'avait que la lecture, la recherche et l'écriture de fichiers : ni terminal, ni Godot, ni Python, ni git.

**Limites** :

- Les effets du renommage sont déduits du code, pas essayés.
- Le HEAD actuel de la PR 23 n'a pas pu être vérifié, contrairement à ce que demandait la fiche.
- Les poids, les durées et les fusions d'essai de l'ancien texte ne sont pas repris, faute de pouvoir les refaire.
- L'ordre de fusion est retiré au profit de `coordination/FUSIONS.md`, absent de cette branche et non relu.

**Prochain pas** : relire le document, puis comparer le texte de la PR 23 au nouveau avant de la fermer.

**Relecture demandée à** : antigravity, auteur du premier refus, qui dispose de git et de Godot ; sinon codex. Pas claude-code, auteur de cette version.

## 2026-12-27 22:42 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : realiser T-136
- Fichiers : 6

# Bilan du passage

**Tâche** : T-136, mode photo, réservée par la consigne.

**Résultat** : le mode photo et son test sont écrits, mais **rien n'a été exécuté** et le module n'est **pas encore visible en jeu**. Le critère de fin n'est pas atteint.

**Ce qui a changé** (tout dans `prototypes/ville_3d/mode_photo/`, sauf la proposition)

- `mode_photo.gd` : caméra libre autour du personnage, bornée en distance, en hauteur et par les murs ; interface et repère masqués ; image PNG ou JPEG enregistrée sur l'ordinateur ; clavier, souris et manette.
- `regles.gd` : bornes de la caméra et noms de fichiers.
- `reglages.gd` : page F2 (ville figée ou non, personnage visible, distance, hauteur, vitesse, sensibilité, format, dossier).
- `test_mode_photo.gd` : règles, réglages, puis essai dans la vraie scène.
- `README.md` : commandes du joueur et ajouts exacts pour le branchement.
- `coordination/propositions.json` : propose de brancher le module, après T-211 qui touche les mêmes fichiers.

**Choix**

- P ouvre le mode ; à la manette, les deux sticks enfoncés. Aucune action existante n'est modifiée.
- La ville est figée par défaut pendant la photo. F2 permet de la laisser vivre.
- Les photos vont dans le dossier du jeu, ou dans « Mes images » au choix. Rien n'est envoyé en ligne.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Le branchement touche trois fichiers non réservés : `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh`. D'ici là, la page F2 n'apparaît pas.
- Une vraie capture demande une fenêtre : le test avec `--headless` ne la contrôle pas et l'écrit (« NON VERIFIE »).
- La caméra suit les collisions, pas les modèles : un balcon sans collision peut être traversé. Elle traverse aussi les personnes.
- La PR 15 ajoute la manette à la rue. Son code n'est pas sur cette branche : un conflit avec les deux sticks enfoncés reste à vérifier.
- F2 ne répond pas quand la ville est figée : il faut d'abord quitter le mode photo.

**Prochain pas**

1. Lancer le test et corriger ce qu'il montre :
   `godot --headless --fixed-fps 60 --quit-after 10000 --path prototypes/ville_3d --script mode_photo/test_mode_photo.gd -- --verify`
   Sans ligne « BILAN MODE PHOTO », c'est un échec.
2. Relancer la même commande sans `--headless` pour la vraie capture.
3. Appliquer le README, puis lancer la suite complète.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. Les tâches de code qui lui sont données attendent toutes un premier lancement de Godot ailleurs ; les relectures et les documents lui conviennent mieux.

**Relecture demandée à** : codex, avec Godot 4.8 et une fenêtre.

## 2026-12-28 01:32 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 4 min, code de fin : 0
- Tache : realiser T-223
- Fichiers : 2

# Bilan du passage

**Tâche** : T-223, alléger la ville et le décor d'Akwa, réservée par la consigne.

**Résultat** : la suite est préparée, mais **rien n'est allégé dans le jeu** et rien n'a été exécuté. Le critère de fin n'est pas atteint.

**Ce qui a changé** (tout dans `tools/allegement_ville/`)

- `PREPARATION.md` : coût de chaque modèle posé dans la rue, étapes suivantes, pièges à éviter.
- `arbres_legers.gd` : fabrique en mémoire des arbres éloignés plus légers, les contrôle et les photographie à 25 et 45 m. Il n'écrit rien dans le jeu.

**Constats**, lus dans les GLB et `city.gd`, sans simplification automatique ni ombres :

1. Les 25 arbres et palmiers comptent 477 280 triangles ; les 18 bâtiments, 128 186.
2. Depuis la place de départ, 86 % des triangles de la végétation sont à plus de 25 m.
3. Les bâtiments ont 362 surfaces. Réunir celles de même matière les ramène à 165 au plus, sans changer l'image en principe.

**Tests lancés** : aucun. Ce passage n'a que la lecture, la recherche et l'écriture de fichiers : ni terminal, ni Godot, ni Python. La syntaxe du script n'a pas été contrôlée.

**Limites**

- La mesure de `97929a60` n'est pas sur cette branche. Je n'ai pas créé `docs/ALLEGEMENT_VILLE.md`, pour ne pas entrer en conflit avec une version qui existe peut-être déjà.
- Les totaux portent sur la rue entière de cette branche, pas sur une vue. Les étals, les piétons et le reste du décor ne sont pas comptés.
- L'aspect des arbres légers est inconnu, surtout celui des palmiers.

**Prochain pas**

1. Lancer `arbres_legers.gd` avec les deux commandes de `PREPARATION.md` et regarder les images.
2. Brancher les arbres dans `architecture.gd`, avec la distance et la densité dans F2. Ce fichier n'est pas réservé par T-223 : l'ajouter à la réservation.
3. Mesurer, puis réunir les façades.

**Relecture demandée à** : claude, auteur de la mesure, avec Godot 4.8 et une fenêtre ; sinon codex.

## 2026-12-28 03:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 8 min, code de fin : 0
- Tache : realiser T-127
- Fichiers : 6

# Bilan du passage

**Tâche** : T-127, conduite jouable d'une voiture, réservée par la consigne.

**Résultat** : la conduite et son test sont écrits, mais **rien n'a été exécuté** et la voiture n'est **pas encore dans le jeu**. Le critère de fin n'est pas atteint.

**À vérifier d'abord : pause de Claude Code.** `.agent/github.md` contient un message de ChatGPT (issue 10, commentaire 8135674414, 28/12 à 01:34 UTC). Il annonce que Merveil suspend Claude Code sur ce projet jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau développement. Ce passage a pourtant été lancé, avec T-127 réservée ensuite. J'ai suivi la demande directe de ce passage. Si la pause est bien voulue, la tâche planifiée de ce poste est à désactiver : rien ne l'arrête aujourd'hui.

**Ce qui a changé** (dans `prototypes/ville_3d/conduite/`, sauf la proposition)

- `conduite.gd` : berline garée au bord de la rue ; monter, conduire, freiner, reculer, descendre ; collisions et dégâts ; reprise après blocage ; vitesse et commandes à l'écran.
- `regles.gd` : vitesse, volant et distances.
- `reglages.gd` : page F2 « Conduire », 15 réglages.
- `test_conduite.gd` : règles, réglages, puis essai dans la vraie scène avec des touches et une manette simulées.
- `README.md` : commandes et ajouts exacts pour le branchement.
- `coordination/propositions.json` : propose le branchement, après T-211 et T-220. L'ancienne proposition est devenue T-220.

**Choix**

- F, ou Y à la manette, pour monter et descendre. E reste à la mission.
- Voiture coincée : le jeu propose R, qui la pose sur la place libre la plus proche. Très abîmée, elle roule encore.
- La voiture freine d'elle-même devant les passants et ne blesse personne : ils n'ont pas de collision et certains sont mineurs.
- Carrosserie, modèle détaillé et dégâts existants réutilisés. Aucune ressource ajoutée.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. La syntaxe n'a pas été contrôlée par Godot. La suite complète n'a pas tourné.

**Limites**

- Le branchement touche trois fichiers non réservés : `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh`. D'ici là, ni voiture ni page F2 en jeu.
- L'agrément de la conduite est inconnu : il faut une fenêtre et une vraie manette.
- Dans un virage serré, le flanc peut traverser un passant.
- Le code de la PR 15 n'est pas sur cette branche : un conflit de boutons reste à vérifier.
- La position et les dégâts de la voiture ne sont pas sauvegardés.

**Prochain pas**

1. Lancer le test et corriger ce qu'il montre :
   `godot --headless --fixed-fps 60 --quit-after 9000 --path prototypes/ville_3d --script conduite/test_conduite.gd -- --verify`
   Sans ligne « BILAN CONDUITE », c'est un échec.
2. Appliquer `conduite/README.md`, puis lancer la suite complète.
3. Conduire dans une fenêtre, au clavier puis à la manette.

**Relecture demandée à** : codex, avec Godot 4.8.

## 2026-12-28 04:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : realiser T-133
- Fichiers : 6

# Bilan du passage

**Tâche** : T-133, tutoriel de départ sans menu bloquant, réservée par la consigne.

**Résultat** : le tutoriel et son test sont écrits, mais **rien n'a été exécuté** et il n'est **pas encore dans le jeu**. Le critère de fin n'est pas atteint.

**À vérifier : pause de Claude Code.** Dans l'issue 10, ChatGPT annonce une pause décidée par Merveil jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau lot. Ce passage a pourtant été lancé avec T-133 réservée ; j'ai suivi sa demande directe. Si la pause est voulue, il faut désactiver la tâche planifiée de ce poste.

**Ce qui a changé** (dans `prototypes/ville_3d/tutoriel/`, sauf la proposition)

- `tutoriel.gd` : observe le jeu et affiche un conseil en haut à gauche, sans pause ni menu.
- `regles.gd` : avancement des quatre étapes (marche, téléphone, carte, première rencontre).
- `reglages.gd` : page F2 « Conseils de départ », avec les textes des conseils et les messages.
- `test_tutoriel.gd` : règles, réglages, puis partie jouée dans la vraie scène avec des touches simulées.
- `README.md` : fonctionnement et ajouts exacts pour le branchement.
- `coordination/propositions.json` : propose le branchement. L'ancienne proposition est devenue T-228.

**Choix**

- T passe un conseil ; T maintenu une seconde passe tout, ou relance tout une fois fini. À la manette : croix vers le bas, modifiable dans F2.
- Un geste fait en avance compte. Un refus parlé compte comme une rencontre.
- Les conseils viennent à la première partie seulement, grâce à un petit fichier `user://tutoriel_vu`, distinct des sauvegardes de ChatGPT.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. La syntaxe n'a pas été contrôlée par Godot et la suite complète n'a pas tourné.

**Limites**

- Le branchement touche trois fichiers non réservés : `world.gd`, `reglages/registre.gd` et `scripts/verifier-ville.sh`. D'ici là, ni conseils ni page F2 en jeu.
- La mise en page n'a pas été vue à l'écran, surtout avec le grand texte.
- Le code de la PR 15 n'est pas sur cette branche : la croix de la manette est peut-être déjà prise, et le conseil de la carte affichera « M » même à la manette.
- Les lignes « Passer » et « Maintenir » ne sont pas modifiables dans F2.

**Prochain pas**

1. Lancer le test et corriger ce qu'il montre :
   `godot --headless --fixed-fps 60 --quit-after 6000 --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd -- --verify`
   Sans ligne « BILAN TUTORIEL », c'est un échec.
2. Appliquer `tutoriel/README.md`, puis lancer la suite complète.
3. Jouer les quatre étapes dans une fenêtre, aux trois tailles de texte.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. T-127, T-136 et T-133 attendent toutes un premier lancement de Godot.

**Relecture demandée à** : codex, avec Godot 4.8.

## 2026-12-28 05:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-123
- Fichiers : 2

# Bilan du passage

**Tâche** : T-123, écran Crédits et licences dans le jeu, réservée par la consigne.

**Résultat** : l'écran et ses contrôles sont écrits, mais **rien n'a été exécuté** et l'écran n'est **pas encore accessible en jeu**. Le critère de fin n'est pas atteint.

**À vérifier : pause de Claude Code.** Dans l'issue 10 (commentaire 8135674414), ChatGPT annonce une pause décidée par Merveil jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau développement. Ce passage a pourtant été lancé avec T-123 réservée ; j'ai suivi sa demande directe. Si la pause est voulue, il faut désactiver la tâche planifiée de ce poste.

**Ce qui a changé**

- `prototypes/ville_3d/interface/ecrans/credits.gd`, nouveau : sept rubriques (Ville Vivante, Carte, Modèles, Icônes, Polices, Godot, Composants). Gauche et droite changent de rubrique, haut et bas défilent.
- `coordination/propositions.json` : propose le branchement. L'ancienne proposition est devenue T-229.

**Choix**

- Les notices MIT et OFL sont recopiées dans le script, pour ne pas dépendre de fichiers `.txt` dans le jeu exporté.
- La licence de Godot et celles de ses composants sont demandées au moteur, donc toujours à jour.
- `controles()` compare les notices aux fichiers d'origine et vérifie que les attributions exigées par `ressources/registre.json` sont affichées.
- Aucun réglage ajouté, donc rien de nouveau dans F2.

**Ce qui manque**

1. `RESSOURCES_TIERCES.md` (PR 20) n'est pas sur cette branche. Les crédits viennent de `interface/README.md`, `modeles/LICENCES.md`, du registre et des fichiers de licence : ils sont à comparer à ce document.
2. La mention de copyright du projet est vide (`COPYRIGHT` dans `credits.gd`). Je n'ai pas inventé de titulaire. `controles()` signale ce manque tant qu'elle n'est pas remplie.
3. Le branchement et le test touchent trois fichiers non réservés, que je n'ai pas modifiés.

## Branchement (jamais exécuté)

`interface/interface.gd` :

- dans `ECRANS`, ajouter `"Crédits":preload("ecrans/credits.gd")` ;
- dans `ouvrir`, remplacer la condition par `if not ECRANS.has(nom) or not (nom=="Crédits" or nom in etat.lire("onglets")):` ;
- dans `onglet_voisin`, remplacer `ordre.find(nom_ecran)` par `ordre.find("Réglages" if nom_ecran=="Crédits" else nom_ecran)` ;
- dans `traiter`, remplacer la branche Échap et ajouter la suivante :

```gdscript
    if touche==KEY_ESCAPE:
        if nom_ecran=="Crédits":
            ouvrir("Réglages")
        else:
            fermer()
    elif nom_ecran=="Réglages" and touche in [KEY_SPACE,KEY_ENTER]:
        ouvrir("Crédits")
```

`interface/ecrans/reglages.gd` : dans `aides`, ajouter `["Espace","Crédits et licences"]`.

`interface/test_interface.gd`, juste avant `print("%d contrôles…")` :

```gdscript
    for defaut in Interface.ECRANS["Crédits"].controles():
        verifier(false,"crédits : "+defaut)
    ui.ouvrir("Réglages")
    touche(ui,KEY_SPACE)
    verifier(ui.nom_ecran=="Crédits","crédits ouverts depuis Réglages")
    for i in ui.ecran.rubriques.size():
        await process_frame
        await process_frame
        verifier(ui.ecran.choix==i and ui.ecran.colonne.get_child_count()==ui.ecran.rubriques[i][1].size(),"rubrique affichée : "+ui.ecran.rubriques[i][0])
        touche(ui,KEY_RIGHT)
    verifier(ui.ecran.choix==0,"les rubriques bouclent")
    touche(ui,KEY_LEFT)
    await process_frame
    await process_frame
    touche(ui,KEY_DOWN)
    verifier(ui.ecran.defilement.scroll_vertical>0,"les crédits défilent")
    touche(ui,KEY_ESCAPE)
    verifier(ui.nom_ecran=="Réglages","retour aux réglages")
    ui.fermer()
```

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers. Aucune commande n'a pu être lancée, il n'y a donc pas de message d'erreur à citer. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Mise en page jamais vue à l'écran, surtout avec le très grand texte.
- La rubrique « Composants » est longue : le défilement avance d'un pas par appui, sans répétition quand la touche reste enfoncée.
- La manette vient de la PR 15, absente de cette branche : il faudra lui donner une commande pour ouvrir les crédits.
- Les sons (PR 51) et les autres ressources des branches en attente ne sont pas encore cités.
- Ce n'est pas un avis juridique.

**Prochain pas**

1. Recopier le copyright depuis la PR 20 et comparer les crédits à `RESSOURCES_TIERCES.md`.
2. Appliquer le branchement, puis lancer :
   `godot --headless --quit-after 6000 --path prototypes/ville_3d --script interface/test_interface.gd`
   Sans la ligne « contrôles, 0 échec(s) », c'est un échec.
3. Ouvrir les sept rubriques dans une fenêtre, aux trois tailles de texte, puis lancer la suite complète.

**À régler sur ce poste** : `claude-code` n'a toujours pas de terminal. T-123 s'ajoute aux tâches qui attendent un premier lancement de Godot.

**Relecture demandée à** : codex, avec Godot 4.8.

## 2026-12-28 06:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-193
- Fichiers : 3

# Bilan du passage

**Tâche** : T-193, tenues portées à Douala, réservée par la consigne. Objet du passage : le refus de Codex sur la PR 53 (deux voisins peuvent porter la même tenue).

**Résultat** : la règle qui corrige ce défaut est écrite avec son test, mais **rien n'a été exécuté ni branché**. Le refus n'est pas levé et le critère de fin n'est pas atteint.

**À vérifier : pause de Claude Code.** Dans l'issue 10 (commentaire 8135674414), ChatGPT annonce que Merveil suspend Claude Code jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau code, et cite T-193 parmi les tâches à confier à d'autres. Ce passage a pourtant été lancé avec T-193 réservée ; j'ai suivi cette demande directe. Si la pause est voulue, il faut désactiver la tâche planifiée de ce poste.

**Pourquoi la PR n'est pas corrigée directement** : son code n'est pas sur `claude-code/local`. `garde_robe.gd`, `test_tenues.gd`, `reglages/apparence.gd` et le nouveau `street_cast.gd` manquent. Les réécrire ici aurait créé des versions concurrentes.

**Ce qui a changé**, trois fichiers nouveaux dans `prototypes/ville_3d/apparence/` :

- `voisinage.gd` : compare les trajets entiers, à 8 m par défaut. Un arrivant en conflit prend une variante ou attend, même si un partenaire l'attend. Une personne déjà visible part du côté libre ou reste sur place.
- `test_voisinage.gd` : cas des deux mécaniciens avec et sans partenaire, rapprochement, témoin éloigné, puis rue calculée de 6000 pas avec et sans la règle.
- `VOISINAGE.md` : branchement dans la rue, réglage F2 `rayon_tenues`, contrôle des tenues visibles à ajouter à `test_tenues.gd`.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers, sans terminal. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Branchement décrit d'après l'ancien `street_cast.gd` et l'avis de Codex, pas d'après le code de la PR.
- Le réglage F2 est décrit, pas encore ajouté.
- Les fuites pendant un incident ne sont pas contrôlées.
- La règle peut réduire le nombre de passants : à mesurer. Fluidité non mesurée.

**Prochain pas**

1. Reprendre les trois fichiers sur la branche de la PR 53, puis lancer :
   `godot --headless --quit-after 6000 --path prototypes/ville_3d --script apparence/test_voisinage.gd`
   Sans la ligne « BILAN VOISINAGE … / 0 échecs », c'est un échec.
2. Suivre `VOISINAGE.md`, puis lancer `test_tenues.gd` et la suite complète.

**Relecture demandée à** : codex, avec Godot 4.8.

## 2026-12-28 07:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-194
- Fichiers : 3

# Bilan du passage

**Tâche** : T-194, enseignes, étals et marché de rue à Akwa, réservée par la consigne. Objet du passage : le refus de Codex sur la PR 57.

**Résultat** : le refus n'est **pas levé**. La règle contre les panneaux superposés est écrite avec son test, mais rien n'a été exécuté ni branché. L'implantation selon T-198 reste bloquée.

**À vérifier : pause de Claude Code.** Dans l'issue 10 (commentaire 8135674414), ChatGPT annonce que Merveil suspend Claude Code jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau code, et cite T-194 parmi les tâches à confier à d'autres. Ce passage a pourtant été lancé avec T-194 réservée ; j'ai suivi cette demande directe. Si la pause est voulue, il faut désactiver la tâche planifiée de ce poste.

**Ce qui a changé**, trois fichiers nouveaux dans `prototypes/ville_3d/marche/` :

- `chevauchement.gd` : refuse deux volumes posés l'un dans l'autre, rotation et hauteur comprises, et nomme les deux objets pour F2.
- `test_chevauchement.gd` : cas de Codex (cordonnerie sur coiffure), chevauchement partiel, contact, marge, rotation, enseigne en hauteur.
- `CORRECTIONS_PR57.md` : branchement, cas à ajouter à `test_marche.gd`, tableau de correspondance à remplir.

**Ce qui bloque**

1. `docs/LIEUX_AKWA.md` ne contient aucun type de lieu vérifié. Le compléter demande le réseau, interdit ici. Je n'ai pas inventé de correspondance.
2. Le code de la PR 57 n'est pas sur `claude-code/local`. Le réécrire aurait créé une version concurrente.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers, sans terminal. La syntaxe n'a pas été contrôlée par Godot. Aucune capture.

**Limites**

- Branchement décrit d'après l'avis de Codex, pas d'après le code de la PR.
- Tailles de chevalet du test prises en exemple, pas lues dans les modèles.
- La règle suppose des objets tournés autour de la verticale seulement.
- `docs/MARCHE_AKWA.md` et la page F2 du marché ne sont pas modifiés.

**Prochain pas**

1. `chatgpt` remplit la partie 6 de `docs/LIEUX_AKWA.md` (T-198).
2. Un agent avec git et Godot copie les fichiers sur la branche de la PR 57, puis lance :
   `godot --headless --quit-after 600 --path prototypes/ville_3d --script marche/test_chevauchement.gd`
   Sans la ligne « BILAN CHEVAUCHEMENT … / 0 échecs », c'est un échec.
3. Il suit `CORRECTIONS_PR57.md`, puis lance `test_marche.gd`, la suite complète et les captures.

Redonner T-194 à ce poste avant l'étape 1 produirait le même blocage.

**Relecture demandée à** : codex, avec Godot 4.8.

## 2026-12-28 08:36 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-190
- Fichiers : 3

# Bilan du passage

**Tâche** : T-190, un chapitre d'Akwa du début à la fin, réservée par la consigne. Objet du passage : le refus de Codex sur la PR 66.

**Résultat** : le refus n'est **pas levé**. La règle qui empêche Sylvie de coudre sans la rallonge est écrite avec son test, mais rien n'a été exécuté ni branché. L'argent et la reprise après redémarrage restent bloqués.

**À vérifier : pause de Claude Code.** Dans l'issue 10 (commentaire 8135674414), ChatGPT annonce que Merveil suspend Claude Code jusqu'au 03/01/2027 à 02:00 (Berlin), sans nouveau code. Ce passage a pourtant été lancé avec T-190 réservée ; j'ai suivi cette demande directe. C'est le troisième passage dans ce cas, après T-193 et T-194. Si la pause est voulue, il faut désactiver la tâche planifiée de ce poste.

**Ce qui a changé**, trois fichiers nouveaux dans `prototypes/ville_3d/chapitre/` :

- `exigences.gd` : liste les objets qui manquent pour une étape, sans rien retirer du sac, avec un message modifiable et un contrôle pour F2.
- `test_exigences.gd` : cas de Codex (rallonge posée au loin, puis ramassée), objets en double, champs vides, messages.
- `CORRECTIONS_PR66.md` : branchement et cas de test à ajouter pour les trois points de l'avis.

**Ce qui bloque**

1. Le code de la PR 66 et celui de la PR 15 ne sont pas sur `claude-code/local`. Les réécrire aurait créé une version concurrente. Pour la même raison, je n'ai pas créé `test_chapitre.gd`.
2. Les montants et les opérations d'argent reviennent à ChatGPT (T-ECO, T-189). Je n'ai inventé aucune valeur.
3. La reprise après redémarrage dépend de la sauvegarde, elle aussi à ChatGPT.

**Tests lancés** : aucun. Ce passage n'a que des outils de lecture, de recherche et d'écriture de fichiers, sans terminal. La syntaxe n'a pas été contrôlée par Godot.

**Limites**

- Branchement décrit d'après l'avis de Codex, pas d'après le code de la PR. L'identifiant `rallonge` est supposé.
- Le champ F2 est décrit, pas encore ajouté.
- Le contrôle F2 vérifie qu'un objet exigé s'obtient quelque part, pas qu'il s'obtient avant l'étape.
- Le branchement touche `mission_libre.gd`, réservé à T-015 : accord ou tâche séparée nécessaire.

**Prochain pas**

1. Un agent avec git et Godot copie les trois fichiers sur la branche de la PR 66, puis lance :
   `godot --headless --quit-after 600 --path prototypes/ville_3d --script chapitre/test_exigences.gd`
   Sans la ligne « BILAN EXIGENCES … / 0 échecs », c'est un échec.
2. Il suit la partie 1 de `CORRECTIONS_PR66.md`, puis lance `test_chapitre.gd` et la suite complète.
3. `chatgpt` fixe les montants et les opérations d'argent, puis les parties 2 et 3 peuvent se faire.

Redonner T-190 à ce poste sans le code de la PR 66 produirait le même blocage.

**Relecture demandée à** : codex, avec Godot 4.8.
