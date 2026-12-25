# Ville Vivante : reprendre la version commune

25 décembre 2026. Base : `d3331f1` de `developpement/regles-missions`. Rendu, architecture, personnages, véhicules, habitants, interface et atelier F2 sont réunis ici et testés ensemble.

## 1. Installer

Le paquet contient `version-commune.bundle` (l'historique Git), `depot-complet.zip` (tout le dépôt sans Git, pour relancer les contrôles) et `jeu-ville-3d.zip` (le jeu seul, pour essayer : décompresser et ouvrir `prototypes/ville_3d/project.godot`).

```sh
git switch developpement/regles-missions
git fetch chemin/vers/version-commune.bundle HEAD:integration/version-commune
git switch integration/version-commune
GODOT=chemin/vers/godot bash scripts/verifier-ville.sh
```

Godot **4.8** est requis. Le premier import compresse les textures et prend plusieurs minutes, une seule fois.

- Ne pas appliquer en plus les correctifs ou bundles séparés des chantiers : ils sont déjà dedans.
- Si `developpement/regles-missions` a avancé, la fusionner dans `integration/version-commune`, relancer les contrôles, puis ouvrir une seule pull request vers `developpement/regles-missions`. Ne rien écraser.

## 2. Jouer

`godot --path prototypes/ville_3d`

| Touche | Action |
|---|---|
| ZQSD, WASD ou flèches ; Maj | marcher ; courir |
| Souris ou IJKL | caméra |
| Tab ; B ; M | téléphone ; carnet et démarches ; carte et prix des trajets |
| E ; G ; H / N | examiner ou accepter ; saluer ; répondre ou décliner |
| C | changer de protagoniste |
| F2 | atelier de réglages |

`galerie.tscn` (F6 dans l'éditeur) montre chaque personnage et véhicule. `interface/demo.tscn` montre tous les écrans avec des données d'exemple.

## 3. Qui décide quoi

| Sujet | Fichier qui décide | Fichier qui affiche | Guide |
|---|---|---|---|
| Heure et scène | `world.gd` | `monde_interface.gd` | [interface](../prototypes/ville_3d/interface/README.md) |
| Météo | `weather.gd` | `rendu.gd` | [météo](METEO_ET_ECLAIRAGE.md) |
| Position du soleil, saisons | `soleil.gd` | `rendu.gd` | [architecture](ARCHITECTURE_DOUALA.md) |
| Matières, lumière, qualité | `rendu.gd` | `shaders/`, `materiaux/` | [rendu](RENDU_REALISTE.md) |
| Rue, bâtiments, enseignes | `city.gd`, `architecture/architecture.gd` | modèles GLB | [architecture](ARCHITECTURE_DOUALA.md) |
| Déplacements, blessures | `player.gd` | `personnage_realiste.gd` | [personnages et véhicules](PERSONNAGES_ET_VEHICULES.md) |
| Circulation, dégâts | `traffic.gd`, `vehicle_damage.gd` | `vehicule_realiste.gd` | [personnages et véhicules](PERSONNAGES_ET_VEHICULES.md) |
| Habitants, réputation, population, police | `residents/` | `street_cast.gd`, `interface/` | [habitants](HABITANTS.md) |
| Prix et négociation | `residents/pricing.gd` | `interface/` | [tarifs](TARIFS_ET_NEGOCIATION.md) |

`main.tscn` utilise `monde_interface.gd`, qui étend `world.gd`. L'interface affiche et transmet des demandes, elle ne contient aucune règle.

## 4. Atelier F2 : une seule place par réglage

Configuration **version 3**, quinze pages. Les profils des versions 1 et 2 sont repris, y compris ceux des essais du 25 décembre qui rangeaient la flotte dans `visuals.cars` et le champ de vision dans `graphics.champ`. Seule perte : une fragilité inférieure à 25 % devient la solidité maximale, 400 %.

| Clé dans `configuration.data` | Contenu | Source |
|---|---|---|
| `modules.*` | huit domaines : déplacement, passants, mission, horaires, véhicules, prix, conséquences, affichage | un fichier par domaine dans `reglages/` |
| `graphics` | page « Graphismes » | `CHAMPS` et `OPTIONS` de `rendu.gd` |
| `architecture` | page « Rue et enseignes » | `game_config.gd` |
| `visuals` | page « Modèles détaillés » | `reglages_visuels.gd` |

Pour un nouveau domaine, créer `reglages/<domaine>.gd` et l'inscrire dans `registre.gd` : l'atelier construit la page. Détails dans [Configuration](CONFIGURATION_ET_EVENEMENTS.md).

Doublons supprimés pendant la réunion :

- plaque, peinture, vitesse et solidité des véhicules : seulement `modules.vehicules.flotte` (`visuals.cars`, `max_speed` et `damage_factor` n'existent plus) ;
- champ de vision : seulement `modules.joueur.champ` ;
- modèles des passants : rattachés à l'identifiant stable, plus au nom affiché, donc un passant peut être renommé.

## 5. Règles à ne pas casser

- Un seul soleil et un seul `WorldEnvironment` dans le monde du jeu.
- Conséquences de 0 à 5, avec retour à 0 toujours possible. Réputation, population et police restent trois systèmes distincts.
- Un mineur n'a jamais un modèle d'adulte et reste hors des systèmes adultes.
- `akwa.png` : provenance non confirmée, jamais chargée par le jeu. Un test le vérifie.
- Lancer les tests avec `-- --verify` comme dans le script, sinon le profil F2 du joueur peut être écrasé.
- Garder à l'écran « © contributeurs OpenStreetMap » sur la carte. Licences : `ressources/registre.json` et `interface/README.md`.

## 6. Contrôles

`scripts/verifier-ville.sh` : 53 Python, 17 JavaScript, 509 Godot, aucun échec le 25 décembre 2026. Deux tests ont suivi la suppression des doublons : `test_realisme.gd` lit la flotte dans `modules.vehicules`, `test_rendu.gd` ne compte plus les lumières propres au téléphone.

Captures du moteur, en rendu logiciel : [rue et affichage](visuels/version-commune-rue.jpg), [habitants](visuels/version-commune-habitants.jpg), [atelier F2](visuels/version-commune-atelier-f2.jpg).

## 7. Ce qui n'est pas prouvé ou pas fait

- **Images par seconde non mesurées** : aucun essai sur une carte graphique. Commencer avec la qualité « moyenne » ; si le jeu ralentit, réduire la distance des modèles détaillés.
- Version web non testée avec le nouveau rendu.
- Prix : estimations sourcées, à faire vérifier par des habitants de Douala.
- Bâtiments : propositions originales, sans relevé de rues réelles.
- Pas de conduite par le joueur, d'intérieurs, de patrouilles visibles, de sauvegarde complète depuis la scène, ni de prise en charge de la manette.
- Seules les poses « téléphone » et « discuter » des habitants ont une animation détaillée.

Prochaine étape conseillée : mesurer la fluidité sur la machine de Merveil, puis créer les niveaux de détail des bâtiments et des véhicules.
