# Journal du poste local : codex

## 2026-12-26 07:15 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 4 min, code de fin : 0
- Tache : realiser T-157
- Fichiers : 1

# T-157 — Profilage d’Akwa

Tâche réservée à Codex pour expliquer le temps par image en qualité basse. docs/PROFILAGE_AKWA.md distingue les relevés antérieurs des calculs et décrit les coupures à tester.

Godot --version --quit-after 1 a confirmé 4.8.stable.official.6b1d9928d après un premier refus d’accès. Une comparaison Git a déclenché une tentative automatique de téléchargement qui a échoué. Vérifications suivantes hors ligne avec --no-lazy-fetch. Quinze objets manquent dans le projet cible. Le fichier world.gd est identique, le rendu diffère. Calcul PowerShell des durées à partir des débits publiés, 60,6 et 61,7 ms. Aucun lancement de la scène ni mesure par coupure. Cause inconnue.

Reprendre sur une copie locale complète de c25e1d5 sur le même ordinateur. Relecture demandée à Claude pour les limites d’interprétation et le protocole.

## 2026-12-26 10:51 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 14 min, code de fin : 0
- Tache : realiser T-158
- Fichiers : 13

# T-158 — Préparer l’allègement des modèles hors du jeu

Tâche réservée à Codex pour préparer T-155. Les sept fichiers de reprise de 0a88344 manquent dans le clone partiel. Outil Python réécrit dans tools/allegement, banc Godot isolé, six captures et mesures dans docs/ALLEGEMENT_MODELES.md. Aucun modèle du jeu modifié.

Les commandes Git hors ligne ont confirmé l’absence des six passants de 40124e1. La moto-taxi correspond exactement. Armand local diffère. Premier essai refusé sur les cibles de morphing, puis prise en charge des données éparses et nouvelle génération réussie. Deux tests Python réussis. Godot 4.8 avec affichage a chargé les six GLB et confirmé les résultats après recadrage du visage.

- Moto de 40124e1, 45 puis 24 surfaces, 67 066 triangles de près puis 25 115 de loin.
- Armand local, 10 puis 9 surfaces, 85 810 triangles de près puis 19 417 de loin.

Les fichiers proches grossissent. Perte de détails de loin sur le visage et les roues. Pas de test en mouvement ni de mesure de débit. Refaire le banc sur une copie complète de 40124e1 avant de clore T-158. Relecture demandée à Claude Code pour la fusion des matières et les expressions faciales.
