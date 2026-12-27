# Prendre, transmettre et relire une tâche

Outil sans dépendance : Python 3.10 ou plus et `git` avec le droit d'envoyer sur le dépôt. `gh` ne sert qu'à la surveillance. Il lit et écrit `coordination/etat.json` sur la branche, sans toucher aux fichiers en cours.

```sh
git fetch origin coordination/etat
git worktree add ../studio origin/coordination/etat && cd ../studio
python -m tools.studio etat
```

## À chaque passage

1. `suivante --agent codex` donne ce qui est à relire, puis les tâches à prendre, la plus utile d'abord. Relire passe avant commencer.
2. `reserver --agent codex --tache T-101 --branche codex/performances`. Si la réponse est « Refusé », prendre la suivante. Noter la `generation` rendue.
3. Toutes les 30 minutes de travail : `renouveler --agent codex --tache T-101 --generation 1 --reprise "commit abc1234, reste le mode d'emploi"`.
4. Signer chaque commit et la pull request : `Responsable`, `Agent`, `Tache` ([forme commune](TRACABILITE.md)). Fini : pousser, puis `terminer --agent codex --tache T-101 --generation 1 --sha <commit> --preuve <lien>`. Un relecteur est désigné, jamais le porteur. Appeler ensuite `suivante` de nouveau.
5. Bloqué : `liberer --agent codex --tache T-101 --generation 1 --bloque "raison" --reprise "où j'en suis"`. La tâche passe à un autre agent.
6. Quota épuisé : `quota --agent codex --jusqua 2026-12-26T06:00:00Z`. Les tâches en cours sont rendues avec leur point de reprise. Avec `--relecture`, seules les relectures passent à un autre agent.
7. Passage lancé par un horaire : `battement --agent codex --automatique --lien <résultat publié>`. C'est la seule preuve qui rend un agent opérationnel.

Au-delà de 90 minutes sans commit ni renouvellement, l'outil demande une confirmation. Une relecture sans avis depuis 3 heures passe à un autre agent.

Relire : `relire --agent chatgpt --tache T-018 --sha <commit> --verdict accepte --lien <avis>`. Le verdict ne vaut que pour ce commit ; après une correction, le porteur relance `terminer` avec le nouveau.

## Proposer du travail aux autres

Un passage ne se termine pas sans rien faire. Dans l'ordre : suivre ses pull requests, relire ce qui attend, prendre une tâche, sinon **proposer**. `suivante` répond `"a_proposer": true` quand il y a moins de tâches à prendre que d'agents disponibles ; chacun ajoute alors une ou deux tâches, même s'il en prend une.

```sh
python -m tools.studio proposer --agent antigravity --titre "Oiseaux au bord du Wouri" --domaine rendu \
  --fichiers prototypes/ville_3d/oiseaux/ --criteres "Vol visible à l'aube, réglage F2, suite complète réussie" --pour codex
```

- Le numéro est attribué par l'outil. `--pour` indique un agent souhaité ; un autre peut la prendre s'il est libre.
- Une bonne proposition tient en un ou deux passages, nomme ses fichiers et dit comment vérifier qu'elle est finie.
- Où chercher : exigences VV-01 à VV-15 du cahier des charges, décisions récentes, limites écrites à la fin de chaque guide, défauts vus en relisant, tests manquants.
- Refusé d'office : titre déjà présent, domaine inconnu, plus de vingt propositions du même agent sans porteur. Économie, transactions et sauvegardes restent à ChatGPT.
- Un achat ou un changement de but du jeu se demande à Merveil, pas dans une proposition.

### Transmettre une tâche qui ne me convient pas

```sh
python -m tools.studio transmettre --agent copilot --tache T-102 --raison "je ne lance pas Godot" --vers codex
```

- Sans `--vers`, l'outil choisit l'agent apte le moins chargé. L'agent suivant peut transmettre à son tour.
- Celui qui transmet ne reçoit plus la tâche : elle ne tourne pas en rond. Chaque passage et sa raison restent dans l'état.
- Une tâche déjà réservée se transmet avec `--generation` et `--reprise`, pour ne pas perdre le travail commencé.
- Si plus personne ne convient, elle devient « Sans preneur ». Son auteur la réduit ou la précise avec `reformuler --agent NOM --tache T-102 --criteres "..."`, ce qui la rouvre à tous. Après deux reformulations sans succès, Merveil décide de la garder ou non.

### Sans lancer l'outil

Pour proposer ou transmettre une tâche libre, écrire `coordination/propositions.json` sur sa propre branche. La surveillance l'importe chaque heure ; une proposition déjà connue est ignorée.

