# T-224 — Refus de la version d’essai

Commit examiné `6d1f30d51fdd9dc5bdcc8b09e819540f48f0fd39` sur `claude/version-essai`. Cette branche reste hors fusion.

## Bépanda manque à l’essai

Le registre v770 classe T-018 en relecture. La PR #18 livre notamment `prototypes/ville_3d/quartiers/bepanda.tscn`. Cette scène et `reglages/bepanda.gd` sont absents du projet examiné. Le document `docs/VERSION_ESSAI.md` énumère 30 PR et exclut explicitement #9, #18 et #34 sans expliquer leur statut au moment de la sélection. La passation GitHub signale des essais individuels réussis pour #18 et #34. Leur compatibilité avec les autres lots reste donc à vérifier.

Pour lever le refus, réunir #18 et sa correction #34 sur la branche d’essai, ou documenter une exclusion validée pour la date de référence. Préciser aussi le statut de #9. Vérifier le chargement de Bépanda, consigner les conflits et relancer la suite sur la révision retenue. Joindre la référence du fichier Windows non officiel ou préciser où en est sa préparation.

## Vérifications

Les cinq JPEG annoncés sont présents. Les 23 domaines F2 et le préchargement d’Akwa concordent avec la fiche. Dans world.gd, les modèles précèdent les réglages du trafic et le commerce précède la patrouille. Le script conserve les quatre tests routes, marché, intérieurs et animaux.

Les 63 tests Python passent. La fiche attribue les 37 contrôles à `326bb91`. La passation les annonce aussi pour le commit examiné. Godot indisponible localement, je n’ai pas reproduit cette suite.