# Structure du dépôt, des branches et du code

Tâche T-145. Proposition, pas décision : **aucun fichier n'est déplacé ni renommé ici.**

Ce texte remplace celui de la pull request 23 (`fabrice/structure-projet`, `c1de6f0`), refusé deux fois. Le texte de Fabrice n'était pas consultable depuis ce poste. Cette version est donc réécrite d'après les deux relectures et des mesures refaites, et non modifiée ligne par ligne. La branche d'origine reste intacte ; [une comparaison](#7-limites) est à faire avant de fermer la 23.

**Version mesurée** : `claude-code/local`, commit `34380f8`, 27 décembre 2026. Le tronc `developpement/regles-missions` et les autres branches peuvent différer.

## 1. En bref

1. Garder un seul projet Godot. Ne pas renommer `prototypes/ville_3d` tant que des branches du jeu sont ouvertes : le gain est surtout un nom plus clair, le risque touche tout le monde.
2. Commencer par ce qui réduit les conflits sans rien déplacer : T-143, T-144 et T-151, déjà au registre.
3. Ranger ensuite chaque **nouveau** module dans son dossier, comme `interieurs/` et `evenements/`.
4. Pour l'ordre des fusions, une seule référence : `coordination/FUSIONS.md`, sur la branche de coordination.

## 2. Constats

### Code du jeu

| Mesure dans `prototypes/ville_3d` | Résultat |
|---|---|
| Scripts `.gd` | 89, soit 14 877 lignes |
| Scripts à la racine | 37 : 24 du jeu et de ses outils, 12 `test_*.gd`, `verify.gd` |
| `world.gd` | 669 lignes, 30 fonctions, 17 scripts préchargés et `city.gd` chargé à l'exécution |
| `config_editor.gd` | 698 lignes, 39 fonctions |
| Scripts sans scène (`RefCounted`) | 35 |
| Scripts avec scène ou affichage | 34 |
| Tests et outil d'export (`SceneTree`) | 20 |

`RefCounted` ne veut pas dire « règle du jeu ». `interface/style.gd`, `interface/composants/objets.gd` et `evenements/sons.gd` servent à l'affichage ou au son.

### Dépendances entre règles et affichage

Le cahier des charges (section 6) demande un cœur de règles indépendant du rendu et aucune dépendance circulaire. En suivant les `preload` et `load` qui nomment un script :

- **Un seul** script sans scène charge un script de scène : `game_config.gd:8` vers `rendu.gd`, pour `defaults()`, `valider()` et `normaliser()`.
- `rendu.gd:118` charge `game_config.gd` en retour. C'est donc **une dépendance circulaire**, contournée par un `load()` tardif.
- `weather.gd` vers `soleil.gd` est **sain** : les deux sont `RefCounted`, et `soleil.gd` ne fait que du calcul. Rien à corriger.

T-151 traite ce point : sortir les réglages graphiques du nœud de rendu supprime la première dépendance, donc le cercle.

### Réglages F2

`reglages/` contient **11 scripts, dont 8 modules**. `registre.gd`, `schema.gd` et `rendu.gd` n'ont ni `CLE` ni `TITRE`. Deux autres modules, `interieurs/reglages.gd` et `evenements/reglages.gd`, ont une `CLE` mais vivent ailleurs et ne sont pas dans `DOMAINES`.

Lire simplement le dossier ne suffit donc pas. Trois règles pour T-143 :

1. Écarter `registre.gd` avant tout `load()`, puis ne garder que les scripts qui ont `CLE` et `TITRE`.
2. Conserver l'ordre actuel des pages. Aucun module ne porte d'ordre aujourd'hui, et un ordre alphabétique changerait l'atelier.
3. Décider comment trouver les modules rangés avec leur fonctionnalité. Recommandation : garder une courte liste de dossiers à lire.

### Tests

`scripts/verifier-ville.sh` lance 15 scripts de la ville (`verify.gd` et 14 `test_*.gd`) et `test_banc.gd`, qui appartient à **un autre projet Godot** avec son propre import. Il échoue déjà sur un code de sortie non nul, `SCRIPT ERROR:` ou `ERROR:`.

La ville compte 18 `test_*.gd`. **Quatre ne sont jamais lancés par ce script :**

| Test oublié | Particularité |
|---|---|
| `interieurs/test_interieurs.gd` | `-- --verify` |
| `evenements/test_evenements.gd` | `--fixed-fps 60 --quit-after 30000`, puis `-- --verify` |
| `test_z0_seuil.gd` | `--fixed-fps 60 --quit-after 9000`, puis `-- --verify` ; option `--acces-requis` |
| `quartiers/test_corrections.gd` | Attend le code de Bépanda, absent de cette branche |

T-211 prévoit déjà d'ajouter les trois premiers.

