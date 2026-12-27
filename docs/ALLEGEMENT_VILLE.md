# Ce qui pèse dans la rue d'Akwa (T-223, première étape)

Mesure seulement : le jeu n'est pas modifié. Images par seconde non mesurées, faute de carte graphique.

**Résultat : le plus gros gain est déjà écrit, il attend d'être fusionné.** Réunies, les demandes en attente font passer cette vue de 1 488 000 à 838 000 triangles (-44 %) et de 1 506 à 505 appels de dessin (-66 %). Ensuite, les arbres pèsent le plus dans le décor : un tiers des triangles restants.

## Méthode

Vue du trottoir, 11 véhicules et 20 habitants et passants par jour (22 la nuit), trois protagonistes, 1280 × 720, qualité basse, mode Compatibility, scène figée. Chaque groupe est masqué seul ; sa part est la différence. `tools/mesures/poids_rue.gd` refait le tableau.

- **Branche seule** : `876cd25` (PR 48, 59, 62 et 64).
- **Tout réuni** : la même, plus `developpement/regles-missions` à `0629782` (façades de la PR 30) et la pile des personnages jusqu'à la PR 46 (`17bb2e3`). Copie d'essai non publiée.

Les 1,7 million de triangles et 2 400 appels annoncés avec T-222 étaient en qualité moyenne, sans circulation, avant ces fusions.

## De jour, 11 h 42

Triangles en milliers, image + ombres ; appels, image + ombres.

| Groupe | Branche seule, triangles | appels | Tout réuni, triangles | appels |
|---|---|---|---|---|
| **Total** | **868 + 620** | **937 + 569** | **469 + 369** | **290 + 215** |
| Circulation, occupants compris | 256 + 193 | 60 + 39 | 151 + 103 | 33 + 12 |
| Arbres (25) | 185 + 140 | 24 + 12 | 144 + 140 | 24 + 12 |
| Piétons au-delà de 40 m (7) | 239 + 85 | 532 + 184 | 45 + 8 | 43 + 3 |
| Protagonistes (3) | 68 + 68 | 19 + 19 | 38 + 36 | 12 + 6 |
| Façades et boutiques (18) | 68 + 71 | 181 + 183 | 56 + 34 | 103 + 97 |
| Piétons de 13 à 40 m (13) | 42 + 44 | 76 + 78 | 24 + 30 | 30 + 31 |
| Sol, trottoirs, poteaux, câbles, mobilier | 9 + 18 | 28 + 54 | 9 + 18 | 28 + 54 |
| Enseignes et pluie | 2 + 0 | 17 + 0 | 2 + 0 | 17 + 0 |
| Interface | - | 11 en 2D | - | non relevé |

Aucun piéton n'était à moins de 13 m. Une partie des autres est hors du champ. Sol, poteaux, câbles et mobilier partagent les mêmes lots de dessin et ne peuvent pas être séparés sans modifier `city.gd`.

## De nuit, 21 h

| Groupe | Branche seule, triangles | appels | Tout réuni, triangles | appels |
|---|---|---|---|---|
| **Total** | **866 + 614** | **936 + 546** | **440 + 364** | **253 + 203** |
| Façades et boutiques | 68 + 63 | 181 + 159 | 56 + 29 | 103 + 85 |
| Piétons au-delà de 40 m | 239 + 85 | 532 + 184 | 18 + 8 | 7 + 3 |
| Piétons de 13 à 40 m | 42 + 48 | 76 + 79 | 24 + 30 | 30 + 31 |

Les autres groupes ne changent pas, sauf la pluie, absente. Les lampadaires n'ont pas d'ombre et n'ajoutent rien à ces compteurs ; leur coût par point d'écran n'est pas mesuré.

## Les trois réductions les plus rentables

| Ordre | Réduction | Gain | Nature du chiffre |
|---|---|---|---|
| 1 | Fusionner ce qui est prêt : façades (déjà dans `developpement`), pile des personnages jusqu'à la PR 46, véhicules (48, 59, 62, 64) | -650 000 triangles, -1 001 appels par rapport à la branche seule | mesuré |
| 2 | Arbres légers à partir de 25 m, image et ombres | environ -150 000 triangles sur 838 000 (-18 %) | estimé, 177 000 au plus (mesuré en masquant ces arbres) |
| 3 | Façades au-delà de 25 m réunies en une ou deux surfaces, sans ombre des petites pièces | environ -90 appels sur 505 (-18 %), peu de triangles | estimé, 128 au plus (mesuré en masquant ces façades) |

1. **Fusions.** Les piétons lointains de la branche seule sont encore des assemblages d'une centaine de pièces. La PR 46 les remplace déjà : rien à refaire. L'essai de réunion a montré trois conflits, simples à résoudre : `reglages/registre.gd` (garder tous les domaines), `world.gd` (garder `regler_modeles` et `everyone()`) et `test_atelier.gd` (garder les deux séries de contrôles).
2. **Arbres.** Un manguier compte 22 000 à 27 000 triangles, un palmier 15 000, et 19 arbres sur 25 sont à plus de 40 m, surtout la rangée de palmiers du fond. Les niveaux automatiques de Godot servent peu, car les feuilles sont séparées. Il faut moins de feuilles, plus grandes. Contrainte : `feuille.gdshader` lit le rang de la feuille avec `VERTEX_ID / 4`, donc chaque feuille doit rester un quadrilatère complet.
3. **Façades.** À faire après la boutique ouverte (T-128), dans le même dossier. Garder les ombres des balcons proches, qui se voient.

Avec les trois, on arriverait à environ 690 000 triangles et 415 appels, contre 1 488 000 et 1 506 aujourd'hui.

## Avant de continuer

Sur une puce graphique intégrée, le coût peut venir des points d'écran (matières, lumières, résolution) plutôt que des triangles. Après les fusions, mesurer sur le PC de référence avec `mesurer_fluidite.gd`, puis une seconde fois avec une échelle de rendu plus basse. Si les images par seconde montent nettement avec l'échelle, ce sont les matières qu'il faudra alléger avant les arbres.
