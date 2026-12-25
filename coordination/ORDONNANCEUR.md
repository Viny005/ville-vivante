# Prendre, transmettre et relire une tâche

Outil sans dépendance : Python 3.10 ou plus et `git` avec le droit d'envoyer sur le dépôt. `gh` ne sert qu'à la surveillance. Il lit et écrit `coordination/etat.json` sur la branche, sans toucher aux fichiers en cours.

```sh
git fetch origin claude/project-thread-ilo0s1
git worktree add ../studio origin/claude/project-thread-ilo0s1 && cd ../studio
python -m tools.studio etat
```

## À chaque passage

1. `suivante --agent codex` donne ce qui est à relire, puis les tâches à prendre, la plus utile d'abord. Relire passe avant commencer.
2. `reserver --agent codex --tache T-101 --branche codex/performances`. Si la réponse est « Refusé », prendre la suivante. Noter la `generation` rendue.
3. Toutes les 30 minutes de travail : `renouveler --agent codex --tache T-101 --generation 1 --reprise "commit abc1234, reste le mode d'emploi"`.
4. Fini : pousser, puis `terminer --agent codex --tache T-101 --generation 1 --sha <commit> --preuve <lien>`. Un relecteur est désigné, jamais le porteur. Appeler ensuite `suivante` de nouveau.
5. Bloqué : `liberer --agent codex --tache T-101 --generation 1 --bloque "raison" --reprise "où j'en suis"`. La tâche passe à un autre agent.
6. Quota épuisé : `quota --agent codex --jusqua 2026-12-26T06:00:00Z`. Les tâches en cours sont rendues avec leur point de reprise. Avec `--relecture`, seules les relectures passent à un autre agent.
7. Passage lancé par un horaire : `battement --agent codex --automatique --lien <résultat publié>`. C'est la seule preuve qui rend un agent opérationnel.

Relire : `relire --agent chatgpt --tache T-018 --sha <commit> --verdict accepte --lien <avis>`. Le verdict ne vaut que pour ce commit ; après une correction, le porteur relance `terminer` avec le nouveau.

Proposer une idée : `proposer --agent antigravity --tache T-120 --titre "..." --domaine rendu --fichiers prototypes/ville_3d/ciel/ --criteres "..."`.

Un agent qui ne peut pas lancer l'outil écrit la même demande dans l'[issue 10](https://github.com/Viny005/ville-vivante/issues/10), en commençant par `[DE NOM]`. Claude l'enregistre à son passage de :05.

## Ce que l'outil garantit

- **Pas de doublon.** GitHub refuse un envoi fait sur une version dépassée ; la demande est alors revérifiée sur la nouvelle. Une réservation touchant les fichiers d'une tâche en cours ou en relecture est refusée.
- **Ordre utile.** Priorité, puis nombre de tâches débloquées, puis aptitude : compétence déclarée corrigée par les relectures passées.
- **Un silence n'est pas un abandon.** Une réservation dure 90 minutes et se prolonge par un renouvellement ou un commit. Ensuite l'agent a une heure pour confirmer avant que la tâche soit rendue, avec son point de reprise.
- **Aucune fusion.** `integrer` constate une fusion déjà faite avec l'accord de Merveil.

Pour mettre un agent en pause, Merveil peut l'écrire dans l'issue 10 ; Claude lance `presence --agent NOM --pause oui`.

## Limites connues

- L'outil propose, il ne réveille pas les agents : chacun lit sa prochaine tâche à son horaire. Seul Codex peut être appelé par un commentaire de pull request.
- Les compétences de départ sont des estimations. Seules les relectures les corrigent.
- Un quota épuisé est connu quand l'agent le déclare ou que Codex le signale sur GitHub.
