# Guide du joueur - Ville Vivante

25 décembre 2026

Ce guide décrit uniquement ce qui est documenté ou vérifié dans le prototype. Il ne présente pas les objectifs futurs comme disponibles en jeu.

## 1. Démarrer le prototype

Depuis la racine du dépôt :

```sh
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --path prototypes/ville_3d
```

Avant le premier lancement, exécute la commande d'import en tête. Elle prépare les textures et peut prendre plusieurs minutes ; elle ne remplace pas le lancement suivant du jeu. Le moteur attendu est Godot 4.8. [1, 16]

Pour le vérifier par commande, depuis la racine :

```sh
GODOT=chemin/vers/godot bash scripts/verifier-ville.sh
```

Le guide d'installation indique cette procédure, mais les captures et les résultats ne valent pas une validation sur une carte graphique réelle. [1, 2]

## 2. Se déplacer et regarder

| Action | Commandes | Source |
|---|---|---|
| Marcher vers l'avant | Z ou W | [3, 4] |
| Marcher vers l'arrière | S | [3, 4] |
| Aller à gauche | Q en AZERTY ou A en QWERTY | [3, 4] |
| Aller à droite | D | [3, 4] |
| Marcher avec les flèches | Flèche haut, bas, gauche, droite | [3, 4] |
| Courir | Maj gauche ou Maj droit | [3, 4] |
| Regarder | Souris, ou I (haut), K (bas), J (gauche), L (droite) | [3, 4] |
| Changer de protagoniste | C | [3, 4] |
| Libérer ou capturer le pointeur | Échap | [3] |

ZQSD et WASD sont tous pris en charge. Le personnage peut continuer à marcher avec le téléphone ouvert : l'écran ne déclenche pas de pause. En revanche, l'ouverture du carnet ou de la carte met `movement` à zéro tant que l'écran plein cadre reste ouvert ; le monde continue de tourner derrière l'écran. [3, 4, 5]

Dans la rue, Échap bascule alternativement entre le pointeur visible et le pointeur capturé. Cette touche est aussi utilisée pour fermer les écrans, selon le contexte. [3, 4]

## 3. Téléphone

### Ouvrir ou fermer

Appuie sur **Tab** pour sortir ou ranger le téléphone. Le monde continue derrière l'appareil : aucune pause n'est déclenchée. Le personnage peut encore se déplacer pendant qu'il tient le téléphone. [3, 4, 5]

Dans les écrans du carnet et du téléphone, **Échap** ferme l'écran et revient à la rue. [4, 5]

### Écrans visuels disponibles

L'écran montre des applications nommées **Messages, Appels, Taxi, MoniSawa, Kongossa, Carte, Photos et Réglages**. Elles servent à présenter les contenus du prototype : conversations, appels, commande visuelle de taxi, portefeuille fictif, réseau social fictif, carte, photos et choix d'accessibilité. [6, 7]

Au 25 décembre 2026, ces écrans sont surtout une interface démonstrative reliée à une partie réelle limitée : ne présume pas que tous les paiements, toutes les conversations, tous les appels, toutes les commandes ou tous les onglets sont jouables bout en bout. [5, 7, 8]

### Appel de mission

Lorsqu'un appel de mission est arrivé et que le téléphone est ouvert :

| Action | Touche | Effet documenté | Source |
|---|---|---|---|
| Décrocher | E | Accepter l'appel ou avancer la mission | [3, 4, 5] |
| Différer | R | Reporter ou fermer l'appel | [3, 4, 5] |
| Premier choix | 1 | Choisir la première réponse proposée | [3, 4, 5] |
| Deuxième choix | 2 | Choisir la seconde réponse proposée | [3, 4, 5] |

Les réponses sont affichées dans la conversation lorsqu'elles sont disponibles. [6]

## 4. Carnet, carte et écrans

| Action | Touche | Effet | Source |
|---|---|---|---|
| Ouvrir le carnet | B | Affiche les missions, comptes, dettes ou pages liées au carnet | [1, 4, 5] |
| Ouvrir la carte | M | Affiche la carte et les trajets | [1, 4, 5] |
| Naviguer dans un écran | Flèches ou ZQSD/WASD | Déplace la sélection | [4, 9] |
| Onglet précédent | A en AZERTY ou Q en QWERTY | Passe à l'écran précédent | [4, 9] |
| Onglet suivant | E | Passe à l'écran suivant | [4, 9] |
| Valider | Espace ou Entrée | Exécute la demande affichée | [4, 9] |
| Fermer | Échap | Retourne à la rue | [4, 5] |

Dans les écrans, la disposition des touches peut suivre AZERTY ou QWERTY selon le réglage d'accessibilité. Cette option permet de choisir les touches de sélection, mais elle ne modifie pas encore toutes les préférences entre deux parties. [9, 10]

Le carnet contient trois pages dans la démonstration : situation, comptes et missions. Les informations de comptes suivent les mouvements enregistrés par l'écran. [5, 9]

