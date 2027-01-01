# Akwa Z0 — continuité du trajet à pied et en taxi

Document préparatoire pour T-231. Il définit trois parcours reproductibles qui
couvrent, ensemble, l'**annulation**, un **obstacle** et la **reprise à pied**.
Il est écrit hors ligne, sans lancer Godot ni aucun test : tout « résultat
attendu » ci-dessous est une attente déduite des sources locales, pas un
constat d'exécution. À rejouer en jeu pour transformer ces attentes en mesures.

## 1. Ce qui est préparé

- Trois parcours notés **P1**, **P2**, **P3** (§5 à §7). Chacun indique les
  étapes, l'action attendue, le résultat attendu et les inconnues propres au
  parcours.
- Un protocole commun (§4) : lancement, contrôles, position de départ, façon
  d'accepter ou de reporter l'appel, façon d'ouvrir et de fermer les écrans.
- Une grille de relevé (§8) à remplir lors d'une vraie exécution.
- Les inconnues transversales (§9) et les limites du document (§10).

## 2. Sources locales utilisées

| Source | Ce qu'elle apporte ici |
|---|---|
| `docs/AKWA_TAXI.md` | États du taxi de la demande à la descente ; ce qui est **implémenté** (`ride()`, `hail_taxi()`, circulation) et ce qui est **absent** (course joueur, `etat.taxi`, page téléphone taxi) ; refus `recherche`/`route`/`prix` ; absence d'annulation taxi. |
| `docs/AKWA_OBSTACLES.md` | Seuils vérifiés : sol `y=0`, bande piétonne `x≈6..7,5`, façades `|x|=9,55`, capsule joueur, bornes `z=±89,6` / `x=±34,6`, portail `_gate`, voies véhicules `x=±2,15`, passages entre immeubles, mobilier, ce qui n'est pas un obstacle. |
| `docs/MODE_EMPLOI.md` | Lancement `godot --path prototypes/ville_3d` et table des contrôles. |
| `prototypes/ville_3d/README.md` | Contrôles utiles en jeu et limites connues de la scène (pas de conduite joueur, pas d'intérieurs). |
| `prototypes/ville_3d/main.tscn` + `monde_interface.gd` | Scène jouable ; `monde_interface.gd` étend `world.gd`, branche l'interface, la mission, la Carte et le téléphone. |
| `prototypes/ville_3d/world.gd` | Positions de départ, `setup_inputs()`, `action_use()`, `read_actions()`, `update_hud()`, marqueur de mission. |
| `prototypes/ville_3d/mission.gd` + `reglages/mission.gd` | Étapes `incoming → tour → portail → choice → boutique`, rayon de validation, textes et récompense. |
| `prototypes/ville_3d/player.gd` | Capsule (rayon 0,30 m, hauteur 1,76 m), couches de collision, `drive()`. |
| `prototypes/ville_3d/interface/interface.gd` | `traiter()` : `Échap` ferme l'écran, `Espace`/`Entrée` émet une demande, `E` change d'onglet quand un écran plein cadre est ouvert. |
| `prototypes/ville_3d/interface/etat.gd` | `commandes` ne contient que `["demarche"]` ; `taxi`, `vehicule`, `gps` existent mais restent vides. |
| `prototypes/ville_3d/interface/composants/telephone.gd` + `ecran_telephone.gd` | Téléphone 3D, page `appel` avec `E`/`R`, page `taxi` = maquette sans navigation ni action. |
| `prototypes/ville_3d/interface/ecrans/carte.gd` + `monde_interface.gd::_trajet()` | Carte des trajets : moyens calculés par `ride()`, sélection `Z/S`, aucune commande `y_aller`. |
| `prototypes/ville_3d/interface/composants/affichage.gd` | Bandeau taxi prêt (`_taxi()`), jamais alimenté : `etat.taxi` reste `{}`. |
| `prototypes/ville_3d/residents/pricing.gd` + `reglages/tarifs.gd` | `ride()` (devis, appelé par `monde_interface._trajet()`) et `hail_taxi()` (réponse pure, sans appelant) ; répliques de refus. |
| `docs/VIE_URBAINE.md`, `docs/TARIFS_ET_NEGOCIATION.md`, `docs/DECISIONS_RECENTES.md` | Attentes de conception : trajets taxi, prix annoncé, interruption possible, taxis commandables. |

## 3. Faits de la branche à ne pas confondre avec le scénario

- La **marche** et la **mission « Je suis devant. »** sont implémentées
  (`world.gd`, `mission.gd`, `monde_interface.gd`).
- Le **trajet en taxi du joueur n'existe pas** : `ride()` calcule un devis,
  `hail_taxi()` est une fonction pure sans appelant, `etat.taxi` n'est jamais
  rempli, la page `taxi` du téléphone est une maquette et `etat.commandes` ne
  propose pas `y_aller` (`docs/AKWA_TAXI.md`, « Implémenté aujourd'hui » et
  « Machine à états attendue »).
- Les taxis visibles sont de la **circulation ambiante**, pas un service de
  transport ; les chauffeurs taxi PNJ restent des abstractions de temps, pas
  des passagers dans une voiture (`docs/AKWA_TAXI.md`).
- Conséquence : les étapes « taxi » des parcours ci-dessous vérifient
  aujourd'hui l'**absence** de course et la **continuité à pied** autour des
  écrans de transport ; elles fixent aussi les attentes à contrôler le jour où
  la course sera branchée.

## 4. Protocole commun

### Lancement et contrôles

- Lancer `godot --path prototypes/ville_3d` (Godot 4.8 ; `docs/MODE_EMPLOI.md` §2).
  Relever la version de Godot, le système, et si un profil F2 existe déjà
  (`user://ville_vivante_config.json`, voir `docs/DEPANNAGE.md`).
- Contrôles utiles (`docs/MODE_EMPLOI.md`, `world.gd:157-165`) :
  `ZQSD`/`WASD`/flèches marcher, `Maj` courir, souris ou `IJKL` caméra,
  `Tab` téléphone, `E` examiner/accepter, `R` plus tard, `M` carte,
  `B` carnet, `C` changer de protagoniste, `F2` atelier, `Échap` fermer.
- Coordonnées : le document donne `(x, z)` en mètres dans le repère de la rue
  d'essai ; `y` reste au sol (`y≈0`).

### Position et mission au départ

- Le personnage actif par défaut est l'index 0, « Maya » sauf si le profil F2
  a renommé les protagonistes (`game_config.gd:16`, `world.gd:102-115`).
  Position de départ : `(x=6,5 ; z=0)` sur le trottoir droit
  (`world.gd:113`).
- La mission démarre à l'étape `incoming` (`mission.gd:12`). Pour
  **accepter** : `Tab` (téléphone sur page `appel`) puis `E`
  (`world.gd:242-247`, `monde_interface.gd:115-118`). Pour **plus tard** :
  `Tab` puis `R` (`world.gd:279-282`, `mission.gd:42-46`). `R` referme aussi
  le téléphone ; `mission.later()` n'est appelé que si l'appel est entrant.
- `E` d'acceptation ne referme **pas** le téléphone : il reste ouvert sur la
  page `messages` (`world.gd:242-247`, `monde_interface.gd:115-118`) ; `Tab`
  le range (`world.gd:260-262`). À l'étape `choice`, les choix `1`/`2` n'ont
  d'effet que téléphone ouvert (`world.gd:283-286`) : penser à `Tab` avant
  d'appuyer sur un chiffre, puis `Tab` pour ranger.
- Après acceptation, le marqueur `world.marker` suit l'étape active et
  l'objectif affiche la distance (`world.gd:623-629`,
  `monde_interface.gd:145-155`). La validation d'un repère se fait par `E` à
  moins du rayon F2 (2,4 m par défaut, `reglages/mission.gd:8,24`,
  `mission.gd:53-69`).
