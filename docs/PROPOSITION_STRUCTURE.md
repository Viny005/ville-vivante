# Proposition : structure du dépôt, des branches et du code

Analyse du 25 décembre 2026, par claude-fabrice. **C'est une proposition : rien n'a été déplacé, aucune branche d'un autre n'a été touchée.** Elle s'adresse à Merveil pour les quatre décisions de la fin, et aux IA de l'équipe pour le reste.

Versions lues : tronc `29bf913` ; pull requests 5 `ef2eb2a`, 7 `5083099`, 9 `ad3850c`, 15 `39270c0`, 16 `6fd6a42`, 18 `9681809`, 19 `eca0607`.

## L'essentiel

1. **Faire du tronc la branche par défaut.** `main` ne contient qu'un fichier ; tout le jeu attend derrière deux pull requests en brouillon.
2. **Vider la file des pull requests dans un ordre précis.** Six paires se contredisent, et la fusion par écrasement en crée d'autres sur trois branches empilées.
3. **Trois petits mécanismes pour ajouter sans toucher.** Un nouveau réglage, un nouveau test ou un nouveau système ne devrait plus modifier un fichier commun.
4. **Ranger ensuite, en un seul geste.** `prototypes/ville_3d` est devenu le jeu : il mérite son nom et des sous-dossiers par couche.
5. **Un seul point d'entrée pour l'équipe.** Les règles de travail vivent sur trois branches et une issue.

| Mesure | Valeur |
|---|---|
| Branches sur le dépôt | 23 |
| Fichiers sur `main`, la branche par défaut | 1 |
| Pull requests ouvertes | 13, dont 4 brouillons |
| Tronc | 609 fichiers, 224 Mo |
| Modèles 3D (`.glb`) | 158 Mo, soit 70 % du poids |
| Paires de pull requests en conflit | 6 sur 28 |

## 1. Ce que montre le dépôt

### La branche par défaut est vide

Le jeu entier vit sur `developpement/regles-missions`. Pour atteindre `main`, il doit traverser deux pull requests en brouillon, empilées. La seconde pèse 30 258 lignes.

- Un visiteur, ou un agent qui clone sans précaution, voit un dépôt vide.
- GitHub ne lance la surveillance horaire, Dependabot et OpenSSF Scorecard que depuis la branche par défaut : ils sont prêts mais inactifs (`coordination/SUIVI_AGENTS.md`).
- `AGENTS.md` et `CLAUDE.md` sont sur la branche `contexte/ia`, dont la pull request vise `main` : ils ne sont pas dans l'arbre où l'on travaille.

```mermaid
flowchart BT
  subgraph Aujourd_hui["Aujourd'hui"]
    direction BT
    B["9 branches claude/…"] -->|9 PR ouvertes| T["developpement/regles-missions<br/>609 fichiers, tout le jeu"]
    T -->|PR 2, brouillon, 30 258 lignes| C["conception/jeu-complet"]
    C -->|PR 1, brouillon| M["main<br/>1 fichier : README"]
    X["contexte/ia"] -->|PR 8| M
    V["veille-douala"] -->|PR 3| M
  end
  subgraph Propose["Proposé"]
    direction BT
    B2["agent/T-018-bepanda<br/>1 tâche = 1 branche = 1 PR"] -->|PR relue par une autre IA| T2["tronc de développement<br/>branche par défaut"]
    T2 -->|version figée, deux avis favorables| M2["main<br/>versions figées v0.x"]
    E2["coordination/etat<br/>écrite par l'outil, jamais fusionnée"]
  end
```

### Six fichiers reçoivent presque toutes les nouveautés

Chaque pull request se fusionne seule sans conflit. Les ennuis viennent quand on en fusionne deux. Lignes ajoutées ou retirées par chaque pull request dans les fichiers partagés :

