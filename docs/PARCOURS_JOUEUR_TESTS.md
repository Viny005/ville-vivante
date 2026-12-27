# Parcours joueur de bout en bout sur Akwa

`prototypes/ville_3d/test_parcours_joueur.gd` joue une journée complète dans la vraie scène, avec les vraies touches. Les autres tests vérifient chaque système seul ; celui-ci vérifie qu'ils tiennent ensemble pendant une même partie.

```sh
godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_parcours_joueur.gd -- --verify
```

Environ 20 secondes. Sans `--fixed-fps 60`, le résultat est le même en 45 secondes. Le test fait partie de `scripts/verifier-ville.sh`. Il faut Godot 4.8 et des modèles déjà importés.

## Ce que fait le joueur

| Moment | Vérifié |
|---|---|
| Arrivée, 11:42 | Marche, course, caméra, appel de Béa annoncé |
| Appel | Téléphone sans pause, appel remis à plus tard avec R puis accepté, mission acceptée, repère affiché |
| Atelier F2 en pleine mission | Le jeu attend, un réglage invalide est refusé, les réglages valides ne font perdre ni position, ni heure, ni avancement |
| Orage | Pluie visible, chaussée mouillée, rue traversée à pied, repère refusé de trop loin puis validé |
| Rencontre | Une passante rejointe à pied rend le salut et s'arrête |
| Autre protagoniste | Lui seul se déplace ; il ne peut ni valider un repère ni choisir à la place d'un autre |
| Pendant les trajets | L'heure avance seule, au rythme réglé dans F2 |
| Nuit, 21:30 | Lampadaires allumés, choix sur le téléphone, trajet jusqu'à la boutique |
| Fin | Récompense réglée dans F2, versée une seule fois, à la bonne personne |
| Lendemain, 10:00 | Temps sec, plein jour, mission conservée, exploration libre |
| Fermeture | Profil enregistré intact, aucun nœud orphelin, aucune erreur |

## Règles du test

- **Aucune téléportation.** Le personnage tourne, marche, court et contourne les obstacles avec W, A, D, J, L et Maj. Il laisse passer les voitures, dix secondes au plus.
- **Seule l'heure est avancée**, pour atteindre la nuit puis le lendemain.
- **Les réglages F2 restent en mémoire.** Le profil du joueur n'est pas modifié ; le test compare le fichier avant et après. Il refuse de démarrer sans `-- --verify`, l'option qui protège ce profil.
- **Une erreur suffit à échouer.** Un témoin (`Logger`) compte toutes les erreurs du moteur et des scripts, et arrête le parcours dès la première. Un parcours bloqué échoue après quatre minutes.
- L'atelier est ouvert avec F2, mais ses champs sont remplis et enregistrés par le script, pas à la souris.

## Pas encore couvert

- **Argent, position, progression et état du monde après un redémarrage.** Les sauvegardes et l'économie sont développées par ChatGPT. Ces contrôles s'ajouteront quand elles seront dans la scène.
- **Rencontres spontanées**, touches H et N. `--verify` les coupe pour garder un parcours identique à chaque lancement ; elles sont vérifiées par `test_encounters.gd`.
- **Plusieurs quartiers.** Le parcours reste sur Akwa. Quand un autre secteur sera relié, réutiliser `go()` avec ses lieux.
- **Affichage réel, fluidité, manette.** Le test tourne sans écran.
- **Fin « photo »**, vérifiée par `verify.gd`.
