# Relecture T-232 — Préparer les comparaisons visuelles des tenues et motos à Akwa

- **Tâche** : `T-232` (branche `copilot/local`)
- **Commit relu** : `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`
- **Porteur** : `copilot`
- **Relecteur** : `antigravity`
- **Verdict** : **REFUSÉ** (`refuse`)

## Synthèse

Le commit `c1d66ff` respecte strictement son périmètre (`docs/AKWA_CAPTURES.md` ajouté, +235 lignes ; `coordination/journal/copilot.md` mis à jour), utilise une adresse `noreply` conforme avec les pieds de commit attendus (`Responsable`, `Agent`, `Tache: T-232`), n'invente aucune capture moteur et identifie correctement plusieurs absences clés (aucun passager ni ancre sur `moto_taxi.glb`, aucune conduite jouable ni manette dans `setup_inputs()`, aucun shader d'humidité dédié aux vêtements dans cette branche).

Le verdict est néanmoins **REFUSÉ** (`refuse`) car `docs/AKWA_CAPTURES.md` contient **quatre erreurs factuelles et contradictions directement vérifiables dans les scripts et captures locaux de cette même branche**, qui rendent plusieurs procédures de capture inapplicables ou trompeuses pour ChatGPT et l'exécutant des captures.

---

## Contrôle des critères de la fiche

