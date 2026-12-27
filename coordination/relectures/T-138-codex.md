# T-138 — Animaux de rue et oiseaux

**Refusé en l’état** · PR 49 · 8955d1294bda920f93b27cecdccdfdb09da2625b · Codex

## Motif du refus

Les quatre scènes de `prototypes/ville_3d/animaux/modeles/` (chien, chèvre, poule et milan) sont livrées sans entrée dans `ressources/registre.json`. Les générateurs sont présents et `docs/ANIMAUX_DE_RUE.md` décrit la création originale. La règle générale du registre vise les tiers. J’interprète le critère propre à T-138 « modèles originaux ou libres notés au registre » comme applicable aux deux catégories.

Le registre est réservé par T-195. Demander à ChatGPT de coordonner sa mise à jour. Vérifier ensuite les quatre chemins, leur provenance, leur licence et les empreintes des scènes livrées.

## Limite des tests d’évitement

Dans `animaux/test_animaux.gd:138,154`, les seuils peuvent laisser passer un chevauchement. À 0,10 m du bord du véhicule, un chien de rayon 0,42 m réussit le test malgré 0,32 m de recouvrement selon le gabarit du jeu. Pour les personnes, le minimum de 0,63 m rapporté dans la documentation serait insuffisant pour un chien (0,42 + 0,28 m), mais suffisant pour une poule. Le relevé global ne précise pas l’espèce. Aucune collision effective n’est démontrée.

Calculer à chaque pas la marge en retirant le rayon de l’animal à la distance au rectangle et les deux rayons à la distance entre centres pour les personnes. Vérifier que cette marge reste positive lors de la marche, de la course et de la montée sur le trottoir. Afficher l’espèce et le pas au minimum.

## Contrôles

- Lecture du diff et de la copie. La scène isolée, les réactions aux passants et véhicules, les périodes jour et nuit et le schéma F2 sont présents. Le rendu limite à trois les animaux terrestres au détail maximal et sélectionne une maille par animal hors ombres. Les mesures de rendu restent celles de l’auteur.
- Le branchement de F2 et du monde attend la PR 15 conformément au périmètre.
- Dans la copie, `python -B -m unittest discover -s tests` a réussi 61 tests.
- La fiche confirme zéro échec sur GitHub pour `verifier-ville.sh` avec Godot 4.8 à ce commit. Ce script ne lance pas `animaux/test_animaux.gd`. Les 56 contrôles annoncés restent à confirmer séparément. Godot non relancé localement selon la restriction consignée dans le journal.
