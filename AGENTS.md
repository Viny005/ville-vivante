# AGENTS.md — Contexte unifié pour toutes les IA (Ville Vivante)

> **Dernière synchronisation :** `2026-12-25T18:40:00Z` · **Dépôt :** `Viny005/ville-vivante` · **Branche live (MAJ / 15 min) :** `contexte/ia`  
> **Si vous lisez ce fichier depuis `main` ou une branche ancienne :** récupérez toujours la version fraîche en 1 commande (`git fetch origin contexte/ia && git show origin/contexte/ia:AGENTS.md` ou `gh api "repos/Viny005/ville-vivante/contents/AGENTS.md?ref=contexte/ia" --jq .content | base64 -d`).  
> **Protocole d'économie de tokens :** Lire `AGENTS.md` **en premier**. Ne **pas** scanner les 11+ branches ni lire les ~20 fichiers `docs/*.md` au hasard. Utiliser la **Table de routage (§4)** pour ouvrir uniquement les 2 ou 3 fichiers utiles à votre tâche, et consulter [`docs/CONTEXTE_IA.md`](docs/CONTEXTE_IA.md) seulement si vous avez besoin des contrats détaillés, conventions Blender↔Godot ou matrices VV.

---

## 1. Alerte immédiate sur le dépôt, les branches parallèles et les zones de conflit

- **`main` (`b0bfdc5`) ne contient PAS encore le code du jeu** (seulement un `README.md` initial). Tout le projet vit dans les branches et PR ouvertes ci-dessous.
- **Piège du clone partiel :** certains environnements clonent uniquement `main` (`fetch = +refs/heads/main:refs/remotes/origin/main`). Pour inspecter ou récupérer une branche distante :
  `git fetch origin <nom-branche>:refs/remotes/origin/<nom-branche>` ou `gh api repos/Viny005/ville-vivante/...`.
