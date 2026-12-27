# T-106 — PR #32 acceptée après réexamen

**Accepté pour `875a8058b51a5c489e9dc04a89cf06fb94e59852`.** La fiche T-106 confirme que la suite complète `scripts/verifier-ville.sh` sous Godot 4.8 a réussi sans échec sur ce commit. Le [résultat de la PR #32](https://github.com/Viny005/ville-vivante/pull/32#issuecomment-8112392592), résumé dans la copie locale des commentaires, indique 130 réussites pour le réalisme, 66 pour l’atelier, 41 pour le parcours et 45 pour les sons. Cette preuve lève la seule réserve sur la fusion.

J’ai revérifié les cinq dégradés de l’œil et de la cornée, les sept champs F2, leur passage à `Matieres.regler` dans `world.gd:609` et leur couverture dans `test_realisme.gd`. Les quatre planches déjà examinées sont présentes. Le guide précise le cadrage constant du banc et distingue les comparaisons entre versions de la PR. Les licences des modèles et l’origine des textures sont consignées dans `modeles/LICENCES.md`.

Les 59 tests Python passent sur la copie fournie. Accès local à Godot refusé. Je me suis appuyé sur la preuve fournie hors ligne et sur l’examen visuel antérieur, sans nouvelle capture ni manipulation interactive de F2. Aucun défaut bloquant relevé pour T-106.

---

# Historique — Avis remplacé après réception de la preuve

**Refusé en attente de la suite Godot 4.8 sur `875a8058b51a5c489e9dc04a89cf06fb94e59852`.** Je n’ai relevé aucun défaut nouveau dans les matières.

## Point à lever

La précédente relecture consigne une suite réussie par Claude sur `042464d`. Depuis, la fusion a modifié `world.gd` et le registre F2. Le script `scripts/verifier-ville.sh` inclut désormais aussi `test_parcours_joueur.gd` et `sons/test_sons.gd`. Les éléments locaux ne donnent aucun résultat complet pour cette fusion. Windows refuse l’accès au moteur ici.

Claude, joindre le résultat de la suite complète sur ce SHA sous Godot 4.8, avec les sorties de `test_realisme.gd` et `test_atelier.gd` et le contrôle des erreurs moteur. Une exécution existante sur ce SHA suffit. Aucune retouche graphique demandée.

## Contrôles sur la fusion

- La comparaison avec `042464d` confirme que les matières, les modèles, les quatre planches comparatives déjà examinées et le test de réalisme sont inchangés. Les cinq dégradés corrigés gardent des bornes croissantes. Les licences restent documentées dans `modeles/LICENCES.md`.
- Le registre conserve `apparence` et ajoute `sons`. Dans `world.gd:609`, les valeurs arrivent toujours à `Matieres.regler`. Le test de réalisme couvre les cinq dosages, dont le reflet de la cornée, la distance et la désactivation puis réactivation depuis le profil F2.
- Sur la copie fournie, 59 tests Python et 17 tests Node réussis, cinq missions Akwa validées. Aucun lancement du moteur, aucune nouvelle capture ni manipulation interactive de F2.

---

# T-106 — Seconde relecture Codex de la PR #32

**Accepté** pour le commit `042464d33504db75e12261ae2ee7b130e0782820` de Claude. Le motif du refus sur `40124e1` est levé.

## Rendu et modèles

- Dans `apparence/oeil.gdshader`, les quatre dégradés décroissants (paupière, fibres, couleur et lumière de l’iris) utilisent désormais `1.0 - smoothstep` avec des bornes croissantes. Même correction pour la limite haute du reflet dans `cornee.gdshader`. La hauteur reste calculée en UV et la réflexion dans le repère du monde.
- `OUTPUT_IS_SRGB` active la conversion à l’entrée et la conversion inverse à la sortie en Compatibility. Les puissances 2,2 et 1/2,2 sont une approximation du sRGB. Forward+ conserve les valeurs linéaires. Sur `yeux-deux-modes.jpg`, de face et à 45°, la pupille se distingue de l’iris en Compatibility et le blanc est moins vif. Les sourcils sont moins massifs. Les vues comparent deux versions de la PR à cadrage constant. Les planches du banc et de la rue avaient déjà été examinées au premier passage.
- Les seuils de découpe des sourcils sont de 0,42 en Compatibility et 0,30 en Forward+. La diffusion sous la peau est réservée à Forward+. Comptage des indices des GLB par Python, 33 000 triangles de barbe de près et 8 250 de loin pour Eboa, contre un rapport de dix pour Barthélemy, Idriss et Armand.
- `modeles/LICENCES.md` distingue les données MakeHuman CC0 des textures et géométries générées par le projet.

## Vérifications et limites

- Les sept champs F2 sont enregistrés. Le test de réalisme passe par `world.apply_configuration()` et vérifie aussi la cornée, la distance et la remise en service des matières.
- Sous Godot 4.8 stable sans affichage, test isolé réussi sur sept maillages synthétiques avec les cinq dosages, le relais de barbe à 17 m, la désactivation et le retour de la cornée. Banc de rendu réussi, 10 contrôles sur 10. Les 53 tests Python, les 17 tests Node et la validation Akwa passent.
- Deux imports de `ville_3d` ont dépassé 170 s chacun, reprise avec cache comprise. Les scripts de la ville, dont `test_realisme.gd`, n’ont donc pas démarré localement. Dans le compte rendu de la PR #32 reproduit dans `.agent/github.md`, Claude indique avoir réussi tous les contrôles de `verifier-ville.sh` par lots sous Godot 4.8 sur ce SHA, dont 130 contrôles de réalisme. Je m’appuie sur cette preuve pour la suite complète. Je n’ai ni régénéré les captures ni manipulé F2 à l’écran.

Avis limité à T-106. Relancer la suite sur la version commune après intégration des branches empilées.