- `Tab` (téléphone) ne bloque pas le déplacement ; `M`/`B` (carte/carnet)
  mettent `menu_open` et arrêtent le mouvement jusqu'à fermeture
  (`monde_interface.gd:29-41`, `world.gd:295-301`,
  `interface/composants/telephone.gd:2`).

### Conventions de notation pour le relevé

Pour chaque étape, noter : `conforme` (oui/non/inconnu), la position
approximative `(x, z)`, la capture ou la phrase affichée utile, et tout
écart. Ne pas déduire un résultat d'un autre parcours.

## 5. Parcours P1 — appel reporté, obstacle maçonné, reprise à pied

**But** : vérifier qu'un report d'appel (annulation) ne bloque ni la marche ni
la reprise de la mission, et qu'une façade fait bien obstacle.

| # | Étape | Action | Résultat attendu (source) |
|---|---|---|---|
| 1 | Départ | Lancer le jeu, noter personnage actif et position | `(x≈6,5 ; z=0)` (`world.gd:113`) ; mission `incoming` (`mission.gd:12`) |
| 2 | Report | `Tab` puis `R` | Page `appel` puis fermeture ; `mission.later()` écrit « Appel manqué de Béa… » (`mission.gd:42-46`) ; `mission.owner` reste `-1`, aucun marqueur (`world.gd:623-629`) |
| 3 | Marche libre | Aller vers `(x≈-6,7 ; z=-30)` en traversant la chaussée | Traversée possible par un passage libre ; véhicules `x=±2,15` et passages piétons visuels `z=-47`/`z=64` sans feu dédié (`docs/AKWA_OBSTACLES.md`, accès rue) ; aucune validation de mission possible (`mission.gd:53-55`) |
| 4 | `E` hors mission | À moins de ~2,4 m de la tour vitrée, presser `E` | Rien : `mission.interact()` exige `character==owner` et `TARGETS` ne contient pas `incoming` (`mission.gd:53-55`) |
| 5 | Obstacle | Tenter d'entrer dans la façade `TOUR BLEUE`/`BOULANGERIE` vers `x≈-9,55` | Arrêt à la boîte de bâtiment, pas de traversée (`docs/AKWA_OBSTACLES.md`, seuils vérifiés ; `city.gd:345-358` cité là-bas). Contournement possible par le passage `z≈-22 à -18,5` (3,5 m) si besoin (`docs/AKWA_OBSTACLES.md`, passages) |
| 6 | Reprise | Revenir près du départ, `Tab` puis `E` puis `Tab` pour ranger ; marcher à `tour`, `E` ; marcher à `portail`, `E` | `mission.accept()` passe à `tour` puis `portail` puis `choice` (`mission.gd:34-40,60-69`) ; le marqueur suit l'étape (`world.gd:623-629`) ; aucune téléportation ni perte d'étape |