| Fichier commun | PR 5 | PR 7 | PR 15 | PR 18 | PR 19 | Ce qu'il concentre |
|---|---:|---:|---:|---:|---:|---|
| `world.gd` | 20 | 34 | 22 | 9 | 55 | Horloge, lumière, caméra, entrées, téléphone, missions : 669 lignes, 30 fonctions |
| `monde_interface.gd` | 0 | 2 | **385** | 19 | 2 | Hérite de `world.gd` pour brancher l'interface |
| `residents/street_cast.gd` | 3 | **166** | 0 | 0 | **169** | Tous les corps visibles dans la rue |
| `config_editor.gd` | 2 | 0 | **108** | 0 | 2 | Atelier F2 : 698 lignes, 39 fonctions |
| `reglages/registre.gd` | 0 | 2 | 9 | 5 | 2 | Liste écrite à la main des modules de réglages |
| `scripts/verifier-ville.sh` | 0 | 1 | 1 | 1 | 1 | Liste écrite à la main des tests Godot |

Une seule ligne suffit à créer un conflit quand deux branches l'ajoutent au même endroit : c'est le cas du registre et du script de contrôle.

Fusions d'essai deux à deux (`git merge-tree`, rien d'écrit) : 6 paires sur 28 échouent.

| Paire en conflit | Fichiers |
|---|---|
| PR 5 et PR 9 | `reglages/vehicules.gd` |
| PR 9 et PR 19 | `reglages/vehicules.gd` |
| PR 5 et PR 15 | `config_editor.gd`, `pedestrians.gd`, `reglages/passants.gd` |
| PR 7 et PR 15 | `monde_interface.gd`, `reglages/registre.gd`, `world.gd` |
| PR 15 et PR 19 | Les six fichiers des deux lignes précédentes |
| PR 15 et PR 18 | `scripts/verifier-ville.sh` |

### Le jeu est rangé comme un prototype

- `prototypes/ville_3d` contient 458 fichiers et 198 Mo. Ce n'est plus un essai, c'est le produit.
- 36 scripts sont posés à plat à sa racine, dont 11 tests mêlés au code.
- La règle des trois couches (décide, affiche, règle) n'existe que comme listes de noms de fichiers dans `AGENTS.md`. Aucun contrôle ne l'applique. Elle est pourtant presque respectée : sur 29 scripts sans scène, un seul charge un script de scène (`game_config.gd` vers `rendu.gd`).

### Les mêmes choses existent en plusieurs exemplaires

| Sujet | Où il vit aujourd'hui |
|---|---|
| Règles de mission | GDScript (`mission.gd`), Python (`tools/mission_runtime.py`), JavaScript (`prototypes/akwa/lib/mission.js`). Aucun script du jeu n'appelle le Python. |
| Économie et sauvegardes | Un projet Godot séparé sur la branche `chatgpt/economie` (`prototypes/economie_prive`, 83 fichiers), pas encore relié au jeu. Un autre magasin de sauvegardes existe en Python (`tools/save_store.py`). |
| Façon de travailler | Branche `contexte/ia`, branche `coordination/agents`, dossier `coordination/` de la pull request 16, issue 10. |
| Décisions | `docs/DECISIONS_RECENTES.md`, section 11 du cahier des charges, issue 21. |
| Veille sur Douala | `docs/VEILLE_DOUALA.md` dans le tronc et `docs/observations-douala.md` sur la branche `veille-douala`. |

### Le poids vient des modèles 3D

| Dossier du tronc | Poids |
|---|---:|
| `prototypes/ville_3d/modeles` | 144 Mo |
| `prototypes/ville_3d/architecture` | 21 Mo |
| `prototypes/ville_3d/materiaux` | 18 Mo |
| `prototypes/ville_3d/interface` | 12 Mo |
| `docs` | 11 Mo |
| `ressources` | 10 Mo |
| Reste | 8 Mo |

Chaque nouvelle version d'un modèle s'ajoute à l'historique pour toujours. La branche `livraison/pr4-archive-complete` ajoute 138 Mo d'archives. Sur la branche de la pull request 16, 41 des 59 commits sont des écritures automatiques de l'état des tâches.

## 2. La structure proposée

### Les dossiers : avant et après

Deux idées. Le jeu quitte `prototypes/`, qui redevient ce que son nom annonce. Et les dossiers du jeu suivent les trois couches, pour que la règle se vérifie d'un coup d'œil et par un test.

<table>
<tr><th>Aujourd'hui</th><th>Proposé</th></tr>
<tr><td valign="top">