| Critère | État sur `c1d66ff` | Constat |
|---|---|---|
| **Hors ligne, sans lancer de tests ni inventer de résultats** | **Conforme** | Aucun résultat fabriqué, aucune capture fictive, périmètre limité à `docs/AKWA_CAPTURES.md` (et au journal de `copilot`). |
| **Cadrage, commandes et contrôles pour les tenues par temps sec et pluie** | **Insuffisant** | Protocole pluie `P3` impossible avec le mode forcé décrit, réglage F2 inexistant (« ciel couvert »), horloge continue non mentionnée, distance de cadrage `10 m` supérieure au maximum F2 (`8 m`), commandes `C`/`Échap` manquantes et mélange entre contrôles de `galerie.tscn` et `main.tscn`. |
| **Moto avec passager de près et de loin** | **Insuffisant** | Inversion logique sur la limite des 40 m (« sous » au lieu d'« au-delà »), référence erronée à une bascule F2 / silhouette simple dans `galerie.tscn` alors que `galerie.gd` plafonne le recul à 12 m sans LOD et que `moto_taxi.glb` n'existe pas dans `main.tscn`/`traffic.gd`. |
| **Indiquer les preuves manquantes** | **Insuffisant** | Contradiction avec les captures déjà présentes dans le dépôt (`jeu-maya-rue.jpg`, `jeu-passants.jpg` et `jeu-visages.jpg` sont déjà prises sous `Pluie` avec gouttes visibles), et omission de l'absence de `moto_taxi.glb` dans la scène de rue `main.tscn`. |

---

## Points bloquants à corriger

### 1. Protocole « tenues sous pluie » inapplicable tel qu'écrit : `P3` impossible en mode forcé, réglage F2 inexistant et horloge non figée (lignes 85–107)

- **Texte relu** (`docs/AKWA_CAPTURES.md:85-100`) :
  - *« 1. Ouvrir F2 dans `world.gd`. 2. Sélectionner le mode `storm` ou `rain`. 3. Garder une heure identique entre les captures. 4. Règler pluie visible, flaques, **ciel couvert** et humidité selon les niveaux suivants : […] `P3` | `rain` terminée, sol humide | Séchage et ombres mouillées »*.
- **Constats vérifiés dans l'arbre relu** :
  1. **`P3` est impossible avec les modes `rain`, `storm` ou `clear`** : dans `prototypes/ville_3d/weather.gd:33-53`, lorsque `settings.mode != "auto"`, `rain_at(minute, settings)` retourne une valeur constante pour toutes les minutes, y compris pour les 90 minutes antérieures (`minute - offset`). Une pluie forcée ne s'arrête donc jamais, et repasser en `clear` met immédiatement `wet` à `0.0`. `docs/METEO_ET_ECLAIRAGE.md:17` (pourtant cité en source) l'énonce explicitement : *« Le mode ciel dégagé forcé est un réglage de prévisualisation : il sèche immédiatement le sol ; en mode automatique le séchage est progressif. »* Pour obtenir l'état `Sol humide` (`rain <= 0.04` et `wet > 0.08`), il faut passer en mode `auto` dans la fenêtre `DRY_LOOKBACK := 90` minutes virtuelles après un épisode pluvieux (ou piloter l'état par script).
  2. **Aucun réglage « ciel couvert » dans F2 Météo** : dans `prototypes/ville_3d/config_editor.gd:510-523`, la page « Météo et ambiance » expose `Météo du monde`, graine, durée d'épisode, probabilités, intensité maximale, humidité du sol, vent, vitesse relative des voitures, brouillard supplémentaire, budget de gouttes, afficher les gouttes, afficher les flaques, jour de départ et saisons. La couverture nuageuse sous pluie est calculée automatiquement (`cloud = clampf(rain * 1.03, 0, 1)`, `weather.gd:52`), et seul l'onglet `Graphismes` propose `Nuages par temps sec (%)` (`rendu.gd:21`).
  3. **Impossible de figer ou choisir l'heure dans F2** : dans `world.gd:20, 607`, la partie démarre toujours à `11:42` (`clock_anchor_minute := 702`) et l'horloge avance en continu dès que F2 est fermé (`1` minute virtuelle toutes les `2,5` s avec `day_minutes = 60`). F2 ne comporte ni champ d'heure ni pause d'horloge : pour « garder une heure identique entre les captures », il faut préciser le contournement réel (relancer la scène à `11:42` avec le profil préparé, ou figer l'heure dans un script de capture dédié).
- **Correction demandée** : corriger la procédure de `P3` (mode `auto` après épisode pluvieux dans la fenêtre des 90 min, ou limitation explicite), retirer le réglage inexistant « ciel couvert » en citant les libellés réels de F2 (`Météo du monde` : `Ciel dégagé`, `Pluie`, `Orage`, `Automatique` ; `Nuages par temps sec (%)` dans `Graphismes`), et documenter la contrainte d'horloge de `world.gd`.

### 2. Inventaire des preuves contradictoire avec les captures déjà présentes dans le dépôt (lignes 71–78 et 110–115)

- **Texte relu** :
  - Section 2 (« Comparaison des tenues par temps sec — Preuves déjà disponibles », lignes 73–78) : cite `docs/visuels/personnages-vehicules/jeu-maya-rue.jpg` et ajoute : *« Ces fichiers sont des preuves locales de modèles actuels. Ils ne prouvent pas le comportement sous pluie ni une comparaison croisée des tenues. »*
  - Section 3 (« Preuves manquantes », ligne 113) : *« **Aucune capture contrôlée montrant une tenue détaillée sous gouttes.** »*
- **Constat vérifié par inspection directe des images de `.agent/relecture-20270101-214503/docs/visuels/personnages-vehicules/`** :
  - `jeu-maya-rue.jpg` affiche dans le HUD en haut à gauche **`Commerces · Lun 11:42 · Pluie`**, avec des traînées de gouttes visibles dans l'air et une chaussée sombre humide. Ce n'est donc pas une capture « temps sec ».
  - Deux autres captures moteur réelles du même dossier, non recensées dans le document, montrent également des tenues détaillées sous gouttes à `Lun 11:42 · Pluie` : **`jeu-passants.jpg`** (11 personnages alignés dans la rue) et **`jeu-visages.jpg`** (plan rapproché de 4 personnages).
- **Correction demandée** : reclasser `jeu-maya-rue.jpg` (et ajouter `jeu-passants.jpg`, `jeu-visages.jpg`) comme captures existantes **sous pluie** dans `main.tscn`, et reformuler la preuve manquante avec exactitude : il manque des captures **par temps sec dans la rue** et surtout des **paires contrôlées sec/pluie** prises au même cadrage, même heure et mêmes réglages.

### 3. Erreurs de cadrage, distances hors bornes F2 et commandes manquantes ou mélangées entre `galerie.tscn` et `main.tscn` (lignes 45–69)

- **Texte relu** :
  - Tableau de contrôles (lignes 45–56) : `Reculer/rapprocher` (`Molette`, *« Distance limitée à 0,7 m minimum »*), `F2`, `J/L`, `I/K`.
  - Lignes 59–61 : *« Pour comparer les tenues sur la scène de rue, utiliser `main.tscn`, placer les trois protagonistes dans le même plan, forcer `mode = clear` dans F2, puis garder une pose immobile. »*
  - Tableau « Cadrage sec recommandé » (ligne 69) : *« Plan contexte | Personne avec commerce ou trottoir | **6 à 10 m** »*.
- **Constats vérifiés dans le code local** :
  1. **Distance 6 à 10 m hors limites de `main.tscn`** : dans `prototypes/ville_3d/reglages/joueur.gd:12`, le paramètre F2 `Distance de la caméra (m)` (`camera_distance`) est borné à **`1,5` à `8,0 m`** (défaut `4,0 m`) et la molette ne contrôle pas la caméra dans `main.tscn`. Une distance de `8,1` à `10 m` est irréalisable depuis les commandes ou F2 de `main.tscn` ; à l'inverse, `galerie.tscn` accepte `0,7` à `12,0 m` (`galerie.gd:136-138`) mais sur un plan gris vide sans commerce ni trottoir.
  2. **Rassembler les trois protagonistes sans la touche `C`** : dans `world.gd:104`, Maya, Idriss et Nadia démarrent respectivement en `(6.5, 0.12, 0)`, `(-6.5, 0.12, -9)` et `(-6.5, 0.12, 28)` (séparés de 13 à 30+ m). Les réunir dans un même plan impose de changer de personnage avec **`C`** (`switch_person`, bien présent dans `docs/AKWA_COMMANDES.md`), touche omise du tableau de contrôles. Sont également absents **`Échap`** (libérer/capturer le pointeur dans `main.tscn`, `world.gd:268`), le mouvement souris et les réglages F2 de caméra (`Déplacement et caméra` : `camera_distance`, `camera_hauteur`, `camera_epaule`, `champ`).
  3. **Séparation floue entre `galerie.tscn` et `main.tscn`** : le tableau ne précise pas que `Molette` est propre à `galerie.tscn` (avec un plafond de `12,0 m` omis), ni que `F2`, `J/L` et `I/K` ne fonctionnent que dans `main.tscn` (et non dans `galerie.tscn`).
- **Correction demandée** : séparer clairement les contrôles de `galerie.tscn` et de `main.tscn`, ajouter `C`, `Échap` et les réglages F2 de la page « Déplacement et caméra », indiquer la borne maximale `12,0 m` de la galerie, et ramener le « Plan contexte » en rue dans la plage réellement atteignable (`6 à 8 m` via F2 `camera_distance`, ou préciser qu'au-delà il faut un script caméra dédié).

### 4. Inversion logique sur le seuil de 40 m et inapplicabilité de la vue de loin / silhouette simple à la moto-taxi locale (lignes 123–168)

- **Texte relu** (`docs/AKWA_CAPTURES.md:133-144`) :
  - *« Vue de loin : 1. Garder la même pose, heure et qualité. 2. Augmenter la distance jusqu'à 8 à 12 m. 3. Centrer sur le centre de la moto, avec les roues et le guidon dans le cadre. 4. **Éviter que le modèle détaillé passe sous la limite de 40 m.** »*
  - *« **La vue de loin doit permettre une comparaison avec les silhouettes simples qui peuvent remplacer les modèles détaillés au-delà de la distance F2.** »*
- **Constats vérifiés dans le code local** :
  1. **Inversion logique** : dans `world.gd:149` (`body.montrer_detail(distance < limit + (3.0 if body.realiste.visible else 0.0))`), le modèle détaillé reste affiché **en dessous** de 40 m et bascule vers la silhouette simple **au-delà** de 40 m (43 m en s'éloignant). L'étape 4 écrit l'inverse (« passe sous la limite de 40 m »).
  2. **Inapplicabilité dans `galerie.tscn`** : `galerie.gd` n'a ni F2, ni seuil à 40 m, ni silhouette simple, ni réglages d'heure/qualité/pose pour la moto (`angle = 1.0`, `recul = 4.2`, `cible = 0.8` et `Conduite_moto` sont codés en dur aux lignes 95–105 ; la molette plafonne à `12,0 m` ligne 138).
  3. **Absence complète de la moto dans la rue et absence de silhouette simple moto** : dans `traffic.gd:38` et `reglages_visuels.gd:8`, la circulation de `main.tscn` ne crée que des `taxi` et des `berline` ; `traffic_vehicle.gd` ne construit qu'une carrosserie de voiture à quatre roues. **`moto_taxi.glb` n'est jamais instancié dans `main.tscn`**, et il n'existe **aucune silhouette simple de moto**. La section « Preuves manquantes » liste pourtant « Moto avec passager sous pluie / sous temps sec » sans jamais signaler ce blocage préalable : sur cette branche, la moto-taxi n'existe que dans la galerie, sans décor de rue, sans météo et sans modèle simplifié à distance.
- **Correction demandée** : corriger l'inversion sur 40 m (et ne l'appliquer qu'à `main.tscn`), préciser que `angle = 1.0` et `Conduite_moto` sont automatiques dans `galerie.gd` (aucun réglage d'heure/qualité/LOD dans la galerie), et ajouter explicitement aux preuves/prérequis manquants l'absence de `moto_taxi.glb` dans `main.tscn`/`traffic.gd` ainsi que l'absence de silhouette simple de moto.

---

## Remarques mineures (non bloquantes)

1. **Date du document (ligne 3)** : indique `27 décembre 2026` alors que le commit date du `1er janvier 2027` (`2027-01-01`).
2. **Coquilles mineures** : `facades` → `façades` (ligne 30), `Règler` → `Régler` (ligne 90), `les selle` → `la selle` (ligne 119).
3. **Source non citée dans le corps** : `prototypes/banc_rendu/capture.gd` figure dans « Sources locales » (ligne 235) mais n'est jamais évoqué dans le texte (alors qu'il illustre l'enregistrement natif `.png` via `save_png()`, point utile puisque la section 5 propose des noms `.jpg`).
4. **Champ recommandé dans le journal de capture (section 5)** : ajouter `Commit (SHA)` et `Méthode de rendu (forward_plus / gl_compatibility)` afin de s'aligner sur les exigences de traçabilité des captures Godot discutées dans l'issue 10 (`#8260286350`), et préciser que `main.tscn` attache `monde_interface.gd` (sous-classe de `world.gd`).
5. **Note de contexte pour la coordination ChatGPT (hors faute du porteur)** : la branche `copilot/local` est issue de `8a3f97a` (PR #6), antérieure aux lots plus récents présents sur d'autres branches (`T-170` peau mouillée, `T-193`/`T-214` tenues variées et imperméables, `T-219`/`T-222` `moto_taxi_125` / `moto_route_125` et LOD véhicules, `T-136` mode photo). Le porteur a correctement travaillé depuis ses scènes locales conformément au critère, mais il sera utile d'indiquer en tête du document le SHA/base locale décrite (`8a3f97a`) pour éviter toute confusion lors des captures sur une branche plus récente.

---

## Vérifications réellement exécutées

Exécutées localement dans `.agent/relecture-20270101-214503/` au commit `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f` (hors ligne) :

1. **Contrôle Git et périmètre** (`git -c remote.origin.promisor=false show --name-status --format=fuller c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`) : seuls `docs/AKWA_CAPTURES.md` (ajout) et `coordination/journal/copilot.md` (modification) sont touchés ; adresse `186547739+Viny005@users.noreply.github.com` et trailers conformes.
2. **Audit comparatif des sources locales** : lecture complète de `docs/AKWA_CAPTURES.md`, `docs/AKWA_COMMANDES.md`, `docs/METEO_ET_ECLAIRAGE.md`, `docs/PERSONNAGES_ET_VEHICULES.md`, `prototypes/ville_3d/galerie.gd`, `world.gd`, `monde_interface.gd`, `player.gd`, `personnage_realiste.gd`, `weather.gd`, `rendu.gd`, `rain_visual.gd`, `reglages_visuels.gd`, `reglages/joueur.gd`, `config_editor.gd`, `game_config.gd`, `traffic.gd`, `traffic_vehicle.gd`, `vehicule_realiste.gd`, `city.gd` (`set_wetness`), `project.godot`, `prototypes/banc_rendu/banc.gd` et `capture.gd`.
3. **Inspection visuelle directe des captures locales** : `docs/visuels/personnages-vehicules/galerie-maya-telephone.jpg`, `jeu-maya-rue.jpg`, `galerie-moto.jpg`, `jeu-passants.jpg`, `jeu-visages.jpg`.
4. **Suite de tests Python** (`python -m unittest discover -s tests -v` dans `.agent/relecture-20270101-214503/`) : **53/53 réussis** en `1,085 s`, code retour `0`.
5. **Tests Godot** : non lancés (le commit ne modifie aucun script ni scène Godot ; seule la cohérence documentaire avec le code et les visuels existants a été auditée).
