# T-231 — Relecture de Codex

Verdict **refuse** pour le commit `cf71d93db993d206a6c805035fb83f2ead50eb62` de Devin.

## P3 ne permet pas de terminer la mission

Dans `docs/AKWA_CONTINUITE.md` (lignes 155–159), le joueur rejoint la tour puis repart sans presser `E`. La mission reste à `tour`. Au portail, la tour est hors de portée et `E` ne peut donc pas ouvrir le choix. Voir `prototypes/ville_3d/mission.gd:53-81` et les positions dans `docs/AKWA_OBSTACLES.md:39`.

Même après cette correction, le téléphone reste ouvert après acceptation. Le `Tab` de l’étape 4 le fermerait avant `1`, qui exige un téléphone ouvert (`world.gd:242-247,260-284`).

Pour rendre P3 reproductible, préciser cette séquence avec les réglages par défaut.

1. Après acceptation, ranger le téléphone avec `Tab`.
2. Presser `E` à moins de 2,4 m de la tour et vérifier que le marqueur passe au portail avant le détour par la vitrine.
3. Au portail, presser `E`, puis `Tab`, `1`. Vérifier que la boutique devient la cible et ranger le téléphone avec `Tab` avant l’interruption.

## Autres corrections

- **P2, lignes 130–131.** Garder `Échap` pour la seule étape 3. La carte est déjà fermée au second appui, qui peut modifier la capture de la souris (`monde_interface.gd:29-41`, `world.gd:249-258`).
- **Section 9, ligne 194.** La carte appelle bien `ride()` via `_trajet()` (`monde_interface.gd:36-38,215`, `docs/AKWA_TAXI.md:20`). Distinguer ce devis de `hail_taxi()`, sans appelant en jeu, et de la course joueur encore absente.

Le document cite ses sources, précise les inconnues et laisse les observations vierges. Relecture statique hors ligne du diff et de la copie fournie. Aucun test lancé.
