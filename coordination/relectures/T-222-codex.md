# T-222 — Avis favorable sur la PR 64

Relecture du seul commit `876cd258b73f92a7f1332898ff7b02162035889c`, comparé à son parent `7fac51b8837201761258fd346ab5461734fcea37` (PR 62). Aucun défaut bloquant relevé. Conserver l’ordre de fusion prévu.

Dans `assembler.gd`, chaque pièce alimente un maillage de base et trois jeux d’indices aux seuils 0,062, 0,115 et 0,2. Le regroupement conserve les attributs du sommet retenu et les quatre déformations. La même figure porte l’ombre seule à 6 m puis le véhicule et son ombre à 17 m dans le test. À 27 m, le test distingue la moto en mouvement, le pied posé à l’arrêt et le cycliste qui continue à pédaler.

Sur la vue de départ à 11 véhicules, les chiffres publiés donnent 709 000 triangles de moins sur 3 161 000, soit 22,43 %, à 2 590 appels inchangés. Le gain varie selon la distance. À 13 m, la moto-taxi passe de 9 568 à 10 966 triangles hors ombres, avec une hausse aussi pour les ombres. Aucune mesure de débit d’images ne permet de chiffrer un gain de fluidité.

## Test à renforcer

Dans `test_vehicules_loin.gd`, `niveaux()` initialise quatre compteurs à zéro. Le contrôle de taille réussit donc même si le dernier niveau manque. Par exemple, `[30000, 18000, 9000, 0]` satisfait les seuils actuels. Vérifier la présence de trois jeux d’indices supplémentaires sur la carrosserie et imposer `0 < paliers[3] < paliers[2]` en plus du plafond de 7 500. Un essai avec le dernier jeu retiré devrait échouer. Cette lacune du test ne démontre pas de niveau manquant dans les figures livrées.

## Vérifications

Les 17 fichiers de la copie ont les mêmes empreintes Git que ceux du commit. `git diff --check` est propre. Les deux JPEG se décodent en 1 280 × 640 et 1 280 × 1 448. La fiche rapporte zéro échec pour `verifier-ville.sh` sous Godot 4.8 sur ce SHA. Accès local à Godot refusé par Windows. Les ressources binaires et les mesures de rendu restent à contrôler dans le moteur lors de l’intégration.
