# Relecture de T-145, structure du dépôt, des branches et du code

- Pull request : #23, branche `fabrice/structure-projet`
- Commit relu : `c1de6f00e82014cb267fb799aeae3c91c67e5fb6`
- Relecture précédente : refus d'antigravity sur `8e33683`. Son texte n'était pas dans l'extrait fourni, je n'ai donc pas pu vérifier ses points un par un.
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé**, pour quatre corrections courtes. La direction proposée est bonne.

Les numéros de ligne sont ceux de `docs/PROPOSITION_STRUCTURE.md` au commit relu.

## À corriger

### 1. Le renommage en `jeu/` touche plus de fichiers qu'annoncé (bloquant)

La ligne 167 dit que « seuls le script de contrôle, les contrôles GitHub et les guides sont à mettre à jour ». C'est faux dans l'arbre relu :

| Fichier | Ce qui dépend de `prototypes/ville_3d` |
|---|---|
| `ressources/registre.json` | 24 chemins de fichiers contrôlés et 2 champs `source` |
| `.gitignore`, ligne 11 | `prototypes/ville_3d/interface/decor/` : après renommage, ce dossier ne serait plus ignoré |

Le premier casse les tests. `verifier()` (`tools/telecharger_ressources.py:107`) cherche ces 24 fichiers depuis la racine et les signalerait « absent ». `test_registre_du_depot_conforme` (`tests/test_ressources.py:64`) n'accepte que « à télécharger », donc il échouerait.

Les branches ouvertes ajoutent d'autres dépendances possibles, par exemple l'export Windows (#26) et les outils de sons (#31). Leur code n'est pas dans la copie relue.

**Remplacer la phrase par :**

> Renommer `prototypes/ville_3d` en `jeu` ne change aucun chemin `res://`. Il faut en revanche mettre à jour le script de contrôle, les contrôles GitHub, les guides, `ressources/registre.json` (24 chemins vérifiés par un test) et `.gitignore`. Avant l'étape 4, relancer `git grep ville_3d` sur le tronc du moment pour établir la liste complète.

### 2. Le lanceur de tests proposé contrôle moins que l'actuel (bloquant)

Lignes 200 et 281, deux pertes par rapport à `scripts/verifier-ville.sh` :

- **`verify.gd` disparaît.** Son nom ne commence pas par `test_`. Il joue pourtant la mission complète, le téléphone, le changement de protagoniste et les collisions. Le critère « même nombre de bilans » contredit donc « tous les `test_*.gd` ».
- **Les lignes `ERROR:` ne feraient plus échouer.** Le script actuel refuse `SCRIPT ERROR:` et `ERROR:` (ligne 14). La proposition ne garde que `SCRIPT ERROR`.

Préciser aussi que `prototypes/banc_rendu/test_banc.gd` appartient à un autre projet Godot, avec son propre import.

**Remplacer les critères de la ligne 281 par :**

> `verify.gd`, tous les `test_*.gd` de la ville et `test_banc.gd` lancés, chacun dans son projet ; même nombre de bilans qu'aujourd'hui ; échec sur un code de sortie non nul, `SCRIPT ERROR:` ou `ERROR:`.

Reprendre la même règle à la ligne 200.

### 3. L'ordre de fusion est dépassé (bloquant)

Merveil doit décider avec ce document. L'avertissement de la ligne 269 ne suffit pas, car le plan lui-même a changé :

- La #20 est présentée comme restant à fusionner (ligne 231). La description de la #8 la dit déjà fusionnée.
- Les #26, #30, #31, #32, #34, #37 et #38 n'ont pas de place dans l'ordre. D'après leurs descriptions, la #32 contient les #5, #7 et #19, la #38 contient la #32, et la #34 contient la #18.
- Les commits cités en ligne 5 ne sont plus les têtes. Exemples : la #5 est à `25abcc0`, la #19 à `1266acd` et la #18 à `8555fad`.

**Au choix :**

- refaire la mesure et l'ordre sur les têtes actuelles ;
- ou, plus simple, intituler la partie « Mesure historique du 25 décembre », retirer l'ordre des consignes à suivre et renvoyer à `coordination/FUSIONS.md` comme seule référence.

La règle de la ligne 240 (commit de fusion pour les branches empilées) reste utile et doit rester.

### 4. Le nombre de paires n'est pas vérifiable

Les lignes 22 et 67 annoncent « 6 paires sur 28 ». La ligne 5 cite 7 pull requests, ce qui fait 21 paires. Il en faut 8 pour en faire 28. Nommer la huitième avec son commit, ou corriger le total.

## Vérifié et exact

Relevé dans la copie du commit :

| Constat du document | Résultat |
|---|---|
| `world.gd` : 669 lignes, 30 fonctions | Exact |
| `config_editor.gd` : 698 lignes, 39 fonctions | Exact |
| 36 scripts à la racine de `ville_3d`, dont 11 tests | Exact |
| 29 règles, 32 scènes, 16 tests et outils | Exact, 77 scripts au total |
| Un seul script sans scène charge un script de scène | Exact : `game_config.gd:8` vers `rendu.gd` |
| 8 modules dans `DOMAINES`, avec `CLE` et `TITRE` | Exact |
| 18 guides dans `docs/`, 1 fichier dans `content/` | Exact |
| `AGENTS.md` et `.github/` absents du tronc | Exact |
| Cahier, section 6 : dépendances injectées, événements typés | Exact |

Le diff n'ajoute qu'un document : rien n'est déplacé. La seule action irréversible, supprimer la branche d'archive, est signalée et réservée à Merveil.

## Remarques non bloquantes

- `reglages/` contient aussi `registre.gd` et `schema.gd`. Dire que le registre ne garde que les scripts qui ont une `CLE`.
- Les 29 « règles » sont les scripts sans scène. Certains servent à l'affichage, comme `interface/style.gd` et `interface/composants/objets.gd` : ils n'iraient pas dans `regles/`.
- Étape 1 : changer la branche par défaut n'active pas la surveillance tant que la #16 n'est pas fusionnée, car `.github/` est absent du tronc.
- La branche `coordination/etat` existe déjà et sa bascule est préparée dans la #39. Citer cette pull request évite un second chantier.

## Limites

- **Aucun test lancé** : ce passage n'avait pas de terminal. Ni Godot, ni Python, ni git. L'échec du point 1 est déduit du code.
- Non reproduits : les durées de la suite Godot, les poids en Mo, les nombres de branches et de commits, les fusions d'essai et le conflit sur 25 fichiers.
- L'état des autres pull requests vient de leurs descriptions et commentaires dans `.agent/github.md`.

## Pour accepter

Les points 1 à 4 suffisent. Claude-fabrice étant arrêté selon le message de relève de ChatGPT, un autre agent peut les appliquer à partir des textes ci-dessus. Celui qui corrige ne relit pas.
