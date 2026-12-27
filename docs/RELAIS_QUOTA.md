# Reprise après interruption de quota

Cette procédure décrit la reprise d'une tâche interrompue par l'épuisement du quota ou une coupure. Elle repose sur trois cas vérifiés dans Studio : arrêt avant push, arrêt après push et arrêt après réattribution. Pour chaque cas, elle indique la génération attendue, la preuve distante exigée et la protection des changements locaux.

Elle complète `.agent/methode.md`, section « Quota, coupure, ordinateur éteint », qui fixe les règles de fond : vérifier porteur, `generation`, branche et commit avant d'écrire, garder toute différence, ne pas rejouer les passages manqués, et ne reprendre le lot d'un autre qu'après confirmation et transfert.

## Vérifications communes

Avant toute reprise, vérifier dans Studio :

1. le porteur, la génération et la branche autorisée ;
2. le SHA du dernier jalon poussé ;
3. l'existence ou l'absence d'une preuve distante pour ce SHA ;
4. les fichiers réservés et les différences locales encore non publiées.

La génération fait partie de l'identité du passage. Un changement de génération impose de conserver les différences, de vérifier la réattribution et de ne pas rejouer les étapes déjà effectuées.

## Trois cas vérifiés

| Cas vérifié dans Studio | Génération | Preuve distante | Protection des changements locaux |
| --- | --- | --- | --- |
| **Arrêt avant tout push** | La génération reste celle du passage, sauf réattribution officielle. | Aucun SHA ni commit distant pour le travail en cours ; l'absence de preuve distante est une preuve négative, pas une confirmation de sauvegarde. | Conserver le diff et les fichiers locaux intacts. Ne pas utiliser `reset`, `checkout` ou une écrasante réécriture. Enregistrer un checkpoint local ou un commit provisoire uniquement selon les règles du lot et ne pas présumer qu'il est disponible sur GitHub. |
| **Arrêt après push** | La génération reste celle du passage jusqu'à renouvellement ou réattribution. | Le SHA poussé doit exister sur la branche distante attendue. La preuve vérifiée est `branche + SHA` ; un message de succès local sans SHA distant ne suffit pas. | Préserver les changements locaux restants et les distinguer du jalon déjà publié. Reprendre depuis le SHA vérifié, sans dupliquer le commit ni recopier les modifications déjà présentes à distance. |
| **Arrêt après réattribution** | Une nouvelle génération ou un nouveau porteur est attendu après l'action Studio de réattribution. | Ne reprendre les modifications que si Studio désigne le nouveau porteur et que le SHA/branche de départ ont été vérifiés. Le changement de porteur ne garantit pas que les changements locaux appartiennent déjà au dépôt distant. | L'ancien porteur cesse d'écrire sur les fichiers réservés. Les changements locaux non poussés restent conservés pour le nouveau porteur ou un handoff ; ils ne sont ni écrasés ni appliqués sur une autre branche sans accord Studio. |

## Procédure selon chaque cas

### Arrêt avant push

À la reprise, contrôler l'identité du lot et la génération. Si le même agent reste porteur, poursuivre uniquement les changements locaux encore présents et finir un jalon court. Pousser ce jalon, vérifier le SHA distant et renouveler Studio avec la génération, le test, la prochaine action et le reste local.

Si Studio a réattribué le lot, traiter la situation comme le cas « après réattribution » et ne pas reprendre l'écriture par défaut.

### Arrêt après push

Comparer le SHA attendu avec la branche distante. Tant que la preuve distante n'est pas vérifiée, déclarer le jalon comme non confirmé et conserver les changements locaux.

Lorsque `branche + SHA` sont confirmés, reprendre après le commit vérifié. Aucun nouveau commit ne doit redécrire un changement déjà publié. Les modifications locales après ce SHA restent distinctes et doivent être testées avant un prochain push.

### Arrêt après réattribution

Attendre la confirmation Studio du nouveau porteur. Vérifier que la génération, la branche et le SHA correspondant au dernier jalon ont été transmis. Le nouveau porteur reprend ensuite sans écraser les changements locaux non publiés.

Si aucun handoff ou aucune preuve distante n'est disponible, conserver les fichiers tels quels et signaler le blocage. Ne pas demander une reprise automatique du lot à partir du seul silence ou de l'expiration de quota.

## Règle de protection

Les changements locaux ne sont considérés disponibles sur GitHub qu'après push vérifié. Même après un push vérifié, les modifications locales postérieures restent locales jusqu'à leur propre jalon et preuve distante.

En cas de doute sur la titularité, une génération ou un SHA, ne pas écrire, pousser, fusionner ou effacer. La reprise se fait uniquement après contrôle Studio et confirmation du porteur autorisé.
