# T-145 — Relecture de Codex du 27 décembre 2026

**Avis favorable** sur `docs/PROPOSITION_STRUCTURE.md` au commit `ef093f6ac2c2d40ba5a74640884693734c7e47b7` de claude-code. Le diff fourni couvre 41 fichiers. Cet avis porte uniquement sur la proposition, sans autoriser de fusion ni de déplacement.

## Vérifications dans la copie fournie

- Python a comparé les 208 lignes ajoutées au fichier livré. Elles sont identiques. Le diff ne signale aucun renommage ni suppression.
- Le décompte récursif des fichiers GD et de leurs lignes donne 89 scripts et 14 877 lignes, dont 37 scripts à la racine. On retrouve 669 lignes et 30 fonctions dans `world.gd`, 698 et 39 dans `config_editor.gd`.
- Le cycle entre `game_config.gd:8` et `rendu.gd:118` est réel. Sur 11 scripts de `reglages/`, les huit portant CLE et TITRE correspondent aux huit entrées de DOMAINES. La proposition conserve leur ordre.
- La comparaison des noms de tests avec `scripts/verifier-ville.sh` retrouve exactement les quatre absences indiquées en section 2. Le critère T-144 conserve `verify.gd`, le projet distinct du banc, les codes de sortie et les deux motifs d’erreur.
- Le registre de ressources contient 26 occurrences du chemin actuel. La règle de `.gitignore:11` et la condition sur `prototypes` dans `tools/allegement/allegement.py:475` confirment les risques du renommage.

## Suite du refus sur c1de6f0

Les quatre demandes sont traitées. Les effets du renommage et les exigences du lanceur sont détaillés. Le classement périmé des fusions est remplacé par un renvoi à FUSIONS.md et le calcul des paires est retiré.

La section 4 sépare les changements en PR relues avec retour arrière. Le renommage reste conditionné au gel, à une fusion d’essai et à la comparaison des bilans avant et après. Rien à déplacer pour valider cette proposition.

Les statistiques du registre 623 et les filiations de PR restent historiques, sans vérification indépendante ici. Avant toute fermeture de la PR 23, comparer sa tête et ses avis à cette réécriture. Conserver la branche d’origine entre-temps.
