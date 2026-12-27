# Commandes du trajet à pied puis en véhicule à Akwa

27 décembre 2026

Ce document compare les commandes déclarées par le prototype avec les scripts
réels. Il ne remplace ni les guides, ni les écrans visuels. Une absence
ci-dessous signifie que le code ne fournit pas cette entrée, pas que la touche
physique est indisponible dans une autre partie du dépôt.

## 1. Marche à pied

| Étape | Action Godot | Clavier | Manette | État réel |
|---|---|---|---|---|
| Avancer | `walk_forward` | Z, W ou Flèche haut | Aucune liaison | `world.gd` lit seulement les touches clavier |
| Reculer | `walk_back` | S ou Flèche bas | Aucune liaison | `world.gd` lit seulement les touches clavier |
| Aller à gauche | `walk_left` | Q, A ou Flèche gauche | Aucune liaison | Z en AZERTY et W en QWERTY sont indépendamment pris en charge |
| Aller à droite | `walk_right` | D ou Flèche droite | Aucune liaison | Z en AZERTY et W en QWERTY sont indépendamment pris en charge |
| Courir | `run` | Maj gauche ou Maj droit | Aucune liaison | `player.gd` choisit la vitesse de course si la condition physique le permet |
| Regarder latéralement | `look_left`, `look_right` | J, L | Aucune liaison | J tourne à gauche, L à droite |
| Regarder verticalement | `orbit_up`, `orbit_down` | I, K | Aucune liaison | I monte la caméra, K la baisse |
| Regarder librement | mouvement souris | Souris | Aucun axe | Godot applique la position relative de la souris au yaw et au pitch |

Le mouvement est obtenu avec `Input.get_vector(...)` puis transmis à
`Player.drive(...)`. Les touches ne sont pas traduites en deux systèmes
distincts : elles alimentent les actions mêmes utilisées pour obtenir le vecteur
de marche. [1, 2]

`setup_inputs()` efface toute liaison déjà existante pour ces actions puis
recrée uniquement des `InputEventKey`. Il ne crée donc aucune liaison
joypad/joystick. Les actions restant disponibles peuvent être utilisées par
d'autres parties du moteur, mais rien dans ce prototype ne les relie à une
manette pour la marche ou la caméra. [1]

### Vérifications courantes à pied

| Situation | Commande clavier | Manette | Référence |
|---|---|---|---|
| Ouvrir/fermer le téléphone | Tab | Absente | `world.gd` appelle `phone` |
| Examiner un repère proche | E | Absente | `world.gd` appelle `interact` |
| Saluer | G | Absente | `world.gd` appelle `greet` |
| Accepter une interpellation | H | Absente | `world.gd` appelle `encounter_accept` |
| Refuser une interpellation | N | Absente | `world.gd` appelle `encounter_decline` |
| Différer un appel | R | Absente | `world.gd` appelle `later` |
| Premier choix | 1 | Absente | `world.gd` appelle `choice_one` |
| Deuxième choix | 2 | Absente | `world.gd` appelle `choice_two` |
| Changer de protagoniste | C | Absente | `world.gd` appelle `switch_person` |
| Ouvrir l'atelier | F2 | Absente | `world.gd` appelle `configure_game` |
| Ouvrir le carnet | B | Absente | `monde_interface.gd` traite directement la touche |
| Ouvrir la carte | M | Absente | `monde_interface.gd` traite directement la touche |
| Libérer/capturer le pointeur | Échap | Absente | `_unhandled_input()` de `world.gd` |

Dans `read_actions()`, `interact` utilise l'étape courante de la mission et la
distance au repère ; l'action n'est pas une interaction générique. Un message
entrant est accepté avec E seulement lorsque le téléphone est ouvert. R ferme
ensuite l'appel ou reporte la mission selon l'étape. [1, 3]

## 2. Téléphone, carnet et carte

Tab ouvre ou ferme le téléphone en conservant le mouvement : `phone_open`
n'appelle pas de pause. Carnet et carte mettent `menu_open` à vrai et passent
le vecteur de mouvement à zéro ; le monde continue à tourner. Échap ferme
l'écran courant. [1, 4]

À l'intérieur du carnet ou de la carte, `interface.traiter()` accepte seulement
`InputEventKey` : les flèches sont les directions du jeu, Z/S/Q/D ou
W/S/A/D suivent le réglage AZERTY/QWERTY, A/Q change d'onglet, E avance
l'onglet suivant et Espace/Entrée valide. Aucun événement `Joypad` ou
`InputEventJoypad` n'est traité par cette fonction. [5]

La position de la main, les touches clavier et l'ouverture des écrans sont donc
seules présentes dans le chemin jouable actuel.

## 3. Taxi et trajet en véhicule

Le trajet actuel comporte deux niveaux de représentation :

1. **À pied** : la mission `Je suis devant` affiche un objectif, puis passe
   successivement aux étapes `tour`, `portail`, `choice` et éventuellement
   `boutique`. [3]
2. **Visuel de véhicule** : l'interface présente des données de taxi ou de
   conduite, mais elles ne sont pas reliées à un véhicule contrôlable.