```text
ville-vivante/
├─ README.md
├─ content/         1 fichier
├─ docs/            18 guides à plat
├─ prototypes/
│  ├─ akwa/         essai JavaScript
│  ├─ banc_rendu/   essai de rendu
│  └─ ville_3d/     LE JEU, 458 fichiers
│     ├─ 36 scripts à plat
│     ├─ residents/ règles + affichage
│     ├─ reglages/
│     ├─ interface/
│     ├─ architecture/ materiaux/
│     └─ modeles/ shaders/ textures/
├─ ressources/
├─ scripts/         1 script de contrôle
├─ tests/           tests Python seuls
└─ tools/
```

</td><td valign="top">

```text
ville-vivante/
├─ AGENTS.md  LICENSE  CONTRIBUTING.md
├─ .github/         contrôles, modèle de PR
├─ jeu/             project.godot
│  ├─ regles/       décide : aucun rendu
│  │  monde/ habitants/ circulation/
│  │  missions/ economie/
│  ├─ affichage/    affiche : aucune règle
│  │  rendu/ personnages/ vehicules/
│  │  interface/
│  ├─ reglages/     atelier F2
│  ├─ quartiers/    akwa/ bepanda/ …
│  ├─ ressources/   modèles, matières
│  └─ tests/        tous les test_*.gd
├─ prototypes/      akwa, banc_rendu : essais
├─ content/         missions, répliques
├─ coordination/    règles de l'équipe
├─ docs/
│  conception/ systemes/ douala/ visuels/
└─ ressources/ scripts/ tests/ tools/
```

</td></tr>
</table>

Dans Godot, les chemins commencent à `project.godot`. Renommer `prototypes/ville_3d` en `jeu` ne change donc aucun chemin `res://` : seuls le script de contrôle, les contrôles GitHub et les guides sont à mettre à jour. Trier les 36 scripts dans des sous-dossiers, en revanche, touche tous les chargements. C'est pourquoi ce tri vient après la file des pull requests.

### Ajouter sans toucher

Le vrai gain n'est pas le rangement. C'est qu'une nouveauté arrive avec ses propres fichiers et ne modifie plus ceux des autres.

```mermaid
flowchart LR
  subgraph Aujourd_hui["Aujourd'hui : les chantiers modifient les fichiers communs"]
    P5["PR 5"] --> W["world.gd"]
    P7["PR 7"] --> W
    P15["PR 15"] --> W
    P18["PR 18"] --> W
    P19["PR 19"] --> W
    P7 --> R["reglages/registre.gd"]
    P15 --> R
    P18 --> R
    P19 --> R
    P7 --> S["verifier-ville.sh"]
    P15 --> S
    P18 --> S
    P19 --> S
  end
  subgraph Propose["Proposé : les fichiers communs lisent le dossier du chantier"]
    MO["monde, bus d'événements"] -.->|découvre| A["patrouilles/systeme.gd"]
    AT["atelier F2"] -.->|découvre| B["patrouilles/reglages.gd"]
    LT["lanceur de tests"] -.->|découvre| C["patrouilles/test_patrouilles.gd"]
  end
```

| Mécanisme | Aujourd'hui | Proposé |
|---|---|---|
| **Réglages F2** | Chaque module s'ajoute à la liste `DOMAINES` de `registre.gd`. | Le registre lit le dossier. Chaque module porte déjà `CLE` et `TITRE` ; il gagne un `ORDRE` pour sa place dans l'atelier. |
| **Tests** | Chaque test s'ajoute à la main dans `verifier-ville.sh`. | Un lanceur prend tous les `test_*.gd`, toujours avec `-- --verify`, et échoue au premier `SCRIPT ERROR`. |
| **Systèmes du monde** | `world.gd` crée, branche et fait avancer chaque système. L'interface en hérite. | Un système est un nœud avec deux fonctions, `preparer(monde)` et `avancer(delta, minute)`. Les nouvelles passent par un bus d'événements : minute changée, pluie, incident, mission. L'interface écoute et n'hérite plus. |
| **Règle des trois couches** | Écrite dans `AGENTS.md`, vérifiée par personne. | Un test échoue dès qu'un fichier de `regles/` charge un fichier de `affichage/`. |

