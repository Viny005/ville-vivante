# Captures de comparaison — tenues et motos à Akwa

27 décembre 2026

Ce document prépare les comparaisons visuelles demandées. Il ne présente
aucune capture moteur inexistante comme une preuve et ne modifie pas les
scènes. Les valeurs d'éclairage, de météo et de cadrage sont des instructions
pour une reprise manuelle ou automatisée.

## 1. Base commune

La position de référence est une rue commerçante d'Akwa dans le prototype
continu, et non une adresse réelle. Z0 est une adaptation fictive : la géométrie
réelle ne doit pas être présentée comme une restitution photographique.

| Élément | Référence locale | État vérifiable |
|---|---|---|
| Rue et personnage jouable | `prototypes/ville_3d/main.tscn`, `world.gd`, `player.gd` | Scène locale |
| Tenues des personnages | `personnage_realiste.gd`, `galerie.gd`, `reglages_visuels.gd` | Galerie disponible |
| Météo | F2, `weather.gd`, `weather_state`, `update_rain()` | Ciel, pluie, humidité et flaques |
| Moto | `modeles/vehicules/moto_taxi.glb`, choix « Moto-taxi » dans `galerie.gd` | Modèle disponible |
| Pilote de la moto | `rodrigue_bendskineur.glb`, animation `Conduite_moto` | Présent uniquement dans la galerie |
| Passager | Aucun modèle, ancre, animation ou séance de montage identifiée | Preuve inexistante |

Le modèle détaillé peut être remplacé au-delà de 40 m par la silhouette simple,
valeur F2 par défaut. La capture rapprochée doit donc rester sous cette limite
et afficher les modèles détaillés.

## 2. Comparaison des tenues par temps sec

**But :** vérifier silhouette, couleurs, peau, cheveux, drapés, chevilles,
chaussures, ombres propres et lisibilité sur les facades d'Akwa.

### Préparation

1. Ouvrir `prototypes/ville_3d/galerie.tscn` dans Godot 4.8.
2. Choisir un protagoniste dans la liste en haut à gauche.
3. Dans le menu `Animation`, sélectionner `Repos` pour une pose neutre.
4. Sélectionner `neutre` dans `Expression`.
5. Capturer avec la caméra à environ `recul = 3.2` sur Maya, Idriss ou Nadia.
   Cette valeur est déjà le cadrage par défaut de la galerie pour une personne.
6. Garder la même position, rotation, distance, focale, fond et heure pour
   les variantes comparées.

### Contrôles

| Action | Clavier | Souris | Notes |
|---|---|---|---|
| Tourner autour du personnage | — | Bouton gauche | Rotation de la galerie |
| Reculer/rapprocher | — | Molette | Distance limitée à 0,7 m minimum |
| Ouvrir/fermer le téléphone | Tab | — | Prototype `world.gd`, pas la galerie |
| Ouvrir l'atelier | F2 | — | Changer les modèles et la météo |
| Marcher | Z/W avant, S arrière, Q/A gauche, D droite | — | Prototype `world.gd` |
| Courir | Maj gauche/droit | — | Prototype `world.gd` |
| Caméra latérale | J/L | — | J gauche, L droite |
| Caméra verticale | I/K | — | I monte, K baisse |
| Capturer | Capturer depuis Godot | — | Ajouter un nom de fichier stable |

Dans la galerie, ni le moteur du temps sec ni la pluie ne sont activés par
cette interface. Pour comparer les tenues sur la scène de rue, utiliser
`main.tscn`, placer les trois protagonistes dans le même plan,
forcer `mode = clear` dans F2, puis garder une pose immobile.

**Cadrage sec recommandé :**

| Plan | Cible | Distance |
|---|---|---|
| Détail tenue | Haut et visage | 1,5 à 2,5 m |
| Plan trois quarts | Personne complète, pieds inclus | 3 à 4 m |
| Plan contexte | Personne avec commerce ou trottoir | 6 à 10 m |

### Preuves déjà disponibles

- `docs/visuels/personnages-vehicules/galerie-maya-telephone.jpg` montre
  Maya en tenue jaune/bleue dans la galerie.
- `docs/visuels/personnages-vehicules/jeu-maya-rue.jpg` montre Maya dans
  une rue de prototype avec les éléments d'HUD.
- Ces fichiers sont des preuves locales de modèles actuels. Ils ne prouvent pas
  le comportement sous pluie ni une comparaison croisée des tenues.

## 3. Comparaison des tenues sous pluie

**But :** vérifier que l'humidité reste compatible avec la tenue, que les
couleurs ne boursouflent pas, que les gouttes et reflets ne masquent pas les
visages et que les ombres restent lisibles.

### Préparation

1. Ouvrir F2 dans `world.gd`.
2. Sélectionner le mode `storm` ou `rain`.
3. Garder une heure identique entre les captures.
4. Règler pluie visible, flaques, ciel couvert et humidité selon les niveaux
   suivants :

| Capture | Météo | But |
|---|---|---|
| P1 | `rain`, intensité moyenne | Tenue sans effet extrême |
| P2 | `storm`, intensité forte | Gouttes, contraste, visibilité |
| P3 | `rain` terminée, sol humide | Séchage et ombres mouillées |

5. Utiliser les mêmes protagonistes et le même plan que la série sèche.
6. Attendre l'arrivée à l'état demandé avant de prendre la capture.