Avec le carnet ou la carte ouvert, le personnage s'arrête. Fermer l'écran avec Échap remet la rue au premier plan et autorise de nouveau les mouvements. [3, 4, 5]

## 5. Interagir avec les passants

| Situation | Touche | Effet | Source |
|---|---|---|---|
| Examiner un repère proche | E | Examine le repère de mission lorsqu'il est assez proche | [3] |
| Saluer | G | Salue un personnage ou prépare une interaction | [1, 3, 4] |
| Répondre à une interpellation | H | Accepte la rencontre | [3, 4, 11] |
| Décliner une interpellation | N | Refuse la rencontre | [3, 4, 11] |

Dans la rue, Échap libère ou capture le pointeur de la souris. Cette bascule ne remplace pas les touches de rencontre : une interpellation est acceptée avec H ou refusée avec N. [3, 11]

Une interpellation peut être ignorée en continuant à marcher ou en changeant de protagoniste. Les rencontres ne sont pas promises : un contexte favorable crée une possibilité de tirage. Une offre expire après sa durée virtuelle. [11]

Une fenêtre d'interpellation est courte et peut être portée par un passant déjà présent dans la rue ; aucun passant n'est créé spécialement devant le joueur pour la rencontre. [11]

## 6. Mission « Je suis devant »

La mission de démonstration a pour scénario une cliente qui cherche un atelier et demande au joueur de retrouver le portail noir de Samuel. Le joueur doit se rendre au repère indiqué, chercher Samuel pendant son service, puis répondre aux choix proposés. [12]

Les règles Python de `MissionRuntime` permettent d'accepter, suspendre ou reprendre une mission : les étapes déjà réussies ne doivent pas être payées une seconde fois, et une tentative ultérieure incompatible avec l'état est refusée. Cette suspension/reprise n'est pas encore une commande livrée depuis la scène jouable du prototype. [12, 18]

Les lieux, horaires et montants de la mission sont fictifs. Ils constituent un protocole de test, pas une réservation ou un tarif réel. [12]

## 7. Atelier F2

Appuie sur **F2** pour ouvrir l'atelier. **Échap** ou **Fermer sans appliquer** referme l'atelier. Une édition volontaire suspend l'horloge et les mouvements ; une rencontre spontanée ne suspend pas le jeu. [10, 11]

Dans l'atelier :

1. Choisis une page ou utilise la recherche.
2. Modifie les champs disponibles.
3. Choisis **Enregistrer** pour valider l'ensemble et appliquer la configuration.
4. Une valeur refusée ouvre la page concernée et indique le réglage fautif.
5. **Rétablir cette page** prépare un brouillon ; il faut encore enregistrer.

Ces règles sont vérifiées dans les tests locaux : ouvrir l'atelier sans toucher à rien ne modifie aucune valeur, les profils anciens sont migrés et les identifiants restent stables. [10]

Les principales pages disponibles sont :

| Page | Réglages principaux | Effet | Source |
|---|---|---|---|
| Personnages principaux | Trois noms provisoires Maya, Idriss et Nadia | Change le nom affiché, pas le personnage ni sa mission | [10, 11] |
| Temps et rythme | Durée réelle d'une journée, tirages, repos global et repos des passants | Applique aux futurs tirages | [10, 11] |
| Déplacement et caméra | Marche, course, distance et champ de caméra, souris | Immédiat | [10] |
| Passants et conversations | Noms, réponses, tenues, teint, phrases entendues, allure | Immédiat sans recréer la personne | [10] |
| Mission « Je suis devant » | Titre, contact, textes, lieux, distance, récompense | Immédiat avec avancement conservé | [10] |
| Horaires, affluence et coupures | Heures, affluence, coupures hebdomadaires ou uniques | Immédiat | [10] |
| Véhicules et circulation | Flotte, plaque, peinture, taxi, sens, vitesse, reprise, freinage, solidité | Refait la flotte seulement si sa composition change | [10] |
| Prix et négociation | Prix, facteurs et marges configurés | S'applique au prochain prix demandé | [10, 13] |
| Réputation, population et police | Montants, durées et seuils des trois systèmes | Immédiat | [10, 14] |
| Affichage en jeu | Mini-carte, lieu affiché, alertes | Immédiat | [10] |
| Graphismes | Qualité et paramètres graphiques disponibles | Immédiat | [10] |
| Météo et ambiance | Mode, intensité, vent, brouillard, pluie, gouttes, circulation | Immédiat | [10, 15] |
| Rue et enseignes | Bâtiments détaillés, usure, texte des enseignes | Immédiat, sauf les bâtiments détaillés dont l'effet attend le prochain lancement | [10] |
| Modèles détaillés | Personnages et véhicules disponibles | Immédiat | [10] |

Les réglages sont enregistrés localement dans `user://ville_vivante_config.json`. Un profil erroné conserve les réglages valides, ajoute les défauts connus et affiche l'erreur dans l'atelier. L'écriture temporaire est remplacée seulement après une écriture complète. [10]

### Limites actuelles de l'atelier

