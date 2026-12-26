# Audit d'accessibilité — Ville Vivante

Tâche T-135. Référence : VV-12 du cahier des charges (clavier AZERTY/QWERTY
remappable, manette, souris configurable, sous-titres, taille de texte,
contraste, volume séparé, réduction des secousses, pause hors cinématiques).

État relevé le 2026-12-26 sur `devin/local`, scène `prototypes/ville_3d`.
Pour chaque axe : ce qui existe, avec fichier et ligne, puis les défauts.
Aucun code n'est modifié par cet audit ; les corrections sont classées à la fin.

## 1. Contraste

Ce qui existe :

- Tout le texte de l'interface est dessiné par `VV.texte` / `VV.paragraphe`
  (`prototypes/ville_3d/interface/style.gd:120-143`). Posé sur la rue
  (`sur_rue=true`), il reçoit un contour sombre à deux passes
  (`style.gd:128-131`) et un voile radial sous les groupes de textes
  (`style.gd:75-87`, utilisé dans `interface/composants/affichage.gd:28,55,61,91,119,133,150,155,174,205`).
- Le réglage « Fond derrière les textes » ajoute un fond noir translucide
  derrière les textes de rue (`style.gd:56,126-127`, activé dans
  `interface/ecrans/reglages.gd:32-33`).
- Police et population ne se distinguent pas que par la couleur : icône
  gyrophare/oreille, nom du système, et les niveaux se comptent en points
  (`interface/composants/affichage.gd:70-101`, `interface/composants/mini_carte.gd:70-89`).
- Couleurs : `CRAIE #f4f5f0`, `GRIS #c3c8c1`, `TAXI #f6c62b`, `LATERITE #e0623a`,
  `WOURI #63c2ae`, `POLICE #7db4f2` (`style.gd:5-14`).

Défauts :

- **`paragraphe()` ignore `contraste_fort`.** Le fond noir n'est dessiné que
  dans `texte()` (`style.gd:126-127`) ; `paragraphe()` (`style.gd:135-143`)
  n'a pas la branche correspondante. Or les longs textes — sous-titres,
  motifs de police, paragraphes du carnet — passent presque tous par
  `paragraphe`. Le réglage « Fond derrière les textes » est donc partiel.
- **`GRIS #c3c8c1` sur fond clair** : le texte secondaire (notes, heures,
  détails) dépend entièrement du contour `Color(.02,.03,.03,.17)` peu opaque
  (`style.gd:128`). Sur un ciel clair ou un trottoir clair, le contraste peut
  rester faible malgré le voile.
- **Écran du téléphone en 3D** : les textes du fil, des messages et de
  l'argent sont rendus dans un `SubViewport` fixe de 540×1170
  (`interface/composants/telephone.gd:17-18`, `ecran_telephone.gd`) plaqué
  sur un téléphone 3D. Tailles aussi petites que 17 px
  (`ecran_telephone.gd:83,107,110,128,158`), lisibilité réelle non mesurée
  en jeu ; le contraste dépend de la texture de l'appareil.
- L'ancien HUD (`world.gd:418-474`, libellés de 13 à 22 px, ex.
  `district_label` en `#aebbb4` ligne 460) est masqué en jeu
  (`monde_interface.gd:20-22`) : il ne gêne pas, mais ses textes restent
  calculés pour les tests.

## 2. Taille du texte

Ce qui existe :

- Réglage « Taille du texte » : Normale / Grande / Très grande,
  `VV.echelle_texte` de 1.0 à 1.4 (`interface/ecrans/reglages.gd:6,32`),
  appliqué à toutes les tailles via `VV.taille` (`style.gd:113-114`) et aux
  touches (`style.gd:157`).

Défauts :

