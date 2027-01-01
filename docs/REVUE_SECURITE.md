# Revue de sécurité des scripts et des contrôles GitHub

Lecture seule, faite le 25 décembre 2026. Aucun fichier de `.github/` n'a été modifié : ce guide constate et propose.

## Ce qui a été lu

| Repère | Branche | Commit | Contenu |
|---|---|---|---|
| **C** | `claude/project-thread-ilo0s1` (pull request 16) | `3f94b49` | Les six contrôles GitHub, Dependabot, l'ordonnanceur `tools/studio/` |
| **T** | `developpement/regles-missions` | `29bf913` | `scripts/`, `tools/`, `ressources/registre.json`, `.gitignore` |
| **W** | `claude/project-thread-fek69q` (pull request 26) | `ebba4cb` | Le contrôle « Jeu pour Windows » |
| **I** | `contexte/ia` (pull request 8) | `4c626a4` | Le contrôle « actualiser-contexte-ia » |

Chaque constat porte son repère, son fichier et sa ligne. Les lignes citées ont été relues par script sur ces commits exacts.

## En bref

- **Rien de grave dans le code.** Ni secret, ni injection de commande, ni déclencheur dangereux. Toutes les actions de C et de W sont épinglées par empreinte complète.
- **Les faiblesses sont de gouvernance.** Aucune branche n'est protégée, la séparation entre auteur, relecteur et fusionneur repose sur un nom déclaré, et une partie des contrôles ne tourne pas encore parce que `.github/` n'est pas sur la branche par défaut.
- **20 constats** : 1 élevé, 6 moyens, 10 faibles, 3 pour information.

## Constats

Gravité : **élevée** = à corriger avant de s'appuyer sur les contrôles ; **moyenne** = à corriger avant la première version publique ; **faible** = à corriger quand le fichier est repris ; **information** = à savoir.

### Gouvernance

| N° | Gravité | Où | Constat | Correction proposée |
|---:|---|---|---|---|
| 1 | Élevée | Réglages du dépôt | Ni `main` ni `developpement/regles-missions` n'est protégée ; aucune règle de branche n'est déclarée. Tout compte ou jeton ayant le droit d'écrire peut pousser directement : les contrôles restent consultatifs. | Protéger les deux branches : pull request obligatoire, contrôles obligatoires, pas d'envoi forcé, pas de suppression. Décision de Merveil. |
| 2 | Moyenne | C `tools/studio/regles.py:446` | « L'auteur ne fusionne pas son propre travail » compare des noms d'agent passés en argument. Rien ne prouve qu'un agent est celui qu'il dit être. | Faire reposer la règle sur une approbation GitHub venant d'un autre compte, exigée par la protection de branche. |
| 3 | Moyenne | C `tools/studio/regles.py:460` | La suite complète est reconnue à son nom, « Suite complète », parmi les contrôles publiés sur le commit : n'importe quel contrôle du dépôt ou de la pull request portant ce nom suffit. Une pull request qui modifie un contrôle ou `scripts/verifier-ville.sh` modifie aussi ce qui la juge. | Exiger le contrôle par son nom exact dans la protection de branche, et une relecture humaine pour `.github/`, `scripts/` et `tools/studio/` (fichier CODEOWNERS). |
| 4 | Moyenne | C `.github/workflows/studio.yml:3`, C `.github/dependabot.yml:1`, C `.github/workflows/securite.yml:41` | La surveillance horaire, Dependabot, l'horaire hebdomadaire et la note de sécurité ne s'exécutent que depuis la branche par défaut ; l'analyse de code, elle, tourne déjà sur les pull requests qui contiennent le fichier. Or ni `main` ni T ne contiennent `.github/`. Ces quatre éléments sont donc inactifs. | Les présenter comme « prêtes, pas encore actives » jusqu'au changement de branche par défaut. |
| 5 | Moyenne | Historique des commits | 33 commits sur 158, dans les 28 branches publiées, montrent une adresse e-mail personnelle ou d'établissement (deux adresses distinctes). L'outil le signale, C `tools/studio/trace.py:167`, mais ne l'empêche pas. | Activer chez GitHub le blocage des envois qui exposent une adresse. L'historique déjà publié est une décision à part : le réécrire casserait toutes les branches. |
| 6 | Moyenne | I `.github/workflows/actualiser-contexte-ia.yml:14`, `:26`, `:9` | Ce contrôle donne le droit d'écrire à tout le fichier, utilise une action non épinglée (`@v4`) et se déclenche aussi sur les pull requests. Il extrait une branche fixe, pas le code d'une pull request quelconque. Ligne 35, le nom du dépôt est écrit par une expression directement dans la commande : sans danger ici, mais c'est la forme à éviter. | Passer le nom du dépôt par une variable d'environnement, épingler par empreinte, limiter l'écriture à l'étape qui en a besoin, retirer le déclencheur `pull_request`. À faire avant de fusionner la pull request 8. |

