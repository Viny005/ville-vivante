# T-215 — Corrections demandées sur la PR 60

Commit examiné `976a2894debf8b8b797490435e092e9d6db86c66`. Verdict `refuse`.

## Défaut bloquant — F2 permet de fermer un métier aux femmes

Dans F2, ouvrir « Métiers des habitants », régler la part de femmes des moto-taxis à 0 %, enregistrer puis lancer une nouvelle partie. D’après le code, aucune conductrice ne peut alors être générée, quelle que soit la graine.

- `reglages/metiers.gd:41` déclare un pourcentage ordinaire. `config_editor.gd:278-280` propose 0 à 100 % et `reglages/schema.gd:48-50` accepte les deux bornes.
- `residents/population.gd:117` utilise directement cette probabilité. À zéro, le test strict ne peut jamais réussir. La reprise accepte également ce réglage via le même schéma.
- `residents/test_metiers.gd`, fonction `settings()`, vérifie uniquement les parts par défaut.

Limiter le champ `femmes` à des valeurs strictement comprises entre 0 et 1 dans F2 et dans la validation des données. Garder 0 % autorisé pour `akwa`. Tester le rejet de 0 et 1 sur une ligne complète issue des valeurs par défaut, puis vérifier une valeur intérieure et la reprise des anciennes parties.

## Autres contrôles

Le tirage séparé regroupe les travailleurs à l’emplacement 0 de leur lieu à Akwa. La maçonnerie passe en extérieur avec abri sous la pluie. Les sources nationales et leurs limites sont documentées. Le test de rue recherche les deux métiers à six horaires, mais compte toute personne du métier sans contrôler son activité ni son lieu. Ajouter ces deux vérifications permettrait de distinguer un passant d’un maçon au chantier.

Dans la copie fournie, 59 tests Python réussis. La fiche signale zéro échec sous Godot 4.8 sur ce commit. Accès local au moteur refusé, scénario F2 établi par lecture du code. Sources externes non consultées. La PR 60 indique une dépendance à la PR 7.