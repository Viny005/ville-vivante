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