**Résultat attendu global** : l'annulation par `R` n'empêche ni de marcher ni
de reprendre ; la façade bloque ; les interactions de mission ne se déclenchent
qu'après acceptation.

**Inconnues propres au parcours** : le texte « Appel manqué » est écrit dans
`mission.note` et `ecran.fil`, mais la page `appel` ne rend pas `fil`
(`ecran_telephone.gd:121-134` vs `85-111`) : sa visibilité réelle est à
vérifier. Le passage de 3,5 m côté gauche et la caméra rapprochée sont à
observer. La météo et le trafic du moment peuvent modifier le croisement.

## 6. Parcours P2 — devis de transport, héler impossible, obstacle du portail, reprise à pied

**But** : vérifier la continuité autour des écrans de transport et documenter
que la course taxi n'existe pas encore, tout en fixant les attentes d'annulation
et de reprise pour une future implémentation.

| # | Étape | Action | Résultat attendu (source) |
|---|---|---|---|
| 1 | Point de hélage | Marcher sur le trottoir droit face à la chaussée, par ex. `(x=6,5 ; z=20)` entre `PAPETERIE` et le portail | Position licite sur la bande `x≈6..7,5` (`docs/AKWA_OBSTACLES.md`) ; on peut tourner la caméra vers la route sans entrer dans un lot |
| 2 | Comparer | `M` pour ouvrir la Carte, `Z`/`S` pour changer de moyen ; laisser la Carte ouverte | La Carte affiche les moyens calculés par `ride()` pour Akwa→Bonapriso, appelée via `_trajet()` à l'ouverture (`monde_interface.gd:36-38,211-222`, `carte.gd:79-90`) ; `Z/S` change la sélection (`carte.gd:33-35`) ; `Espace`/`Entrée` n'a aucun effet de réservation car `commandes=["demarche"]` (`etat.gd:26`, `monde_interface.gd:68-70`, `carte.gd:13,22-23`) ; `menu_open` bloque le déplacement jusqu'à fermeture (`monde_interface.gd:29-41`) |
| 3 | Annulation du choix | `Échap`, une seule fois | `ui.fermer()` puis `menu_open=false` (`interface.gd:60-66,80-82`, `monde_interface.gd:29-34`) ; l'écran étant encore ouvert, la touche est consommée par l'interface et ne touche pas la capture de la souris (`world.gd:249-258` ne la voit pas) ; aucun débit (`poche` ne change que par `_demande`/`depenses`, `monde_interface.gd:63-65,68-81`). Ne plus presser `Échap` une fois rue : sans écran ouvert, il alternerait la capture de la souris (`world.gd:253-257`) |
| 4 | Obstacle | Marcher vers le portail et tenter de franchir la grille vers `x≈9,8`, `z≈11,6..19,4` | Blocage par grille/murets (`docs/AKWA_OBSTACLES.md`, seuils portail ; `city.gd:408-423` cité là-bas). L'ouverture sud de 0,85 m (`z≈24,15..25`) est un cas à part, résultat inconnu tant qu'il n'est pas testé |
| 5 | Tentative de course | Sur le trottoir, `E` hors repère ; `Tab` ; chercher une page taxi | `E` ne fait rien hors mission (`mission.gd:53-55`) ; `Tab` n'ouvre que `appel`/`messages` (`monde_interface.gd:115-118`) ; la page `taxi` est une maquette sans navigation (`ecran_telephone.gd:185-203`) ; aucun bandeau `etat.taxi`, aucun taxi ne s'arrête, aucun prix débité (`docs/AKWA_TAXI.md`) |
| 6 | Reprise à pied | Après `Échap`/`Tab`, reprendre la marche vers un repère ou le départ | Contrôles normaux ; aucune position « en taxi » ; étape de mission intacte |