### Contrôles GitHub

| N° | Gravité | Où | Constat | Correction proposée |
|---:|---|---|---|---|
| 7 | Faible | C `.github/workflows/studio.yml:21`, `:32` | Le jeton de la surveillance peut écrire dans tout le dépôt, alors qu'il ne sert qu'à l'état, et il reste dans la configuration git de l'étape. L'exception est commentée. | Protéger les autres branches (constat 1), et ne donner le jeton qu'à la commande d'envoi. |
| 8 | Faible | C `.github/workflows/essais-demandes.yml:81` | Des lignes du journal, écrites par le code testé, sont publiées dans un commentaire par une étape qui peut écrire sur les pull requests. Elles sont placées dans un bloc de texte : l'affichage peut être faussé, aucune commande n'est exécutée. | Publier le verdict et le lien, pas le texte ; ou neutraliser le texte comme le fait C `tools/studio/trace.py:98`. |
| 9 | Faible | C `.github/workflows/essais-demandes.yml:25` | Le fichier d'essais est validé dans sa forme, mais rien ne vérifie que le commit demandé appartient bien à la pull request indiquée. Un résultat peut paraître sous une autre pull request ; le commit reste affiché. | Comparer le commit à la tête de la pull request avant de publier. |
| 10 | Faible | C `.github/workflows/essai-navigateur.yml:24` | Le navigateur d'essai est installé à une version fixée, mais sans fichier de verrouillage ni empreinte, et hors de portée de Dependabot. L'étape est en lecture seule et sans secret. | Ajouter un `package-lock.json` dédié et installer avec `npm ci`. |

### Ordonnanceur

| N° | Gravité | Où | Constat | Correction proposée |
|---:|---|---|---|---|
| 11 | Faible | C `tools/studio/__main__.py:159`, `:190`, `:88`, `:195` | Les titres de tâches et de pull requests, écrits par d'autres agents, entrent dans le tableau publié sans être neutralisés. Il en va de même du nom du contrôle et du nom de branche de toute exécution en échec, y compris celle d'une pull request venue d'un autre dépôt : cette boucle n'a pas le filtre de la ligne 75. Le tableau peut être déformé ou mentionner quelqu'un. | Ignorer les exécutions venues d'un autre dépôt, passer tous les textes par la fonction `net` de C `tools/studio/trace.py:98` et borner la longueur. |
| 12 | Faible | C `.github/workflows/studio.yml:33`, C `tools/studio/__main__.py:201` | L'identifiant du commentaire à mettre à jour est lu dans un fichier JSON et placé dans une adresse d'API sans vérifier que c'est un nombre. Il est entre guillemets : pas d'injection dans le shell. | Imposer un entier à la lecture de l'argument. |
| 13 | Faible | C `tools/studio/__main__.py:38`, `:44`, `:122` | Des noms de branche sont placés dans une adresse ou passés à git tels quels. Lecture seule, sans shell. | Encoder les noms, et préfixer `refs/heads/` comme le fait déjà C `tools/studio/stockage.py:71`. |
| 20 | Moyenne | C `tools/studio/trace.py:74`, `:162`, `:130` | Le contrôle de traçabilité dispense de signature sur deux champs que l'auteur d'un commit écrit librement : le nom d'auteur (commits au nom de l'automate de mises à jour qui ne touchent que `.github/workflows/`, c'est-à-dire les fichiers qui jugent les pull requests) et la date du commit (dispense avant la date de départ ; le journal ne lit que les commits datés d'après). | Reconnaître l'automate au compte GitHub qui a ouvert la pull request ou poussé, pas au nom d'auteur ; se fier à la date de l'envoi, que GitHub fournit, pas à celle du commit. |

