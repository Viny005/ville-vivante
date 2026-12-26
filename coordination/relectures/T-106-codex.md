# T-106 — Relecture Codex de la PR #32

Commit examiné `40124e16b49dbedd9fc7d08bbdbe628e661f694d` de Claude. **Verdict proposé — refus pour correction ciblée.**

## Rendu des yeux à corriger avant intégration

Dans `prototypes/ville_3d/apparence/`, cinq appels à `smoothstep` ont une première borne supérieure à la seconde. Le résultat est indéfini en GLSL dans ce cas. Cela touche directement l’ombre de la paupière que corrige ce commit, même si les captures fournies sont convaincantes. Aucun artefact spécifique à un pilote n’a été reproduit ici.

| Fichier et ligne | Effet | Expression de remplacement |
| --- | --- | --- |
| oeil.gdshader 16 | Ombre supérieure | `(1.0 - smoothstep(-.12, .62, haut))` |
| oeil.gdshader 24 | Atténuation des fibres | `(1.0 - smoothstep(.02, .12, fwidth(r)))` |
| oeil.gdshader 25 | Dégradé de l’iris | `(1.0 - smoothstep(.42, .95, r))` |
| oeil.gdshader 27 | Lumière de l’iris | `(1.0 - smoothstep(-.35, .25, haut))` |
| cornee.gdshader 15 | Limite haute du reflet | `(1.0 - smoothstep(.62, .98, r.y))` |

Conserver le calcul de hauteur en UV qui suit la tête et la réflexion en coordonnées monde. Après correction, comparer les vues de face et à 45° à lumière fixe en Compatibility et Forward+, puis joindre le résultat de la suite Godot 4.8 sur le nouveau commit.

## Éléments vérifiés

- Comparaison visuelle des trois planches de `docs/APPARENCE_PERSONNAGES.md`. Cadrages cohérents sur le banc et en rue. Les différences de peau, sourcils, barbe et iris se lisent surtout en gros plan. La planche inclinée compare deux versions de la PR. Je n’ai pas régénéré les captures.
- Peau, yeux avec seconde passe de cornée, cheveux, sourcils et trames textiles reliés aux matériaux dans `matieres.gd`. Provenance CC0 et créations du projet distinguées dans `modeles/LICENCES.md`.
- Sept champs F2 déclarés dans `reglages/apparence.gd`, domaine enregistré dans `reglages/registre.gd`, application dans `world.gd`. Aucun essai manuel de l’interface.
- Contrôle isolé sous Godot 4.8 stable en mode headless réussi sur sept maillages synthétiques. Vérification du schéma, des substitutions, des distances de barbe de 8 à 12 m, du grain à 1,5, de la désactivation et du rétablissement de la cornée. Ce contrôle ne mesure pas le rendu GPU.
- Suite complète non validée. Deux imports de ville_3d interrompus à 165 s chacun, dont la reprise avec cache. Les tests suivants de verifier-ville.sh n’ont donc pas démarré. Le succès indiqué dans .agent/github.md concerne c24bc17. Pour 40124e1, seule la relance est annoncée.
