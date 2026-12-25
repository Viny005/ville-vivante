# Contexte Technique Détaillé — Ville Vivante (Référence Inter-IA)

> **Dernière synchronisation :** `2026-12-25T18:47:56Z`  
> Ce document complète [`AGENTS.md`](../AGENTS.md) avec les détails d'architecture, les contrats entre modules, les conventions 3D Blender↔Godot, la matrice d'avancement `VV-01` à `VV-15` et les limites connues. Il est maintenu par l'agent responsable du contexte pour éviter aux autres IA de relire les 20 documents et les 600+ fichiers du dépôt.

---

## 1. Filiation des branches, chantiers parallèles et matrice de conflits

```text
main (b0bfdc5)
 ├── contexte/ia                      [Contexte inter-IA auto-actualisé, sans binaires]
 ├── veille-douala (14afe87, PR #3)   [Docs uniquement : docs/observations-douala.md]
 └── conception/jeu-complet (b223f89, PR #1) [Cahier des charges VV-01..15 & D-01..05]
      └── developpement/regles-missions (d3331f1, PR #2) [Socle Python + Akwa JS + ville_3d v2]
           ├── chatgpt/economie (d3331f1) [Créée depuis d3331f1 — attention : pricing.gd & tarifs.gd sont déjà dans PR #4 !]
           ├── claude/project-thread-ii5vdy (0ac2138, PR #6) [DA Douala, .blend, 6 accessoires GLB, concepts Blender]
           └── claude/project-thread-c84qu9 (20965ff, PR #4) [TRONC COMMUN V3 : 585 fichiers]
                ├── claude/project-thread-ww9epe (8e3f379, PR #5) [+camion, vélo, 4x4, motos-taxis, pannes/remorquage, chutes 2-roues, rayures]
                ├── claude/project-thread-xcyu3v (7d93e42, PR #7) [+pluie habitants/parapluies, patrouilles niv.2+, loisirs/relations, F2 patrouilles & vie_rue]
                ├── claude/quartier-populaire-douala (12cd743, WIP) [+scène séparée Bépanda : quartiers/bepanda.tscn, shaders canal/herbe/sol, F2 bepanda]
                └── claude/project-thread-u0pwup (b032d71) [+interface/outils/{capturer_jeu.gd,telecharger_carte.py}, captures UI]

[Hors arbre de fusion] livraison/pr4-archive-complete (cebdb65) -> 4 archives .zip de 20965ff, NE JAMAIS FUSIONNER.
```

### Matrice live des branches, Pull Requests et fichiers modifiés simultanément

<!-- AUTO-CONTEXT:START -->
- **Zones chaudes de conflit inter-IA (fichiers code modifiés simultanément par rapport au tronc `developpement/regles-missions` / `6b97610`) :**
  - `prototypes/ville_3d/monde_interface.gd` ← modifié par `claude/project-thread-xcyu3v`, `claude/quartier-populaire-douala`
  - `prototypes/ville_3d/reglages/registre.gd` ← modifié par `claude/project-thread-xcyu3v`, `claude/quartier-populaire-douala`
  - `prototypes/ville_3d/residents/street_cast.gd` ← modifié par `claude/project-thread-ww9epe`, `claude/project-thread-xcyu3v`
  - `prototypes/ville_3d/world.gd` ← modifié par `claude/project-thread-ww9epe`, `claude/project-thread-xcyu3v`, `claude/quartier-populaire-douala`
  - **Toujours vérifier ces fichiers avant d'y toucher ou de fusionner.**

### État live des 13 branches et 7 Pull Requests ouvertes (`2026-12-25T18:47:56Z`)

