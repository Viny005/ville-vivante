# Routes du jeu

La rue d'Akwa Z0 suit [le relevé des routes de Douala](REFERENCES_ROUTES_CAMEROUN.md). Tâche T-186.

![Avant et après, captures du prototype Godot](visuels/akwa-route-avant-apres.jpg)

## Régler dans F2

Page « Horaires, affluence, coupures et routes », liste « État des routes par secteur ». Trois tronçons : bureaux, commerces, habitat.
Chacun a ses fissures et reprises, nids-de-poule, sable, peinture restante, dalles manquantes et déchets.
Les changements sont immédiats. Ce sont des valeurs de jeu, pas des mesures de Douala.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `routes/chaussee.gd` | Construit la rue, les bordures, les débris ; applique les réglages |
| `routes/chaussee.gdshader` | Goudron, sable, fissures, trous, peinture, eau |
| `routes/trottoir.gdshader` | Ciment, bordures, dalles à fentes, fond du caniveau |
| `routes/etat_chaussee.webp` | Carte d'usure originale, produite par `routes/generer_etat.py` |
| `reglages/routes.gd` | Champs et valeurs par défaut |
| `test_routes.gd` | Contrôles, inclus dans `scripts/verifier-ville.sh` |

## Ce qui ne change pas

- Aucune collision ajoutée : le sol physique reste plat. Trajets, circulation et missions sont identiques.
- Décocher « Rendu réaliste » dans F2 rend l'ancienne rue, conservée dans `city.gd`.
- Le fond d'un caniveau ouvert est calculé par le shader : on marche dessus sans tomber.

## Coût

Mesures sur 89aa30d. Même vue de rue, même instant, qualité moyenne, sans carte graphique :

| | Appels de dessin | Appels pour les ombres | Primitives |
| --- | --- | --- | --- |
| Ancienne rue | 1 894 | 2 209 | 778 832 |
| Nouvelle rue | 1 884 | 2 153 | 780 114 |

Toute la rue tient en quatre objets : chaussée, trottoirs, gravats, déchets.

Qualité basse : une lecture de texture en moins sur la chaussée et pas de relief sur le trottoir.
Le jeu calcule une seule fois quelles dalles manquent et transmet cette image au shader.
La fluidité reste à mesurer sur une vraie carte graphique, avec `mesurer_fluidite.gd`.

## Autre secteur

Un quatrième tronçon demande quatre changements : ses valeurs dans `reglages/routes.gd` ; son nom dans `SECTEURS` et son poids dans `valeur()` (`chaussee.gd`) ; la taille de `etat` et son poids dans `poids_secteurs()` (`commun.gdshaderinc`) ; les mélanges qui utilisent ces poids dans les deux shaders.
Bépanda garde son propre sol, `quartiers/sol.gdshader` (T-187).

## Limites

- Les roues ne descendent pas dans les trous et les véhicules ne les évitent pas.
- Pas de pavés autobloquants, de terre-plein, de bornes bleues ni de rue en terre à Akwa Z0.
- L'export vers Blender contient encore l'ancienne rue.
- L'aspect sous la pluie n'est comparé à aucune photo d'Akwa.
