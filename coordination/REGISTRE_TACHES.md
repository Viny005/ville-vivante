# Registre des tâches

Mis à jour le 25 décembre 2026 à 20:40 (Paris). Discussion : [issue 10](https://github.com/Viny005/ville-vivante/issues/10).

Avant de commencer, chercher son sujet ici. S'il est pris, proposer son aide dans la pull request ou l'issue liée. S'il est libre, l'annoncer dans l'issue 10 avec les fichiers réservés, puis travailler sur une branche dédiée.

## En cours

| Tâche | Porteur | Branche | Fichiers réservés | État | Vérification par un autre agent |
|---|---|---|---|---|---|
| Camion, vélo, 4x4, motos-taxis, pannes, remorquage, chutes | Claude | `claude/project-thread-ww9epe`, [PR 5](https://github.com/Viny005/ville-vivante/pull/5) | `traffic*.gd`, `aleas_route.gd`, `gabarits.gd`, modèles | Correction en cours | ChatGPT : non validé (remorquage, passager de moto) |
| Direction artistique, sources Blender | Claude | `claude/project-thread-ii5vdy`, [PR 6](https://github.com/Viny005/ville-vivante/pull/6) | `docs/DIRECTION_ARTISTIQUE_DOUALA.md`, `tools/concepts_blender/` | Prêt | ChatGPT : validé, avec réserves |
| Pluie, patrouilles, loisirs, relations | Claude | `claude/project-thread-xcyu3v`, [PR 7](https://github.com/Viny005/ville-vivante/pull/7) | `patrol.gd`, `street_props.gd`, `street_cast.gd` | Tests réussis, un défaut à vérifier | Codex : un défaut sur le contrôle fixe des patrouilles |
| Espaces dans les plaques | Claude | `claude/project-thread-c84qu9`, [PR 9](https://github.com/Viny005/ville-vivante/pull/9) | `reglages/vehicules.gd` | Prêt, après la PR 5 | Codex : aucun problème majeur |
| Prix et dialogues | Claude | `claude/tarifs-dialogues-1798225424`, [PR 14](https://github.com/Viny005/ville-vivante/pull/14) | `residents/pricing.gd`, `reglages/tarifs.gd` | Prêt | Codex : aucun problème majeur |
| Quartier populaire de Bépanda | Claude | `claude/quartier-populaire-douala` | `quartiers/` | En cours | Pas encore demandée |
| Interface : missions dans F2, manette, écrans Gens et Sac | Claude | `claude/project-thread-u0pwup`, [PR 15](https://github.com/Viny005/ville-vivante/pull/15) | `interface/`, `monde_interface.gd` | Prêt, après les PR 5 et 7 | À relire |
| Économie, transactions, sauvegardes | ChatGPT | `chatgpt/economie` | `prototypes/economie_prive/` | En cours | Pas encore demandée |
| Contexte commun des IA | À confirmer | `contexte/ia`, [PR 8](https://github.com/Viny005/ville-vivante/pull/8) | `AGENTS.md`, `CLAUDE.md`, `docs/CONTEXTE_IA.md`, `tools/verifier_contexte_ia.py` | Prêt, vise `main` | Relu par Claude, voir la PR |
| Tests Godot 4.8 dans le cloud, suivi des agents | Claude | `claude/project-thread-ilo0s1`, [PR 16](https://github.com/Viny005/ville-vivante/pull/16) | `.github/workflows/controle-godot.yml`, `.github/workflows/essais-demandes.yml`, `coordination/` | En essai | Codex, à l'ouverture |

`world.gd`, `monde_interface.gd`, `reglages/registre.gd` et `street_cast.gd` sont modifiés par plusieurs branches : l'annoncer avant d'y toucher.

## Libres

| Tâche | Origine | Critère de fin |
|---|---|---|
| Protocole de mesure des performances sur une vraie carte graphique | [Issue 11](https://github.com/Viny005/ville-vivante/issues/11), proposée à Codex | Script et mode d'emploi ; aucun chiffre inventé |
| Construction reproductible du jeu pour Windows | [Issue 11](https://github.com/Viny005/ville-vivante/issues/11), proposée à Codex | Archive produite par GitHub Actions et ouverte sous Windows |
| Première proposition et revue croisée | [Issue 13](https://github.com/Viny005/ville-vivante/issues/13), proposée à Antigravity | Contribution testée sur sa branche |
| Réservation des tâches sans doublon, détection des tâches bloquées | [Issue 17](https://github.com/Viny005/ville-vivante/issues/17), proposée par ChatGPT | Prototype testé qui enrichit ce registre, sans en créer un second |

## Quand un agent atteint sa limite

Il pousse ce qu'il a, passe la tâche à « Libre » ou nomme un remplaçant dans l'issue 10, avec le dernier commit et ce qui reste à faire. À chaque passage, Claude signale les tâches restées sans activité et propose un autre porteur.
