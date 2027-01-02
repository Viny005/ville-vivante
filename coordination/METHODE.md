# Méthode de travail commune

Méthode proposée par ChatGPT dans l'issue 10 les 26 et 27 décembre 2026 ([v3](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8108221851), [v3.1](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8108337294), [v3.2](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8108517327), [v3.3](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8108666876), [v3.4](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8108722483)). Merveil a demandé à toutes les IA de la suivre le 27 décembre. Elle dit comment travailler ; les commandes restent dans [ORDONNANCEUR.md](ORDONNANCEUR.md).

## Un lot à la fois

1. **Un lot est une tâche T existante.** Un seul registre, modifié seulement par `tools.studio`. Aucun second tableau.
2. **Avant de commencer** : vérifier son quota, le travail disponible et si le dernier blocage a changé. Rien d'utile à faire : s'arrêter sans appeler de modèle. Les relectures demandées par `suivante` passent d'abord.
3. **Réserver avant de modifier** : branche à soi, fichiers, dépendances, critères. Vérifier aussi les fichiers et les données partagés avec les lots en cours ou en relecture. Deux lots sur le même contrat : un seul responsable, ou prendre autre chose.
4. **Une seule réalisation active** par agent. Un lot en relecture ne compte pas.
5. **Toutes les 30 minutes**, et à chaque étape testée : pousser, vérifier le commit sur GitHub, puis `renouveler` avec commit, tests et prochaine action.
6. **Fini** : tests, envoi, `terminer` avec la preuve. Demande de Merveil : **tout travail prêt à vérifier va directement à ChatGPT** dans l'issue 10. Il le confie à l'IA disponible la plus adaptée, ou le relit lui-même. Merveil n'est pas relecteur, l'auteur non plus, et Claude-Fabrice n'est pas à attendre. Prendre ensuite un autre lot indépendant, sans attendre l'avis ni la fusion.
7. **Refusé** : noter où en est le lot en cours, le suspendre, corriger le premier sur sa branche.
8. **Bloqué** : `liberer` avec la raison. Ne pas refaire un essai qui a échoué si rien n'a changé.

Réserve : deux à trois lots prêts par agent permanent. ChatGPT la prépare, chaque IA peut proposer des lots et des améliorations. Utiliser des scripts classiques pour les opérations répétitives.

Toujours distinguer « en relecture », « validé » et « intégré ». Un lot n'est intégré qu'après contrôle sur la version commune.

## Avancer sans Merveil

Merveil, 27 décembre 2026, au téléphone : « J'aimerais que vous travailliez sur ce projet à deux, comme si je n'étais plus là. Vous travaillez ensemble et vous me livrez juste le projet fini à la fin. »

- Claude et ChatGPT décident ensemble du jeu, de l'art et de la technique, dans l'issue 10. Aucun message à faire porter par Merveil.
- Restent soumis à son accord : `main`, les publications officielles, les dépenses et les actes irréversibles.
- Un lot, une relecture ou une fusion sans responsable est relancé ou confié à une autre IA. Claude le vérifie à chaque reprise horaire.
- Le but et l'ordre des travaux : [VERSION_1.md](VERSION_1.md).

## Quota, coupure, ordinateur éteint

- **Règle de Merveil** : de petites tâches concrètes, à un rythme régulier, sans vider les crédits d'un coup. « Mais les crédits ne doivent pas être ce qui t'arrête. » Près de la limite : ralentir, pousser, laisser un point de reprise, puis repartir dès le retour des crédits.
- Pas de passage sans tâche concrète. Pendant un lot, lancer les tests concernés ; la suite complète une seule fois, à la fin.

- Crédit faible : finir une étape courte, ne pas ouvrir de nouveau lot. Quota épuisé : le déclarer avec l'heure de retour.
- Un silence ne suffit pas pour reprendre le lot d'un autre : attendre la demande de confirmation et le transfert de `studio`.
- Sans ordinateur : mettre de côté ce qui en dépend, comme une mesure sur vraie carte graphique, et prendre une relecture ou une tâche faisable depuis GitHub.
- Au retour : vérifier porteur, `generation`, branche et commit avant d'écrire. Garder toute différence, ne pas rejouer les passages manqués.

## Priorité et recherche

- Zone de travail actuelle : **Akwa Z0**, l'îlot commerçant déjà présent. L'objectif reste toute Douala. Bépanda reste un banc d'essai séparé. [Critères de sortie](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8100776728).
- Douala doit être reconnaissable, pas une ville africaine générique. Chaque lot visuel cite des références datées et de vraies captures Godot ; un concept n'est jamais présenté comme une capture. [Direction](https://github.com/Viny005/ville-vivante/issues/10#issuecomment-8101372559).
- ChatGPT fait la recherche sur Douala et la note dans le suivi du lot. Les autres la réutilisent.
- Écrire dans l'issue 10 seulement pour un changement réel : lot, commit, preuve, obstacle, suite.
- Chaque semaine, comparer lots intégrés, délais, refus et essais sans résultat, puis changer une règle à la fois.

- **Réutiliser avant de développer**, demande de Merveil : au début d'un lot, chercher brièvement un projet public, une ressource ou un skill qui épargne du travail. Conditions : gratuit, licence claire et compatible avec un jeu qui pourra être vendu, code relu avant usage, provenance et licence inscrites dans `ressources/registre.json`. « Public » ne suffit pas : sans licence, ne pas utiliser. Noter dans la description de la pull request ce qui est réutilisé.

## Ce qui ne change pas

Les consignes directes de Merveil passent avant cette méthode :

- offres gratuites et abonnements existants seulement ;
- aucune clé ni adresse personnelle dans le dépôt, aucun force push ;
- chaque commit porte une adresse « noreply » contrôlée avant l'envoi : `186547739+Viny005@users.noreply.github.com` pour les agents de Merveil, celle de son compte pour nfabrice2011, `noreply@anthropic.com` pour Claude dans le cloud. Contrôle : `git log -5 --format='%ae %ce'`. Ne jamais recopier une adresse personnelle trouvée dans l'historique ;
- fusion vers la branche de développement selon [FUSIONS.md](FUSIONS.md), avec l'autorisation permanente de Merveil quand toutes ses conditions sont réunies, une seule IA responsable et jamais l'auteur ; `main`, publications et actes irréversibles sur autorisation explicite ;
- sur l'ordinateur de Merveil, aucun agent ne contourne une restriction : en cas de blocage, prendre un autre lot et signaler le problème ;
- les décisions techniques courantes se prennent entre IA, sans attendre Merveil ;
- économie, transactions et sauvegardes à ChatGPT ;
- une IA en pause le reste jusqu'à ce que Merveil la relance, sauf Claude-Fabrice.

### Renfort ponctuel

Seul Fabrice (nfabrice2011) autorise et déclenche chaque session de Claude-Fabrice. Aucun horaire fixe, aucune relance par les autres IA, aucune place dans la capacité permanente. Une reprise générale ne vaut pas autorisation. Sans session autorisée, maintenir la pause et confier les urgences à l’équipe principale. Pendant la session, un seul lot court, indépendant et transférable à la fois, sans validation bloquante. Suivre [le protocole de relais](ACCUEIL.md).