La bascule `P` existe dans le banc de rendu `prototypes/banc_rendu/banc.gd`,
avec 0 pour sec et 0,85 pour pluie. Cette scène ne contient pas les personnages
actuels.

**Temps sec/pluie à tenir constants :** caméra, heure, qualité, résolution,
distance d'affichage, personnage, pose, exposition, ombre et réglage visuel.
Changer seulement la météo.

### Preuves manquantes

- Aucune capture locale paire sec/pluie pour Maya, Idriss ou Nadia.
- Aucune capture contrôlée montrant une tenue détaillée sous gouttes.
- Aucune preuve que les tissus changent réellement d'aspect avec l'humidité.
- Le code change l'asphalte, les flaques, la pluie et l'éclairage ; il ne fournit
  pas de tissu humide spécifique aux personnages.

## 4. Moto-taxi avec passager

**But :** préparer deux comparaisons stables de la moto : de près pour les
selle, guidon, pilote, passager, tissus et posture ; de loin pour la silhouette,
la distance visuelle, l'animation et l'intégration au trafic.

### Vue rapprochée

1. Ouvrir `prototypes/ville_3d/galerie.tscn`.
2. Choisir `Moto-taxi` dans la liste.
3. Garder le pilote `Rodrigue`, placé dans la scène par `galerie.gd`.
4. Utiliser l'animation `Conduite_moto`.
5. Choisir l'angle initial 1 radian, puis ajuster à gauche/droite avec la souris.
6. Faire débuter la série à `recul = 4.2`, qui est le cadrage par défaut du choix
   moto. Rapprocher jusqu'à 2 à 3 m pour les détails.

### Vue de loin

1. Garder la même pose, heure et qualité.
2. Augmenter la distance jusqu'à 8 à 12 m.
3. Centrer sur le centre de la moto, avec les roues et le guidon dans le cadre.
4. Éviter que le modèle détaillé passe sous la limite de 40 m.

La vue de loin doit permettre une comparaison avec les silhouettes simples qui
peuvent remplacer les modèles détaillés au-delà de la distance F2. Ne pas
comparer une capture de galerie avec une scène de rue sans indiquer la différence
de décor et d'éclairage.

### Contrôles disponibles

| Action | État vérifiable |
|---|---|
| Ouvrir la galerie | `galerie.tscn`, F6 dans Godot |
| Tourner autour | Clic gauche maintenu |
| Zoomer | Molette |
| Pilote | Rodrigue/`Conduite_moto` |
| Passager | Aucun contrôle ou nœud de passager |
| Conduite jouable | Aucun `VehicleBody3D` ni accélération/jauge/véhicule piloté |
| Position passager | Aucun emplacement vérifié dans le modèle |

### Preuves déjà disponibles

`docs/visuels/personnages-vehicules/galerie-moto.jpg` montre le pilote Rodrigue,
la moto rouge et le cadrage proche dans la galerie. Ce fichier ne contient pas
de passager.

### Preuves manquantes

- Moto avec passager, vue rapprochée.
- Moto avec passager, vue de loin.
- Moto avec passager sous pluie.
- Moto avec passager sous temps sec.
- Preuve de montage du passager sur le modèle `moto_taxi.glb`.
- Preuve d'animation synchronisée pilote/passager.
- Preuve de conduite réelle ou entrée manette/clavier.

## 5. Liste de capture à transmettre

Noms proposés pour éviter les doublons :

```text
akwa-tenue-maya-sec-detail.jpg
akwa-tenue-maya-pluie-detail.jpg
akwa-tenue-maya-sec-plan.jpg
akwa-tenue-maya-pluie-plan.jpg
akwa-moto-pilote-pres-detail.jpg
akwa-moto-pilote-loin-silhouette.jpg
akwa-moto-passager-pres-detail.jpg
akwa-moto-passager-loin-silhouette.jpg
```

Pour chaque fichier, conserver dans le journal de capture :

```text
Scène : galerie ou main
Personnage ou véhicule :
Heure :
Météo :
Humidité :
Qualité :
Distance d'affichage :
Position caméra :
Cible :
Résolution :
Focale/FOV :
Godot :
Capture retouchée : non
```

Une preuve valide doit être produite par le moteur. Un concept Blender, une
illustration ou une comparaison Photoshop ne compte pas comme capture Godot.

## 6. Limites vérifiées

- Les captures existantes ne démontrent pas la comparaison avant/après sous pluie.
- Les contrôles du jeu sont principalement clavier/souris ; aucune manette
  n'est reliée à `setup_inputs()`.
- La conduite de moto n'est pas une scène jouable : le modèle présent dans
  `galerie.gd` est un assemblage visuel avec un pilote.
- `AKWA_COMMANDES.md` confirme qu'il n'existe aucune commande de monter,
  descendre, accélérer, freiner ou diriger reliée à un véhicule joueur.
- Aucun test moteur n'a été lancé pour ce document. Cette page décrit des
  prises à faire, pas des résultats obtenus.

## Sources locales

- `docs/AKWA_COMMANDES.md`
- `docs/METEO_ET_ECLAIRAGE.md`
- `docs/PERSONNAGES_ET_VEHICULES.md`
- `prototypes/ville_3d/galerie.gd`
- `prototypes/ville_3d/personnage_realiste.gd`
- `prototypes/ville_3d/reglages_visuels.gd`
- `prototypes/ville_3d/world.gd`
- `prototypes/ville_3d/weather.gd`
- `prototypes/banc_rendu/banc.gd`
- `prototypes/banc_rendu/capture.gd`