**Résultat attendu global (branche actuelle)** : seul le devis est calculé ; la
continuité exigée pour une future course est : annulation avant départ = aucun
débit ni déplacement forcé, reprise à pied depuis la même position, refus
`recherche`/`route`/`prix` sans verrouillage (`docs/AKWA_TAXI.md`,
`residents/pricing.gd:91-100`).

**Inconnues propres au parcours** : points d'arrêt réels d'un taxi, véhicule
assigné, durée et prix effectivement débités, convention de touches du futur
bandeau (`affichage.gd:163` affiche `Q D Z S E R`, en conflit possible avec les
déplacements et `interact`, `world.gd:157-165,242-247`).

## 7. Parcours P3 — mission à pied longue, obstacle mobile, interruption d'écran, reprise

**But** : vérifier la continuité « à pied » sur un trajet plus long, avec un
obstacle mobile (véhicule) et une interruption volontaire d'écran, sans prendre
de taxi.

| # | Étape | Action | Résultat attendu (source) |
|---|---|---|---|
| 1 | Départ, report puis acceptation | `Tab`,`R` (« Plus tard »), puis `Tab`,`E`, puis `Tab` pour ranger | `mission.later()` puis `mission.accept()` → étape `tour` (`mission.gd:34-46`) ; après `E` le téléphone reste ouvert sur `messages` (`world.gd:242-247`, `monde_interface.gd:115-118`) et le second `Tab` le range (`world.gd:260-262`) ; marqueur visible (`world.gd:623-629`) ; la marche reste possible entre les deux |
| 2 | Tour | Marcher de `(6,5 ; 0)` vers `(-6,7 ; -30)`, traverser la chaussée, presser `E` à moins de 2,4 m de la tour | Traversée par un passage libre ; véhicules `x=±2,15` comme obstacles mobiles (`docs/AKWA_OBSTACLES.md`, seuils véhicules ; `traffic_vehicle.gd` cité là-bas) ; `E` à portée → étape `portail` (`mission.gd:60-63`) : le marqueur doit passer à `portail` AVANT tout détour, sinon la tour devient hors de portée (`mission.gd:53-59`) ; pas de feu piéton, la circulation freine devant les personnes (`docs/AKWA_OBSTACLES.md`, accès rue) |
| 3 | Obstacle fixe | Sur le côté droit, longer `PAPETERIE`/`AUDIO PHOTO` et tenter d'entrer dans une vitrine ou une enseigne | Pas d'entrée : vitrines/enseignes sans collision propre, arrêt à la façade `|x|=9,55` (`docs/AKWA_OBSTACLES.md`, non-obstacles et lots commerces) |
| 4 | Portail et choix | Revenir vers `portail` `(6,7 ; 12)`, `E` ; `Tab` puis `1`, puis `Tab` pour ranger | `E` à portée → `choice` (`mission.gd:64-66`) ; `Tab` ouvre la page `messages` avec les deux réponses (`monde_interface.gd:114-118`) ; `1` n'agit que téléphone ouvert (`world.gd:283-286`) → `boutique` (`mission.gd:75-77`), le marqueur revient alors sur la boutique (`world.gd:623-629`) ; l'étape `boutique` reste un repère de trottoir, pas un intérieur (`docs/AKWA_OBSTACLES.md`, accès commerce) |
| 5 | Interruption | En chemin, ouvrir `M` ou `Tab`, comparer ou lire, puis `Échap`/`Tab` pour refermer sans choisir | Fermeture sans effet sur position ni étape ; le monde continue pendant le téléphone (`interface/composants/telephone.gd:2`, `world.gd:262`) ; `menu_open` ne vaut que pour les écrans plein cadre (`monde_interface.gd:29-41`) |
| 6 | Reprise à pied | Continuer vers le repère actif et valider `E` si à portée | Distance restante cohérente, pas de retour au départ ; récompense seulement à la fin (`mission.gd:84-90`, `monde_interface.gd:191-194`) |

