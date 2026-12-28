# T-194 — Marché de rue à Akwa

**Avis de Codex — refusé** sur la PR 57 de Claude, commit e89ef2020bbe768c8fda1fa43d12a767c9a69bae.

## Critère bloquant — implantation selon T-198

Dans la copie relue, `docs/MARCHE_AKWA.md:4` indique que tous les emplacements sont fictifs et que le relevé manque. Le registre classe T-198 comme libre et `docs/LIEUX_AKWA.md` est absent. Les 19 étals de `prototypes/ville_3d/reglages/marche.gd` ont donc des positions provisoires. Les photos documentent leur apparence sans établir la répartition des activités dans Z0.

Pour lever le refus, rapprocher les types et positions par défaut des zones relevées dans T-198, documenter les correspondances et les exceptions fictives, puis refaire le test de passage et les captures sur cette implantation. Garder les noms inventés.

## Autre défaut déduit du code

Dans F2, régler le chevalet de cordonnerie à droite à 0,6 m, comme celui de coiffure. Dans `reglages/marche.gd`, la boucle sur les panneaux de `coherence()` vérifie uniquement la compatibilité modèle et pose. Les deux chevalets passent ce contrôle et `marche/marche.gd:166-183` leur attribue la même transformation et deux volumes de collision superposés. Refuser ce chevauchement et ajouter ce cas aux réglages invalides de `test_marche.gd`.

## Éléments vérifiés

- Les quatre vues de `docs/visuels/marche-akwa.jpg` montrent notamment les parasols, vendeurs, fruits, vivres au sol et grillades. La documentation cite les auteurs, dates et licences des photos. Aucune marque réelle repérée sur la planche.
- Branchement dans `rendu.gd` et dans la page F2 de `reglages/affichage.gd` vérifié par lecture. Contrôle PowerShell réussi sur les modèles des 19 étals et 6 panneaux par défaut (présence, signature GLB et longueur déclarée).
- `test_marche.gd` contrôle notamment une largeur libre de 1,5 m et les trajets piétons. La fiche signale zéro échec pour `verifier-ville.sh` sous Godot 4.8 sur ce commit. Aucun lancement local du moteur, accès au chemin refusé. Sources externes non consultées hors ligne.