- **Zones chaudes de conflit inter-IA (4 branches actives en parallèle au-dessus de `20965ff` / PR #4) :**
  `world.gd`, `monde_interface.gd`, `reglages/registre.gd` et `residents/street_cast.gd` sont modifiés simultanément par `ww9epe` (PR #5), `xcyu3v` (PR #7) et `quartier-populaire-douala`. **Toujours vérifier ces 4 fichiers avant d'y toucher ou de fusionner.**

### État des 12 branches et 7 Pull Requests ouvertes

| Branche | PR | Base | SHA | Statut & rôle exact |
|---|---|---|---|---|
| `claude/project-thread-c84qu9` | **#4** | `developpement/regles-missions` | `20965ff` | **TRONC COMMUN V3 (« Version commune » — 585 fichiers)**. Réunit rendu Forward+ PBR, architecture Douala (25 GLB), banc Forward+ (`prototypes/banc_rendu/`), 15 humains riggés + véhicules détaillés, simulation de 600 habitants/police/tarifs (`residents/`), interface diégétique (`interface/`) et atelier F2 v3 (15 pages). **Base des 4 chantiers parallèles ci-dessous.** |
| `claude/project-thread-ww9epe` | **#5** | `developpement/regles-missions` | `8e3f379` | **Véhicules, humains & aléas routiers** (+4 commits sur PR #4) : camion, vélo, 4x4, 2 motos-taxis, `gabarits.gd`, `regard.gd`, plis vêtements, visages + pannes, remorquage (`aleas_route.gd`), chutes 2-roues, rayures (`rayures.gdshader`) et scènes de rue. |
| `claude/project-thread-xcyu3v` | **#7** | `claude/project-thread-c84qu9` | `7d93e42` | **Vie de rue, pluie, patrouilles & loisirs** (+1 commit sur PR #4) : parapluies et bâches d'étals sous la pluie (`street_props.gd`), rondes/contrôles de police dès niveau 2 (`residents/patrol.gd`), discussions amis/proches, pages F2 `patrouilles.gd` et `vie_rue.gd`, `residents/test_rue.gd`. |
| `claude/quartier-populaire-douala` | *(WIP)* | *(sur PR #4)* | `12cd743` | **Quartier populaire de Bépanda (WIP)** (+1 commit sur PR #4) : scène séparée `prototypes/ville_3d/quartiers/bepanda.{tscn,gd}`, `batisseur.gd`, `maisons.gd`, `habitants_quartier.gd`, `donnees/bepanda.json`, shaders canal/herbe/sol, page F2 `reglages/bepanda.gd` + 4 accessoires GLB. |
| `claude/project-thread-u0pwup` | *(en cours)* | *(sur PR #4)* | `b032d71` | **Outils carte/captures UI** (+1 commit sur PR #4) : `interface/outils/{capturer_jeu.gd,telecharger_carte.py}` et 9 nouvelles captures `docs/visuels/interface/*.jpg`. |
| `chatgpt/economie` | *(créée)* | `developpement/regles-missions` | `d3331f1` | **Branche économie (ChatGPT)** créée depuis `d3331f1` (aucun commit propre pour l'instant). **Attention :** `residents/pricing.gd`, `reglages/tarifs.gd` et les maquettes `MoniSawa`/comptes du Carnet existent déjà sur PR #4 (`20965ff`) — s'appuyer dessus plutôt que de les recréer. |
| `claude/project-thread-ii5vdy` | **#6** | `developpement/regles-missions` | `0ac2138` | **Direction artistique & sources Blender** (sur `d3331f1`, parallèle à PR #4) : `docs/DIRECTION_ARTISTIQUE_DOUALA.md`, `ressources/architecture/kit_architecture_douala.blend`, 6 accessoires GLB (`ressources/accessoires-glb/`), `tools/concepts_blender/`. |
| `developpement/regles-missions` | **#2** | `conception/jeu-complet` | `d3331f1` | Socle technique antérieur (96 fichiers) : moteur Python de règles/missions/sauvegardes, prototype JS Akwa, premier prototype 3D Godot, météo dynamique et F2 v2. |
| `veille-douala` | **#3** | `main` | `14afe87` | Veille documentaire sourcée sur Douala (`docs/observations-douala.md` : Youpwè–Manoka, Bonabéri, Lendi, crues, pistes `DLA-001`+). **Documentation seule**, séparée du code. |
| `conception/jeu-complet` | **#1** | `main` | `b223f89` | Cahier des charges de référence (`VV-01` à `VV-15`, décisions critiques `D-01` à `D-05`, `docs/TRAVAIL_AUTONOME.md`). |
| `livraison/pr4-archive-complete` | — | — | `cebdb65` | Archive zip en 4 parties du commit `20965ff`. **Transfert uniquement : NE JAMAIS FUSIONNER NI UTILISER COMME BASE.** |
| `contexte/ia` | — | `main` | *(cette branche)* | Contexte unifié inter-IA (`AGENTS.md`, `CLAUDE.md`, `docs/CONTEXTE_IA.md`, `.context/state.json`), actualisé automatiquement toutes les 15 min. |

---

## 2. Vision et périmètre produit (résumé exécutif)

- **Jeu 3D solo en monde ouvert à Douala** (caméra 3e personne, hors connexion, cible prioritaire PC Windows natif sous **Godot 4.8** + GDScript typé, assets originaux Blender 5.3 / glTF 2.0 PBR ; export Web Compatibility secondaire si viable).
- **Douala d'abord (`VV-02/10/13`) :** représenter progressivement toute la ville (Akwa, Bonanjo, Deïdo, New Bell/Marché Central, Bonapriso, Bonabéri, Lendi, axes PK, deux rives du Wouri) avant toute autre ville. Repères publics réels sourcés (OSM/Overture) vs bâtiments ordinaires, commerces et personnages **100 % fictifs et originaux**.
- **Chronologie :** `1 heure réelle = 1 jour virtuel` (`minute 0` = lundi 00:00). Monnaie en **entiers FCFA** avec transactions atomiques.

---

## 3. Règles et invariants NON NÉGOCIABLES (à ne jamais casser)

1. **Séparation stricte en 3 couches dans `prototypes/ville_3d/` :**
   - **Décide (logique pure, sans dépendance à l'UI ni aux enveloppes HD) :** `world.gd`, `weather.gd`, `soleil.gd`, `city.gd`, `city_conditions.gd`, `player.gd`, `character_condition.gd`, `pedestrians.gd`, `traffic.gd`, `vehicle_damage.gd`, `encounters.gd`, `mission.gd`, `residents/{population,resident_sim,standing,street_mood,consequences,pricing}.gd`.
   - **Affiche (présentation uniquement, zéro règle métier) :** `rendu.gd`, `architecture/architecture.gd`, `personnage_realiste.gd`, `geste_telephone.gd`, `regard.gd`, `vehicule_realiste.gd`, `residents/street_cast.gd`, `monde_interface.gd` (script de `main.tscn`, étend `world.gd`), `interface/**`.
   - **Réglages Atelier F2 v3 (une seule place par réglage, éditable en jeu sans modifier le code) :** `reglages/*.gd` enregistrés dans `reglages/registre.gd` (`configuration.data.modules[CLE]`), `rendu.gd` (`graphics`), `game_config.gd` (`architecture`), `reglages_visuels.gd` (`visuals`).
     - *Doublons supprimés à ne jamais réintroduire :* flotte/plaques/genre/vitesse/solidité uniquement dans `modules.vehicules.flotte` (`visuals.cars`, `max_speed`, `damage_factor` n'existent plus) ; FOV uniquement dans `modules.joueur.champ` ; modèles passants rattachés à l'ID stable (jamais au nom affiché). Toute évolution du format config (`user://ville_vivante_config.json`) doit migrer v1 et v2 sans perte.
2. **Scène et lumière :** **Un seul `DirectionalLight3D` (soleil/lune) et un seul `WorldEnvironment`** dans le monde (`world.gd`). `weather.gd` est l'unique source de vérité pour la pluie, les flaques et l'humidité (`vv_humidite`). Ni le téléphone ni les menus n'arrêtent l'horloge : seul l'atelier `F2` suspend le monde.
3. **Conséquences, protagonistes et mineurs :**
   - Trois protagonistes aux noms provisoires (`0`=Maya, `1`=Idriss, `2`=Nadia) : **toujours passer l'indice `protagoniste`** aux appels `residents/` (défaut `0` si omis).
   - **Trois systèmes séparés par protagoniste :** `Réputation` (`-100..100`, quartier, lente), `Population` (`0..5`, quartier, courte, jamais de violence collective), `Police` (`0..5`, ville, déclenchée uniquement après appel témoin, **retour à 0 toujours possible** même sans argent). Pas de mort permanente ni de changement de personnage forcé.
   - **Protection stricte des mineurs :** un mineur ne reçoit **jamais** un modèle d'adulte (seul l'écolier ≤ 13 ans utilise `junior_ecolier.glb`, les autres gardent la silhouette simple) et reste **totalement hors des systèmes adultes** (bars, témoignages, incidents, relations hors famille).
   - **Neutralité :** aucun quartier, prénom, culte ou métier ne modifie l'honnêteté, le courage ou la probabilité d'incident.
4. **Licences et dépôt public :**
   - Inscrire toute ressource externe dans `ressources/registre.json` et vérifier avec `python tools/telecharger_ressources.py --verifier`.
   - **Bannis du dépôt public :** Mixamo, Quixel Megascans/Fab, CC BY-NC, modèles extraits de jeux, marques réelles, packs low-poly.
   - `prototypes/akwa/preview/akwa.png` (et `interface/decor/`) : provenance non confirmée, **interdit de la charger dans le jeu** (un test automatique le vérifie).
   - Toujours afficher `© contributeurs OpenStreetMap` sur la carte (licence ODbL).
5. **Tests et discipline Git :**
   - Lancer les tests Godot de config/monde **obligatoirement avec `-- --verify`** (comme dans `scripts/verifier-ville.sh`), sinon le profil F2 local du joueur est écrasé.
   - Godot peut retourner le code `0` malgré une erreur GDScript : échouer dès qu'apparaît `SCRIPT ERROR:` ou `ERROR:` dans la sortie (`run_godot` dans `scripts/verifier-ville.sh`).
   - Ne jamais pousser directement sur `main`, force-push, fusionner automatiquement ni écraser une branche concurrente. Distinguer explicitement **testé en moteur**, **rendu hors moteur (Blender)** et **non mesuré** (les FPS GPU ne sont pas encore mesurés).

---

## 4. Table de routage rapide (quoi ouvrir et tester selon la tâche)

| Domaine de tâche | Fichiers sources principaux (sur `ww9epe`) | Doc ciblée | Commande de test rapide |
|---|---|---|---|
| **Boucle monde, horloge, météo, soleil** | `prototypes/ville_3d/{world,weather,soleil,city_conditions}.gd` | `docs/METEO_ET_ECLAIRAGE.md` | `godot --headless --path prototypes/ville_3d --script test_weather.gd -- --verify` |
| **Rendu Forward+, matériaux PBR, shaders** | `prototypes/ville_3d/rendu.gd`, `shaders/*.gdshader`, `materiaux/generer.py`, `prototypes/banc_rendu/` | `docs/RENDU_REALISTE.md`, `docs/INTEGRATION_RENDU_GODOT.md` | `godot --headless --path prototypes/ville_3d --script test_rendu.gd -- --verify` |
| **Architecture Douala & végétation 3D** | `prototypes/ville_3d/{city.gd,architecture/architecture.gd,architecture/facade.gdshader}`, `tools/architecture/*.py` | `docs/ARCHITECTURE_DOUALA.md` (+ `DIRECTION_ARTISTIQUE_DOUALA.md` sur PR #6) | `godot --headless --path prototypes/ville_3d --script test_architecture.gd -- --verify` |
| **Personnages, véhicules, circulation, dégâts** | `prototypes/ville_3d/{player,pedestrians,traffic,traffic_vehicle,vehicle_damage,gabarits,personnage_realiste,vehicule_realiste,regard,geste_telephone}.gd`, `tools/modeles/*.py` | `docs/PERSONNAGES_ET_VEHICULES.md` | `godot --headless --path prototypes/ville_3d --script test_realisme.gd -- --verify` et `test_traffic.gd` |
| **Habitants (600 PNJ), réputation, police** | `prototypes/ville_3d/residents/{population,resident_sim,standing,street_mood,consequences,street_cast}.gd`, `residents/data/*.json` | `docs/HABITANTS.md` | `godot --headless --path prototypes/ville_3d --script residents/test_residents.gd -- --verify` |
| **Prix FCFA, taxis et négociation** | `prototypes/ville_3d/residents/pricing.gd`, `reglages/tarifs.gd` | `docs/TARIFS_ET_NEGOCIATION.md` | `godot --headless --path prototypes/ville_3d --script residents/test_tarifs.gd` |
| **Interface (HUD, téléphone, carte, carnet)** | `prototypes/ville_3d/monde_interface.gd`, `interface/{interface,etat,style}.gd`, `interface/{composants,ecrans}/*.gd` | `prototypes/ville_3d/interface/README.md` | `godot --headless --path prototypes/ville_3d --script interface/test_interface.gd` |
| **Atelier F2 v3 & schémas de réglages** | `prototypes/ville_3d/{config_editor,game_config,reglages_visuels}.gd`, `reglages/{registre,schema,*}.gd` | `docs/CONFIGURATION_ET_EVENEMENTS.md` | `godot --headless --path prototypes/ville_3d --script test_atelier.gd -- --verify` |
| **Moteur de missions Python, sauvegardes, Akwa JS** | `tools/{mission_validator,mission_runtime,daily_life,save_store,akwa}.py`, `content/mission_proposals.json`, `prototypes/akwa/` | `docs/MISSION_REFERENCE.md` | `python3 -m unittest discover -s tests -v && node --test prototypes/akwa/tests/mission.test.js` |
| **Import géodata Douala & registre licences** | `tools/{importer_douala,telecharger_ressources}.py`, `ressources/registre.json` | `docs/CATALOGUE_RESSOURCES.md` | `python3 -m unittest tests/test_ressources.py -v` |
| **Veille documentaire Douala** | `docs/observations-douala.md` (branche `veille-douala`) | `docs/CAHIER_DES_CHARGES.md` §10 | Branche séparée, aucune modification de code |
| **Suite de non-régression complète** | Tout le dépôt | `docs/MODE_EMPLOI.md` | `bash scripts/verifier-ville.sh` |
