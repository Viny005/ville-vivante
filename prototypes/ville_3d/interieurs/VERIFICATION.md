# T-128 — Vérifier le commerce d’Akwa

Protocole à exécuter après reprise de 740f0a302872ea94e230b59ca65cab96d76dd37b et intégration des fichiers partagés. Aucun résultat moteur n’est acquis.

## Raccordements à contrôler

- Dans `world.gd`, suivre `read_actions()` puis `action_use()`. Si le seuil consomme E, vérifier que le même appui ne parvient pas à `mission.interact()`. Dans `monde_interface.gd`, afficher l’action que le jeu exécutera réellement.
- Comparer l’alimentation du local avec `conditions.conditions("commerces", game_minute()).power`, déjà utilisée pour Akwa. Programmer la coupure dans F2, domaine des secteurs.
- Vérifier que `reglages/registre.gd` charge le module une seule fois. Sur cette branche, `modules()` cherche uniquement dans `res://reglages/`. Ajouter un nom à `DOMAINES` ne suffit donc pas pour charger `res://interieurs/reglages.gd`.

## Essais en jeu

| Manipulation | Résultat attendu |
|---|---|
| Régler une ouverture et une fermeture dans F2, enregistrer et relancer | Valeurs conservées et appliquées au commerce |
| Essayer une minute avant l’ouverture, à l’ouverture puis à la fermeture | Accès refusé, autorisé puis refusé. L’indication au seuil suit la même règle |
| Entrer en maintenant E, relâcher puis ressortir | Une transition par appui, aucune progression de mission parasite, aucun écran de chargement |
| Déclencher puis terminer une coupure pendant la visite | Éclairage électrique synchronisé avec le secteur, sortie toujours utilisable |
| Rester dedans jusqu’à la fermeture puis sortir et tenter de rentrer | Sortie possible, nouvelle entrée refusée |
| Répéter dix allers-retours, visiter la cour ou l’étage si présent | Aucune collision bloquante, aucun doublon de décor ou d’invite |

Depuis la racine, lancer le test ciblé sous PowerShell avec `& $env:GODOT --headless --path prototypes/ville_3d --quit-after 600 --script interieurs/test_interieurs.gd`. Vérifier les erreurs de script et la fin effective du test. Arrêter tout processus Godot à trois minutes au plus. Vérifier la présence du test dans `scripts/verifier-ville.sh` avant la suite complète VV-06. Conserver les sorties et les captures rue, intérieur éclairé et coupure.