L'atelier ne permet pas encore de modifier l'ordre des étapes d'une mission, de créer une mission ou un passant, d'ajouter ou supprimer des rencontres, ni de définir de nouveaux trajets, formes de véhicules, corps ou animations. [10]

Les choix du menu Réglages d'accessibilité ne sont pas tous enregistrés entre deux parties. [10]

## 8. Argent, transport et négociation

La décision de conception prévoit des FCFA entiers et trois portefeuilles pour le joueur : poche ou espèces, compte mobile fictif et banque. Dans l'état actuel de l'interface, les trois soldes sont initialisés à zéro : ils ne constituent pas encore un système économique jouable. Ils sont un modèle prévu, pas une caisse, un paiement ou une sauvegarde complète déjà reliés à la scène. [17, 8]

Les exemples de prix dans le prototype sont des estimations à faire vérifier par des habitants de Douala. Un taxi partagé, un dépôt ou une moto-taxi peuvent avoir des prix différents selon la distance, la nuit, la pluie, la pointe, la pénurie de carburant et le quartier. Les pourcentages de variation sont des estimations, pas des relevés officiels. [13]

La négociation de prix existe dans les modules de jeu et dans l'atelier, mais un achat réel avec inventaire et écran complet n'est pas encore livré dans toutes les scènes. Le guide ne présente donc pas cette négociation comme une fonction complète partout dans la ville. [13]

## 9. Limites de la version actuelle

- Aucun élément ne prouve les images par seconde sur une carte graphique réelle : les mesures du rendu ont été faites sous rendu logiciel. [1, 2]
- La version web n'a pas été validée avec le nouveau rendu. [1]
- Les boutiques n'ont pas d'intérieur accessible. [2]
- Il n'y a pas de conduite jouable, pas d'intérieur généralisé, pas de patrouilles visibles, pas de sauvegarde complète depuis la scène et pas de prise en charge confirmée de la manette. [1]
- La sauvegarde complète, les trajets étendus, les minutes continues, les modèles 3D détaillés, les animations complètes et un deuxième quartier ne sont pas tous livrés. [1, 11, 12, 14]
- Les bâtiments visibles sont des propositions originales, pas un relevé vérifié de toutes les rues. [1, 2]
- Les visuels conceptuels et les rendus hors moteur ne démontrent ni la qualité finale ni les FPS du jeu. [10, 15]
- Les prix, la fréquence météo et les données de Douala sont à calibrer ; les textes de camfranglais ou les termes locaux ne constituent pas des transcriptions attribuées à une personne réelle. [13, 15]

## 10. Sources locales

[1] `docs/MODE_EMPLOI.md` — installation, commandes de jeu, écrans, règles à préserver, contrôles connus.

[2] `docs/ARCHITECTURE_DOUALA.md` — état du rendu, réglages F2, limites connues et absence d'intérieur.

[3] `prototypes/ville_3d/world.gd` — touches, mouvement, caméra, téléphone, rencontre et changement de personnage.

[4] `prototypes/ville_3d/monde_interface.gd` — traitement des touches B, M, Échap et fermeture des écrans.

[5] `prototypes/ville_3d/verify.gd` et `prototypes/ville_3d/interface/test_interface.gd` — tests du téléphone sans pause, du mouvement, des missions, du carnet et des écrans.

[6] `prototypes/ville_3d/interface/composants/ecran_telephone.gd` — applications affichées et écrans visuels du téléphone.

[7] `prototypes/ville_3d/interface/exemples.gd` — données d'exemple du prototype ; ne sont pas toutes reliées à une partie réelle.

[8] `prototypes/ville_3d/interface/etat.gd` — données disponibles, onglets ouverts et commandes réellement reliées à l'état.

[9] `prototypes/ville_3d/interface/interface.gd` et `prototypes/ville_3d/interface/test_interface.gd` — navigation, AZERTY/QWERTY, validation et pages du carnet.

[10] `docs/CONFIGURATION_ET_EVENEMENTS.md` — fonctionnement de F2, pages, validation, profil local, limites et vérifications.

[11] `prototypes/ville_3d/world.gd`, `docs/CONFIGURATION_ET_EVENEMENTS.md` — rencontres, passants, cooldowns, H/N, frequence et unicité.

[12] `docs/MISSION_REFERENCE.md` — mission, progression, sauvegarde, lieux, horaires et limites des règles Python.

[13] `docs/TARIFS_ET_NEGOCIATION.md` — prix, négociation, transports, estimation et limites.

[14] `docs/HABITANTS.md` — réputation, population, police, démarches, argent fictif et limites.

[15] `docs/METEO_ET_ECLAIRAGE.md` — météo éditable, rendu, export hors moteur, tests et limites.

[16] `README.md` — import initial du projet Godot et lancement depuis la racine.

[17] `docs/DECISIONS_RECENTES.md` — décisions économiques, notamment FCFA entiers, cash, banque et portefeuille mobile fictif.

[18] `tools/mission_runtime.py` — règles Python d'acceptation, suspension, reprise et progression des missions ; elles ne sont pas toutes reliées à la scène jouable.
