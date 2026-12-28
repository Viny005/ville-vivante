# T-186 — Routes réalistes à Akwa

**Verdict favorable** pour la PR 52 de Claude au commit `e0daaca2e588e4f899f3a552e5dfaeb2fc0fa7a8`. Les motifs du refus de `89aa30d` sont levés.

## Ouverture des caniveaux

Dans `routes/chaussee.gd:72-82`, le jeu décide au centre de chaque dalle et transmet le masque de 348 × 2 pixels au shader avant de placer les gravats. Dans `routes/trottoir.gdshader:30-31,42,63-75`, la dalle courante et chaque voisine lisent leur propre pixel par texelFetch. Le côté négatif correspond à la ligne 1 dans les deux cas. Au rang 222, la valeur synthétique 0,22 reste donc supérieure au seuil de 0,18032 sur toute la dalle. Le seuil interpolé de 0,27083 a disparu.

`test_routes.gd:107-124` inverse les réglages extrêmes entre secteurs, vérifie les deux côtés et compare le masque transmis à la décision attendue. Contrôle indépendant PowerShell de la formule du rang en simple précision à 1, 25 et 49 cm du début de chaque dalle, avec 1 044 résultats conformes sur 1 044. Le SHA-256 de la carte d’usure figure dans le registre des ressources.

## Rendu et intégration

Le montage de `docs/ROUTES.md` montre les reprises, les trous, le sable en bordure, la peinture usée et les flaques. Sur la quatrième paire, les bordures restent visibles sous les lampadaires et le marquage est moins prononcé. La comparaison nocturne demandée est fournie.

Le sol physique reste hors des lots masqués dans `city.gd`. Aucun changement de circulation relevé. Les six champs par secteur passent par F2 sans modification de `registre.gd`.

La fiche rapporte zéro échec de la suite GitHub Godot 4.8 sur ce commit. Le script inclut `test_routes.gd` à la ligne 35. Accès local à Godot refusé. Les mesures publiées concernent 89aa30d (1 894 puis 1 884 appels de dessin, 2 209 puis 2 153 pour les ombres). Le coût GPU de la recherche des dalles voisines reste à mesurer sur matériel réel.
