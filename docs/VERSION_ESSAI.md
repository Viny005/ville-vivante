# Version d'essai réunie (T-224)

Branche `claude/version-essai`, partie de `developpement/regles-missions` (`0629782`). Elle sert à
trouver les défauts entre lots avant les vraies fusions. **Elle ne se fusionne pas et n'ouvre pas de PR.**

## Lots réunis, dans l'ordre

| PR | Commit | PR | Commit | PR | Commit |
|---|---|---|---|---|---|
| 7 | `7f309f9` | 53 | `a9438d6` | 61 | `ba9bb5f` |
| 19 | `66d1c64` | 56 | `6a6c49c` | 52 | `e0daaca` |
| 32 | `875a805` | 58 | `c099ba0` | 57 | `e89ef20` |
| 38 | `98baf7c` | 48 | `ece8d4b` | 63 | `3927163` |
| 42 | `d30c77e` | 59 | `bfedfbf` | 65 | `b011c94` |
| 43 | `880ebdf` | 62 | `7fac51b` | 55 | `f6af61f` |
| 44 | `b1f6da3` | 64 | `876cd25` | 60 | `976a289` |
| 45 | `3adc1e3` | 33 | `8448e23` | 15 | `fef1a3d` |
| 46 | `17bb2e3` | 26 | `fdaac18` | 66 | `1685630` |
| 47 | `2152948` | 51 | `8e6c709` | 49 | `b14aaa4` |

La 49 (animaux) est réunie mais pas branchée dans la rue. Les PR 43 et 44 ont reçu depuis des planches d'images, sans changement de code (`3612535`, `53fddbf`).
Laissées de côté : 9, 18, 34.
Les PR 63, 15 et 66 ont été reprises une seconde fois, à leur commit corrigé, sans nouveau conflit.

## Conflits, à résoudre de la même façon pour les vraies fusions

Les lots qui ne sont pas cités se réunissent sans conflit.

| PR | Fichier | Résolution |
|---|---|---|
| 59, 61, 63, 65, 55, 60, 66 | `reglages/registre.gd` | Union de `DOMAINES`, sans rien retirer. `modeles_vehicules` vient après `vehicules`. |
| 66 | `reglages/registre.gd` | Garder aussi la ligne `const Akwa = preload("res://chapitre/akwa.gd")`. Sans elle, le jeu ne démarre pas. |
| 59 | `test_atelier.gd` | Garder les deux blocs : caractère d'un modèle, puis agents de patrouille. |
| 59 | `world.gd`, `apply_modules()` | Garder inventaire, relations et missions, et appeler `traffic.regler_modeles(...)` juste avant `traffic.regler(...)`. |
| 57 | `scripts/verifier-ville.sh` | Garder les lignes `test_routes` et `test_marche`. |
| 49 | `scripts/verifier-ville.sh` | Garder les lignes `test_interieurs` et `test_animaux`. |
| 65 | `world.gd` | Garder `patrol.habiller` et `commerce.habiller` ; dans `_physics_process`, `commerce.tick(...)` d'abord, puis la patrouille avec `heard_line`. |

Liste complète des domaines F2 après réunion :

```
joueur, manette, passants, relations, mission, chapitre, missions, objets, secteurs, vehicules,
modeles_vehicules, tarifs, consequences, patrouilles, vie_rue, metiers, langues, apparence,
affichage, maquis, sons, interieurs, zones_sonores
```

## Contrôles

Suite de `scripts/verifier-ville.sh` sur la réunion finale (`326bb91`) : les 37 commandes
réussissent, sans ligne `ERROR`. Chaque test a son
propre `XDG_DATA_HOME` ; sans cela, `test_atelier_missions.gd` échoue quand d'autres tournent en même temps.

## Défauts trouvés

| Défaut | Lot | État |
|---|---|---|
| De près, la vendeuse perd le pagne choisi pour son étal : `_habiller()` ne reconnaissait que les anciennes matières, remplacées par les PR 47 et 53. | 57, corrigé dans la 63 | Réglé, `test_marche.gd` passe |
| Figures lointaines du marché et du maquis faites avec les anciennes tenues. | 57 et 63 | Refaites ici ; à refaire sur la vraie branche après la fusion de la 53, voir `docs/MARCHE_AKWA.md` |
| Au soleil, trottoirs et façades brûlés, sol de la ruelle du maquis bleu. | Aucun lot en particulier | Seulement en rendu Compatibility. Forward+, le rendu du jeu sous Windows, n'a pas ce défaut |
| Près d'un poteau, la caméra du joueur peut avoir ce poteau en gros plan (capture `mission`). | À attribuer | Remarque, pas corrigée |

## Captures

Dans `docs/visuels/version-essai/`, en Forward+ avec les réglages livrés : `rue`, `marche`, `boutique`, `maquis`
et `mission`. L'heure, le beau temps, la place du personnage et la caméra sont choisis ; dans `mission`, l'appel est
accepté par le script et la caméra est celle du jeu. Rien n'est retouché.

## Refaire les captures

`tools/captures/version_essai.gd` porte la commande en tête. Forward+ s'obtient en
remplaçant les deux options de rendu par `--rendering-driver vulkan`. Sans carte graphique,
une image demande environ quatre minutes. Lancer une vue à la fois : une seconde vue garde un reste de la lumière précédente. La fluidité n'a pas été mesurée.