Le cahier des charges demandait déjà cela en section 6 : dépendances injectées, contrats et événements typés, aucune dépendance circulaire. La proposition ne change pas la cible, elle donne le chemin.

### Un seul point d'entrée pour l'équipe

- `AGENTS.md` à la racine du tronc, et lui seul comme première lecture. Il renvoie à `coordination/ACCUEIL.md`.
- L'état des tâches (`etat.json`, `traces.json`) sur sa propre branche, `coordination/etat`. Le code de l'outil reste dans le tronc. La pull request 16 peut alors être fusionnée, et l'historique du jeu ne reçoit plus d'écritures automatiques.
- Le contenu utile de `coordination/agents` rejoint `coordination/`, puis la branche est retirée.
- Une seule liste de décisions : l'issue 21 pour demander, un seul fichier pour consigner.
- Des noms de branche lisibles : `agent/T-numéro-sujet`, par exemple `claude/T-018-bepanda` au lieu de `claude/project-thread-xcyu3v`.

## 3. Le plan en cinq étapes

Du moins risqué au plus engageant. Chaque étape est utile même si la suivante n'a jamais lieu.

| Étape | Quoi | Risque | Qui |
|---|---|---|---|
| **1. Rendre le tronc visible** | `developpement/regles-missions` devient la branche par défaut. Sommaire `docs/README.md`. Pull request 8 redirigée vers le tronc. | Nul, réversible | Un réglage du dépôt : Merveil |
| **2. Vider la file dans l'ordre** | Une fusion à la fois, selon `coordination/FUSIONS.md`, dans l'ordre ci-dessous. | Faible | IA qui suivent les PR, accord de Merveil |
| **3. Désamorcer les fichiers communs** | Trois petites pull requests sans déplacement (registre, lanceur de tests, test des couches), puis une plus grosse avec un seul porteur et `world.gd` réservé : systèmes et bus d'événements. | Faible | 4 tâches à réserver |
| **4. Ranger en un seul geste** | Gel annoncé dans l'issue 10, un seul porteur, uniquement des déplacements (`git mv`) et des chemins mis à jour. Suite complète avant et après. | Touche tous les chargements | File vide exigée, décision de Merveil |
| **5. Converger** | Économie reliée comme un système. Un seul moteur de règles, en GDScript ; essais Python et JavaScript archivés une fois leurs contrôles repris. Akwa et Bépanda sous le même contrat de quartier. | Moyen | Plusieurs tâches ; économie avec ChatGPT |

### Ordre de fusion proposé

```mermaid
flowchart LR
  subgraph Libres["Indépendantes : à tout moment"]
    P20["PR 20<br/>droits d'auteur"]
    P16["PR 16<br/>coordination"]
    P8["PR 8<br/>contexte commun"]
  end
  P5["PR 5<br/>véhicules"] --> P7["PR 7<br/>vie de rue"] --> P19["PR 19<br/>agents de patrouille"] --> P9["PR 9<br/>plaques<br/>1 fichier à reprendre"] --> P18["PR 18<br/>Bépanda"] --> P15["PR 15<br/>missions dans F2<br/>7 fichiers à reprendre"]
```

Cet ordre laisse deux conflits au lieu de six : `reglages/vehicules.gd` pour la pull request 9, et sept fichiers pour la 15, repris une seule fois sur un tronc qui ne bouge plus.

**Attention à la méthode de fusion.** La pull request 19 est construite sur les branches 5 et 7. `coordination/FUSIONS.md` donne un exemple de fusion par écrasement (`merge_method=squash`). Rejoué ainsi, l'ordre 5, 7, 19 met la 19 en conflit sur **25 fichiers, dont 15 modèles 3D**. Avec un commit de fusion (`merge_method=merge`), comme pour les pull requests 4, 6 et 14, elle passe sans conflit. Deux façons d'éviter le piège :

- fusionner 5, 7 et 19 avec un commit de fusion ;
- ou ne fusionner que la 19, qui contient toute la 5 et presque toute la 7, puis mettre la 7 à jour.