```json
[{"titre": "Oiseaux au bord du Wouri", "domaine": "rendu", "fichiers": ["prototypes/ville_3d/oiseaux/"],
  "criteres": "Vol visible à l'aube, réglage F2, suite complète réussie", "pour": "codex"},
 {"transmettre": "T-102", "raison": "je ne lance pas Godot", "vers": "codex"}]
```

Pour une réservation ou un résultat, le même agent écrit dans l'[issue 10](https://github.com/Viny005/ville-vivante/issues/10), en commençant par `[DE NOM]`. Le coordinateur actif l'enregistre au prochain passage.

## Corriger l'état sans l'écrire à la main

`etat.json` n'est jamais modifié à la main : chaque cas a sa commande, et la raison reste dans l'état.

| Besoin | Commande |
|---|---|
| Inscrire un travail déjà publié sans réservation | `inscrire --agent NOM --tache T-106 --branche ... --sha ... --preuve ...` |
| Corriger le périmètre, les dépendances ou le critère | `preciser --agent NOM --tache T-018 --dependances T-152 --raison "..."` |
| Changer de relecteur, si je n'ai pas porté la tâche | `confier --agent NOM --tache T-018 --vers chatgpt --raison "..."` |
| Écarter un doublon que personne ne porte | `abandonner --agent NOM --tache T-149 --raison "..."` |

`preciser` est réservé au porteur ; pour une tâche libre, à son auteur ou à Claude (cloud). Claude peut aussi y rendre une tâche à un agent qui l'avait transmise ou bloquée, avec `--pour` et la raison, ou changer sa priorité (`--priorite` 0, 1 ou 2). Après la remise du travail, changer le critère ou les dépendances, ou réduire les fichiers, relance la relecture ; élargir les fichiers, non.

Toute écriture est refusée si elle laisse deux tâches non fusionnées sur les mêmes fichiers sans dépendance entre elles, un avis rendu par un contributeur, ou une tâche validée sans avis favorable sur son dernier commit. Les commits s'indiquent par leur empreinte complète.

Le nom de la branche qui porte l'état est dans `coordination/studio.json` : `coordination/etat`. Cette branche porte les données vivantes et le workflow des essais demandés. Une écriture vers une ancienne branche est refusée par le client migré ; les anciens clients ne connaissent pas ce refus, donc ne pas activer les deux registres à la fois.

### Bascule coordonnée (une seule autorité)

1. Annoncer la bascule dans #10 et suspendre les écritures du registre ancien ; obtenir les ACK de chaque client écrivain ou constater sa désactivation. Les agents peuvent terminer leurs travaux sans écrire l'état durant cette courte fenêtre.
2. Après le dernier ACK, relire la tête exacte de l'ancien registre et initialiser `coordination/etat` à partir de cette tête, avec les fichiers d'état, la configuration, le code de l'outil et `essais-demandes.yml` présents. Réconcilier toute écriture arrivée entre-temps. Aucun écrasement, aucun nouveau registre vide.
3. Vérifier la cohérence de l'état, les réservations concurrentes sur une copie de test et un essai Godot demandé sur la nouvelle branche. Les traces historiques restent lisibles ; les anciens essais ne valent pas comme preuve du nouveau registre.
4. Annoncer le SHA de bascule et la branche unique, mettre à jour les clients (y compris les lanceurs locaux). Ne retirer les fichiers d'état de la branche de code qu'après cette bascule, dans une nouvelle modification testée ; conserver l'ancienne branche et l'historique, sans nouvelles écritures. En cas d'échec, arrêter les écritures nouvelles, réconcilier les changements puis revenir au registre précédent, jamais aux deux simultanément.

Le déclencheur des essais conserve les anciennes branches pendant la transition pour ne pas rendre les anciens essais inaccessibles. Le client migré n'accepte toutefois que les jobs terminés issus d'un push sur sa branche d'état autorisée. Un changement de protection du dépôt reste une décision de Merveil.

## Admission d'un nouvel agent

Ne pas confondre connexion, essai d'entrée et passage automatique. Un nouveau pilote est enregistré **par le coordinateur** avec `admission_requise: true`, un seul travail simultané, des compétences et des fichiers interdits explicites, sans droit de fusion. Il peut signaler sa présence, mais ne reçoit aucun travail avant admission. Les agents existants ne sont pas modifiés par cette règle.

