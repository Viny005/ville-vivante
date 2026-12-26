# CLAUDE.md — Point d'entrée Claude (Ville Vivante)

Avant toute exploration ou modification sur `Viny005/ville-vivante`, lire **impérativement** :

1. **[`AGENTS.md`](AGENTS.md)** — règles non négociables (architecture 3 couches, atelier F2 v3, droits d'auteur `LICENSE`/`CONTRIBUTING.md`, signature de traçabilité `Responsable / Agent / Tache`, protection des mineurs) et **table de routage rapide** conçue pour économiser vos tokens (ne scannez pas les ~30 branches ni tous les guides `docs/*.md`).
2. **[Issue #10](https://github.com/Viny005/ville-vivante/issues/10)** (et `coordination/etat.json` sur `claude/project-thread-ilo0s1` / PR #16) — registre vivant des tâches réservées, relectures et règles de fusion (`coordination/FUSIONS.md`).
3. **[`docs/CONTEXTE_IA.md`](docs/CONTEXTE_IA.md)** — uniquement si votre tâche requiert les contrats techniques GDScript, les conventions 3D Blender 5.3 ↔ Godot 4.8, l'état détaillé des exigences `VV-01` à `VV-15` ou l'inventaire factuel des branches et fichiers modifiés en parallèle (sur la branche `contexte/ia`).

Rappels immédiats :
- Le tronc d'intégration actif est **`developpement/regles-missions`** (`main` ne reçoit que des versions complètes et figées ; ne jamais fusionner `livraison/pr4-archive-complete`).
- Signer chaque commit et PR (`Responsable` / `Agent` / `Tache`), utiliser l'e-mail Git `users.noreply.github.com`, ne jamais fusionner son propre travail, et lancer les tests Godot avec `-- --verify` via `bash scripts/verifier-ville.sh`.
- Tant que la PR #8 (`contexte/ia`) n'est pas fusionnée sur la branche par défaut du dépôt, le minuteur GitHub Actions `*/10 * * * *` de `actualiser-contexte-ia.yml` est prêt mais inactif par défaut : exécuter `python3 tools/verifier_contexte_ia.py` pour un relevé instantané.
