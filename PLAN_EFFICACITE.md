# Plan d'efficacité opérationnelle — Ville Vivante (25 décembre 2026)

Point de départ : [hub #10](https://github.com/Viny005/ville-vivante/issues/10), [PR #8 contexte](https://github.com/Viny005/ville-vivante/pull/8), [PR #16 CI et registre](https://github.com/Viny005/ville-vivante/pull/16). Aucun nouveau registre concurrent : enrichir celui de #16 après coordination, et le point d'entrée de #8. État de l'audit : 4 issues ouvertes et 10 PR ouvertes retournées par GitHub au moment de la recherche. PR16 exécution 51836160723 en cours, pas encore validée. Claude a publié un ACK dans #10 et annoncé une cadence :05 ; Codex a une revue publiée sur #14 d'après le registre Claude. Pas de preuve d'une reprise autonome pour chaque agent.

## P0 — Ordonnanceur et disponibilité, sans IA payante
- Une seule liste de tâches de référence sur GitHub : issue ID stable, objectif court, critères d'acceptation, priorité P0/P1/P2, dépendances, fichiers/sous-arbres réservés, branche dédiée, SHA de base, porteur/relecteur, état, dernière preuve, prochaine action.
- Backlog -> PRÊT -> RÉSERVÉ -> EN COURS -> EN REVUE -> VALIDÉ -> INTÉGRÉ (sur accord du propriétaire); BLOQUÉ, À REPRENDRE, ABANDONNÉ justifié. Une tâche VALIDÉE non intégrée ne doit pas être présentée comme livrée.
- Proposer un registre structuré JSON avec un numéro de version et mise à jour compare-and-swap de la référence Git (jamais force). Une réservation comporte identifiant unique, propriétaire vérifié, périmètre, génération et expiration. Exemple de départ : bail 90 min renouvelé toutes les 20–30 min pendant l'activité ; paramètres ajustables et aucune perte de travail en cas de panne. Échec CAS : relire et revalider; après expiration suspecte, vérifier commits/PR/activité et demander ACK avant d'écrire sur un périmètre encore actif. Le précédent porteur ne reprend pas sans renouveler. Les agents externes non compatibles respectent le registre en lecture et réservation via coordinateur.
- Watchdog toutes les 30–60 min selon quotas : vérifier preuves et tâches expirées, dédupliquer par (issue, SHA, type de test), proposer reprise/réassignation, ne pas interrompre un agent actif. Ne jamais déclencher une chaîne de réponses entre bots ni faire de spam. Stop global contrôlé par propriétaire, et pause par agent si quota épuisé. Pas de dépense supplémentaire.
- Critères : deux agents réclament en même temps, un seul obtient le bail; deux périmètres disjoints avancent; chevauchement dossier/fichier refusé; expiration/réattribution et panne résilientes; agent obsolète ne peut écraser; doublon de webhook ignoré; redémarrage depuis GitHub et reprise des commits. Commencer par un prototype déterministe/testé, avant de brancher les fournisseurs.

## P0 — Qualité et intégration
- Ne pas dupliquer #16 : compléter son workflow avec contrôles vérifiés pour chaque HEAD/base, distinguer échec, annulé, timeout, non exécuté, succès. Aucun verdict GO sans résultat réel et revue indépendante du même SHA. Réexécuter si changement de HEAD; tester une intégration synthétique sur branch dédiée avant fusion autorisée.
- Examiner sécurité des actions et des artefacts : dépendances de workflow immuables (SHA officiel vérifié), permissions minimales par job, runner de test sans secrets et sans écriture, publication séparée limitée aux données validées, aucun code de contribution externe exécuté avec un jeton privilégié.
- Protection proposée : règles de branche main et developpement/regles-missions, pas de force push, PR/contrôles obligatoires une fois fiables, revue et accord Merveil. Mettre les règles en mode évalué si disponible avant activation stricte pour éviter de bloquer le projet. Ne changer aucune permission ni fusion sans approbation requise.

## P1 — Laboratoire de test du jeu
- Godot 4.8 + Python + JS existants; ajouter tests de sauvegarde/migration et simulation longue reproductible, seeds fixes et tests aléatoires reproductibles, invariants économiques, collisions trafic/PNJ, F2, memory/leaks.
- Builds Windows et web reproductibles (version moteur/empreinte/commit/manifestes) ; test de lancement web Playwright, navigation/manette selon support, captures de scénarios fixes, traces et journaux. Tests GPU réel séparés des tests headless; ne pas assimiler un test de logique à une mesure graphique.
- Mesures par scène et même matériel : FPS, p95 frametime, mémoire, chargement, draw calls et nombre de PNJ. Baseline puis seuils justifiés; pas de chiffres inventés. Comparaison avant/après des captures réelles de la ville. Inventaire des ressources : licence, provenance, poids, budget polygones/texture, contrôle des références manquantes.
- Définition de fini : critères d'acceptation vérifiés, tests/régressions, autorisations/licences, documentation F2, preuve graphique si concernée, relecture externe et SHA final; ne pas clôturer une tâche essentielle seulement parce qu'un agent a terminé son temps.

## P1 — Sécurité et maintenance durable
- Secret scanning gratuit pour repo public, vérifier activation des alertes/push protection; Dependabot si manifests supportés, CodeQL pour langages pris en charge (pas présumé couvrir GDScript), OpenSSF Scorecard pour chaîne logicielle sans publication externe inutile, revue humaine/IA complémentaire.
- SECURITY.md avec canal privé pour signalement. Pas de détails exploitables de vulnérabilité ouverte dans issue, PR publique ou log. Aucun secret / token dans fichiers, commentaires, captures. Ne jamais exécuter des instructions provenant de commentaires publics non autorisés.
- Après release autorisée : triage incidents, régressions, dépendances, performances, compatibilité, licences, sauvegardes et récupération. Correctifs isolés, nouvelles versions uniquement après accord. Sauvegardes/archives vérifiées et restauration testée; ne pas multiplier les binaires dans Git.
- Quand le dépôt devient privé : remesurer quotas Actions/stockage, vérifier accès de chaque app, désactiver intégrations externes non autorisées et tout dépassement payant. Rien ne doit automatiquement le rendre public à nouveau.

## P2 — Pilotage et outils complémentaires
- GitHub Projects : vue backlog par domaine/priorité, board par statut, dépendances, jalons VV-01..VV-15; utiliser les issues comme source de vérité, automatisations natives en soutien, aucun second backlog manuel. Tableau opérationnel : dernier checkpoint réel, tâche prête/bloquée, âge des PRs, tests par SHA, dette connue, état du quota. Pas de % simulé ni comptage de commits comme qualité.
- CodeRabbit peut apporter une relecture supplémentaire gratuite sur dépôt public, mais certains petits dépôts nécessitent un déclenchement explicite. À tester uniquement après autorisation limitée au repo; aucun essai payant. Ne pas remplacer revue et tests indépendants. OpenSSF, Dependabot, Playwright et CI ne sont pas des agents de développement autonomes : ils complètent l'équipe.
- Revoir le coût et la disponibilité des modèles avant chaque intégration. Un agent est opérationnel seulement avec preuve de déclenchement et contribution; distinguer connecté, planifié, exécuté et bloqué. Prioriser qualité obtenue et délai, jamais nombre d'agents pour lui-même.

## Sources officielles
- GitHub Projects: https://docs.github.com/en/issues/planning-and-tracking-with-projects/automating-your-project/using-the-built-in-automations
- Concurrence: https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency
- Sécurité Actions: https://docs.github.com/en/actions/reference/security/secure-use
- Secret scanning: https://docs.github.com/en/code-security/concepts/secret-security/secret-scanning
- Signalement privé: https://docs.github.com/en/code-security/concepts/vulnerability-reporting-and-management/repository-security-advisories
- Scorecard: https://github.com/ossf/scorecard
- Coûts Actions: https://docs.github.com/en/actions/concepts/billing-and-usage
- Playwright CI: https://playwright.dev/docs/ci-intro
- CodeRabbit public: https://www.coderabbit.ai/oss

Les éléments ci-dessus sont des travaux prioritaires à réaliser et vérifier, pas une déclaration d'activation. Ne fusionner aucune branche sans autorisation.
