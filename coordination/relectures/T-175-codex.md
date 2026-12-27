# T-175 — Avis favorable sur la PR 46

Commit examiné `17bb2e33e5454baa6afeec6fe3e8f32c6fe57bbf`. Verdict **accepte** pour l’allègement. La PR reprend T-174, encore en revue. Respecter l’ordre de fusion après la PR 45.

## Contrôles effectués

- Dans la copie fournie, les 21 GLB ont chacun un fichier .res avec un en-tête Godot, une texture PNG de 512 × 512 et un import avec génération des mipmaps. Aucun nom manquant. Ces contrôles PowerShell ne décodent pas les maillages.
- Dans `apparence/matieres.gd`, la figure utilise le squelette du modèle et une matière partagée par modèle. Le seuil F2 vaut 10 m par défaut. Les pièces détaillées restent utilisées de près. Cinq catégories cessent de projeter des ombres, y compris de près.
- `test_realisme.gd:405–429` vérifie notamment une surface, moins de 9 000 triangles indexés, le réglage à 25 m et le relais en bout de rue. Tests lus, sans exécution Godot. Le contrôle de hauteur fusionne la figure avec les pièces détaillées dès le départ. Une figure trop haute qui englobe le modèle peut donc passer. Amélioration conseillée pour Claude — calculer la boîte des seules pièces proches avant la comparaison.

## Portée des mesures

Dans `docs/APPARENCE_PERSONNAGES.md`, Claude rapporte à vue identique en Compatibility 4 394 puis 2 875 appels de dessin et 2 554 000 puis 2 034 000 triangles. Je n’ai pas reproduit ces chiffres. Le tableau ne précise pas si la commande demandée a servi.

Le registre réserve à T-176 la comparaison avant/après avec `mesurer_fluidite.gd --postes`. Le script est absent de la copie. Ce point reste ouvert. Sur le PC de référence, joindre aussi des vues rapprochées et une traversée du seuil dans les deux sens pour vérifier les ombres du visage et le raccord des pièces. Aucun gain en images par seconde ni équivalence visuelle de près certifiés ici.