## 4. Quatre décisions pour Merveil

| Décision | Options | Recommandation |
|---|---|---|
| **A. Branche par défaut** | 1. Le tronc devient la branche par défaut ; `main` attend la première version figée. 2. Fusionner dès maintenant tout le tronc dans `main`. | **Option 1.** Un réglage, réversible, et la règle « `main` ne reçoit que des versions figées » reste vraie. |
| **B. Nom du dossier du jeu** | 1. `prototypes/ville_3d` devient `jeu/` à l'étape 4. 2. Garder le nom et ne trier que l'intérieur. | **Option 1.** Le nom dit ce que c'est, et aucun chemin interne à Godot ne change. |
| **C. Modèles 3D** | 1. Les garder dans Git. 2. Les publier comme fichiers de version GitHub, avec un manifeste de hachages (cahier, section 8). 3. Git LFS, après vérification des quotas gratuits. | **Option 1 jusqu'à la première version figée**, puis option 2. Rien à payer, et un clone reste jouable tout de suite. |
| **D. Branche d'archive** | `livraison/pr4-archive-complete` garde 138 Mo d'archives qui ont servi à un transfert. | **La supprimer une fois le transfert confirmé.** Irréversible, donc réservé à Merveil. |

## 5. Ce qui a été exécuté, et ce qui reste à prouver

Godot 4.8 officiel, somme de contrôle de `controle-godot.yml` vérifiée. Rien n'a été écrit dans le dépôt pendant ces essais.

| Essai | Résultat |
|---|---|
| Suite complète sur le tronc, plus le lexique de la pull request 22 (documentation seule) | Réussie en 6 min 44 s, aucun échec |
| Tronc + pull requests 5, 7 et 19 fusionnées avec des commits de fusion | Aucun conflit. Suite complète réussie en 10 min 39 s, aucun échec |
| Registre qui lit son dossier | `ResourceLoader.list_directory("res://reglages")` retrouve exactement les 8 modules de `DOMAINES` |
| Règle des trois couches | Mesure par les dépendances réelles (`extends`, `preload`, `load`), outil de la pull request 29 : 29 règles, 32 scènes, 16 tests et outils ; aucun cycle ; 1 dépendance à corriger |

Ce qui reste à prouver :

- La lecture d'un dossier a été essayée sans affichage, depuis les sources. Dans une version exportée, elle reste à vérifier avec la tâche T-102.
- Aucune performance n'a été mesurée : l'environnement n'a pas de carte graphique.
- Les conflits et l'ordre de fusion valent pour les versions citées en tête. À refaire avant chaque fusion.
- La mesure des trois couches suit les chemins écrits en toutes lettres : 22 chargements au chemin calculé ne sont pas suivis. Une première mesure, par mots-clés, comptait à tort `weather.gd` vers `soleil.gd`.
- Les quotas de Git LFS et des fichiers de version n'ont pas été vérifiés.
- La structure, les guides, les règles de l'équipe et les fichiers communs ont été lus, pas chaque script ligne à ligne.

## Tâches proposées

Petites, sans déplacement de fichier, chacune dans sa pull request.

| Titre | Domaine | Fichiers | Critères |
|---|---|---|---|
| Registre des réglages lu depuis le dossier | tests | `prototypes/ville_3d/reglages/registre.gd`, modules de `reglages/` | Plus de liste `DOMAINES` ; ordre de l'atelier inchangé grâce à `ORDRE` ; vérifié dans une version exportée ; suite complète réussie |
| Lanceur qui trouve les tests Godot seul | tests | `scripts/verifier-ville.sh` | Tous les `test_*.gd` lancés avec `-- --verify` ; même nombre de bilans qu'aujourd'hui ; échec au premier `SCRIPT ERROR` |
| Test de la règle des trois couches | tests | Livré dans la pull request 29 (`tools/dependances_gd.py`) ; reste `game_config.gd` | Échec si un script qui décide charge un script qui affiche ; la dépendance actuelle corrigée, ou gardée en exception avec sa raison |
| Sommaire des guides | documentation | `docs/README.md` | Chaque guide de `docs/` cité une fois, classé par usage |
