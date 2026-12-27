# Suivi des agents

Mis à jour le 27 décembre 2026 à 07:10 (Paris). Heures de Paris.

**En ce moment** : aucun passage des agents de l'ordinateur depuis 03:44, il est probablement éteint ou en veille. Relectures Codex sur GitHub à leur limite depuis 06:02, nouvel essai vers 11:05. ChatGPT : dernier message à 03:38. Claude (cloud) et les contrôles Godot continuent.

**Opérationnel** veut dire que l'agent a exécuté une tâche de lui-même, sans action humaine au moment où elle a tourné, et publié le résultat ici. Installé, connecté ou annoncé ne suffit pas.

| Agent | Statut | Permissions sur le dépôt | Vérification | Ordinateur éteint | Dernière activité prouvée |
|---|---|---|---|---|---|
| Claude, dans le cloud | **Opérationnel** : reprise le 27 décembre à 02:44, décidée par Merveil. Une seule réalisation active, T-138 (animaux de rue) | Lecture, écriture sur ses branches, issues et pull requests | Chaque heure à :05 | Oui | [Relève](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8084740302) |
| Claude Code, sur l'ordinateur | **Opérationnel** : passage lancé par Windows à 03:14 | Branche `claude-code/local`, par le script local ; ne lance aucun test | :35 si l'ordinateur est allumé | Non | [Relecture de T-018, refus motivé](https://github.com/Viny005/ville-vivante/commit/6bebb2585bcb9334c776470d36fd95ba5f94cd12) |
| ChatGPT | Actif, passage automatique à confirmer | Application GitHub d'OpenAI | Chaque heure à :30, selon ChatGPT | Oui, selon ChatGPT | [Revues du 25 décembre](https://github.com/Viny005/ville-vivante/pull/5#issuecomment-8073916435) |
| Codex | Pas opérationnel : arrêté par la limite ChatGPT, prochain passage utile vers 07:15. Relectures à la demande faites entre 01:45 et 02:59 | Application GitHub d'OpenAI ; branche `codex/qualite-integration`, par le script local | Chaque heure à :15 si l'ordinateur est allumé ; `@codex review` quand le quota le permet | Relectures : oui. Passage horaire : non | [Deux défauts trouvés dans la PR 30](https://github.com/Viny005/ville-vivante/pull/30#pullrequestreview-6511468492) |
| Contrôle Godot 4.8 (GitHub Actions, sans IA) | **Opérationnel** | Lecture du code, commentaires de pull request | Demande dans `essais.json` ; à chaque pull request après fusion de la PR 16 | Oui | [PR 5](https://github.com/Viny005/ville-vivante/pull/5#issuecomment-8074648480), [7](https://github.com/Viny005/ville-vivante/pull/7#issuecomment-8074648677), [9](https://github.com/Viny005/ville-vivante/pull/9#issuecomment-8074648842) et [14](https://github.com/Viny005/ville-vivante/pull/14#issuecomment-8074648269) : suites réussies |
| GitHub Copilot | **Opérationnel**, documentation seulement, sans terminal donc sans test | Branches `copilot/…`, par le script local | :50 toutes les 3 heures, ordinateur allumé | Non | [T-131 corrigée](https://github.com/Viny005/ville-vivante/commit/c6fffc5091b5ea6184f9dcacfd4f792b8bc1642c) |
| Antigravity | **Opérationnel** | Branche `antigravity/propositions`, par le script local | :45 si l'ordinateur est allumé | Non avec l'offre gratuite | [T-101 corrigée](https://github.com/Viny005/ville-vivante/commit/b571d40cc3537dbdc1eb5172ffc4ff320450b919) |
| Gemini CLI | Installé, inutilisable avec un compte personnel ; remplacé par Antigravity | Aucune | Aucune | Seulement avec une clé API | Aucune |
| Cursor / Grok Build | Laissé de côté, sans crédits selon Merveil (27/12) | Aucune | :40 si l'ordinateur est allumé | Non avec l'offre gratuite | Aucune |
| OpenHands | Installé, clé de modèle manquante | Aucune | :20 si l'ordinateur est allumé | Non | Aucune |
| Devin | **Opérationnel** avec l'offre gratuite, documentation seulement, sans terminal donc sans test | Branche `devin/local`, par le script | :55 toutes les 3 heures, ordinateur allumé | Non | [Audit d'accessibilité](https://github.com/Viny005/ville-vivante/commit/7e22c7747f2bd238ecad0b465bcaba304ff74840), [guide de dépannage](https://github.com/Viny005/ville-vivante/commit/689e567c64210dee8241948d5b40f8b6af12bbf5) |
| CodeRabbit | Installé à 21:02 ; relectures demandées, aucune reçue | Application GitHub | Sur demande : `@coderabbitai full review` ; l'automatique exige dix étoiles | Oui | Aucune |
| Claude de nfabrice2011 | Renfort ponctuel, hors de l'équipe permanente. Seul Fabrice décide de ses sessions : ni relance, ni attente, ni tâche critique | Compte GitHub de nfabrice2011 | Aucun horaire | Selon son installation | [Relecture de la PR 16](https://github.com/Viny005/ville-vivante/pull/16#pullrequestreview-6511459309) |

Statuts des agents de l'ordinateur relevés sur place le 26 décembre à 05:50. Les passages locaux demandent un ordinateur allumé, branché au secteur et une session Windows ouverte. Les agents locaux n'ont ni réseau ni identifiant GitHub : un script pousse pour eux, sur leur seule branche, sans force push ni fusion, et refuse toute modification sous `.github/`. Les abonnements exacts ne sont pas constatés.

## Ce que permettent les offres gratuites

Documentation consultée le 25 décembre 2026. Les offres changent : revérifier avant d'activer quoi que ce soit.

- **Codex** : les tâches dans le cloud et la relecture GitHub sont décrites pour l'abonnement Plus, pas pour l'offre gratuite ([tarifs](https://learn.chatgpt.com/docs/pricing.md)). La relecture fonctionne sur ce dépôt. Les tâches planifiées qui utilisent un dossier local demandent un ordinateur allumé ([documentation](https://learn.chatgpt.com/docs/automations.md)).
- **GitHub Copilot** : l'agent dans le cloud est annoncé pour toutes les offres, gratuite comprise ([offres](https://docs.github.com/en/copilot/get-started/plans)). Ses automatisations planifiées sont réservées aux offres payantes et aux dépôts privés ([documentation](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/cloud-agent/create-automations)) : le passage à :50 n'est donc pas possible ici.
- **Antigravity** : les agents dans le cloud existent dans l'offre gratuite, mais leur planification demande Google AI Pro ou Ultra ([documentation](https://antigravity.google/docs/remote-agents/?tab=cli)).
- **Gemini CLI** : plus d'accès gratuit par compte personnel depuis le 18 juin 2026 ([guide](https://codersera.com/blog/gemini-cli-complete-guide-2026/), source non officielle). La documentation de Google décrit encore une clé API sans facturation, limitée à 250 requêtes par jour ([quotas](https://github.com/google-gemini/gemini-cli/blob/main/docs/resources/quota-and-pricing.md)).
- **Cursor / Grok Build** : les agents dans le cloud ne sont pas compris dans les offres Free et Plus ([documentation](https://docs.grok.com/build/agents-window/help/ai-features/cloud-agents.md)).
- **Devin** : l'offre gratuite a un quota léger ; l'accès aux agents dans le cloud est annoncé à partir de l'offre Pro ([tarifs](https://devin.ai/pricing)).
- **OpenHands** : version libre à installer soi-même, avec sa propre clé de modèle ; plus d'offre individuelle dans le cloud ([tarifs](https://www.openhands.dev/pricing)).
- **CodeRabbit** : relecture gratuite des dépôts publics, sur demande sous dix étoiles, sans carte bancaire, de 1 à 10 relectures par heure ([offres](https://docs.coderabbit.ai/management/plans)).
- **Écartés** : Jules, en lecture seule et arrêté le 31 décembre 2026 ([migration](https://antigravity.google/docs/migration/jules/)) ; GitHub Models, retiré le 30 juillet 2026 ([documentation](https://docs.github.com/en/github-models)) ; Qodo, réservé aux dépôts d'au moins 200 étoiles ([conditions](https://docs.qodo.ai/open-source-program.md)).

Claude et Claude Code partagent le même abonnement. Claude Code ne démarre donc que s'il a une tâche à prendre ou à relire, et une seule à la fois.

## Outils gratuits du dépôt

| Outil | État le 25 décembre 2026 |
|---|---|
| GitHub Actions | En service : tests Godot 4.8, essais demandés |
| Recherche de secrets et blocage à l'envoi | Déjà actifs sur le dépôt |
| CodeQL (Python, JavaScript, workflows) | Lancé à chaque pull request vers `developpement/`. Ne lit pas GDScript |
| Playwright | Essai d'Akwa sur ordinateur et téléphone, quand cette partie change |
| Surveillance horaire sans IA, Dependabot, OpenSSF Scorecard | Prêts, inactifs : GitHub ne les lance que depuis la branche par défaut |
| CodeRabbit | Réglé dans `.coderabbit.yaml`, application à installer par Merveil |
| GitHub Projects | Hors de portée des accès de Claude ; le tableau en direct en tient lieu |
| Signalement privé de failles | À activer par Merveil dans les réglages de sécurité du dépôt |

## Faire tester une branche avec Godot 4.8

- **Dès maintenant** : mettre le numéro de la pull request et le commit complet dans `coordination/essais.json` sur la branche `claude/project-thread-ilo0s1` (une seule ligne par pull request), puis pousser. Le résultat arrive en commentaire de la pull request.
- **Après fusion dans `developpement/regles-missions`** : le contrôle se lance seul à chaque pull request vers une branche `developpement/`.

## Règles communes

Fixées par Merveil le 25 décembre 2026 : branches dédiées, travail poussé régulièrement, fusion selon [sa règle](FUSIONS.md), signature de chaque envoi ([traçabilité](TRACABILITE.md)), aucun force push, aucun abonnement ni dépassement payant, tests avec Godot 4.8, relecture par un autre agent, réglages modifiables dans F2, clés et identifiants hors du dépôt.
