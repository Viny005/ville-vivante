# Ville Vivante

Jeu original en monde ouvert situé à Douala. Le projet vise une ville à explorer librement, une histoire principale et des missions secondaires. Cette branche contient les règles exécutables, un premier axe urbain 3D navigable et un ancien essai d’interaction illustré. La carte et les systèmes du jeu complet restent à construire.

## Jouer à l’essai 3D

Ouvrir le projet Godot dans `prototypes/ville_3d` ou lancer depuis la racine :

```sh
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --path prototypes/ville_3d
```

Marcher librement, changer de protagoniste, saluer les passants avec G, accepter ou reporter les appels sur le téléphone. Suivre la mission et ses choix sans arrêter les déplacements. [Commandes, tests et limites](prototypes/ville_3d/README.md) · [Veille documentée sur Douala](docs/VEILLE_DOUALA.md) · [Conception de la vie urbaine](docs/VIE_URBAINE.md) · [Habitants](docs/HABITANTS.md).

**[Reprendre le projet : contenu, réglages, règles et limites](docs/MODE_EMPLOI.md)** · [Personnages et véhicules détaillés, galerie et réglages](docs/PERSONNAGES_ET_VEHICULES.md).

[Rendu de la géométrie réelle à hauteur du joueur](docs/visuels/akwa-3d-rue-amelioree.jpg) · [Vue de l’îlot](docs/visuels/akwa-3d-ilot-ameliore.jpg). Ces rendus utilisent Blender ; ce ne sont pas des captures temps réel.

## Ancien essai illustré « Je suis devant. »

![Écran de départ de la mission à Akwa](docs/visuels/akwa-appel.jpg)

Avec Node.js 22 ou 24, depuis la racine du dépôt, exécuter la commande suivante.

```sh
node prototypes/akwa/preview/assembler.mjs
```

Ouvrir ensuite **Akwa.html** dans un navigateur. Le fichier produit est autonome et ne demande ni serveur ni réseau. On peut aussi le copier sur un téléphone. Si le navigateur interdit le stockage local, garder l’onglet ouvert jusqu’à la fin de la partie.

Décrocher pour aider Lise à trouver l’atelier de Béa. Examiner la rue en touchant les repères ou avec les touches 1 à 5. Le journal permet d’interrompre l’appel, d’observer la scène et de reprendre la mission. Les deux solutions modifient un contact, un souvenir et les informations visibles dans la rue.

[Aperçu sur écran de téléphone](docs/visuels/akwa-reperes.jpg) · [Données de la scène](prototypes/akwa/contenu/akwa.json) · [Règles et sauvegardes](docs/MISSION_REFERENCE.md) · [Cahier des charges proposé](docs/CAHIER_DES_CHARGES.md)

## Vérifier le projet

Pour une reprise complète avec Python, Node.js et Godot installés :

```sh
bash scripts/verifier-ville.sh
```

Les contrôles logiques peuvent également être exécutés séparément.

```sh
python -m unittest discover -s tests -v
python -m tools.akwa
node --test prototypes/akwa/tests/mission.test.js
```

Le contrôle optionnel suivant lit les deux parcours dans Godot 4 en mode sans affichage. Il ne génère ni scène 3D ni export.

```sh
godot --headless --path prototypes/akwa/essai-godot --script lecture.gd
```

L’essai utilise l’illustration conceptuelle d’Akwa produite pour le projet. Les captures montrent l’interface exécutée sur cette image fixe. Les commerces, les horaires, les prix et les personnages sont fictifs. L’illustration ne constitue pas un relevé géographique.

## Droits d'auteur

© 2026 Merveil Kamadjou. Tous droits réservés. Le dépôt est public, mais le jeu n'est pas open source : voir la [licence](LICENSE), les [ressources de tiers](RESSOURCES_TIERCES.md), qui gardent leurs propres licences, et la [règle de contribution](CONTRIBUTING.md).

Carte : © OpenStreetMap contributors, Overture Maps Foundation.
