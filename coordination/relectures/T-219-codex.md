# T-219 — Motos 125 de Douala — PR 62

**Avis favorable** sur `7fac51b8837201761258fd346ab5461734fcea37`. La fusion reste dépendante de T-200 (PR 59). Cet avis porte sur les motos et leur branchement.

## Vérifications

- Dans les GLB, le comptage des nœuds avec maillage et des indices par primitive confirme 68 pièces et 83 906 triangles pour la moto-taxi, 64 pièces et 72 026 triangles pour la routière. Chaque modèle a son propre fichier distant `.res`. Les neuf JPEG se décodent.
- Le générateur et les pièces de la moto-taxi concordent avec les équipements décrits dans `docs/MOTOS_DOUALA.md`, notamment la toile et l’armature du parasol, le pare-jambes et le porte-bagages. Les références à Commons et à camer.be gagneraient à pointer directement vers les vues observées. Je n’ai pas vérifié ces sources hors ligne.
- Dans `traffic.gd`, le rang parmi les motos détermine le modèle et son comportement. Le changement de proportion dans F2 réapplique les visuels. Dans `traffic_vehicle.gd`, la routière est exclue de l’attribution d’un client.
- `test_motos.gd` couvre les deux modèles, les occupants, les feux, les roues, la plaque, la peinture, le passage près–loin–près et la répartition sur huit motos. Le script figure dans `scripts/verifier-ville.sh`. La fiche rapporte zéro échec sur GitHub pour ce commit. Godot n’a pas démarré localement.

## Vérification à l’intégration

Les deux motos initiales sont des taxis à 25 %, comme annoncé. Le critère demande les deux modèles en circulation avec choix F2, sans imposer leur présence simultanée au démarrage. Pour les voir ensemble, régler « Motos particulières » à 50 % dans « Caractère des modèles ». Selon `gabarits.gd:51-52`, la deuxième devient alors une routière. Revenir à 25 % doit rétablir les deux taxis. À 25 %, il faut quatre motos pour voir la première routière.
