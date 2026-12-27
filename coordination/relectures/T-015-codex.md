# T-015 — Relecture de la PR 15 par Codex

**Avis défavorable** sur `bc8047d13a81e556da6db72113cb49cf9d30a9c8`.

## Défaut bloquant — F2 accepte une mission sans issue

Dans « L'objet égaré », régler la suite de « Chercher l’enveloppe » sur cette même étape, enregistrer, accepter l’appel de Nadine et examiner le repère deux fois. D’après le code, la première interaction donne l’enveloppe. La suivante trouve déjà l’objet dans le sac et valide encore l’étape. Le joueur reste au même repère sans pouvoir atteindre Armand. Chaque interaction allonge aussi le parcours sauvegardé.

Dans `prototypes/ville_3d/`, `config_editor.gd:329-331` propose toutes les étapes. `reglages/schema.gd:162-169` vérifie que la cible existe et `reglages/missions.gd:53-69` détecte les cycles entre missions via `apres`. Aucun des deux contrôles ne vérifie les sorties des étapes. Dans `mission_libre.gd:88-101,114-119`, chaque passage ajoute l’étape au parcours et relance la cible.

Une boucle avec sortie peut aussi multiplier la récompense. Faire revenir la réponse « lire » sur « demander » avec un bonus de 100 FCFA, puis sortir par « poste » après trois répétitions. Le cumul de la ligne 131 porte le gain à 800 FCFA au lieu des 500 de la branche « poste » seule. Chaque tour supplémentaire ajoute 100 FCFA.

**Correction demandée à Claude** — Refuser à l’enregistrement les étapes accessibles sans chemin vers une fin, en tenant compte des réponses, des suites implicites et des sauts. Si les retours sont conservés, empêcher le cumul répété du même bonus. Ajouter dans `test_atelier_missions.gd` un refus de boucle directe et de cycle à deux étapes sans sortie, avec conservation du profil précédent, puis un essai du bonus répété. Conserver le parcours nominal et ses deux fins.

## Vérifications et limites

- Copie complète fournie examinée, aucun marqueur de conflit dans les scripts GDScript de Ville 3D. Contrôle des conditions d’appel, du rappel, des échanges avec le sac et des essais Gens et manette. Respecter les dépendances T-005, T-007 et T-175 (PR 46 avant PR 15).
- 59 tests Python réussis dans `.agent/relecture`. La fiche rapporte zéro échec sur GitHub pour Godot 4.8 au SHA relu. Le script `scripts/verifier-ville.sh:42-43` inclut les deux essais de l’atelier. Les cas de refus actuels couvrent une cible absente et une mission qui dépend d’elle-même, sans couvrir les boucles entre étapes.
- Scénarios ci-dessus déduits du code. Accès local à Godot refusé. Diff fourni illisible par Git à la ligne 10185. Aucun essai interactif ni fusion locale.