### Scripts du tronc

| N° | Gravité | Où | Constat | Correction proposée |
|---:|---|---|---|---|
| 14 | Faible | T `tools/telecharger_ressources.py:67`, `:150` | L'empreinte MD5 comparée vient du même site que le fichier : elle détecte une erreur de transfert, pas un fichier remplacé. Un nouveau téléchargement remplace l'empreinte SHA-256 du registre sans alerte. | Comparer à l'empreinte déjà inscrite et demander une option explicite pour la remplacer. |
| 15 | Faible | T `tools/telecharger_ressources.py:32`, `:85` | Le site autorisé n'est vérifié que sur l'adresse de départ, pas après une redirection, et la taille lue n'est pas bornée. | Vérifier l'adresse finale et borner la lecture à la taille annoncée. |
| 16 | Faible | T `tools/modeles/mh.py:4`, T `tools/modeles/scene.py:6`, T `tools/modeles/cast.py:138` | Les outils de modélisation lisent et écrivent dans des dossiers fixes sous `/tmp`, sans vérifier l'empreinte de leurs sources. Ils sont lancés à la main, jamais par GitHub. | Dossier de travail choisi par argument ; empreintes des sources inscrites au registre. |
| 17 | Information | T `tools/importer_douala.py:7` | Les dépendances Python sont indiquées en commentaire, sans version figée. Aucun fichier de dépendances dans le dépôt, donc aucun suivi automatique. | Ajouter un fichier de dépendances figées. |
| 18 | Information | T `tools/concepts_blender/accessoires.py:15` | Un `exec` exécute un extrait d'un autre fichier du même dépôt. Aucune entrée extérieure, mais la relecture en est plus difficile. | Déplacer la fonction dans `lib.py` et l'importer. |
| 19 | Information | T `.gitignore` | Aucun motif pour `.env`, `*.pem` ou `*.key`. | Les ajouter, comme filet contre un ajout accidentel. |

## Ce qui est bien fait

### Permissions

- Les six contrôles de C démarrent en lecture seule ; l'écriture est donnée étape par étape, par exemple C `.github/workflows/essais-demandes.yml:44`.
- Le jeton n'est jamais conservé après l'extraction du code, sauf dans la surveillance (constat 7) : C `.github/workflows/tracabilite.yml:26`.
- Le contrôle W est en lecture seule, W `.github/workflows/construire-windows.yml:25`, et n'utilise aucun secret.

### Actions épinglées

Toutes les actions de C et de W sont épinglées par empreinte complète de 40 caractères ; aucune étiquette mobile. Seul le contrôle I ne l'est pas (constat 6).

| Action | Empreinte | Version annoncée |
|---|---|---|
| `actions/checkout` | `11d5960a326750d5838078e36cf38b85af677262` | v4 |
| `actions/setup-python` | `a26af69be951a213d495a4c3e4e4022e16d87065` | v5 |
| `actions/setup-node` | `49933ea5288caeca8642d1e84afbd3f7d6820020` | v4 |
| `actions/upload-artifact` | `ea165f8d65b6e75b540449e92b4886f43607fa02` | v4 |
| `actions/download-artifact` | `d3f86a106a0bac45b974a628896c90dbdf5c8093` | v4 |
| `github/codeql-action` | `536ab0cf61cdc964bbc218ac93b5274e7c297b2c` | v4 |
| `ossf/scorecard-action` | `23f22cd43608bae7a1f1fa2603d7314dee9538a5` | v2.6.0 |

### Déclencheurs et entrées non fiables