| Branche | PR | Base | SHA | Rôle & dernier commit |
|---|---|---|---|---|
| `developpement/regles-missions` | **#2** | `conception/jeu-complet` | `6b97610` | **TRONC D'INTÉGRATION ACTIF** (inclut désormais la PR #4 « Version commune » fusionnée) : Forward+ PBR, archi Douala 25 GLB, 15 humains + véhicules, 600 habitants/police/tarifs, UI diégétique, atelier F2 v3, règles Python & Akwa JS. *(Dernier commit : « Merge pull request #4 from Viny005/claude/project-thread-c84qu9 »)* |
| `claude/project-thread-ww9epe` | **#5** | `developpement/regles-missions` | `6c04aaf` | **Véhicules, humains & aléas routiers** : camion, vélo, 4x4, 2 motos-taxis, `gabarits.gd`, `regard.gd`, plis/visages, pannes/remorquage (`aleas_route.gd`), chutes 2-roues, rayures. *(Dernier commit : « Régler le remorquage, les chutes et la place des grands conducteurs »)* |
| `claude/project-thread-xcyu3v` | **#7** | `developpement/regles-missions` | `7d93e42` | **Vie de rue, pluie, patrouilles & loisirs** : parapluies/bâches sous la pluie (`street_props.gd`), patrouilles police niv. 2+ (`patrol.gd`), discussions proches, F2 `patrouilles` & `vie_rue`. *(Dernier commit : « VV-03/04/05/06/09 : pluie, patrouilles, loisirs et relations visibles dans la rue »)* |
| `chatgpt/economie` | — | — | `de30f0b` | **Économie, paie, réserve & sauvegardes (ChatGPT)** — branche partie de `d3331f1` (avant fusion PR #4) : vérifier la compatibilité avec `residents/pricing.gd`, `reglages/tarifs.gd` et F2 v3 de `developpement/regles-missions`. *(Dernier commit : « feat(economie): checkpoint autonome, paie, réserve, horloge et sauvegardes (625 Godot + 42 Python) »)* |
| `claude/quartier-populaire-douala` | — | — | `b7eebea` | **Quartier populaire de Bépanda (WIP)** : scène `quartiers/bepanda.{tscn,gd}`, `batisseur.gd`, `maisons.gd`, shaders canal/herbe/sol, F2 `bepanda.gd`. *(Dernier commit : « Merge branch 'developpement/regles-missions' of https://github.com/viny005/ville-vivante into claude/quartier-populaire-douala »)* |
| `claude/project-thread-u0pwup` | — | — | `b032d71` | **Outils carte & captures UI** : `interface/outils/{capturer_jeu.gd,telecharger_carte.py}` et captures d'interface. *(Dernier commit : « VV-09/11 : outils de capture et de téléchargement de la carte, images de la version commune »)* |
| `claude/project-thread-ii5vdy` | **#6** | `developpement/regles-missions` | `0ac2138` | **Direction artistique & sources Blender** : `docs/DIRECTION_ARTISTIQUE_DOUALA.md`, `kit_architecture_douala.blend`, 6 accessoires GLB, `tools/concepts_blender/`. *(Dernier commit : « VV-03/04 : direction artistique, concepts et sources Blender »)* |
| `claude/project-thread-c84qu9` | **#9** | `developpement/regles-missions` | `ad3850c` | **Version commune V3 (PR #4 fusionnée dans `developpement/regles-missions`)** : conservée comme point de départ historique des branches parallèles créées à `20965ff`. *(Dernier commit : « Traiter plusieurs espaces dans une plaque comme un seul »)* |
| `veille-douala` | **#3** | `main` | `14afe87` | **Veille documentaire Douala** (`docs/observations-douala.md` : Youpwè–Manoka, Bonabéri, Lendi, crues). Documentation seule, séparée du code. *(Dernier commit : « Documenter les crues, la concertation de quartier et les exercices de secours »)* |
| `conception/jeu-complet` | **#1** | `main` | `b223f89` | **Cahier des charges de référence** (`VV-01` à `VV-15`, décisions critiques `D-01` à `D-05`, `docs/TRAVAIL_AUTONOME.md`). *(Dernier commit : « docs: organiser la veille et le développement autonome »)* |
| `livraison/pr4-archive-complete` | — | — | `cebdb65` | **Archive zip en 4 parties** de `20965ff`. **Transfert uniquement : NE JAMAIS FUSIONNER NI UTILISER COMME BASE.** *(Dernier commit : « Archive complète du commit 20965ff en quatre parties »)* |
| `main` | — | — | `b0bfdc5` | **Branche par défaut** (ne contient pas encore le code du jeu tant que les PRs ne sont pas fusionnées). *(Dernier commit : « Initial commit »)* |
| `contexte/ia` | **#8** | `main` | *(auto)* | Contexte unifié inter-IA (`AGENTS.md`, `CLAUDE.md`, `docs/CONTEXTE_IA.md`), actualisé automatiquement toutes les 10 min. |
<!-- AUTO-CONTEXT:END -->

### Ordre de prise en compte pour un nouveau développement
1. **Base stable commune du jeu 3D :** `claude/project-thread-c84qu9` (PR #4, `20965ff`), ou partir directement de la branche de spécialité concernée (`ww9epe` PR #5 pour véhicules/modèles/trafic, `xcyu3v` PR #7 pour habitants/patrouilles/vie sociale, `quartier-populaire-douala` pour Bépanda) afin d'éviter un conflit inutile.
2. **Pour la direction artistique / sources Blender :** `claude/project-thread-ii5vdy` (PR #6, `0ac2138`).
3. **Pour la veille documentaire sur Douala :** `veille-douala` (PR #3, `docs/observations-douala.md`), toujours séparée du code.

---

## 2. Décisions de conception actives (`CAHIER_DES_CHARGES.md` + `DECISIONS_RECENTES.md`)

### Décisions critiques (`D-01` à `D-05` — à valider formellement par le propriétaire avant production de masse)
- **D-01 (Moteur & cible) :** **Godot 4.8 stable** + GDScript typé, **Windows PC natif hors-ligne** en cible principale ; export Web (`gl_compatibility`) souhaité pour revue mais sans promesse d'équivalence graphique. Physique `Jolt Physics` prévue dans un commit dédié (peut modifier les tests d'incidents).
- **D-02 (Carte & portée) :** **Douala entière progressivement** (`DECISIONS_RECENTES.md` dépasse la limite initiale de 1,5 km² du cahier historique) : deux rives du Wouri, Akwa, Bonanjo, Deïdo, New Bell/Marché Central, Bonapriso, Bonabéri, Lendi, axes PK, Youpwè–Manoka. Aucune autre ville avant l'achèvement de Douala. L'axe actuel de 180 m (`ville_3d`) et l'îlot réel de 800 m (`banc_rendu`, 1 016 bâtiments) sont des bancs d'essai.
- **D-03 (Histoire) :** Proposition « *Les promesses de la ville* » (4 actes, ≥ 12 missions principales, 24 missions secondaires, 6 activités récurrentes facultatives, ≥ 3 issues + épilogue en vie libre). Les fiches narratives restent des propositions tant qu'elles ne sont pas validées.
- **D-04 (Direction artistique) :** Réalisme ordinaire habité à hauteur d'œil (1,60 m, focale 28–35 mm) : ciel voilé fréquent (68–88 %), brume humide dès 200 m, usure causale (coulures sous dalles/clims, latérite rouge sur le bas des murs, rouille aux raccords de tôle), chaussée rapiécée + caniveaux + flaques dans les creux, activité visible tous les 20 m, touches vives (taxis jaunes, parasols, tissus) sur murs délavés.
- **D-05 (Modèle économique du logiciel) :** Solo hors connexion, 0 € de coût serveur récurrent, zéro achat ou service externe payant sans accord préalable.

### Contrats transversaux décidés le 25/12/2026
- **Tout paramètre fonctionnel doit devenir éditable en jeu via l'Atelier `F2`** avec ID stable, validation stricte, aperçu/brouillon, sauvegarde atomique dans `user://ville_vivante_config.json` (séparée des sauvegardes de partie) et migration ascendante sans perte (`v1` → `v2` → `v3`).
- **Noms des 3 protagonistes provisoires :** `Maya` (slot `0`), `Idriss` (slot `1`), `Nadia` (slot `2`) — modifiables dans `F2` sans recréer le personnage, ni perdre sa position ou sa mission.

---

## 3. Architecture interne de `prototypes/ville_3d/` (Version commune + PR #5)

### Contrats entre modules (« Qui décide / Qui affiche / Où régler »)

| Domaine | Décide (logique) | Affiche (vue / enveloppe) | Schéma F2 (`configuration.data`) |
|---|---|---|---|
| **Boucle & scène** | `world.gd` (`minute 0` = lundi 00:00, 1 h réelle = 1 j virtuel par défaut) | `monde_interface.gd` (script racine de `main.tscn`, étend `world.gd`) | `modules.joueur`, `modules.affichage` |
| **Météo & humidité** | `weather.gd` (épisodes déterministes lissés sur 18 min, mémoire de séchage 90 min) | `rendu.gd`, `rain_visual.gd` (MultiMesh ≤ 800 gouttes, 16 flaques) | paramètres météo dans `game_config.gd` |
| **Soleil & saisons** | `soleil.gd` (course solaire réelle à Douala ~4,05° N, lune la nuit) | `rendu.gd`, `shaders/ciel.gdshader` | météo / saison dans `F2` |
| **Rendu Forward+ PBR** | `rendu.gd` (`CHAMPS`, `OPTIONS`, `actualiser(minute)` sans état cumulé) | `shaders/{ciel,surface,vitre,feuillage,lampe}.gdshader`, `materiaux/` | `graphics` (17 réglages immédiats) |
| **Architecture & voirie** | `city.gd` (collisions boîtes + géométrie de base), `city_conditions.gd` (affluence, coupures par secteur) | `architecture/architecture.gd` (25 GLB, 8 matières PBR, `facade.gdshader`) | `architecture` (17 enseignes, usure, bâtiments détaillés au relancement), `modules.secteurs` |
| **Joueur & santé** | `player.gd`, `character_condition.gd` | `personnage_realiste.gd`, `geste_telephone.gd`, `regard.gd` | `modules.joueur`, `visuals` |
| **Passants & rencontres** | `pedestrians.gd`, `encounters.gd` (7 rencontres contextuelles non bloquantes : `H` répondre, `N` décliner, ou continuer sa route) | `personnage_realiste.gd`, `regard.gd` | `modules.passants`, rencontres F2 |
| **Circulation & dégâts** | `traffic.gd`, `traffic_vehicle.gd`, `vehicle_damage.gd` (4 zones + verrou de contact), `gabarits.gd` (dimensions par genre) | `vehicule_realiste.gd` (ouvrants, phares nocturnes, bris vitres, plaques uniques, conducteur) | `modules.vehicules` (`flotte` : genre, plaque, peinture, taxi, sens, vitesse, solidité) |
| **Habitants (600 PNJ)** | `residents/population.gd`, `residents/resident_sim.gd` (`state_at(id, minute)` pur sans muter, ~20 µs/requête ; `advance(minute)` seul mutateur) | `residents/street_cast.gd` (instancie au plus 14 habitants proches) | `residents/data/{routines,activities,social}.json` |
| **Réputation, foule, police** | `residents/standing.gd`, `residents/street_mood.gd` (0..5 quartier), `residents/consequences.gd` (0..5 ville) — **1 instance `standings[i]` par protagoniste `0..2`** | `interface/` (règle tracée main / oreille rouge / gyrophare bleu + démarches dans le Carnet) | `modules.consequences` (`reglages/consequences.gd`) |
| **Prix FCFA & marchandage** | `residents/pricing.gd` (`open_haggle`, `offer`, `walk_away`, `ride`, `hail_taxi`) | Salut `G` aux vendeurs/motos-taxis + écran Carte (`Akwa ↔ Bonapriso`, etc.) | `modules.tarifs` (`reglages/tarifs.gd`) |
| **Interface diégétique** | Aucune règle dans `interface/` : émet `ui.demande(action, valeur)` et lit `ui.etat` (`etat.gd`) | `interface/interface.gd`, `composants/*`, `ecrans/*` (`Tab` tél, `B` carnet, `M` carte) | `modules.affichage` |

### Ajouter un nouveau domaine de réglages dans l'Atelier F2 v3
1. Créer `prototypes/ville_3d/reglages/<domaine>.gd` exposant `CLE`, `TITRE`, `defaults()`, `schema()` (types documentés dans `reglages/schema.gd`) et optionnellement `coherence(valeurs)`.
2. Inscrire `<domaine>` dans `DOMAINES` de `prototypes/ville_3d/reglages/registre.gd`.
3. Lire `configuration.data.modules[CLE]` dans `world.apply_modules()` (ou `configure_residents()`). Aucun code d'UI F2 n'est à écrire.

---

## 4. Conventions techniques 3D (Blender 5.3 ↔ Godot 4.8)

- **Unités et repères dans Godot (`ville_3d`) :**
  - Unité = **1 mètre**.
  - **Personnages (`modeles/personnages/*.glb`) :** avant orienté vers **`-Z`**, origine au sol entre les pieds. 15 modèles (Maya, Idriss, Nadia, 11 adultes + `junior_ecolier.glb` 12 ans), 50k–87k triangles, squelette **55 os**, yeux mobiles, **11 blendshapes faciaux**, **25 animations** intégrées. MSAA 4x requis pour cheveux/cils.
  - **Véhicules (`modeles/vehicules/*.glb`) :** avant orienté vers **`+Z`**. Modèles actuels : `taxi.glb`, `berline.glb` (~250k tris), `moto_taxi.glb` (67k tris), `tout_terrain.glb` / 4x4 (272k tris), `camion.glb` (284k tris), `velo.glb` (17,5k tris).
  - **Piège d'axe des dégâts (`vehicle_damage.gd` ↔ `vehicule_realiste.gd`) :** dans `vehicle_damage.gd`, la zone `right` correspond à `+X` local, soit le **côté gauche du conducteur** (véhicule orienté `+Z`). Utiliser la table `FORMES` de `vehicule_realiste.gd` qui effectue déjà la correspondance avec `degat_avant/arriere/gauche/droite`.
  - **Bâtiments (`architecture/modeles/*.glb`) :** façade sur l'axe `X`, côté rue vers **`+Z`**, origine au pied gauche de la façade. Les GLB n'embarquent pas de textures : `architecture.gd` remplace les matériaux par leur nom (`mur`, `beton`, `tole`, `rideau`, `vitre_a`, etc. — **ne jamais renommer ces slots matériaux**).
  - **Couleur de sommet des façades :** `COLOR.r` code la distance sous les dalles/acrotères pour placer les coulures dans `facade.gdshader` — **ne jamais l'utiliser comme albédo**.
- **Rendu & Shaders Godot 4.8 :**
  - Tout matériau extérieur doit lire l'uniforme global/paramètre d'humidité (`vv_humidite`) piloté par `rendu.gd` depuis `weather.gd`.
  - Dans les shaders, passer les graines aléatoires par bâtiment/instance en `varying flat` (sinon l'interpolation produit du bruit noir pixel par pixel).
  - Laisser `sdfgi_use_occlusion = false` (noircit excessivement les rues étroites). Tone mapping AgX (contraste ~1,5, saturation ~1,12). En repli `gl_compatibility` de nuit, neutraliser les flaques réfléchissantes (sinon elles apparaissent noires).
- **Positionnement géographique Carte (`interface/carte/`) :**
  - Coordonnées locales en mètres depuis `9,70° E, 4,045° N` (`x` vers l'est, `y` vers le sud). Emprise Overture/OSM disponible pour `tools/importer_douala.py` : `lon 9.60..9.90`, `lat 3.95..4.20` (521 409 bâtiments, 39 464 tronçons). Au-delà de ~4 km de l'origine 3D, prévoir un recentrage d'origine flottante pour éviter le jitter float32.

---

## 5. État réel des exigences `VV-01` à `VV-15` et limites connues

| ID | Exigence | État réel sur PR #4 + branches actives (#5, #7, Bépanda) | Ce qui manque pour la cible finale |
|---|---|---|---|
| **VV-01** | Déplacements & caméra | Marche, course, caméra 3e personne, FOV réglable F2, ralentissement si blessé | Saut, escalade, franchissement d'obstacles, évitement caméra complet |
| **VV-02** | Monde continu | Rue d'essai 180 m (`ville_3d`), îlot réel Akwa 800 m (`banc_rendu`, 1 016 bât.) + scène séparée Bépanda WIP (`quartier-populaire-douala`) | Unifier Akwa réel + Bépanda dans un monde continu, streaming par dalles (80 m / blocs 400 m), intérieurs |
| **VV-03** | Mobilité | Circulation autonome (berlines, taxis, 4x4, camion, vélo, motos-taxis) + pannes, remorquage, chutes 2-roues et rayures (PR #5 `8e3f379`), tarifs taxi/moto | Entrer/conduire un véhicule (`VehicleBody3D` / Easy Vehicle Physics), trajet passager taxi complet |
| **VV-04** | PNJ & circulation | 600 habitants simulés (`resident_sim.gd`), ≤ 14 affichés (`street_cast.gd`), rondes de patrouille dès niv. 2 & réactions pluie/parapluies (PR #7 `7d93e42`) | `NavigationAgent3D` sur navmesh de quartier, `WorkerThreadPool` au changement de jour (> quelques centaines de PNJ), animaux |
| **VV-05** | Horaires & météo | Horloge 1h=1j, soleil réel Douala, pluie/séchage 90 min, flaques, coupures électriques par secteur, bâches/parapluies (PR #7) | Sons météo, calendrier annuel activé par défaut, abris intérieurs |
| **VV-06** | Interactions | Salut `G`, rencontres `H`/`N`, téléphone `Tab`, démarches Carnet `B`, scènes de rue (PR #5) & loisirs/discussions amis (PR #7) | Écran complet de marchandage et d'achat, lieux intérieurs interactifs |
| **VV-07** | Histoire principale | Absente du moteur 3D (proposition 4 actes dans `CAHIER_DES_CHARGES.md`) | Validation D-03, écriture et implémentation des 12+ missions principales et 3 fins |
| **VV-08** | Missions annexes | Moteur Python (`tools/mission_runtime.py`, 4 graphes + Akwa) + mission « Je suis devant » jouable en 3D et HTML | Relier le validateur/graphe multi-missions complet à `ville_3d`, 24 missions + 6 activités |
| **VV-09** | Relations & économie | Réputation `-100..100`, tarifs FCFA dynamiques, négociation (`pricing.gd`), démarches payantes/gratuites, potins/couples/disputes d'amis (PR #7) | Portefeuille complet, banque/MoniSawa jouable, inventaire/Sac relié en jeu, emplois, logements |
| **VV-10** | Carte & journal | Maquette 3D Overture/OSM (134 991 bât.), mini-carte, estimation trajets, Carnet mission/situation | LOD sur la maquette 135k bât., guidage GPS actif (« Y aller »), masquage granulaire |
| **VV-11** | Sauvegarde | 3 slots atomiques + backup + migration v1→v2 en Python (`tools/save_store.py`) ; `snapshot()/restore()` sur `residents` (clé opt. `nouvelles` en PR #7) & `encounters` ; profil F2 v3 persistant | **Brancher la sauvegarde complète de partie (monde 3D + habitants + véhicules + missions + portefeuille) dans `ville_3d`** |
| **VV-12** | Réglages & accessibilité | Clavier ZQSD/WASD/flèches, caméra IJKL/souris, sous-titres rue, 15+ pages F2 (+ `patrouilles`, `vie_rue`, `bepanda`) | Persistance du menu Réglages accessibilité entre parties, support manette, remapping complet |
| **VV-13** | Identité visuelle & sonore | Forward+ PBR, kit architectural Douala, 15 persos & 6 types véhicules originaux, DA Blender (PR #6) | **Audio spatialisé 100 % absent**, textures photo locales Douala, validation culturelle par habitants |
| **VV-14** | Robustesse | Validation stricte F2 v3, refus sauvegardes corrompues, > 577 contrôles automatisés (Python + JS + Godot headless) | CI GitHub Actions (`.github/workflows/`), journalisation locale standardisée |
| **VV-15** | Livraison & entretien | `scripts/verifier-ville.sh` reproductible, `MODE_EMPLOI.md` | Build Windows empaqueté, benchmark FPS/RAM sur GPU réel, procédure release/rollback |

### Limites techniques critiques à connaître
1. **Zéro mesure FPS sur GPU réel :** tous les tests Godot ont tourné en conteneur CPU (rendu logiciel / headless). Sur `ww9epe` (PR #5), le chargement de la rue complète en `Forward+` fige le conteneur sans GPU (les captures rue de PR #5 ont été prises en `Compatibility`). À tester impérativement sur machine avec GPU dédié, et prévoir des **LOD** (les véhicules font 250k–284k tris et les humains 50k–87k tris !).
2. **Intégration croisée à faire avec soin :** les 4 chantiers post-PR #4 (`ww9epe` #5, `xcyu3v` #7, `quartier-populaire-douala`, `u0pwup`) n'ont pas encore été réunis entre eux ; fusionner en vérifiant `world.gd`, `monde_interface.gd`, `reglages/registre.gd` et `residents/street_cast.gd`.
3. **Export Web :** non retesté depuis le passage aux modèles haute densité et à la couche `rendu.gd`.

---

## 6. Maintenance automatique de ce contexte

- L'état de référence des branches et PRs analysées est stocké dans [`.context/state.json`](../.context/state.json).
- Le script [`tools/verifier_contexte_ia.py`](../tools/verifier_contexte_ia.py) interroge l'API GitHub en lecture seule, compare les SHAs des branches et l'état des PRs avec `.context/state.json` :
  - `python3 tools/verifier_contexte_ia.py` → affiche `AUCUN_CHANGEMENT` (code `0`) si rien n'a bougé, ou le rapport exact des nouveaux commits/branches/PRs (code `2`) si une mise à jour de `AGENTS.md` et `docs/CONTEXTE_IA.md` est requise.
  - `python3 tools/verifier_contexte_ia.py --write-state` → enregistre la nouvelle empreinte après mise à jour du contexte.
