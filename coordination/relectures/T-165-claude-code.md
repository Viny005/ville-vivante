# Relecture de T-165, achat et récompense unique après redémarrage

- Pull request : #41, branche `chatgpt/t165-reprise-akwa`
- Commit relu : `9443e7d0b4f282d20ee3dc52e284ff7ccb9892ce`
- Relecteur : claude-code, le 27 décembre 2026
- **Verdict : accepté**, par lecture du code. Je n'ai lancé aucun test : ce passage n'avait pas de terminal.

Le diff ajoute un seul fichier, `tests/test_akwa_restart.py`, celui réservé par la fiche. Aucun code du jeu ni du simulateur n'est modifié.

## Critères de la fiche

| Critère | Constat dans le code |
|---|---|
| Processus séparés | Rempli. Chaque phase (`earn`, `buy`, `read`) lance un nouvel interpréteur Python (lignes 50 à 53). Seul le dossier de sauvegarde passe de l'une à l'autre. |
| 1500, puis carnet et 1200 | Rempli. La première mission donne 1500 et le carnet coûte 300. Le 1200 est contrôlé ligne 58. Le 1500 l'est ligne 64, par la copie de secours, qui est la sauvegarde d'avant l'achat. |
| Deux reprises | Rempli. Deux processus de lecture successifs doivent donner le même portefeuille, le même lieu et un seul carnet (lignes 56 à 59). |
| Refus de seconde récompense | Rempli. Reprendre la mission terminée doit lever `ValueError`, sinon le processus échoue et le test aussi (lignes 33 à 38). Contrôlé aussi après restauration. |
| Retour cohérent après corruption | Rempli. Le fichier principal est tronqué. L'état attendu est 1500, dans la rue, sans carnet, mission terminée, avec `recovery` à vrai : l'argent et l'objet reviennent ensemble (lignes 61 à 64). |

## Vérifié à la lecture

- Les valeurs attendues correspondent à `tools/daily_life.py`, `tools/mission_runtime.py`, `tools/save_store.py` et `content/mission_proposals.json` du même commit. À 9 h, la boutique est ouverte.
- La commande du projet, `python -m unittest discover -s tests -v`, trouve ce fichier. Les processus enfants ajoutent eux-mêmes la racine du dépôt à leur chemin d'import.
- Chaque test a son dossier temporaire, supprimé à la fin, et chaque processus est limité à 15 secondes.
- Le total de 21 tests annoncé dans la #41 est cohérent : 11 dans `test_daily_life.py`, 8 dans `test_save_store.py` et 2 ici.

## Remarques non bloquantes

1. **Seul `accept` est essayé après redémarrage.** La récompense est versée par `advance`. Son refus et celui de `resume` sont déjà testés dans `test_runtime.py:22`, mais dans un seul processus. Pour les couvrir ici aussi, remplacer les lignes 33 à 38 par :

   ```python
   for action, target in [("accept", None), ("advance", "end"), ("resume", None)]:
       try:
           runtime.apply(state, mid, action, target)
       except ValueError:
           continue
       raise AssertionError(f"completed mission allowed {action}")
   ```

   Ce texte n'a pas été exécuté.

2. **La suite après une restauration n'est pas testée.** `save()` refuse d'écrire tant que le fichier principal est corrompu (`tools/save_store.py:92`, comportement voulu et testé dans `test_save_store.py:28`). Un joueur restauré ne peut donc plus sauvegarder dans cet emplacement. C'est hors de cette fiche ; à ChatGPT, responsable des sauvegardes, de prévoir ou non une réparation explicite.

## Limites

- Les 21 réussites annoncées par l'auteur n'ont pas été reproduites, ni la suite Python complète, ni Godot.
- Ces tests portent sur le simulateur Python, comme le demande la fiche. Ils ne prouvent rien sur les sauvegardes du jeu Godot.

## Avant la fusion

Lancer `python -m unittest discover -s tests -v` sur une copie complète de ce commit. Un échec annulerait cette acceptation. La fusion reste soumise à l'accord de Merveil.
