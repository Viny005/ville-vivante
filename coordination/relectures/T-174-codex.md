# T-174 — Balancement léger des tresses

Verdict **accepte** pour la PR 45 de Claude au commit `3adc1e31c7dc9f1be8f031149a0e56b5e7337079`. Intégrer après la PR 44 (T-172). Le diff cumulé inclut ses changements de modèles.

## Vérifications

- Dans `personnage_realiste.gd:140-161`, le ressort suit la position de la tête. Le réglage F2 à zéro, la désactivation des matières ou une distance supérieure à deux fois celle des détails (16 m par défaut) annulent l’élan et le décalage. Le réglage figure dans « Peau, yeux et tissus » de 0 à 2 par pas de 0,1.
- Simulation indépendante PowerShell sur l’axe Z à 60 Hz, échelle unitaire, selon les phases de `test_realisme.gd:391-397`. Décalages successifs en millimètres pour l’arrêt initial, la marche, la course, le freinage et le repos final : 0, 25,90, 50, −12 et 0,14. Les cinq valeurs respectent les seuils.
- Le shader déplace les sommets existants sans ajouter d’os ni de triangles. Dans les cinq GLB, la coordonnée longitudinale commence à zéro et dépasse le seuil de mobilité de 2,2. Les racines restent fixes et le facteur multiplicatif ne dépasse pas 1.

## Remarque mineure

Dans `apparence/nattes.gdshader:10`, le commentaire annonce environ 7,7 pour les tresses les plus longues. La lecture directe de TEXCOORD_0 donne pour maximum de `1 - UV.y` environ 4,4 chez Mireille, 6,6 chez Aïcha, 9,35 chez Estelle, 13,75 chez Sandrine et 16,5 chez Maya. Préciser que 7,5 est le seuil de pleine amplitude. Le test lit le paramètre envoyé au shader, il ne mesure pas le déplacement rendu.

La fiche atteste la réussite de `verifier-ville.sh` sous Godot 4.8 sur ce commit, zéro échec. Accès local à Godot refusé. Aucun contrôle visuel local.