Les prix et itinéraires du téléphone sont calculés par `monde_interface.gd`
pour les taxis partagés, motos-taxis et dépôts. Ils sont des données
réutilisées par l'affichage ; le code ne constitue pas un contrat de réservation
jouable. [4]

Dans l'écran Taxi, l'interface dessine une destination, un taxi nommé,
un prix convenu et le bouton textuel « Confirmer le dépôt ». Le bouton est
présent comme texte dessiné dans `ecran_telephone.gd` ; aucune liaison clavier
ou manette ni méthode de confirmation n'est définie à cet emplacement. [6]

Dans `interface/demo.gd`, les situations `02-heler-un-taxi` et
`06-au-volant` sont des captures statiques avec des données fictives. Elles
illustrent hélage, vitesse, rapport, carburant, GPS et avaries. La capture ne
contient pas de boucle de conduite ni d'entrée utilisateur. [7]

### Commandes absentes ou ambiguës

| Fonction annoncée ou suggérée | Clavier | Manette | Réalité vérifiable |
|---|---|---|---|
| Monter dans un taxi | Aucune commande | Aucune commande | Le trajet taxi n'est pas relié au monde physique |
| Descendre du véhicule | Aucune commande | Aucune commande | Aucun état joueur/véhicule ni action `enter_vehicle`/`exit_vehicle` |
| Accélérer | Aucune commande | Aucune commande | Aucun `VehicleBody3D` jouable ni action `accelerate` |
| Freiner | Aucune commande | Aucune commande | Aucune action `brake` ni action manette |
| Diriger | Aucune commande | Aucune liaison | Aucune action `steer_left`/`steer_right` |
| Utiliser le téléphone tout en conduisant | Impossible | Impossible | L'état « au volant » est une illustration, pas une scène jouable |
| Confirmer un dépôt Taxi | Écran non interactif | Aucune commande | `Confirmer le dépôt` est uniquement du dessin |
| Héler un taxi | Aucune commande | Aucune commande | Aucun véhicule joueur et aucune réaction à une demande |
| Ajuster le rapport ou le carburant | Aucune commande | Aucune commande | Aucun rapport moteur contrôlable |
| Suivre le GPS | Aucune commande | Aucune commande | GPS présenté comme données d'interface |

Les véhicules visibles dans la rue sont une circulation autonome. `traffic.gd`
avance les véhicules, calcule l'espace, limite la vitesse et freine devant les
obstacles ; ils ne passent pas sous le contrôle du joueur. [8]

`galerie.gd` peut assembler un conducteur dans un modèle de véhicule pour
montrer une pose « conduite », mais cette galerie permet de changer
l'aperçu visuel et ne définit pas de conduite jouable. [9]

## 4. Ambiguïtés à signaler

1. **La manette est décrite ailleurs comme prévue ou en démonstration, mais
   aucune commande actuelle n'est déclarée dans `setup_inputs()`.** Le code
   n'offre ni stick de déplacement, ni croix directionnelle, ni boutons face
   pour les actions.
2. **Les touches I/J/K/L ne sont pas documentées comme appartenant à l'espace
   caméra dans toutes les interfaces.** Elles sont des `InputMap` séparées,
   tandis que la souris a son propre chemin `_unhandled_input()`.
3. **Clavier AZERTY/QWERTY est cohérent en partie :** Z/W, Q/A et D sont liés
   dans la rue, puis l'interface possède son propre remplacement de Z/S/Q/D ou
   W/S/A/D selon son réglage. Cela ne prouve pas qu'une touche soit identique
   sur toutes les pages.
4. **Le trajet en taxi est principalement une illustration.** Le calcul des
   prix existe dans `residents/pricing.gd`, mais l'interface Taxi ne confirme
   rien et la circulation ne peut pas être conduite.
5. **« Au volant » ne doit pas être présenté comme une action disponible.**
   C'est une situation de démonstration dans `interface/demo.gd`, distincte du
   prototype de jeu continu dans `world.gd`.

## Sources locales

[1] `prototypes/ville_3d/world.gd` — `setup_inputs()`,
`read_actions()`, `_unhandled_input()` et `_physics_process()`.

[2] `prototypes/ville_3d/player.gd` — `drive()`, vitesses de marche/course
et mouvement physique du personnage.

[3] `prototypes/ville_3d/mission.gd` — états `tour`, `portail`, `choice`,
`boutique` et validation par distance.

[4] `prototypes/ville_3d/monde_interface.gd` — `_trajet()`, téléphone, carnet,
map et transmission des données de jeu.

[5] `prototypes/ville_3d/interface/interface.gd` — `traiter()`, navigation
clavier des écrans plein cadre.

[6] `prototypes/ville_3d/interface/composants/ecran_telephone.gd` —
dessin de l'application Taxi.

[7] `prototypes/ville_3d/interface/demo.gd` — situations taxi et conduite
présentées comme captures.

[8] `prototypes/ville_3d/traffic.gd` — circulation autonome des véhicules.

[9] `prototypes/ville_3d/galerie.gd` — assemblage visuel du conducteur,
sans boucle de conduite jouable.
