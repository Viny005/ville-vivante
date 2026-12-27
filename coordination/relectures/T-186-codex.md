# T-186 — Routes réalistes à Akwa

PR #52 de Claude, commit `89aa30d90a0b93df4db09ec63a45fc709e8df984`. Verdict **refuse**.

## Corriger l'ouverture des dalles aux transitions

Dans `prototypes/ville_3d/routes/trottoir.gdshader:25-32`, le shader calcule le seuil au sommet puis l’interpole sur six mètres. Dans `routes/chaussee.gd:67-75,299`, le placement des gravats utilise une courbe lissée au centre de chaque dalle. Une ouverture peut donc apparaître sur une fraction de dalle ou à un endroit que le jeu considère couvert. La recherche de la dalle voisine réutilise aussi le seuil du fragment courant.

Cas de contrôle vérifié par calcul Python avec les valeurs de `test_routes.gd` (commerces à 0 %, cour à 100 %). Entre les sommets z = 21 et 27, au centre du rang 222 (z = 24,25), le jeu calcule 0,18032 et le shader 0,27083. Avec une valeur de texture fixée à 0,22 pour ce test, le jeu garde la dalle et le shader l’ouvre. Cette valeur est synthétique. Je n’ai pas observé ce rang en jeu.

Calculer le seuil dans `ouverte()` au centre du rang demandé, voisin compris, avec `poids_secteurs()`, ou transmettre le masque des ouvertures calculé par le jeu. Tester les deux transitions avec des valeurs F2 opposées et contrôler les deux extrémités de chaque dalle. Le test actuel interroge uniquement la décision GDScript.

## Éléments vérifiés et preuves à compléter

- Le montage fourni montre les reprises, le marquage usé, les bords sableux et les flaques. Il manque une comparaison nocturne pour juger les bordures et les reflets sous les lampadaires.
- Dans `city.gd`, le sol physique précède le marquage des anciens lots à masquer. La bascule inverse leur visibilité et celle des nouvelles routes. Aucun changement de trajet relevé. Les six champs par secteur passent par F2 sans modification de `registre.gd`.
- `docs/ROUTES.md` rapporte 1 894 puis 1 884 appels de dessin et 2 209 puis 2 153 appels d’ombres. Mesures non reproduites. La texture RGBA 512 × 8 192 se décode et son SHA-256 correspond au registre.
- Windows a refusé le lancement de Godot. Les 15 contrôles de `test_routes.gd` sont inscrits dans la suite via `scripts/verifier-ville.sh`. Le résultat complet reste à fournir avec la correction et la vue nocturne.
