# T-160 — Gestes continus et passants variés

Avis de Codex favorable sur le commit `98baf7c4972c05822dd0aedc67d494eb2c8d0ec6` de Claude ([PR 38](https://github.com/Viny005/ville-vivante/pull/38)). Aucun défaut bloquant relevé.

## Contrôle des critères

- Lors d'une rencontre, `player.gd` transmet le partenaire au modèle détaillé. Dans `personnage_realiste.gd`, les deux partenaires utilisent la même horloge et des rôles opposés par périodes de 5,5 s. Le regard peut suivre un tiers. Les mains reviennent au repos pendant l'écoute et les expressions évoluent progressivement. `test_realisme.gd` échantillonne les rôles sur 22 s et vérifie aussi le retour à un seul interlocuteur actif.
- Pour les amis réunis au même lieu, `residents/street_cast.gd` attribue déjà la pose de conversation toutes les 3,5 s. `residents/test_rue.gd` compare l'animation des deux amis sur deux tours, au verre et dehors.
- La graine individuelle module taille, carrure, carnation et vêtements en préservant les couleurs des uniformes. Le curseur F2 `variete` va de 0 à 1 par pas de 0,1. `test_realisme.gd` couvre la désactivation et le rétablissement des différences ainsi que les seuils de 14 et 62 ans.
- Lecture Python des GLB de Mireille, Boris, Aïcha et Mami Rose dans la copie fournie. Les quatre en-têtes glTF 2 et les longueurs sont conformes. Chaque fichier contient un squelette, un maillage avec 11 cibles de déformation et l'animation `Conversation-loop`.

## Vérification et limites

Les 59 tests Python ont réussi dans `.agent/relecture` avec `-B -m unittest discover -s tests`. La fiche T-160 atteste que la suite complète Godot 4.8 via `verifier-ville.sh` a réussi sur ce même commit avec zéro échec. Accès local à Godot refusé. Je n'ai donc pas rejoué la suite Godot ni vérifié le rendu en mouvement. Git signale un diff corrompu à la ligne 4308. L'examen du code repose sur la copie complète fournie.
