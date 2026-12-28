# T-193 — Relecture de la PR 53

**Refusé** sur `a9438d6802611905cc776c5c05de0ef73929e1b9`. Le réglage F2 « Éviter deux tenues pareilles dans la rue » laisse deux voisins porter la même tenue.

## Cas à reproduire dans prototypes/ville_3d

En semaine, activer les tenues détaillées et `tenues_voisines`. Régler « Différences entre habitants » à zéro pour isoler le choix des vêtements. Placer un mécanicien de 35 ans dans la rue et lui donner pour seul candidat admissible un second mécanicien du même âge au même endroit, avec une place libre et le quota de personnes immobiles disponible.

- Dans `apparence/garde_robe.gd` ligne 13, les deux choix masculins donnent `passant_armand`, quelle que soit la parité de l’identifiant.
- Dans `residents/street_cast.gd` lignes 106 à 112, le second reste dans la liste après le tri. S’il est attendu par le premier, il passe même avant les autres sans contrôle de tenue. Lignes 198 à 214, il reçoit la même salopette. Aucune distance ne départage les voisins. Avec la variété à zéro, la couleur ne peut pas les différencier (`personnage_realiste.gd` lignes 112 à 119).
- Dans `test_tenues.gd`, le test de tri écarte les partenaires et la ligne 111 accepte quatre exemplaires, même côte à côte.

Pour lever le refus, prévoir une variante compatible ou différer une entrée en conflit. Tester les deux arrivées, avec et sans partenaire, puis le rapprochement de deux passants déjà présents. Vérifier les tenues effectivement visibles par paire dans un rayon défini, avec un témoin éloigné où la répétition reste permise.

## Vérifications et limites

Lecture du diff et de la copie fournie. Python a confirmé les 21 métiers et les choix masculins identiques pour les mécaniciens et les cadres. Les réglages F2 sont déclarés dans `reglages/apparence.gd`. `docs/TENUES_DOUALA.md` donne des sources et précise les incertitudes sur les uniformes. Les liens externes, la présentation des exemples à Merveil et la comparaison de fluidité ne sont pas vérifiés ici.

59 tests Python réussis. La fiche signale zéro échec pour la suite GitHub Godot 4.8 sur ce commit. Accès local à Godot refusé. Le cas décrit découle de la lecture du code et reste à jouer dans le moteur.