# Captures de comparaison — tenues et motos à Akwa

1er janvier 2027

Ce document prépare les comparaisons visuelles demandées. Il ne présente
aucune capture moteur inexistante comme une preuve et ne modifie pas les
scènes. Les valeurs d'éclairage, de météo et de cadrage sont des instructions
pour une reprise manuelle ou automatisée.

**Base locale décrite :** branche `copilot/local`, issue du commit
`8a3f97a` (PR #6). Cette base est antérieure aux lots ultérieurs portant sur
les tenues, les variantes de moto-taxi, le LOD ou le mode photo. Les
résultats ci-dessous ne doivent donc pas être attribués à ces lots.

## 1. Base commune

La position de référence est une rue commerçante d'Akwa dans le prototype
continu, et non une adresse réelle. Z0 est une adaptation fictive : la géométrie
réelle ne doit pas être présentée comme une restitution photographique.

| Élément | Référence locale | État vérifiable |
|---|---|---|
| Rue et personnage jouable | `prototypes/ville_3d/main.tscn`, `world.gd`, `player.gd` | Scène locale |
| Tenues des personnages | `personnage_realiste.gd`, `galerie.gd`, `reglages_visuels.gd` | Galerie disponible |
| Météo | F2, `weather.gd`, `weather_state`, `update_rain()` | Ciel, pluie, humidité et flaques |
| Moto | `modeles/vehicules/moto_taxi.glb`, choix « Moto-taxi » dans `galerie.gd` | Modèle disponible uniquement dans la galerie |
| Pilote de la moto | `rodrigue_bendskineur.glb`, animation `Conduite_moto` | Présent uniquement dans la galerie |
| Passager | Aucun modèle, ancre, animation ou séance de montage identifiée | Preuve inexistante |

Dans `main.tscn`, `world.gd` bascule certains corps détaillés vers une
silhouette simple au-delà d'une limite F2 de 40 m avec une marge de 3 m.
Les fichiers locaux actuels ne créent aucune silhouette simple de moto-taxi :
cette bascule ne s'applique donc pas à `moto_taxi.glb`, absent de la scène de
rue et de `traffic.gd`.

## 2. Comparaison des tenues par temps sec

**But :** vérifier silhouette, couleurs, peau, cheveux, drapés, chevilles,
chaussures, ombres propres et lisibilité sur les façades d'Akwa.

### Préparation galerie

1. Ouvrir `prototypes/ville_3d/galerie.tscn` dans Godot 4.8.
2. Choisir Maya, Idriss ou Nadia dans la liste en haut à gauche.
3. Dans le menu `Animation`, sélectionner `Repos` pour une pose neutre.
4. Sélectionner `neutre` dans `Expression`.
5. Capturer avec la caméra à environ `recul = 3,2` pour Maya, Idriss ou Nadia.
   Cette valeur est déjà le cadrage par défaut de la galerie pour une personne.
6. Garder la même position, rotation, distance, focale, fond et heure pour les
   variantes comparées.

### Contrôles de la galerie

| Action | Clavier | Souris | Notes |
|---|---|---|---|
| Tourner autour du personnage | — | Bouton gauche | Rotation de la galerie |
| Reculer/rapprocher | — | Molette | Distance limitée à `0,7`-`12,0 m` |
| Ouvrir/fermer le téléphone | — | — | Tab appartient à `world.gd`, pas à la galerie |
| Ouvrir l'atelier | — | — | F2 appartient à `world.gd`, pas à la galerie |
| Marcher/courir | — | — | Aucune commande dans la galerie |
| Caméra latérale | — | — | J/L appartiennent à `world.gd` |
| Caméra verticale | — | — | I/K appartiennent à `world.gd` |
| Capturer | Capturer depuis Godot | — | Ajouter un nom de fichier stable |

Dans `galerie.tscn`, aucune météo, heure, qualité ou distance d'affichage
temps réel n'est pilotable par F2. Les valeurs moto `angle = 1,0` et
`Conduite_moto` sont codées en dur dans `galerie.gd`.

### Contrôles de la rue `main.tscn`

| Action | Clavier | Souris/manette | Référence |
|---|---|---|---|
| Marcher | Z/W, S, Q/A, D | — | `world.gd` |
| Regarder latéralement | J/L | Mouvement souris | J/L : clavier ; aucune manette |
| Regarder verticalement | I/K | Mouvement souris | I/K : clavier ; aucune manette |
| Changer de protagoniste | C | — | Maya, Idriss et Nadia sont séparés au démarrage |
| Ouvrir/fermer l'atelier | F2 | — | Aucun axe de manette |
| Libérer/capturer le pointeur | Échap | — | `_unhandled_input()` de `world.gd` |

Dans F2, la page **Déplacement et caméra** expose la distance de caméra
(`1,5` à `8,0 m`, valeur par défaut `4,0 m`), la hauteur, le décalage
d'épaule, le champ de vision et la vitesse souris. Ces réglages ne sont pas les
bornes de la galerie, dont le recul atteint `12,0 m`.

Pour comparer les tenues sur la scène de rue, ouvrir `main.tscn`, changer de
protagoniste avec `C`, placer les personnages dans une zone commune par un
script de préparation si nécessaire, puis garder une pose immobile.
`main.tscn` utilise aussi `monde_interface.gd`, sous-classe de `world.gd`.

**Cadrage sec recommandé :**

| Plan | Cible | Distance |
|---|---|---|
| Détail tenue | Haut et visage | 1,5 à 2,5 m |
| Plan trois quarts | Personne complète, pieds inclus | 3 à 4 m |
| Plan contexte | Personne avec commerce ou trottoir | 6 à 8 m |

Au-delà de `8,0 m` dans `main.tscn`, utiliser seulement un script caméra
dédié et déclarer cette méthode dans le journal de capture ; elle n'est pas
atteinte par F2 ou la molette du jeu.

### Preuves déjà disponibles

- `docs/visuels/personnages-vehicules/galerie-maya-telephone.jpg` montre
  Maya en tenue jaune/bleue dans la galerie.
- `jeu-maya-rue.jpg`, `jeu-passants.jpg` et `jeu-visages.jpg` sont des captures
  moteur réelles sous **Pluie** : elles montrent respectivement Maya, onze
  personnages alignés et quatre personnages, avec le HUD
  `Commerces · Lun 11:42 · Pluie`, des gouttes visibles et une chaussée humide.
- Ces fichiers sont des preuves locales de modèles et de pluie actuels. Ils ne
  remplacent pas une paire contrôlée au même cadrage, à la même heure et avec
  les mêmes réglages.

## 3. Comparaison des tenues sous pluie

**But :** vérifier que l'humidité reste compatible avec la tenue, que les
couleurs ne boursouflent pas, que les gouttes et reflets ne masquent pas les
visages et que les ombres restent lisibles.

### Préparation

1. Ouvrir F2 dans `main.tscn` et conserver les réglages de la série sèche.
2. Dans **Météo du monde**, choisir `Pluie` pour P1 ou `Orage` pour P2.
3. Régler l'intensité maximale, les gouttes, les flaques et l'humidité du sol
   selon les objectifs ci-dessous.
4. Pour P3, choisir `Automatique`, puis attendre ou piloter une minute virtuelle
   située entre la fin de pluie et les 90 minutes de rétention
   (`DRY_LOOKBACK`). La cible est `rain <= 0,04` et `wetness > 0,08`.
   Les modes forcés `rain`, `storm` ou `clear` ne produisent pas un séchage
   progressif ; `clear` sèche immédiatement le sol.
5. La couverture nuageuse sous pluie est calculée automatiquement par
   `weather.gd` avec `cloud = clamp(rain * 1.03, 0, 1)`. Elle ne possède pas de
   champ F2 « ciel couvert ». **Nuages par temps sec (%)** existe seulement dans
   l'onglet **Graphismes** de F2.

| Capture | Météo | But |
|---|---|---|
| P1 | `rain`, intensité moyenne | Tenue sans effet extrême |
| P2 | `storm`, intensité forte | Gouttes, contraste, visibilité |
| P3 | `auto`, épisode terminé, sol humide | Séchage et ombres mouillées |

6. Utiliser les mêmes protagonistes, poses, caméra, qualité, résolution,
   distance d'affichage, exposition et ombres que la série sèche.
7. Attendre l'arrivée à l'état demandé ou relancer la scène avec le profil
   préparé. L'horloge démarre à `11:42` (`clock_anchor_minute = 702`) et
   avance continuellement dès que F2 est fermé : F2 ne fournit ni heure
   sélectionnable ni pause. Une procédure reproductible doit donc soit
   enregistrer/rejouer un script d'horloge, soit relancer la scène à `11:42`
   pour chaque prise.

La bascule `P` existe dans le banc de rendu `prototypes/banc_rendu/banc.gd`,
avec 0 pour sec et 0,85 pour pluie. Cette scène ne contient pas les personnages
actuels.

**Temps sec/pluie à tenir constants :** caméra, heure, qualité, résolution,
distance d'affichage, personnage, pose, exposition, ombre et réglage visuel.
Changer seulement la météo.

### Preuves manquantes

- Aucune capture locale par temps sec dans la rue pour Maya, Idriss ou Nadia.
- Aucune paire contrôlée sec/pluie au même cadrage, à la même heure et avec
  les mêmes réglages.
- Aucune nouvelle capture contrôlée montrant une tenue détaillée sous gouttes ;
  les captures existantes sous pluie sont des preuves générales, pas une paire.
- Aucune preuve que les tissus changent réellement d'aspect avec l'humidité.
- Le code change l'asphalte, les flaques, la pluie et l'éclairage ; il ne fournit
  pas de tissu humide spécifique aux personnages.

## 4. Moto-taxi avec passager

**But :** préparer deux comparaisons stables de la moto : de près pour la
selle, le guidon, le pilote, le passager, les tissus et la posture ; de loin
pour la silhouette, la distance visuelle, l'animation et l'intégration au trafic.

### Vue rapprochée

1. Ouvrir `prototypes/ville_3d/galerie.tscn`.
2. Choisir `Moto-taxi` dans la liste.
3. Garder le pilote `Rodrigue`, placé dans la scène par `galerie.gd`.
4. Utiliser l'animation `Conduite_moto`.
5. Choisir l'angle initial 1 radian, puis ajuster à gauche/droite avec la souris.
6. Faire débuter la série à `recul = 4,2`, cadrage par défaut du choix moto.
   Rapprocher jusqu'à `2,0`-`3,0 m` pour les détails.

### Vue de loin

1. La galerie n'expose ni heure, ni qualité, ni météo, ni réglage de pose moto.
   Noter ces limites dans chaque prise au lieu de les présenter comme
   comparables à `main.tscn`.
2. Augmenter le recul jusqu'à `12,0 m`, plafond vérifié de la galerie.
3. Centrer sur le centre de la moto, avec les roues et le guidon dans le cadre.
4. Ne pas annoncer de bascule à 40 m : elle n'existe pas dans `galerie.gd`,
   dont le recul maximum reste `12,0 m`.

Dans `main.tscn`, un modèle détaillé peut être remplacé au-delà de la limite
F2 par une silhouette simple. Dans cette base, cette règle concerne les corps
suivis par `world.gd`. `moto_taxi.glb` n'est ni instancié dans la rue ni doté
d'une silhouette simple. Ne jamais comparer directement une galerie avec une
rue sans indiquer la différence de décor et d'éclairage.

### Contrôles disponibles

| Action | État vérifiable |
|---|---|
| Ouvrir la galerie | `galerie.tscn`, F6 dans Godot |
| Tourner autour | Clic gauche maintenu |
| Zoomer | Molette, limite `12,0 m` |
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
- Instanciation de `moto_taxi.glb` dans `main.tscn` ou `traffic.gd`.
- Silhouette simple dédiée à la moto-taxi pour la bascule au-delà de la limite F2.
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
Commit (SHA) :
Méthode de rendu (forward_plus / gl_compatibility) :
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
`prototypes/banc_rendu/capture.gd` illustre l'enregistrement natif de fichier
`.png` avec `save_png()` ; les noms `.jpg` ci-dessus restent des conventions
de collecte jusqu'à validation du format réellement enregistré.

## 6. Limites vérifiées

- Les captures existantes ne démontrent pas une comparaison avant/après sous pluie
  au même cadrage.
- Les contrôles du jeu sont principalement clavier/souris ; aucune manette
  n'est reliée à `setup_inputs()`.
- La conduite de moto n'est pas une scène jouable : le modèle présent dans
  `galerie.gd` est un assemblage visuel avec un pilote.
- `AKWA_COMMANDES.md` confirme qu'il n'existe aucune commande de monter,
  descendre, accélérer, freiner ou diriger reliée à un véhicule joueur.
- `moto_taxi.glb` n'est pas instancié dans `main.tscn` ou `traffic.gd`, et
  aucune silhouette simple de moto n'est disponible dans cette base.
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