**Résultat attendu global** : la marche reste continue malgré écrans,
véhicules et façades ; les seules interruptions sont celles prévues (appel,
choix, écrans).

**Inconnues propres au parcours** : densité de trafic au moment du test,
comportement de la caméra dans les passages étroits (`z≈24,15..25` ou
`z≈35..37`), gêne visuelle éventuelle de passants/résidents (couche 0, pas de
collision mais présence sur le trottoir, `docs/AKWA_OBSTACLES.md`). Oublier
`E` à la tour laisse la mission à `tour` : le portail ne peut alors pas
ouvrir le choix, la tour étant hors de portée (`mission.gd:53-69`) — cas à
surveiller lors du relevé.

## 8. Grille de relevé à remplir en jeu

| Parcours | Étape | Attendu | Observé | Conforme | Capture / note |
|---|---|---|---|---|---|
| P1 | report `R` | appel manqué, pas de marqueur | | | |
| P1 | marche vers tour | traversée libre, `E` sans effet | | | |
| P1 | façade | arrêt `|x|≈9,55` | | | |
| P1 | reprise | `tour → portail → choice` | | | |
| P2 | carte | moyens + prix, pas de réservation | | | |
| P2 | `Échap` | retour rue, pas de débit | | | |
| P2 | portail | grille bloquée ; ouverture 0,85 m | | | |
| P2 | héler | aucun service taxi | | | |
| P3 | acceptation | `tour`, téléphone rangé par `Tab` | | | |
| P3 | tour | `E` à 2,4 m → `portail`, marqueur suit | | | |
| P3 | véhicules | attente/traversée sans collision | | | |
| P3 | vitrine | pas d'entrée | | | |
| P3 | choix | `Tab`,`1`,`Tab` → `boutique` | | | |
| P3 | interruption | écran fermé, étape intacte | | | |
| P3 | fin | `E` à portée, pas de téléportation | | | |

Compléter aussi : version Godot, OS, profil F2 utilisé (noms, rayon de mission,
vitesse marche/course, qualité), heure de jeu au lancement, météo et trafic
constatés.

## 9. Inconnues transversales

- **Taxi joueur absent** : `ride()` est appelé en jeu — `_trajet()` l'invoque
  à chaque ouverture de la Carte (`monde_interface.gd:36-38,211-222`,
  `docs/AKWA_TAXI.md`) pour calculer les devis affichés ; `hail_taxi()` reste
  une fonction pure sans aucun appelant et la course joueur n'existe pas :
  `etat.taxi`, `vehicule` et `gps` restent vides, la page `taxi` est une
  maquette et `y_aller` n'existe que dans les exemples
  (`interface/exemples.gd:52`). Les parcours P2 vérifient donc une absence et
  des attentes, pas un trajet réel.
- **Annulation taxi future** : aucune transition d'annulation n'existe ; le
  bandeau `_taxi()` affiche des touches `Q D Z S E R` qui recouvrent déjà
  déplacement, interaction et « plus tard » (`affichage.gd:163`,
  `world.gd:157-165,242-247,279-282`). La convention reste à définir.
- **Collisions internes des GLB** : non décompilées ; seules les boîtes posées
  par `city.gd` sont garanties (`docs/AKWA_OBSTACLES.md`, limites).
- **Réglages F2** : rayon de mission, vitesses, noms, tarifs et qualité peuvent
  changer les seuils ; noter le profil utilisé.
- **Dynamiques** : météo, pluie, heure de pointe, pénurie, police et
  embouteillage peuvent modifier temps de trajet et comportements ; ne pas les
  confondre avec un défaut de continuité.
- **Automatisation** : `godot --headless --path prototypes/ville_3d --script
  verify.gd -- --verify` couvre déjà mission et une façade
  (`docs/AKWA_OBSTACLES.md`, checklist 1) mais pas ces parcours ; non lancé ici.

## 10. Limites de ce document

- Préparation documentaire uniquement : aucun lancement Godot, aucune capture,
  aucun test, aucun résultat inventé.
- Les « résultats attendus » sont des attentes déduites des sources ; ils ne
  prouvent pas le critère VV-03 (« trajet en taxi avec coût et arrivée
  corrects », `docs/CAHIER_DES_CHARGES.md`) tant que la course n'est pas
  implémentée.
- Les branches en revue (conduite T-127/T-228, intérieurs T-128, commandes
  T-163/T-166/T-167) peuvent ajouter des seuils ou des transitions ; ce
  document décrit la branche courante au 2027-01-01.
