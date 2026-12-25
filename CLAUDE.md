# CLAUDE.md — Point d'entrée Claude (Ville Vivante)

Avant toute exploration ou modification sur `Viny005/ville-vivante`, lire **impérativement** la dernière version actualisée (toutes les 10 min et à chaque push/PR) sur la branche `contexte/ia` (`git fetch origin contexte/ia && git show origin/contexte/ia:AGENTS.md`) :

1. **[`AGENTS.md`](AGENTS.md)** — carte à jour des branches/PRs, zones de conflit inter-IA, règles non négociables et table de routage fichier/test (conçu pour économiser vos tokens : ne scannez pas toutes les branches ni tous les documents `docs/*.md`).
2. **[`docs/CONTEXTE_IA.md`](docs/CONTEXTE_IA.md)** — uniquement si votre tâche requiert le détail des contrats GDScript/Python, les conventions 3D Blender 5.3 ↔ Godot 4.8, l'état des critères `VV-01` à `VV-15` ou l'ordre d'intégration des PRs.

Rappels immédiats :
- `main` ne contient pas encore le code du jeu ; le tronc commun réuni est `claude/project-thread-c84qu9` (PR #4, `20965ff`), sur lequel s'appuient 4 chantiers parallèles : `claude/project-thread-ww9epe` (PR #5, véhicules/humains/pannes/chutes 2-roues), `claude/project-thread-xcyu3v` (PR #7, pluie/patrouilles/loisirs/relations), `claude/quartier-populaire-douala` (scène Bépanda WIP) et `claude/project-thread-u0pwup` (outils carte/captures UI), tandis que la DA Blender est sur `claude/project-thread-ii5vdy` (PR #6).
- Attention aux fichiers touchés en parallèle (`world.gd`, `monde_interface.gd`, `reglages/registre.gd`, `residents/street_cast.gd`). Ne jamais fusionner `livraison/pr4-archive-complete`, ne jamais pousser directement sur `main`, et toujours lancer les tests Godot avec `-- --verify` via `bash scripts/verifier-ville.sh`.
