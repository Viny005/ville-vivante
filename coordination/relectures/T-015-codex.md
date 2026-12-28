# T-015 — Seconde relecture de la PR 15 par Codex

**Avis favorable** sur `fef1a3dcdbd3a361340aaf992ca3409c61d11f01`. Le refus du commit bc8047d est levé pour les missions créées dans F2.

## Vérification des corrections

- Dans `reglages/missions.gd`, `sans_issue` part de la fin et marque les étapes qui peuvent la rejoindre. Les réponses remplacent la suite de l’étape quand elles existent. La dernière suite implicite termine la mission. Une branche piégée est refusée même si une autre réponse permet de finir.
- Dans `mission_libre.gd`, un retour ne répète ni les échanges ni l’ajout au parcours. Chaque couple étape/réponse compte une seule fois pour le bonus. La sauvegarde conserve les primes déjà comptées.
- Dans `test_atelier_missions.gd`, `refus` contrôle les boucles directes et à deux étapes et vérifie que le profil reste intact. `boucles` attend 600 FCFA après trois retours, avec et sans rechargement, contre 500 en chemin direct. Le test vérifie aussi la remise unique de l’objet.

## Réserve mineure sur les profils écrits à la main

Donner à la première étape sans choix l’identifiant `suivante` et la suite `suivante`, puis faire terminer la deuxième étape. Le schéma accepte cet identifiant. Le validateur prévoit la deuxième étape, mais `_suivre` trouve l’identifiant avant de traiter la suite implicite et revient à la première. Cas déduit du code, hors saisie ordinaire puisque F2 génère des identifiants `ligne_N` (schema.gd, lignes 179 à 183). Réserver `suivante` et `fin` dans les identifiants d’étapes et ajouter un essai de profil externe.

## Preuves et portée

59 tests Python réussis dans la copie fournie. Aucun marqueur de conflit dans les scripts GDScript de Ville 3D. La fiche de la PR indique zéro échec sur ce SHA avec Godot 4.8. Le script verifier-ville.sh inclut les deux essais de l’atelier aux lignes 42 et 43. Godot indisponible localement, donc aucune confirmation interactive des écrans Gens et Sac ou de la manette. Conserver l’ordre des dépendances T-005, T-007 et T-175 (PR 46 avant PR 15). L’intégration à la version commune reste à vérifier.