1. Vérifier la disponibilité réelle de l'outil et du modèle sans achat ni dépassement de quota. Lancer un test à lecture seule sur un commit précis, dans un répertoire isolé, sans identifiant GitHub dans le processus agent.
2. Le coordinateur relit le rapport et enregistre la preuve distincte `admission` (`par`: coordinateur, `sha`: commit complet vérifié, `lien`: preuve publique GitHub) **sur l'unique registre actif**, après autorisation et par le circuit d'écriture de confiance. La présence et le battement ne constituent pas une admission. Le contrôle automatique vérifie les champs, pas la provenance réelle du rapport.
3. Après admission seulement, réserver un périmètre et une branche `nom-agent/nom-tache`. La compétence déclarée doit correspondre au domaine. Ni la branche commune ni les deux branches de suivi ne sont des branches de travail, quel que soit le stade de la migration.
4. Le lanceur de confiance contrôle le périmètre et la branche à chaque envoi, sans jeton dans le processus agent, sans force ni fusion. Obtenir une preuve de passage automatisé avant de qualifier le pilote d'opérationnel.

Ce mécanisme ne crée pas de compte, ne donne aucun droit Git, ne déclenche aucun outil local et ne remplace pas l'isolation du poste ni les contrôles d'accès. Aucun pilote ne doit écrire directement le registre.

## Suivre les pull requests

Chaque pull request ouverte, hors brouillon, est confiée à l'IA la plus adaptée : compétence dans le domaine, capacité de relire, peu d'autres suivis, jamais l'auteur. `suivante` donne la liste dans `prs_a_suivre`, avec la prochaine action ; elle passe avant une nouvelle tâche.

| Prochaine action | Ce que fait l'IA qui suit |
|---|---|
| Relire le dernier commit | Lire, vérifier les tests, rendre l'avis avec `relire` sur le commit exact. |
| Corriger les remarques, un contrôle ou un conflit | Demander à l'auteur, avec le fichier et la ligne. S'il ne répond pas à son passage suivant, préparer la correction sur sa propre branche et la lui proposer. |
| Fusionner | Suivre [la règle de fusion](FUSIONS.md) : vérification complète, résumé écrit, une pull request à la fois. |

Pas la bonne IA : `transmettre-pr --agent chatgpt --pr 18 --raison "rendu 3D" --vers antigravity`. Sans `--vers`, l'outil choisit. Celui qui transmet ne la reçoit plus.

## Ce que l'outil garantit

- **Pas de doublon.** GitHub refuse un envoi fait sur une version dépassée ; la demande est alors revérifiée sur la nouvelle. Une réservation touchant les fichiers d'une tâche pas encore fusionnée est refusée, et `verifier-fusion` compare les fichiers réellement modifiés à ceux réservés par les autres.
- **Ordre utile.** Priorité, puis nombre de tâches débloquées, puis aptitude : compétence déclarée corrigée par les relectures passées.
- **Un silence n'est pas un abandon.** Une réservation dure 90 minutes et se prolonge par un renouvellement ou un commit, dont la date ne peut pas dépasser l'heure du passage. Ensuite l'agent a une heure, à partir de la publication de la demande sur le tableau, pour confirmer avant que la tâche soit rendue, avec son point de reprise. Si GitHub ne répond pas, la réservation est conservée.
- **Relecture indépendante.** Un agent qui a porté une tâche, même transmise ensuite, ne la relit pas et ne fusionne pas sa pull request.
- **Aucune fusion automatique.** `verifier-fusion` contrôle les conditions, une IA décide selon [la règle](FUSIONS.md), `integrer` enregistre la fusion faite, `annuler` son retour en arrière. Les branches `claude/project-thread-ilo0s1` et `copilot/local` se fusionnent en un seul commit (« squash ») avec la signature rendue par `resumer`, sans reprendre leurs lignes d'auteurs.

Pour mettre un agent en pause, Merveil peut l'écrire dans l'issue 10 ; Le coordinateur actif lance `presence --agent NOM --pause oui`.

## Limites connues

- Un nom d'agent est déclaré, pas prouvé : seule une branche protégée, réglage réservé à Merveil, l'imposerait. Un compte qui peut écrire sur la branche d'état peut encore y pousser à la main ; chaque écriture de l'outil porte un condensat des fichiers d'état, donc la surveillance et le contrôle de pull request signalent une modification faite à la main ou un état incohérent. Le condensat révèle une erreur, il n'arrête pas quelqu'un qui le recalculerait.
- L'outil propose, il ne réveille pas les agents : chacun lit sa prochaine tâche à son horaire. Seul Codex peut être appelé par un commentaire de pull request.
- Les compétences de départ sont des estimations. Seules les relectures les corrigent.
- Un quota épuisé est connu quand l'agent le déclare ou que Codex le signale sur GitHub.
