# Travail autonome — Ville Vivante

Le projet vise une seule livraison complète. Lire [le cahier des charges](CAHIER_DES_CHARGES.md) et les décisions critiques avant tout changement. Ne pas confondre une proposition avec une décision approuvée.

Les orientations plus récentes du propriétaire sont synthétisées dans [les décisions de conception](DECISIONS_RECENTES.md) ; elles complètent le cahier historique, sans valider les travaux non testés.

## Cadence
- Veille quotidienne : sources réelles de Douala, nouvelles observations sourcées, amélioration originale, ID VV concerné et critère de test. Branches de veille séparées du développement.
- Sessions de réalisation : choisir la tâche non critique la plus utile et réalisable, accomplir un résultat vérifiable, tester, documenter le diff, préparer une PR. Si une décision critique bloque la tâche, choisir un travail indépendant et réversible.

## Priorités initiales à traiter sans attendre les choix critiques
1. Contrats de missions, PNJ, lieux, inventaire et sauvegarde ; validateurs de références et de graphes.
2. Fiches de missions secondaires originales (propositions, pas canon narratif validé).
3. Plan d'essais et banc de mesure moteur/streaming/export à partir de VV-01 à VV-15.
4. Instructions d'installation, procédure de build reproductible, migration et reprise en cas de panne.

## Sécurité du travail
- Vérifier les PR ouvertes, relire les changements récents et réutiliser une branche compatible. Ne pas modifier main directement, fusionner automatiquement, force-push ou écraser les travaux concurrents.
- Ne pas acheter, publier ni changer les permissions sans validation. Reporter les décisions critiques au propriétaire : moteur, plateformes, histoire, direction artistique, portée et budget.
- Un résultat terminé comporte un artefact ou commit vérifié, critères de test, résultats constatés et limites. Pas de rapports répétitifs sans progrès. En cas d'accès en écriture indisponible, conserver le livrable prêt à intégrer et indiquer le blocage.

## Paramètres modifiables (décision propriétaire, 25/12/2026)

Pour tous les projets, viser des paramètres fonctionnels éditables dans l'interface, persistants et validés, sans modifier directement le code source. Pour Ville Vivante, chaque nouveau système doit identifier ses données éditables, identifiants stables et migrations, puis prévoir leur exposition dans l'atelier en jeu. Le code moteur, les garde-fous et secrets ne sont pas des champs d'édition arbitraire. Ne pas annoncer une capacité d'édition qui n'est pas testée ; documenter les exceptions et leur prochaine intégration. L'atelier F2 constitue le premier volet, détaillé dans [CONFIGURATION_ET_EVENEMENTS.md](CONFIGURATION_ET_EVENEMENTS.md).
