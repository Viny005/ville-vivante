# Ville Vivante

Jeu original en monde ouvert situé à Douala. Le projet vise une ville à explorer librement, une histoire principale et des missions secondaires. Cette branche contient les règles exécutables et un essai d’interaction illustré. La ville en 3D reste à construire.

## Essayer « Je suis devant. »

![Écran de départ de la mission à Akwa](docs/visuels/akwa-appel.jpg)

Avec Node.js 22 ou 24, depuis la racine du dépôt, exécuter la commande suivante.

```sh
node prototypes/akwa/preview/assembler.mjs
```

Ouvrir ensuite **Akwa.html** dans un navigateur. Le fichier produit est autonome et ne demande ni serveur ni réseau. On peut aussi le copier sur un téléphone. Si le navigateur interdit le stockage local, garder l’onglet ouvert jusqu’à la fin de la partie.

Décrocher pour aider Lise à trouver l’atelier de Béa. Examiner la rue en touchant les repères ou avec les touches 1 à 5. Le journal permet d’interrompre l’appel, d’observer la scène et de reprendre la mission. Les deux solutions modifient un contact, un souvenir et les informations visibles dans la rue.

[Aperçu sur écran de téléphone](docs/visuels/akwa-reperes.jpg) · [Données de la scène](prototypes/akwa/contenu/akwa.json) · [Règles et sauvegardes](docs/MISSION_REFERENCE.md) · [Cahier des charges proposé](docs/CAHIER_DES_CHARGES.md)

## Vérifier le projet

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
