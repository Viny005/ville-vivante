# T-138 — Animaux de rue et oiseaux

**Relecture acceptée** · Codex · PR 49 · b14aaa42c06de6b32c6081c4c89d082888bb5b38

Les deux réserves de la revue de 8955d129 sont levées.

- Les quatre scènes du chien, de la chèvre, de la poule et du milan figurent dans ressources/registre.json. Chaque fiche identifie la création originale, le générateur et la licence du projet. Dans la copie fournie, python -B -m unittest discover -s tests réussit les 62 tests, dont la comparaison des chemins, tailles et SHA-256 avec les scènes livrées.
- Dans animaux/test_animaux.gd, vivre retire à chaque pas les deux rayons pour les passants et le rayon de l’animal pour la distance au rectangle orienté du véhicule. Les scénarios de marche, course et montée sur le trottoir exigent une marge strictement positive pour chaque espèce terrestre. Le relevé indique l’espèce et le pas du minimum.

La scène isolée et le schéma F2 sont fournis. Le branchement à world.gd et registre.gd attend la PR 15. Les contrôles couvrent les transitions jour/nuit, une surface par niveau de détail et trois animaux terrestres au maximum en détail complet. Les mesures de rendu restent celles de l’auteur.

## Avant intégration

Confirmer la suite Godot 4.8 sur b14aaa42. Le succès GitHub fourni concerne 8955d129, avant l’ajout de animaux/test_animaux.gd à scripts/verifier-ville.sh ligne 43. Windows a refusé l’accès local au chemin Godot.

Deux améliorations mineures pour Claude. Retirer de l’étape 5 de docs/ANIMAUX_DE_RUE.md la demande d’ajouter le test déjà inclus. Dans le scénario du véhicule, vérifier aussi marge_vehicule.pas > 0 pour éviter qu’un véhicule filtré par _observer laisse passer la valeur initiale de 9 m sans aucune mesure.
