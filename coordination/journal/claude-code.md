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