- **La mise en page ne suit pas l'échelle.** Les positions et espacements
  sont des constantes : par exemple quartier/heure/rue posés à `b-76`/`b-42`
  (`affichage.gd:31-33`, 34 px d'écart) alors qu'à l'échelle 1.4 un titre de
  40 px fait ~56 px de haut — chevauchement probable. De même le pas fixe de
  88 px de l'écran Réglages (`ecrans/reglages.gd:41-49`), les positions des
  sous-titres (`affichage.gd:60-63`) et des actions (`affichage.gd:130-137`).
- **`ecran_telephone.gd` dessine dans un viewport fixe** de 540 px de large
  (`telephone.gd:18`) : à « Très grande », les textes grossissent sans que la
  surface ne s'agrandisse — débordement et troncature probables, non vérifié
  visuellement.
- Le téléphone lui-même fait ~700×1050 px à l'écran
  (`telephone.gd:56-58`) : une partie des écrans vit dans un objet 3D de
  taille modeste.

## 3. Sous-titres

Ce qui existe :

- `etat.sous_titre` est alimenté par les répliques de rencontres
  (`encounters.gd:11-30`, via `monde_interface.gd:162-169`) et par les
  paroles de proximité / paroles surprises (`monde_interface.gd:170-174`).
- Affichage en bas d'écran avec nom du locuteur et texte
  (`affichage.gd:58-63`), masqué seulement quand `sous_titres==2`
  (`reglages.gd:8` : « Non »).
- Durée : `social_time` de 4 à 5 s (`world.gd:277`, `monde_interface.gd` via
  `social_time = 5.0` ligne 400 de world.gd).

Défauts :

- **« Dialogues et bruits » (niveau 1) ne change rien.** Aucun texte de
  bruit ambiant n'existe : la condition `sous_titres!=2` traite les niveaux
  0 et 1 à l'identique (`affichage.gd:59`). Le niveau 1 est un réglage sans
  effet.
- **Pas de système sonore sur cette branche** : aucun `AudioStreamPlayer` ni
  `AudioServer` dans `prototypes/ville_3d`. Les sous-titres de bruits et le
  « volume séparé » de VV-12 attendent la branche sons (PR #31, T-129).
- Pas de réglage de vitesse ou de durée des sous-titres ; 4-5 s fixes.
- Les réponses aux rencontres (`encounters.gd:111`) passent par
  `social_reply` (`world.gd:399`) : affichées, mais sans distinction
  visuelle avec les paroles surprises.

## 4. Touches et manette

Ce qui existe :

- Déplacements : `world.gd:157-173` enregistre des actions avec les deux
  dispositions — Z/S/Q/D **et** W/A (ex. `walk_forward:[KEY_W,KEY_Z,KEY_UP]`),
  plus les flèches. Marche, course (Shift), téléphone (Tab), interactions
  (E, G, H, N, R), choix (1, 2), changement de protagoniste (C), F2, regard
  souris et J/L, I/K (`world.gd:159-164`).
- Menus : navigation flèches + ZQSD/WASD selon le réglage « Clavier »
  AZERTY/QWERTY (`interface/interface.gd:17-21,77-87`).
- Souris : sensibilité et inversion axe vertical réglables dans l'atelier F2
  (`reglages/joueur.gd:17-18`, appliqués `world.gd:557-558`) ; distance,
  hauteur et épaule de caméra aussi (`reglages/joueur.gd:13-15`,
  `world.gd:555`). Échap capture/libère la souris (`world.gd:253-257`).

Défauts :

- **Aucune touche remappable** : les correspondances sont codées en dur dans
  `setup_inputs` (`world.gd:158-165`). Le réglage « Clavier » ne change que
  les lettres de navigation des menus, pas les actions de jeu.
- **Pas de manette** : aucun `InputEventJoypad*` dans le projet ;
  `interface/README.md:58` le dit explicitement.
- Tab (téléphone) peut entrer en conflit avec la navigation de focus des
  contrôles, à vérifier sur un vrai bureau.
- Échap a deux rôles (fermer un écran via `interface.gd:80-81`, libérer la
  souris via `world.gd:253-257`) : cohérent, mais non documenté dans le jeu.

## 5. Secousses de caméra

Ce qui existe :

- **Rien.** Aucun tremblement, aucune caméra secouée : `update_camera`
  (`world.gd:404-416`) place la caméra sans bruit ; aucun code « shake » /
  « trauma » / « impact » visuel dans le projet (les `apply_impact` de
  `traffic_vehicle.gd:264` et `vehicle_damage.gd:16` sont des dégâts de
  carrosserie, pas des secousses).
- Le réglage « Secousses de caméra » (Entières/Réduites/Aucune) existe dans
  l'écran Réglages (`ecrans/reglages.gd:10`) mais **est masqué en jeu** :
  `reglages.gd:20` ne l'affiche que si `"secousses"` figure dans
  `etat.commandes`, dont la valeur par défaut est `["demarche"]`
  (`interface/etat.gd:31`) et que `monde_interface.gd` ne complète jamais.
  `interface/README.md:58` : « Les secousses de caméra et la langue des
  dialogues sont cachées en jeu, faute de système. »

Conséquence : le critère « réduction des secousses » est aujourd'hui sans
objet — il n'y a ni secousses à réduire, ni réglage visible. À traiter **avant**
d'ajouter des effets (impacts, orage) : sans ça, le premier effet de
secousse arrivera sans option d'accessibilité.

## 6. Autres points VV-12

- **Pause** : aucun `get_tree().paused` dans `prototypes/ville_3d` ; les
  tests vérifient explicitement que ni le téléphone ni les menus ne mettent
  le jeu en pause (`interface/test_interface.gd:66`, `verify.gd:52`,
  `test_encounters.gd:129`). « Pause hors cinématiques » n'existe pas :
  pendant un menu, le monde continue (passants, trafic, horloge).
- **Volume séparé** : sans objet tant qu'aucun son n'existe sur la branche
  (voir §3). À prévoir avec la PR sons : volume musique/effets/voix.
- **Persistance des réglages joueur** : les choix de l'écran Réglages vivent
  dans `etat.valeurs` (`interface/etat.gd`) et ne sont écrits nulle part ;
  `game_config.gd` ne couvre que les modules F2. Un joueur perd taille de
  texte, contraste et sous-titres à chaque lancement — contraire à la règle
  « paramètres persistants » de `docs/TRAVAIL_AUTONOME.md`.
- **Langue des dialogues** : réglage présent mais masqué (§5) ; tout le
  contenu est en français en dur (`encounters.gd:11-30`, textes de mission).
- **Flashs** : aucun éclairage brutal d'écran n'existe (pas de flash
  d'orage), donc pas de risque de photosensibilité aujourd'hui.
- Fenêtres : `project.godot:7-10` fixe 1920×1080 avec `stretch canvas_items`
  / `expand` ; le texte suit le canvas, mais aucune option de résolution ni
  de plein écran vérifiée ici.

## Corrections classées

| # | Priorité | Correction | Fichiers concernés | Vérification |
|---|----------|-----------|--------------------|--------------|
| C1 | Haute | Étendre `contraste_fort` à `paragraphe()` (fond noir comme dans `texte()`) | `interface/style.gd` | test visuel ou `test_interface.gd` : sous-titre avec `fond=1` a un fond |
| C2 | Haute | Rendre la mise en page dépendante de `echelle_texte` (espacements calculés depuis `VV.taille`, pas des constantes) ; au minimum revoir les zones à risque : bas d'écran `affichage.gd:27-63`, `_vehicule` `:168-208`, `_taxi` `:140-166`, sous-titres `:58-63` | `interface/composants/affichage.gd`, `interface/style.gd` | captures `demo.gd -- --texte` aux trois échelles, aucun chevauchement |
| C3 | Haute | Rendre `SubViewport` du téléphone proportionnel à `echelle_texte` ou borner la taille du texte dedans | `interface/composants/telephone.gd`, `ecran_telephone.gd` | capture téléphone à « Très grande » lisible |
| C4 | Moyenne | Persister `etat.reglages` (taille, contraste, sous-titres, clavier) dans `user://` et les relire au démarrage ; prévoir la migration | `interface/etat.gd`, `monde_interface.gd` ou `game_config.gd` | relancer le jeu : réglages conservés |
| C5 | Moyenne | Décider du niveau « Dialogues et bruits » : soit l'implémenter quand les sons arrivent (PR #31), soit le retirer de la liste jusque-là | `interface/ecrans/reglages.gd:8`, `affichage.gd:59` | un bruit important a une légende quand le niveau est 1 |
| C6 | Moyenne | Avant tout effet de secousse (impacts, orage) : implémenter un canal unique de secousse caméra lisant `reglages.secousses`, puis rendre le réglage visible via `etat.commandes` | `world.gd` (`update_camera`), `interface/etat.gd`, `monde_interface.gd` | orage/impact : Aucune = fixe, Réduites = atténué |
| C7 | Basse | Pause du monde à l'ouverture des menus (hors téléphone, déjà voulu sans pause ?) — à trancher : VV-12 demande une pause hors cinématiques | `world.gd`, `monde_interface.gd` | menu ouvert : horloge et passant à l'arrêt |
| C8 | Basse | Augmenter l'opacité du contour des textes `GRIS` ou ajouter une option de police « grand contraste » (ex. blanc pur + contour noir) | `interface/style.gd` | mesure de contraste sur ciel clair |
| C9 | Basse | Remappage des touches et manette : tableau de correspondances dans `game_config`, actions via `InputMap` déjà en place | `world.gd:157-173`, `game_config.gd`, `interface/ecrans/reglages.gd` | chaque action réassignable et fonctionnelle |

## Limites de cet audit

- Audit statique du code : aucun rendu réel, aucune capture, aucune mesure
  de contraste chiffrée (pas de GPU dans cet environnement).
- Les chevauchements décrits en §2 sont déduits des constantes de mise en
  page, pas observés à l'écran.
- Le comportement du téléphone 3D à « Très grande » est une hypothèse
  (viewport fixe), à confirmer par capture.
- La branche sons (PR #31) et la branche WINDOWS (#26) peuvent changer les
  constats §3, §5 et §6.