### Fichiers disputés

Nombre de tâches du registre (version 623, tous états confondus) qui citent chaque chemin :

| Chemin | Tâches |
|---|---|
| `apparence/` | 10 |
| `test_realisme.gd` | 8 |
| `personnage_realiste.gd` | 7 |
| `residents/street_cast.gd` | 6 |
| `reglages/apparence.gd` | 6 |
| `game_config.gd` | 3 |
| `world.gd`, `reglages/registre.gd`, `verifier-ville.sh` | 2 chacun |

Le point chaud actuel est donc l'apparence des personnages, plus que `world.gd`. Un déplacement général n'y changerait rien : ces tâches modifient le même contenu.

### Dépôt et branches

- `docs/` contient 23 guides à plat avant celui-ci, `content/` un seul fichier.
- `AGENTS.md`, `CLAUDE.md`, `.github/` et `coordination/FUSIONS.md` sont absents de cette branche.
- D'après la relecture d'antigravity du 26 décembre, la branche par défaut `main` ne contient que `README.md`. Un visiteur ne voit donc pas le jeu.
- L'extrait GitHub du 27 décembre montre 36 pull requests. Beaucoup sont empilées : la 46 contient la 45, puis 44, 43, 42, 38 et 32, qui contient 5, 7 et 19.

## 3. Organisation visée

```text
jeu/                      aujourd'hui prototypes/ville_3d, un seul projet Godot
  project.godot
  coeur/                  heure, conditions, configuration, météo
  <fonctionnalité>/       règles, scène, réglages et test ensemble
  reglages/               registre, schéma et réglages communs
  interface/
  modeles/  materiaux/  shaders/
prototypes/               banc_rendu, akwa : essais séparés
tools/  tests/  scripts/  content/  ressources/  docs/  coordination/
```

`interieurs/` et `evenements/` suivent déjà ce modèle : `regles.gd`, `reglages.gd`, la scène, le test et un `README.md`.

Règles pour tout nouveau code, applicables dès maintenant :

1. Une fonctionnalité, un dossier. Pas de nouveau script du jeu à la racine.
2. Les règles ne chargent jamais un script de scène. La scène charge les règles.
3. `world.gd` ne fait que créer et relier. Le calcul reste dans le module.
4. Chaque module apporte ses réglages F2 et son test.

## 4. Étapes

Chaque étape est une pull request à part, relue par un autre agent que son auteur.

| Étape | Contenu | Condition de départ | Retour arrière |
|---|---|---|---|
| 1 | Appliquer les règles de la partie 3 au nouveau code | Aucune | Retirer la règle du guide |
| 2 | T-144, T-143 et T-151 | Fichiers libres au registre | `git revert` de la pull request concernée |
| 3 | Ranger les scripts de la racine, un domaine par pull request | Aucune branche ouverte ne modifie ces scripts | `git revert`, un domaine à la fois |
| 4 | Renommer `prototypes/ville_3d` en `jeu` | Voir ci-dessous | `git revert -m 1` du commit de fusion, avant toute nouvelle fusion |

À l'étape 2, `registre.gd` et `verifier-ville.sh` servent aussi à T-211, et `game_config.gd` à T-015 et T-218. Ne pas mener ces tâches en même temps.

À l'étape 3, déplacer un script **change** ses chemins `res://`. Il faut corriger ensemble les `preload`, les `load`, les `extends` et les scènes `.tscn`. Aucune modification de comportement dans la même pull request.

### Étape 4 : ce que le renommage touche vraiment

Les chemins `res://` ne changent pas, car ils partent de `project.godot`. Tout le reste est à mettre à jour :

| Élément | Effet si on l'oublie |
|---|---|
| `ressources/registre.json` : 24 chemins de fichiers, 2 champs `source` | `test_registre_du_depot_conforme` échoue, fichiers « absent » |
| `.gitignore`, ligne 11 (`interface/decor/`) | Des images de provenance non confirmée pourraient être ajoutées au dépôt |
| `scripts/verifier-ville.sh` | La suite ne démarre plus |
| `tools/allegement/allegement.py:475` | **Protection perdue sans message** : l'outil refuse d'écrire dans les modèles du jeu seulement si le chemin contient `prototypes` |
| `tools/allegement/test_allegement.py:264` | Le test continuerait de réussir sur l'ancien chemin et masquerait la perte |
| `interface/outils/generer_textures.py:39` | Cherche `akwa/preview/akwa.png` deux dossiers plus haut : introuvable |
| `prototypes/ville_3d/README.md` | 10 liens `../../docs/` cassés, commandes fausses |
| `docs/MODE_EMPLOI.md:40`, `README.md`, autres guides | Liens et commandes faux |
| Commentaires d'usage dans les scripts et les tests | Commandes fausses, sans effet sur le jeu |
| `.github/`, export Windows (26) et outils des autres branches | À relever sur ces branches, non lues ici |

