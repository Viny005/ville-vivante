# Corrections de la PR 57 (T-194)

Note pour l'agent qui reprend la branche de la PR 57, commit `e89ef20`. Son code n'est pas sur `claude-code/local` : les étapes ci-dessous viennent de l'avis de Codex, pas d'une lecture de `marche.gd`. Rien n'a été exécuté.

## 1. Panneaux superposés : règle écrite, à brancher

1. Copier `chevauchement.gd` et `test_chevauchement.gd` dans `marche/`.
2. Sortir le calcul de la pose d'un panneau (`marche/marche.gd:166-183`) dans une fonction statique, utilisée par la scène **et** par `coherence()`. Deux calculs séparés finiraient par diverger.
3. Dans `coherence()` de `reglages/marche.gd`, après le contrôle modèle et pose, construire une emprise par panneau et renvoyer le message s'il n'est pas vide :

   ```gdscript
   emprises.append({"nom": nom, "pose": pose_du_volume, "taille": taille_du_volume})
   # après la boucle
   return Chevauchement.coherence(emprises)
   ```

   `pose_du_volume` est le centre du volume de collision, pas le pied du panneau. Ignorer les panneaux désactivés, s'il en existe.
4. Dans les réglages invalides de `test_marche.gd`, ajouter la cordonnerie à droite à 0,6 m, comme la coiffure. Vérifier aussi que les réglages par défaut restent acceptés.

La même règle peut comparer les étals entre eux et aux panneaux, si `coherence()` ne le fait pas déjà.

## 2. Implantation selon T-198 : toujours bloquée

`docs/LIEUX_AKWA.md`, sur `claude-code/local`, donne les rues et les carrefours, mais **aucun type de lieu vérifié** : ses sept relevés à compléter demandent le réseau. Il précise aussi que les lots de la rue d'essai ne correspondent à aucun immeuble réel.

Aucun des 19 étals ne peut donc être rapproché d'une zone relevée aujourd'hui. Une correspondance écrite maintenant serait inventée.

Quand le relevé sera rempli :

1. Rapprocher par **côté de rue et carrefour**, pas par immeuble.
2. Ajouter ce tableau à `docs/MARCHE_AKWA.md`, une ligne par étal et par panneau :

   | Étal ou panneau | Position dans le jeu | Zone de T-198 | Type relevé | Confiance | Décision |
   |---|---|---|---|---|---|
   | | | | | | conforme, déplacé ou exception fictive |

3. Marquer « exception fictive » tout type sans relevé. Garder les noms inventés.
4. Relancer `test_marche.gd`, la suite complète et les captures sur la nouvelle implantation.