- Aucun `pull_request_target`, `workflow_run` ni `issue_comment` dans C ni dans W.
- Aucune étape qui peut écrire n'exécute le code d'une pull request. L'analyse de code lit sans compiler : C `.github/workflows/securite.yml:33`.
- Aucune expression `${{ }}` dans une commande, dans C ni dans W (I en a une, constat 6) : les valeurs venant d'une pull request passent par des variables d'environnement, entre guillemets.
- Le fichier d'essais est validé avant usage : C `.github/workflows/essais-demandes.yml:25`.
- Le journal de traçabilité neutralise la mise en forme et les mentions : C `tools/studio/trace.py:98`.
- Les pull requests venant d'un autre dépôt sont écartées du suivi des pull requests : C `tools/studio/__main__.py:75` (pas encore du relevé des contrôles en échec, constat 11).

### Téléchargements

- Godot est téléchargé en HTTPS et son empreinte SHA-512 est vérifiée avant toute extraction : C `.github/workflows/controle-godot.yml:51`. Cette empreinte est celle du fichier officiel `SHA512-SUMS.txt`.
- W vérifie de la même façon les modèles d'export : W `.github/workflows/construire-windows.yml:54`. Empreinte comparée au fichier officiel le 25 décembre : identique.
- Le téléchargeur de ressources n'accepte que deux sites en HTTPS, T `tools/telecharger_ressources.py:21`, et inscrit une empreinte SHA-256 par fichier dans `ressources/registre.json`.

### Secrets

- Recherche des formes courantes (jetons GitHub, AWS, Google, Slack, clés `sk-`, clés privées) dans tous les fichiers de C et de T : aucun résultat.
- Aucun secret déclaré dans les contrôles, hors le jeton automatique de GitHub.

### Scripts

- Les commandes externes sont toujours passées en liste, jamais par un shell : C `tools/studio/stockage.py:48`.
- L'état est envoyé sans forcer, avec reprise en cas de concurrence : C `tools/studio/stockage.py:94`.
- La sauvegarde borne la taille lue, T `tools/save_store.py:8`, et écrit par remplacement atomique.
- Le lanceur de la suite est en mode strict : T `scripts/verifier-ville.sh:3`.

### Couverture de l'analyse automatique

- L'analyse de code couvre Python, JavaScript et les contrôles eux-mêmes : C `.github/workflows/securite.yml:25`. Elle ne couvre ni GDScript, le langage du jeu, ni Bash.
- Dependabot ne suit que les actions GitHub : C `.github/dependabot.yml:4`. Ni npm, ni pip, ni Godot.

## Ce qui n'a pas pu être vérifié

- **Les réglages privés du dépôt** : droits par défaut du jeton, approbation des contributions extérieures, détection de secrets, liste des comptes qui peuvent écrire. L'accès m'est refusé.
- **Le contenu des alertes de l'analyse de code** : « réussi » veut dire que l'analyse a tourné, pas qu'elle n'a rien trouvé.
- **Les secrets dans l'historique** : la recherche porte sur l'état actuel de C et de T, pas sur tous les anciens commits.
- **Les fichiers binaires** (`.blend`, `.glb`, images) : recherche de texte seulement.
- **Les scripts de modélisation Blender** : recherche ciblée des appels dangereux, pas une relecture ligne à ligne.
- **`coordination/propositions.json`** : aucun agent n'en a encore écrit ; j'ai relu le code qui le lit, pas un fichier réel.

## Ordre proposé

1. Avant de changer la branche par défaut : corriger le constat 6 dans la pull request 8, puis protéger le tronc (constat 1) en exigeant le contrôle exact (constat 3).
2. Avec la protection : exiger une approbation d'un autre compte (constat 2) et bloquer les envois qui exposent une adresse (constat 5).
3. Ensuite, par petites pull requests, chacune par le porteur du fichier : constats 7 à 16 et 20.

Les constats 2, 3, 7 à 13 et 20 touchent `tools/studio/` et `.github/` : ils reviennent au porteur de la pull request 16. Les constats 14 à 19 touchent le tronc et peuvent devenir des tâches libres.