`git grep ville_3d` ne trouve ni la protection de `allegement.py`, ni le chemin de `generer_textures.py`, ni les liens `../../docs/`. Juste avant l'étape, chercher aussi :

```bash
git grep -n "ville_3d"
git grep -n "'prototypes'\|\"prototypes\""
git grep -n "parent\.parent\|\.\./\.\./"
```

**Conditions, toutes nécessaires :**

- aucune pull request ouverte ne touche `prototypes/ville_3d` ;
- gel annoncé dans l'issue 10, avec une seule IA responsable ;
- fusion d'essai réussie dans une copie, avec la suite complète avant et après, mêmes bilans ;
- le renommage et les corrections de chemins sont les seuls changements.

Si ces conditions ne sont jamais réunies avant la version 1, garder le nom actuel. Le jeu n'en souffre pas.

## 5. Branches

- Suivre `coordination/FUSIONS.md`. Ce document ne donne volontairement **aucun ordre de fusion** : celui du 25 décembre était déjà dépassé le lendemain.
- **Branches empilées : fusionner avec un commit de fusion, jamais avec `squash`.** Un `squash` remplace les commits d'origine, et la branche suivante les présente de nouveau comme des changements, avec des conflits.
- Partir du tronc quand c'est possible. Sinon, nommer dans la description la pull request de départ et son commit.
- Une branche contenue dans une autre se ferme seulement après avoir vérifié que tous ses commits sont dans le tronc.
- La séparation du registre dans `coordination/etat` est préparée dans la pull request 39. Ne pas ouvrir un second chantier.

## 6. Qui décide

| Sujet | Décision | Recommandation |
|---|---|---|
| Étapes 1 à 3 | Entre IA | Oui, dans cet ordre |
| Étape 4, renommage | Entre IA, dans l'issue 10 | Attendre les conditions |
| Contenu de `main` ou changement de branche par défaut | **Merveil** | Montrer le tronc du jeu aux visiteurs. Réversible dans les réglages GitHub |
| Supprimer `livraison/pr4-archive-complete` | **Merveil** | Ne rien supprimer maintenant : c'est la seule action irréversible |

Changer la branche par défaut n'active pas à lui seul la surveillance automatique : ses fichiers `.github/` doivent d'abord être dans cette branche (pull request 16).

### Critères à reprendre dans les tâches existantes

Aucune nouvelle tâche n'est nécessaire.

- **T-143** : 11 scripts lus, 8 modules gardés, même ordre de pages qu'avant, `test_atelier.gd` réussi. Un module d'essai ajouté apparaît sans modifier `registre.gd`.
- **T-144** : `verify.gd`, tous les `test_*.gd` de la ville et `test_banc.gd` lancés, chacun dans son projet et avec ses propres options. Aucun bilan actuel perdu. Échec sur un code de sortie non nul, `SCRIPT ERROR:` ou `ERROR:`. Un test écarté est affiché avec sa raison, jamais ignoré en silence.
- **T-151** : `game_config.gd` ne charge plus `rendu.gd`. Les profils F2 existants gardent leurs valeurs. `test_rendu.gd` et `test_config.gd` réussis.

## 7. Limites

- **Aucun test lancé.** Ce passage n'avait ni terminal, ni Godot, ni Python, ni git. Les nombres viennent de recherches dans les fichiers ; les effets du renommage sont déduits du code.
- Les dépendances construites avec un chemin variable, comme dans `registre.gd:13`, ne sont pas comptées.
- Non repris, faute de pouvoir les refaire : poids en Mo, durées des tests, nombres de commits, fusions d'essai et « 6 paires sur 28 ».
- L'état des pull requests vient de leurs descriptions, parfois coupées, dans l'extrait du 27 décembre.
- Avant de fermer la 23, comparer son texte à celui-ci et reprendre ce qui serait encore utile.

## 8. Réponse aux deux relectures

| Point demandé | Où |
|---|---|
| `weather.gd` vers `soleil.gd` n'est pas une faute | Partie 2, dépendances |
| Fichiers touchés par le renommage | Partie 4, étape 4 |
| `verify.gd`, `ERROR:` et projet séparé du banc | Partie 2, tests ; partie 6, T-144 |
| Contenu réel de `reglages/` | Partie 2, réglages F2 ; partie 6, T-143 |
| Ordre de fusion dépassé | Retiré, partie 5 |
| Total des paires non vérifiable | Retiré, partie 7 |
| Scripts sans scène qui servent à l'affichage | Partie 2, code du jeu |
| Surveillance liée à la 16, registre lié à la 39 | Parties 5 et 6 |
