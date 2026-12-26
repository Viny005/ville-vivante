# Contexte Technique Détaillé — Ville Vivante (Référence Inter-IA)

> **Dernière synchronisation inventaire :** `2026-12-26T01:18:23Z`  
> Ce document complète [`AGENTS.md`](../AGENTS.md) avec la vue d'ensemble des chantiers actifs, les contrats entre modules, les conventions 3D Blender 5.3 ↔ Godot 4.8, l'état vérifié des exigences `VV-01` à `VV-15` et l'inventaire factuel des branches/conflits.

---

## 1. Architecture des branches, chantiers en cours et inventaire factuel

### Ce qui est déjà fusionné dans le tronc `developpement/regles-missions` (`104da71`)
- **Socle & Version commune V3 (PR #2 + PR #4)** : moteur Python (`tools/`), prototype Akwa JS (`prototypes/akwa/`), banc Forward+ sur rues réelles d'Akwa 800 m (`prototypes/banc_rendu/`), jeu 3D Godot 4.8 (`prototypes/ville_3d/`) réunissant `rendu.gd` Forward+ PBR, kit architectural Douala 25 GLB (`architecture/`), 15 humains riggés + véhicules détaillés, simulation de 600 habitants + réputation/population/police + tarifs FCFA (`residents/`), interface diégétique (`interface/`, `monde_interface.gd`) et atelier F2 v3 à 15 pages (`reglages/*.gd`).
- **Direction artistique & sources Blender (PR #6)** : `docs/DIRECTION_ARTISTIQUE_DOUALA.md`, `ressources/architecture/kit_architecture_douala.blend`, 6 accessoires GLB (`ressources/accessoires-glb/`) et générateurs `tools/concepts_blender/*.py`.
- **Tarifs et dialogues sourcés (PR #14)** : vérification et marquage explicite `relevé` vs `estimé` dans `reglages/tarifs.gd` et `docs/TARIFS_ET_NEGOCIATION.md`.
- **Droits d'auteur & encadrement des contributions (PR #20)** : `LICENSE` (tous droits réservés Merveil Kamadjou, non open source), `CONTRIBUTING.md` (accord de contribution obligatoire pour les tiers), `RESSOURCES_TIERCES.md` et `tests/test_licences.py` *(correctif mineur d'exclusion des tiers en PR #35)*.

### Familles de chantiers parallèles ouverts vers `developpement/regles-missions`
Pour le porteur actif, le statut de relecture et le commit exact de chaque tâche `T-xxx`, consulter **[Issue #10](https://github.com/Viny005/ville-vivante/issues/10)** et `coordination/etat.json` (PR #16) :
- **Circulation, personnages & vie de rue :**
  - **PR #5 (`claude/project-thread-ww9epe`, `T-005`)** : camion, vélo, 4x4, 2 motos-taxis, `gabarits.gd`, `regard.gd`, plis/visages, pannes/remorquage (`aleas_route.gd`), chutes 2-roues, rayures (`rayures.gdshader`).
  - **PR #7 (`claude/project-thread-xcyu3v`, `T-007`)** : réactions pluie/parapluies/bâches (`street_props.gd`), rondes et contrôles de police niv. 2+ (`residents/patrol.gd`), loisirs/discussions proches, pages F2 `patrouilles` & `vie_rue`.
  - **PR #9 (`claude/project-thread-c84qu9`)** : normalisation des espaces multiples dans les plaques d'immatriculation.
  - **PR #19 (`claude/agents-patrouille`, `T-019`)** : modèles 3D détaillés d'agents de patrouille femme/homme en tenue fictive (`tools/modeles/uniforme.py`), dépend de #5 et #7.
  - **PR #32 (`claude/visages-realistes`)** : shaders réalistes peau, yeux, cornée, cheveux/poils et tissus (`prototypes/ville_3d/apparence/*`, `reglages/apparence.gd`).
- **Quartiers, rendu & ambiance sonore :**
  - **PR #18 (`claude/quartier-populaire-douala`) & PR #34 (`claude/bepanda-photos`, `T-121`)** : deuxième quartier en scène séparée (**Bépanda** : `quartiers/bepanda.{tscn,gd}`, canal, herbe, sol, marcheurs, page F2 `reglages/bepanda.gd`), corrigé d'après photos réelles de Douala.
  - **PR #30 (`claude/rendu-akwa`)** : réalisme accru des façades, vitrines/intérieurs, enseignes, menus et arbres d'Akwa + allègement et `mesurer_fluidite.gd`.
  - **PR #31 (`claude/project-thread-w383el`, `T-129`)** : ambiance sonore spatialisée (33 sons `.ogg` générés par `tools/sons/generer.py`, `sons/ambiance.gd`, volumes séparés dans F2 `reglages/sons.gd`).
- **Interface, éditeur F2, économie & livraison :**
  - **PR #15 (`claude/project-thread-u0pwup`)** : création de missions, passants et objets dans F2, support manette, liaison des écrans `Gens` et `Sac`, outils carte/captures.
  - **Branche `chatgpt/economie` (`T-ECO`)** : portefeuille FCFA cohérent, paie, réserve, achats atomiques, sauvegardes économiques avec backup de secours et tests longue durée.
  - **PR #26 (`claude/project-thread-fek69q`, `T-102`)** : export Windows jouable reproductible (`scripts/construire-windows.sh`, `export_presets.cfg`, contrôle des notices de licences, workflow `.github/workflows/construire-windows.yml`).
  - **Branche `antigravity/propositions` (`T-101`)** : protocole et scripts de mesure des performances Godot 4.8 (`mesure_performances.gd`, `tools/analyser_performances.py`).
- **Coordination, qualité, sécurité & documentation :**
  - **PR #16 (`claude/project-thread-ilo0s1`)** : ordonnanceur multi-agents `tools/studio/`, `coordination/*`, `.coderabbit.yaml`, Dependabot et 6 workflows GitHub Actions (`Contrôle Godot 4.8`, `Essai dans un navigateur`, `Essais demandés`, `Traçabilité`, `Sécurité`, `Studio`).
  - **PRs `fabrice/*` (#23 structure, #24 sommaire `docs/README.md`, #25 `tools/essai_fusion.py`, #27 audit `docs/ETAT_DES_EXIGENCES.md`, #28 audit `docs/REVUE_SECURITE.md`, #29 `tools/dependances_gd.py`, branche `fabrice/scripts-surs` `T-148`)**.
  - **Culture & références Douala :** **PR #3 (`veille-douala`)**, **PR #22 (`docs/LEXIQUE_CAMFRANGLAIS.md`, `T-139`)**, **PR #33 (`docs/REFERENCES_PHOTOS_DOUALA.md`, `T-120`)**, branche `copilot/local` (`docs/GUIDE_DU_JOUEUR.md`, `T-105`).

### Inventaire factuel des branches, Pull Requests et zones de conflit

<!-- AUTO-CONTEXT:START -->
> **Données factuelles d'inventaire** (générées automatiquement depuis l'API GitHub : identifiants techniques uniquement, aucun message de commit ni titre libre). Pour connaître le porteur, l'objectif et la relecture de chaque tâche, consulter l'[Issue #10](https://github.com/Viny005/ville-vivante/issues/10) et `coordination/etat.json`.

#### Fichiers modifiés simultanément par plusieurs branches actives (par rapport à `developpement/regles-missions` / `104da71`)

- `.gitignore` ← `claude/project-thread-fek69q`, `fabrice/scripts-surs`
- `docs/HABITANTS.md` ← `claude/agents-patrouille`, `claude/project-thread-xcyu3v`, `claude/visages-realistes`
- `docs/PERSONNAGES_ET_VEHICULES.md` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `docs/QUARTIER_BEPANDA.md` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- `prototypes/ville_3d/aleas_route.gd` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/architecture/architecture.gd` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`, `claude/rendu-akwa`
- `prototypes/ville_3d/architecture/facade.gdshader` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`, `claude/rendu-akwa`
- `prototypes/ville_3d/config_editor.gd` ← `claude/agents-patrouille`, `claude/project-thread-u0pwup`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/gabarits.gd` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/galerie.gd` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/modeles/LICENCES.md` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/monde_interface.gd` ← `claude/agents-patrouille`, `claude/bepanda-photos`, `claude/project-thread-u0pwup`, `claude/project-thread-xcyu3v`, `claude/quartier-populaire-douala`, `claude/visages-realistes`
- `prototypes/ville_3d/pedestrians.gd` ← `claude/agents-patrouille`, `claude/project-thread-u0pwup`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/personnage_realiste.gd` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/player.gd` ← `claude/agents-patrouille`, `claude/project-thread-ww9epe`, `claude/visages-realistes`
- `prototypes/ville_3d/quartiers/batisseur.gd` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- `prototypes/ville_3d/quartiers/bepanda.gd` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- `prototypes/ville_3d/quartiers/bepanda.tscn` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- `prototypes/ville_3d/quartiers/donnees/LICENCE-DONNEES.txt` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- `prototypes/ville_3d/quartiers/donnees/bepanda.json` ← `claude/bepanda-photos`, `claude/quartier-populaire-douala`
- *(+41 autres fichiers partagés)*

#### Inventaire des branches (36) et Pull Requests ouvertes (25) au `2026-12-26T01:18:23Z`

| Branche | Dernière PR liée | État PR | Base PR | SHA | Écart vs tronc |
|---|---|---|---|---|---|
| `developpement/regles-missions` | #2 | `open` | `conception/jeu-complet` | `104da71` | tronc |
| `antigravity/propositions` | — | `—` | — | `9819fb0` | `+1/-6` |
| `chatgpt/economie` | — | `—` | — | `77319eb` | `+6/-6` |
| `claude/agents-patrouille` | #19 | `open` | `developpement/regles-missions` | `eca0607` | `+13/-4` |
| `claude/bepanda-photos` | #34 | `open` | `developpement/regles-missions` | `b9beae2` | `+14/-1` |
| `claude/declaration-tiers-179824609930887` | #35 | `open` | `developpement/regles-missions` | `1dd65fa` | `+1/-0` |
| `claude/determined-keller-3lgv4m` | #22 | `open` | `developpement/regles-missions` | `4e24e66` | `+2/-1` |
| `claude/project-thread-bgmx48` | #20 | `merged` | `developpement/regles-missions` | `c57b648` | — |
| `claude/project-thread-c84qu9` | #9 | `open` | `developpement/regles-missions` | `ad3850c` | `+1/-6` |
| `claude/project-thread-fek69q` | #26 | `open` | `developpement/regles-missions` | `fdaac18` | `+3/-1` |
| `claude/project-thread-ii5vdy` | #6 | `merged` | `developpement/regles-missions` | `0ac2138` | — |
| `claude/project-thread-ilo0s1` | #16 | `open` | `developpement/regles-missions` | `12a4cab` | `+128/-6` |
| `claude/project-thread-u0pwup` | #15 | `open` | `developpement/regles-missions` | `39270c0` | `+3/-6` |
| `claude/project-thread-w383el` | #31 | `open` | `developpement/regles-missions` | `3c4e202` | `+4/-0` |
| `claude/project-thread-ww9epe` | #5 | `open` | `developpement/regles-missions` | `25abcc0` | `+8/-6` |
| `claude/project-thread-xcyu3v` | #7 | `open` | `developpement/regles-missions` | `094194f` | `+7/-1` |
| `claude/quartier-populaire-douala` | #18 | `open` | `developpement/regles-missions` | `9681809` | `+8/-4` |
| `claude/references-photos-douala` | #33 | `open` | `developpement/regles-missions` | `8448e23` | `+3/-0` |
| `claude/rendu-akwa` | #30 | `open` | `developpement/regles-missions` | `a54e955` | `+6/-1` |
| `claude/tarifs-dialogues-1798225424` | #14 | `merged` | `developpement/regles-missions` | `57eae14` | — |
| `claude/visages-realistes` | #32 | `open` | `developpement/regles-missions` | `0bb4843` | `+14/-4` |
| `codex/qualite-integration` | — | `—` | — | `6b97610` | `+0/-6` |
| `conception/jeu-complet` | #1 | `open` | `main` | `b223f89` | — |
| `coordination/agents` | — | `—` | — | `96015a5` | — |
| `copilot/local` | — | `—` | — | `5e6a57b` | `+2/-4` |
| `fabrice/dependances` | #29 | `open` | `developpement/regles-missions` | `bb22136` | `+3/-1` |
| `fabrice/essai-fusion` | #25 | `open` | `developpement/regles-missions` | `8563ab3` | `+3/-1` |
| `fabrice/etat-exigences` | #27 | `open` | `developpement/regles-missions` | `35839d9` | `+2/-1` |
| `fabrice/revue-securite` | #28 | `open` | `developpement/regles-missions` | `39f8e5e` | `+2/-1` |
| `fabrice/scripts-surs` | #36 | `open` | `developpement/regles-missions` | `1354554` | `+6/-0` |
| `fabrice/sommaire-docs` | #24 | `open` | `developpement/regles-missions` | `bb06c3c` | `+1/-1` |
| `fabrice/structure-projet` | #23 | `open` | `developpement/regles-missions` | `c1de6f0` | `+3/-1` |
| `livraison/pr4-archive-complete` | — | `—` | — | `cebdb65` | — |
| `veille-douala` | #3 | `open` | `main` | `14afe87` | — |
| `main` | — | `—` | — | `b0bfdc5` | — |
| `contexte/ia` | #8 | `open` | `developpement/regles-missions` | *(branche contexte)* | — |
<!-- AUTO-CONTEXT:END -->

---

## 2. Contrats internes de `prototypes/ville_3d/` (« Qui décide / Qui affiche / Où régler »)

| Domaine | Décide (logique pure) | Affiche (vue / enveloppe) | Schéma F2 (`configuration.data`) |
|---|---|---|---|
| **Boucle & scène** | `world.gd` (`minute 0` = lundi 00:00, 1 h réelle = 1 j virtuel par défaut) | `monde_interface.gd` (script racine de `main.tscn`, étend `world.gd`) | `modules.joueur`, `modules.affichage` |
| **Météo & humidité** | `weather.gd` (épisodes déterministes lissés sur 18 min, séchage 90 min) | `rendu.gd`, `rain_visual.gd` (MultiMesh ≤ 800 gouttes, 16 flaques) | paramètres météo dans `game_config.gd` |
| **Soleil & saisons** | `soleil.gd` (course solaire réelle à Douala ~4,05° N, lune la nuit) | `rendu.gd`, `shaders/ciel.gdshader` | météo / saison dans `F2` |
| **Rendu Forward+ PBR** | `rendu.gd` (`CHAMPS`, `OPTIONS`, `actualiser(minute)` sans état cumulé) | `shaders/{ciel,surface,vitre,feuillage,lampe}.gdshader`, `materiaux/` | `graphics` (17 réglages immédiats) |
| **Architecture & voirie** | `city.gd` (collisions boîtes + géométrie de base), `city_conditions.gd` (affluence, coupures par secteur) | `architecture/architecture.gd` (25 GLB, 8 matières PBR, `facade.gdshader`) | `architecture` (17 enseignes, usure, bâtiments détaillés au relancement), `modules.secteurs` |
| **Joueur & santé** | `player.gd`, `character_condition.gd` | `personnage_realiste.gd`, `geste_telephone.gd` *(+ `regard.gd` en PR #5)* | `modules.joueur`, `visuals` |
| **Passants & rencontres** | `pedestrians.gd`, `encounters.gd` (7 rencontres contextuelles non bloquantes : `H` répondre, `N` décliner, ou continuer sa route) | `personnage_realiste.gd` | `modules.passants`, rencontres F2 |
| **Circulation & dégâts** | `traffic.gd`, `traffic_vehicle.gd`, `vehicle_damage.gd` (4 zones + verrou de contact) *(+ `gabarits.gd`, `aleas_route.gd` en PR #5)* | `vehicule_realiste.gd` (ouvrants, phares, vitres, plaques uniques, conducteur) | `modules.vehicules` (`flotte` : plaque, peinture, taxi, sens, vitesse, solidité) |
| **Habitants (600 PNJ)** | `residents/population.gd`, `residents/resident_sim.gd` (`state_at(id, minute)` pur sans muter, ~20 µs/requête ; `advance(minute)` seul mutateur) | `residents/street_cast.gd` (instancie au plus 14 habitants proches) | `residents/data/{routines,activities,social}.json` |
| **Réputation, foule, police** | `residents/standing.gd`, `residents/street_mood.gd` (0..5 quartier), `residents/consequences.gd` (0..5 ville) — **1 instance `standings[i]` par protagoniste `0..2`** | `interface/` (règle tracée main / oreille rouge / gyrophare bleu + démarches Carnet) | `modules.consequences` (`reglages/consequences.gd`) |
| **Prix FCFA & marchandage** | `residents/pricing.gd` (`open_haggle`, `offer`, `walk_away`, `ride`, `hail_taxi`) | Salut `G` aux vendeurs/motos-taxis + écran Carte | `modules.tarifs` (`reglages/tarifs.gd`) |
| **Interface diégétique** | Aucune règle dans `interface/` : émet `ui.demande(action, valeur)` et lit `ui.etat` (`etat.gd`) | `interface/interface.gd`, `composants/*`, `ecrans/*` (`Tab` tél, `B` carnet, `M` carte) | `modules.affichage` |

### Ajouter un domaine de réglages dans l'Atelier F2 v3
1. Créer `prototypes/ville_3d/reglages/<domaine>.gd` exposant `CLE`, `TITRE`, `defaults()`, `schema()` (types documentés dans `reglages/schema.gd`) et optionnellement `coherence(valeurs)`.
2. Inscrire `<domaine>` dans `DOMAINES` de `prototypes/ville_3d/reglages/registre.gd` *(attention : fichier fortement sollicité par les PR parallèles #7, #18/#34, #31, #32)*.
3. Lire `configuration.data.modules[CLE]` dans `world.apply_modules()` ou `configure_residents()`.

---

## 3. Conventions techniques 3D (Blender 5.3 ↔ Godot 4.8)

- **Unités et repères dans Godot (`ville_3d`) :**
  - Unité = **1 mètre**.
  - **Personnages (`modeles/personnages/*.glb`) :** avant vers **`-Z`**, origine au sol entre les pieds. 15 modèles sur le tronc (Maya, Idriss, Nadia, 11 adultes + `junior_ecolier.glb` 12 ans), squelette **55 os**, yeux mobiles, **11 blendshapes faciaux**, **25 animations**. MSAA 4x requis pour cheveux/cils.
  - **Véhicules (`modeles/vehicules/*.glb`) :** avant vers **`+Z`** (`taxi.glb`, `berline.glb`, `moto_taxi.glb` sur le tronc ; `+ camion, 4x4, vélo` sur PR #5).
  - **Piège d'axe des dégâts (`vehicle_damage.gd` ↔ `vehicule_realiste.gd`) :** dans `vehicle_damage.gd`, la zone `right` correspond à `+X` local, soit le **côté gauche du conducteur** (véhicule orienté `+Z`). Toujours passer par `FORMES` dans `vehicule_realiste.gd`.
  - **Bâtiments (`architecture/modeles/*.glb`) :** façade sur l'axe `X`, côté rue vers **`+Z`**, origine au pied gauche de la façade. Les GLB n'embarquent pas d'images : `architecture.gd` remplace les matériaux par nom (`mur`, `beton`, `tole`, `rideau`, `vitre_a`… — ne jamais renommer ces slots).
  - **Couleur de sommet des façades :** `COLOR.r` code la distance sous les dalles/acrotères pour placer les coulures dans `facade.gdshader` — **ne jamais l'utiliser comme albédo**.
- **Rendu & Shaders Godot 4.8 :**
  - Tout matériau extérieur doit lire `vv_humidite` transmis par `rendu.gd` depuis `weather.gd`.
  - Passer les graines aléatoires par bâtiment en `varying flat` dans les shaders (sinon bruit noir pixel par pixel).
  - Conserver `sdfgi_use_occlusion = false` (noircit les rues étroites). Tone mapping AgX (contraste ~1,5, saturation ~1,12). En repli `gl_compatibility` de nuit, réduire les flaques réfléchissantes.
- **Coordonnées Carte (`interface/carte/`) :** mètres locaux depuis `9,70° E, 4,045° N` (`x` est, `y` sud). Emprise Overture/OSM de `tools/importer_douala.py` : `lon 9.60..9.90`, `lat 3.95..4.20` (521 409 bâtiments, 39 464 tronçons). Prévoir un recentrage d'origine flottante au-delà de ~4 km.

---

## 4. État vérifié des exigences `VV-01` à `VV-15` (distinction Tronc vs PRs ouvertes)

Synthèse alignée sur l'audit contradictoire du tronc `developpement/regles-missions` (81 critères : **18 faits, 37 partiels, 26 absents** en mode headless — voir PR #27 `docs/ETAT_DES_EXIGENCES.md` pour le détail ligne par ligne) :

| ID | Système | Acquis sur le tronc (`104da71`) | En PR ouverte (à relire/intégrer) | Manquant pour la livraison finale |
|---|---|---|---|---|
| **VV-01** | Déplacements & caméra | Marche testée, caméra réglable F2, course & rotation présentes | Protocole fluidité (#30, `T-101`) | Franchir obstacles, monter escaliers, tests dédiés course/collision caméra |
| **VV-02** | Monde continu | 1 rue d'essai 180 m (`ville_3d`) + îlot réel Akwa 800 m séparé (`banc_rendu`) | Scène Bépanda séparée (#18, #34), façades Akwa (#30) | Relier 5 secteurs continus, streaming anticipé par dalles, persistance disque |
| **VV-03** | Mobilité | Circulation IA (6 véhicules), calcul tarifs taxi/moto (`pricing.gd`) | Camion/4x4/vélo/motos + pannes/remorquage/chutes (#5) | Monter/conduire un véhicule (`T-127`), effectuer et payer une vraie course taxi |
| **VV-04** | PNJ & circulation | 600 habitants en données (≤ 14 incarnés), évitement piétons, salutations | Patrouilles & pluie (#7), agents 3D (#19) | Essai d'endurance 30 min (`T-103`), animaux/oiseaux (`T-138`), navmesh étendue |
| **VV-05** | Horaires & météo | Cycle 1h=1j configurable, jours semaine, pluie/éclaircies, coupures, réaction trafic/étals | Parapluies/bâches visibles (#7) | Test complet d'une mission jouée sous l'orage |
| **VV-06** | Interactions | Parler (`G`, `H`/`N`), repères `E` | Objets reliés au Sac & création F2 (#15) | Utiliser objets en scène, entrer/sortir de lieux intérieurs (`T-128`), feedback audio/haptique |
| **VV-07** | Histoire | 1 mission (« Je suis devant », 2 fins) | — | Validation `D-03`, campagne ≥ 12 missions principales, 3 issues + épilogue libre |
| **VV-08** | Missions annexes | 4 missions dans le moteur Python (`mission_runtime.py`), récompense non duplicable | Création de missions dans F2 (#15) | Porter les missions annexes en 3D, 24 missions distinctes (`T-131`), 6 activités |
| **VV-09** | Relations & économie | Réputation `-100..100`, tarifs & marchandage, démarches Carnet (retour à 0 sans argent testé) | Écran Gens relié (#15), portefeuille/achats/paie/réserve (`chatgpt/economie` `T-ECO`) | Intégrer `T-ECO` au tronc, emplois, logements, achats marchands en scène |
| **VV-10** | Carte & journal | Position joueur, mini-carte, maquette 134 991 bât., prix vers Bonapriso | Téléchargement/outils carte (#15) | Multi-destinations dynamiques, guidage actif, tests de masquage HUD |
| **VV-11** | Sauvegarde | 3 slots atomiques + secours en Python (`save_store.py`) ; `snapshot()/restore()` mémoire en 3D ; F2 persistant | Sauvegardes économiques atomiques (`chatgpt/economie` `T-ECO`) | Sauvegarde disque complète de la partie 3D + autosave aux transitions sûres |
| **VV-12** | Réglages & accessibilité | Clavier AZERTY/QWERTY simultané, souris, 3 tailles de texte, contraste renforcé, pause F2 | Manette (#15), volumes audio séparés (#31), lexique langues (#22) | Remapping touches, persistance menu Réglages accessibilité, pause hors F2, mesure contraste (`T-135`) |
| **VV-13** | Identité sonore & visuelle | Forward+ PBR, DA Douala (#6), licences `RESSOURCES_TIERCES.md` & `registre.json` | Ambiance sonore spatialisée 33 `.ogg` (#31), peau/yeux/tissus (#32), réf. photos (#33, #34) | Résoudre `akwa.png` (`T-125`) & étiquette `WaterBottle` (`T-124`), test visuel sur GPU réel |
| **VV-14** | Robustesse | Refus atomique des états/configs invalides, > 577 contrôles sans erreur GDScript | CI cloud Godot/CodeQL/Traçabilité (#16), audits sécurité/dépendances (#28, #29) | Récupération sauvegarde corrompue en 3D, journalisation locale filtrée sans données sensibles |
| **VV-15** | Livraison & entretien | Installation et lancement documentés (`README.md`, `MODE_EMPLOI.md`) | Export Windows jouable & vérifié (#26, `T-102`) | Test machine indépendante avec GPU (`T-104`), notes de version, procédure MAJ/retour arrière |

---

## 5. Maintenance et fonctionnement de `tools/verifier_contexte_ia.py`

- **Empreinte :** [`.context/state.json`](../.context/state.json) stocke les SHAs des branches et états des PRs (hors `contexte/ia`).
- **Commandes :**
  - `python3 tools/verifier_contexte_ia.py` : compare l'état distant GitHub à `.context/state.json` en lecture seule (`0` = `AUCUN_CHANGEMENT`, `2` = `CHANGEMENTS_DETECTES`).
  - `python3 tools/verifier_contexte_ia.py --auto-update` : met à jour `.context/state.json` et régénère uniquement le bloc factuel balisé de ce fichier (`docs/CONTEXTE_IA.md`), sans jamais modifier `AGENTS.md` ni recopier de texte libre externe.
- **Activation du workflow GitHub Actions (`.github/workflows/actualiser-contexte-ia.yml`) :**
  - Tant que la PR #8 n'est pas fusionnée sur la branche par défaut du dépôt, `schedule` (`*/5 * * * *`, minimum autorisé par GitHub) est inactif par défaut côté GitHub. Une fois le fichier présent sur la branche par défaut, il met à jour la branche `contexte/ia` toutes les 5 minutes et lors des `push` s'il détecte un changement réel.
