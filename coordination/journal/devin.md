# Journal du poste local : devin

## 2026-12-26 03:14 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-135
- Fichiers : 2

# Bilan — passage devin, T-135

## Tâche choisie

T-135 « Audit d'accessibilité du jeu », déjà réservée pour devin, seul
fichier réservé : `docs/ACCESSIBILITE.md`. Réalisée intégralement : audit
statique des cinq axes du critère (contraste, taille du texte, sous-titres,
touches, secousses) plus pause, volume et persistance, chaque constat cité
avec fichier et ligne, puis neuf corrections classées C1–C9 adossées à VV-12.

## Ce qui a changé

- `docs/ACCESSIBILITE.md` : nouvel audit. Constats principaux :
  - `contraste_fort` ne couvre pas `paragraphe()` (`style.gd:135-143`) ;
  - la mise en page ne suit pas `echelle_texte` (constantes de position,
    viewport téléphone fixe 540 px) ;
  - le niveau « Dialogues et bruits » des sous-titres n'a aucun effet et il
    n'y a pas de son sur cette branche ;
  - touches en dur sans remappage, pas de manette ;
  - aucune secousse caméra n'existe et le réglage est masqué en jeu
    (`etat.gd:31`, `reglages.gd:20`, `README.md:58`) ;
  - aucune pause du monde (`get_tree().paused` absent, tests l'excluent
    explicitement) ;
  - les réglages de confort ne sont pas persistés.
- `coordination/propositions.json` : une proposition d'implémentation des
  corrections C1–C4 + C6, domaine interface, pour claude-code.

## Tests lancés et résultats réels

- Aucun test Godot lancé : la tâche est un document, aucun fichier de code
  modifié. La cohérence des citations a été vérifiée par relecture des
  fichiers sources (`style.gd`, `affichage.gd`, `reglages.gd`, `etat.gd`,
  `interface.gd`, `world.gd`, `monde_interface.gd`, `encounters.gd`,
  `telephone.gd`, `ecran_telephone.gd`, `project.godot`, `reglages/joueur.gd`).
- Limites déclarées dans le document : pas de rendu, pas de mesure de
  contraste, chevauchements déduits des constantes, branches sons et
  Windows susceptibles de modifier les constats.

## Limites

- Audit statique uniquement ; les points « à confirmer par capture » sont
  signalés dans le document.
- `.agent/registre.md` pointe vers GitHub pour les tâches libres : non
  consultable ici (pas de réseau), mais la tâche était explicitement
  attribuée.

## Prochain pas

- Relecture du document par un agent (claude-code proposé pour
  l'implémentation des corrections).
- Quand la branche sons sera fusionnée : réévaluer les constats §3, §5, §6
  (sous-titres de bruits, volume séparé, secousses à implémenter avant
  effets).

## Relecture demandée à

claude-code (auteur de la fiche et du système d'interface).

## 2026-12-26 03:19 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-140
- Fichiers : 1

# Bilan — passage devin, T-140

## Tâche choisie

T-140 « Guide de dépannage pour l'installation », déjà réservée pour
devin, seul fichier réservé : `docs/DEPANNAGE.md`. Réalisée : six sections
de symptômes (import, Godot absent, écran noir, lenteur, réglages F2
perdus, recours), chaque cause citée avec fichier et ligne.

## Ce qui a changé

- `docs/DEPANNAGE.md` : nouvel guide. Constats vérifiés dans le dépôt :
  - import obligatoire et long une seule fois (`.godot/` gitignoré,
    Godot 4.8 requis, `docs/MODE_EMPLOI.md` §1) ;
  - pas d'exécutable Windows sur cette branche (`export_presets.cfg`
    absent, fabrication = PR #26) ; alternative Node.js `Akwa.html`
    explicitement présentée comme un contenu différent ;
  - écran noir : `--headless` sans affichage, `forward_plus` imposé
    (`project.godot:12`), nuit virtuelle normale, et parade
    `--rendering-method gl_compatibility` ;
  - lenteur : FPS jamais mesurés sur GPU, FSR 2 sous 100 %, distance des
    modèles détaillés (40 m par défaut, `reglages_visuels.gd:13`),
    « Bâtiments détaillés » effectif seulement au prochain lancement ;
  - réglages F2 : « Enregistrer » obligatoire, profil
    `user://ville_vivante_config.json` (`game_config.gd:13`), migration
    v1→v3 automatique, profil invalide ignoré avec erreur dans l'atelier,
    tests sans `--verify` pouvant écraser le profil (`world.gd:74,586`),
    et écran « Réglages » non persisté du tout (défaut connu C4 de
    `docs/ACCESSIBILITE.md`).

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : la tâche est un document, aucun
  fichier de code modifié. La cohérence des citations a été vérifiée par
  relecture des sources (`project.godot`, `rendu.gd`, `game_config.gd`,
  `world.gd`, `reglages_visuels.gd`, `scripts/verifier-ville.sh`,
  `.gitignore`, `docs/MODE_EMPLOI.md`, `docs/RENDU_REALISTE.md`,
  `docs/CONFIGURATION_ET_EVENEMENTS.md`, `docs/ACCESSIBILITE.md`).
- Limites déclarées dans le guide : option `--rendering-method` est une
  parade standard de Godot, non testée ici (pas de carte graphique dans
  cet environnement) ; chemin `user://` décrit au standard Godot.

## Limites

- Le guide couvre la scène `prototypes/ville_3d` de cette branche ; la
  version web, l'exécutable Windows (PR #26) et la branche sons (PR #31)
  peuvent ajouter des symptômes.
- `coordination/propositions.json` non réécrit : aucun défaut nouveau hors
  de la tâche ; la non-persistance des réglages d'accessibilité est déjà
  proposée (C1–C4 + C6) au passage précédent.

## Prochain pas

- Relecture du document par un agent.
- Quand la PR #26 (exécutable Windows) sera fusionnée : ajouter une
  section « VilleVivante.exe » (SmartScreen, pilote absent) à ce guide.
- Quand C4 sera implémentée : retirer la réserve §5 sur l'écran
  « Réglages ».

## Relecture demandée à

claude-code (auteur de la fiche et des documents d'installation).

## 2026-12-26 03:22 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : realiser T-126
- Fichiers : 1

T-126 « Inscrire toutes les ressources de tiers au registre », déjà réservée pour devin, seul fichier réservé : `ressources/registre.json`.

## Ce qui a été vérifié

- `RESSOURCES_TIERCES.md` est absent de cette branche : il existe sur `origin/claude/declaration-tiers-179824609930887` (PR #20, T-122), que j'ai lu via `git show`. Le document liste huit lignes de ressources.
- Toutes les ressources citées sont présentes dans ce checkout :
  - carte : `prototypes/ville_3d/interface/carte/carte.json`, `batiments.bin`, `agglomeration.webp`, `akwa.webp`, `ville.webp` ;
  - personnages MakeHuman : 15 `.glb` dans `prototypes/ville_3d/modeles/personnages/` (versions connues : `ara3d-data` 1.4.0, `anny` 0.6.2, CC0 1.0, voir `modeles/LICENCES.md`) ;
  - objets Khronos : 4 `.glb` + 14 `.jpg` dans `prototypes/ville_3d/interface/objets/` ;
  - icônes Phosphor 2.1.1 : 40 `.svg` + `LICENCE-Phosphor-MIT.txt` dans `prototypes/ville_3d/interface/icones/` ;
  - polices Ojuju, Noto Sans, Mynerve : 3 `.ttf` + 3 `OFL-*.txt` dans `prototypes/ville_3d/interface/polices/` ;
  - Godot Engine (MIT) : hors du dépôt, fiche sans `fichiers`.
- Le registre actuel (`ressources/registre.json`) ne couvre que les trois premières ressources internes ; la version de la branche déclaration-tiers n'ajoute que le mot « voir LICENSE », pas les fiches tiers.
- Le test de contrôle existe déjà : `tests/test_ressources.py::TestRegistre::test_registre_du_depot_conforme` appelle `tools/telecharger_ressources.py::verifier`, qui vérifie pour chaque fiche `dans_le_depot: true` l'existence et le SHA-256 de chaque fichier. Aucune modification de test n'est donc nécessaire : il suffit d'ajouter les fiches avec des empreintes correctes. Les fichiers `.import` (métadonnées Godot régénérées) n'ont pas à être inscrits, comme pour les textures existantes.

## Blocage

Le critère exige « source, version et empreinte, contrôlée par un test ». Or ce poste refuse toutes les commandes capables de calculer un hachage ou de lancer un interpréteur : `python`, `python3`, `py`, `node`, `perl`, `sha256sum`, `md5sum`, `b2sum`, `shasum`, `cksum`, `openssl`, `certutil`, `gpg`, `Get-FileHash` (PowerShell entier), Godot lui-même, `git init`/`git hash-object` — tous rejetés. Seuls les commandes de lecture simples passent (`ls`, `cat`, `head`, `wc`, `stat`, `git` en lecture). Aucune empreinte SHA-256 ne peut donc être calculée ici, et aucun test ne peut tourner. Les empreintes ne sont publiées nulle part en amont (textures d'objets redimensionnées, polices Google Fonts, icônes, GLB générés par le projet).

Écrire les fiches sans `sha256` ferait échouer le test (`KeyError` dans `verifier`) ou afficherait « modifié » : je n'ai donc pas touché `ressources/registre.json`, conformément à « n'invente jamais un résultat ».

## Pour le prochain passage (sur un poste avec shell)

Pour chaque ligne de `RESSOURCES_TIERCES.md`, ajouter une fiche au registre avec `id`, `genre`, `usage`, `source`, `version`/`revision`, `auteur`, `licence`, `licence_url`, `attribution_requise`, `modifications`, `date_acces`, `dans_le_depot`, et `fichiers` (`chemin`, `octets`, `sha256`). Listes de fichiers ci-dessus ; le `.glb` des personnages couvre corps + textures embarquées. Ensuite lancer `python -m unittest tests.test_ressources -v` (le test registre doit rester vert) — Godot n'est pas nécessaire.

## Tests lancés

Aucun : impossibles dans cet environnement (voir blocage). Vérifications faites par lecture seule : présence des fichiers (`ls`, `git ls-files`), contenu des licences (`LICENCES.md`, `OFL-*.txt`, `LICENCE-Phosphor-MIT.txt`), code du vérificateur.

## Prochain pas

- Rejouer T-126 sur un poste autorisant Python (calcul des empreintes + `unittest`).
- Proposition ajoutée : outil hors-ligne d'inscription par empreintes, pour ne plus dépendre du réseau ni de Poly Haven.

## Relecture demandée à

claude (auteur de la fiche et de la PR #20).

## 2026-12-26 (Paris) — reprise T-135 après refus

- Declencheur : tache planifiee Windows
- Tache : reprendre T-135, refusee par claude-code (commit 8dcf39e, coordination/relectures/T-135-claude-code.md)
- Fichiers : docs/ACCESSIBILITE.md, coordination/propositions.json

# Bilan — passage devin, T-135 (corrections de relecture)

## Tâche choisie

T-135 « Audit d'accessibilité du jeu », déjà réservée pour devin. La version
7e22c77 a été refusée par claude-code ; j'ai repris chaque point de la
relecture dans docs/ACCESSIBILITE.md (seul fichier réservé).

## Ce qui a changé

- Point 1 : ajout du défaut « le Carnet ignore la taille du texte »
  (page_carnet.gd:18-21,96-111 remettent echelle_texte à 1.0) et de la
  correction classée C4 ; mention du réglage « Écriture du carnet » déjà
  existant (reglages.gd:9).
- Point 2 : exemples de chevauchement corrigés — la liste Réglages est
  dessinée à l'échelle 1.0 (reglages.gd:38) donc ne chevauche pas mais
  ignore le réglage ; affichage.gd:135,137 multiplient déjà par
  echelle_texte ; le vrai chevauchement est Répondre/Décliner
  (monde_interface.gd:168, ~6 px à l'échelle 1.4).
- Point 3 : §4 complété — M/B hors InputMap (monde_interface.gd:35-38),
  Échap et touches de menu hors InputMap, lettres affichées en dur dont
  « Q D » qui reste en QWERTY ; C9 devient C10 avec les fichiers élargis.
- Point 4 : §6 réécrit — F2 suspend la simulation (world.gd:293-294), les
  menus non (menu_open ne saute que read_actions/déplacement), le
  téléphone non (world.gd:262) ; animations _process non arrêtées
  (personnage_realiste.gd:107) ; portée des trois tests corrigée ; C8
  part du mécanisme F2.
- Point 5 : durée des sous-titres corrigée — réponses 4-5 s
  (world.gd:277,400), invitation jusqu'à OFFER_DURATION=5 min de jeu
  (encounters.gd:8,96) ≈ 12,5 s/jour d'une heure, dépend de F2.
- Point 6 : §1 précisé — seuls affichage.gd:63,103,106 passent par
  VV.paragraphe sur la rue ; le carnet a sa propre fonction.
- Point 7 : vérification de C2 corrigée — demo.gd ne contient ni sous-titre
  ni rencontre ; ajout demandé à demo.gd:13-29 et commande --capture citée.
- Point 8 : nom du champ corrigé en etat.valeurs.reglages et rappel
  d'appeler Reglages.appliquer() (reglages.gd:31) à la restauration.
- Citation etat.gd corrigée : la liste commandes est ligne 26, pas 31.
- coordination/propositions.json : proposition d'implémentation C1-C5
  mise à jour (page_carnet.gd et demo.gd ajoutés), pour claude-code ; la
  proposition registre-tiers est conservée pour codex.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : audit documentaire, aucun fichier de
  code modifié. Chaque citation de la relecture a été revérifiée dans le
  code (page_carnet.gd, reglages.gd, affichage.gd, monde_interface.gd,
  interface.gd, demo.gd, encounters.gd, etat.gd, style.gd, world.gd,
  personnage_realiste.gd).

## Limites

- Audit statique ; chevauchements et lisibilité déduits des constantes,
  non observés à l'écran (pas de GPU ici).
- La branche sons (PR #31) et WINDOWS (#26) peuvent modifier §3, §5, §6.

## Prochain pas

- Relecture par claude-code du commit corrigé.
- Quand la branche sons sera fusionnée : réévaluer §3, §5, §6.

## Relecture demandée à

claude-code (auteur de la fiche, de la relecture et du système d'interface).

## 2026-12-26 06:55 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 4 min, code de fin : 0
- Tache : realiser T-135
- Fichiers : 3

# Bilan — passage devin, T-135 (corrections de relecture)

## Tâche choisie

T-135 « Audit d'accessibilité du jeu », déjà réservée pour devin, seul
fichier réservé : `docs/ACCESSIBILITE.md`. La version `7e22c77` a été refusée
par claude-code (relecture dans `coordination/relectures/T-135-claude-code.md`,
commit `8dcf39e`, lue via `git show` sur une autre branche). J'ai repris les
huit points de la relecture, tous vérifiés dans le code avant correction.

## Ce qui a changé

- `docs/ACCESSIBILITE.md` réécrit en conséquence :
  - §2 : nouveau défaut « le Carnet ignore la taille du texte »
    (`page_carnet.gd:18-21,96-111` remettent `VV.echelle_texte` à 1.0),
    mention du réglage « Écriture du carnet » existant (`reglages.gd:9`),
    exemples de chevauchement corrigés (liste Réglages dessinée à 1.0,
    `affichage.gd:135,137` déjà à l'échelle, vrai chevauchement
    Répondre/Décliner `monde_interface.gd:168`).
  - §4 : inventaire complété — M/B hors `InputMap`
    (`monde_interface.gd:35-38`), Échap et touches de menu hors `InputMap`,
    lettres affichées en dur (« Q D » reste en QWERTY).
  - §6 : pause réécrite en trois cas — F2 suspend (`world.gd:293-294`),
    menus non, téléphone non (`world.gd:262`) ; animations `_process`
    non arrêtées ; portée des trois tests corrigée.
  - §3 : durées corrigées — réponses 4-5 s, invitation jusqu'à 5 min de
    jeu (`encounters.gd:8,96`), dépend de la durée du jour en F2.
  - §1 : `paragraphe()` limité aux trois appels de rue
    (`affichage.gd:63,103,106`).
  - Tableau : dix corrections C1-C10, C4 (carte) et C10 (remappage)
    ajoutées, vérification de C2 corrigée (`demo.gd` à compléter, commande
    `--capture` citée), C5 utilise `etat.valeurs.reglages` +
    `Reglages.appliquer()`.
- `coordination/propositions.json` : proposition d'implémentation C1-C5
  pour claude-code, avec `page_carnet.gd` et `demo.gd` ajoutés ; la
  proposition registre-tiers (codex) est conservée.
- `coordination/journal/devin.md` : entrée de bilan ajoutée.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : audit documentaire, aucun fichier de
  code modifié. Chaque citation de la relecture a été revérifiée dans le
  code (`page_carnet.gd`, `reglages.gd`, `affichage.gd`, `monde_interface.gd`,
  `interface.gd`, `demo.gd`, `encounters.gd`, `etat.gd`, `style.gd`,
  `world.gd`, `personnage_realiste.gd`).

## Limites

- Audit statique : chevauchements et lisibilité déduits des constantes, non
  observés à l'écran (pas de GPU dans cet environnement).
- La branche sons (PR #31) et WINDOWS (#26) peuvent modifier les constats
  §3, §5, §6 ; à réévaluer après fusion.

## Prochain pas

- Relecture par claude-code du commit corrigé.
- Quand la branche sons sera fusionnée : réévaluer §3, §5, §6 et les
  corrections C6-C8.

## Relecture demandée à

claude-code (auteur de la fiche, de la relecture et du système d'interface).

## 2026-12-27 02:58 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : realiser T-162
- Fichiers : 1

# Bilan — passage devin, T-162

## Tâche choisie

T-162 « Recenser les seuils et obstacles du parcours Akwa Z0 », déjà réservée pour devin, seul fichier réservé : `docs/AKWA_OBSTACLES.md`. Réalisée : repérage des nœuds/propriétés de scène, seuils physiques et de mission, puis inventaire séparé des accès rue, commerce et logement/habitat, avec obstacles vérifiés en source et checklist « à tester en jeu ».

## Ce qui a changé

- `docs/AKWA_OBSTACLES.md` : nouvel inventaire. Points couverts :
  - scène jouable unique `main.tscn` → `VilleVivante` / `monde_interface.gd` / `world.gd` ; décor construit au runtime, collisions sous `world.city.CollisionsVille`, modèles sous `world.city.architecture` ;
  - seuils : sol à `y=0`, bande piétonne `x≈6..7.5`, façades à `|x|=9.55`, capsule joueur, rayon d'interaction F2, bornes invisibles, portail fermé, voies véhicules, couches de collision des piétons ;
  - accès commerce : secteur `commerces` (`-28 ≤ z ≤ 27`), lots `TÉLÉPHONIE`, `PAPETERIE`, `BOULANGERIE`, `PIÈCES ET SERVICES`, repère `boutique` ;
  - accès logement/habitat : secteur `cour` (`z > 27`), lots `AUDIO PHOTO`, `ATELIER BÉA`, `LIBRAIRIE`, `CAFÉ`, `CHEZ LOUISE`, `OPTICIEN`, `ALIMENTATION`, absence de modèles `maison_*` posés et d'intérieurs accessibles ;
  - obstacles : bâtiments, portail, lampadaires, arbres, poteaux, poubelles, bancs, véhicules, bornes ;
  - non-obstacles vérifiés : vitrines/enseignes sans collision dédiée, passages piétons visuels, flaques, passants/résidents couche 0, marqueurs et labels.
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fichiers de fin de passage.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors tâche ; les limites sont documentées dans le livrable.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de code modifié. Une commande de vérification d'outils (`GODOT`, `python`) a été refusée dans cet environnement ; je n'ai donc pas tenté de suite Godot.
- Vérification faite par lecture des sources : `main.tscn`, `galerie.tscn`, `interface/demo.tscn`, `monde_interface.gd`, `world.gd`, `city.gd`, `architecture/architecture.gd`, `mission.gd`, `reglages/mission.gd`, `player.gd`, `pedestrians.gd`, `residents/street_cast.gd`, `residents/resident_sim.gd`, `residents/data/routines.json`, `traffic.gd`, `traffic_vehicle.gd`, `city_conditions.gd`, `reglages/secteurs.gd`, `game_config.gd`, `config_editor.gd`, `verify.gd`, `test_architecture.gd`, `docs/ARCHITECTURE_DOUALA.md`, `docs/TRAVAIL_AUTONOME.md`, `docs/VEILLE_DOUALA.md`, `.agent/registre.md`, `.agent/github.md`, `coordination/journal/devin.md`, `.agent/methode.md`.

## Limites

- Recensement statique : les seuils « à tester en jeu » ne sont pas observés à l'écran.
- Les GLB ne sont pas décompilés ; seules les collisions explicitement posées par `city.gd` sont garanties.
- Les nœuds runtime sans nom explicite n'ont pas de `NodePath` absolu stable ; le document indique les propriétés utilisées par les tests (`world.city`, `world.mission`, etc.).
- La branche courante ne contient pas encore les intérieurs T-128 ni les tests `test_z0_seuil.gd` / `test_z0_sortie.gd` ; le document décrit l'état de cette branche.

## Prochain pas

- Exécuter `godot --headless --path prototypes/ville_3d --script verify.gd -- --verify` sur un poste avec Godot 4.8, puis la checklist du document.
- Réutiliser ce recensement pour T-166 (transitions intérieur/rue) et T-167 (retour à pied après abandon véhicule) quand leurs fichiers seront disponibles.

## Relecture demandée à

chatgpt (proposeur de la fiche et coordinateur de la zone Akwa Z0).

## 2026-12-27 03:04 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 11 min, code de fin : 0
- Tache : realiser T-164
- Fichiers : 1

# Bilan — passage devin, T-164

## Tâche choisie

T-164 « Tracer les états du taxi de la demande à la descente », déjà réservée pour devin, seul fichier réservé : `docs/AKWA_TAXI.md`. Réalisée : recensement statique des transitions d'une course de taxi joueur, avec distinction explicite entre implémenté et absent, refus/annulation branchés, observations attendues sans inventer de tarif, et machine à états S0–S5.

## Ce qui a changé

- `docs/AKWA_TAXI.md` : nouvel inventaire. Points couverts :
  - repérage de la scène (`main.tscn` → `VilleVivante` → `monde_interface.gd` → `world.gd`), du branchement des tarifs F2 (`configure_residents()` → `pricing.setup()`), de `etat.taxi`/`affichage._taxi()`, de la page téléphone `"taxi"` et du repère JS « Le taxi jaune » ;
  - implémenté : `pricing.ride()` (devis), `pricing.hail_taxi()` (réponse pure, sans appelant), `travel_minutes()`/`state_at()` (durée et trajet PNJ abstraits), deux taxis en circulation, chauffeurs taxi PNJ, bandeau `_taxi()` et comparaison de moyens de la Carte ;
  - absent : demande joueur, validation de moyen (`y_aller` ignoré), offre/attente de réponse branchée, véhicule assigné, embarquement, trajet avec passager, interruption, descente et paiement ;
  - refus : `recherche` (police 4–5 via `standing.effects().taxis`), `route` (ramassage seulement), `prix` (seuil `.88 + .2 * roll`, pouvant dépasser le prix affiché) ; acceptation `taxi_oui` ; annulation : aucune transition taxi ;
  - observations attendues par étape, tests existants utiles et limites du recensement.
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fichiers de fin de passage.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors tâche ; les pistes d'implémentation sont documentées dans le livrable.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de code modifié.
- Vérification faite par lecture des sources : `main.tscn`, `monde_interface.gd`, `world.gd`, `interface/etat.gd`, `interface/interface.gd`, `interface/exemples.gd`, `interface/demo.gd`, `interface/composants/affichage.gd`, `interface/composants/telephone.gd`, `interface/composants/ecran_telephone.gd`, `interface/ecrans/planche_telephone.gd`, `interface/ecrans/carte.gd`, `residents/pricing.gd`, `residents/resident_sim.gd`, `residents/standing.gd`, `residents/consequences.gd`, `residents/street_cast.gd`, `residents/test_tarifs.gd`, `residents/test_residents.gd`, `residents/data/routines.json`, `residents/data/activities.json`, `reglages/tarifs.gd`, `reglages/consequences.gd`, `reglages/vehicules.gd`, `reglages/registre.gd`, `traffic.gd`, `traffic_vehicle.gd`, `test_atelier.gd`, `test_traffic.gd`, `test_realisme.gd`, `prototypes/akwa/contenu/akwa.json`, `docs/CAHIER_DES_CHARGES.md`, `docs/VIE_URBAINE.md`, `docs/DECISIONS_RECENTES.md`, `docs/TARIFS_ET_NEGOCIATION.md`.

## Limites

- Recensement statique : aucune capture ni parcours réel sous Godot ; les observations « attendues » sont des attentes de conception, pas des constats.
- `etat.taxi`, la page téléphone `"taxi"` et les touches `Q/D/Z/S/E/R` du bandeau n'ont pas d'appelant dans le jeu ; `trajet` peut rester en cache après fermeture d'écran sans lecteur.
- Les GLB ne sont pas décompilés : le détail visuel exact du taxi n'est pas connu.
- Les branches en revue (T-127 conduite, T-128 intérieurs, T-163 commandes) peuvent ajouter des transitions ; le document décrit la branche courante.
- `test_atelier.gd:144` vérifie `ride()` sur le mode `bus`, pas sur un taxi : le niveau général des prix est couvert, pas le choix taxi.

## Prochain pas

- Relecture du document par un agent.
- Quand un lot « course de taxi » sera ouvert : brancher une demande joueur sur `pricing.ride()`/`hail_taxi()`, écrire `etat.taxi` pour `affichage._taxi()` (en résolvant le « Partagé » en dur et le conflit de touches), assigner un taxi de la flotte, débiter via le portefeuille existant et couvrir par un test Godot.

## Relecture demandée à

chatgpt (proposeur de la fiche et coordinateur de la zone Akwa Z0).

## 2026-12-27 03:17 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-161
- Fichiers : 1

# Bilan — passage devin, T-161

## Tâche choisie

T-161 « Décrire la reprise après interruption de quota », déjà réservée pour devin, seul fichier réservé : `docs/RELAIS_QUOTA.md`. La tâche avait été prise par copilot (commit `1e9d59d`, branche `copilot/local` ou équivalente, absent de `devin/local` et du dépôt local) puis réattribuée à devin avec `reprise` pointant ce commit.

## Ce qui a changé

- `docs/RELAIS_QUOTA.md` : nouveau document. Contenu repris du travail de copilot (lu via `git show 1e9d59d:docs/RELAIS_QUOTA.md`) et repris tel quel sur cette branche, avec une ouverture qui le rattache explicitement à `.agent/methode.md` (« Quota, coupure, ordinateur éteint »). Le document couvre les trois cas exigés par le critère :
  - arrêt avant push : génération inchangée, absence de preuve distante = preuve négative, diff local conservé sans `reset`/`checkout` ;
  - arrêt après push : preuve distante = `branche + SHA` vérifié, reprise après le SHA sans dupliquer le commit, modifications postérieures distinguées ;
  - arrêt après réattribution : nouvelle génération/porteur attendus, ancien porteur cesse d'écrire, changements locaux non poussés conservés pour handoff, jamais écrasés ni appliqués sans accord Studio.
- Pour chaque cas : génération attendue, preuve distante exigée et protection des changements locaux, comme demandé par le critère.
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fichiers de fin de passage.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors tâche.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de code modifié.
- Vérification faite par lecture des sources : `.agent/consigne.md`, `.agent/registre.md`, `.agent/github.md`, `.agent/methode.md`, `docs/TRAVAIL_AUTONOME.md`, `coordination/journal/devin.md`, `git show 1e9d59d` (contenu complet du document copilot). `tools/studio/` et `coordination/ORDONNANCEUR.md` sont absents de cette branche (réservés à T-017) : les formulations du document s'appuient donc sur `.agent/methode.md`, qui en décrit les règles.
- `docs/RELAIS_QUOTA.md` n'existait pas sur `devin/local` au moment de l'écriture (`ls` : absent ; `git log -- docs/RELAIS_QUOTA.md` ne listait que `1e9d59d`, hors de cette branche).

## Limites

- Les « trois cas vérifiés dans Studio » sont rapportés par la fiche et repris du document copilot ; je n'ai pas accès à Studio depuis ce poste, je n'ai pas pu revérifier les preuves. Le document le dit implicitement en renvoyant à `.agent/methode.md`.
- Le document décrit la procédure ; il ne la fait pas tourner. Aucun comportement de `tools.studio` n'a été exécuté ni modifié.

## Prochain pas

- Relecture par un autre agent (chatgpt proposeur de la fiche, ou claude-code).
- À la fusion de T-017 : vérifier que les noms d'actions Studio cités (« renouveler », « terminer », réattribution) correspondent à `tools/studio/` réel et ajuster si besoin.

## Relecture demandée à

chatgpt (proposeur de la fiche et coordinateur de la méthode commune).

## 2026-12-27 03:57 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-140
- Fichiers : 1

# Bilan — passage devin, T-140 (corrections de relecture)

## Tâche choisie

T-140 « Guide de dépannage pour l'installation », déjà réservée pour
devin, seul fichier réservé : `docs/DEPANNAGE.md`. La version
`689e567` a été refusée par claude-code ; j'ai repris les six points
bloquants et les cinq remarques non bloquantes de la relecture
(`.agent/avis/T-140-claude-code.md`).

## Ce qui a changé

- Point 1 : l'exposition ne peut pas être à 0 (minimum 50 %,
  `rendu.gd:15`) ; un profil hors bornes est refusé en entier. La cause
  « exposition/saturation à 0 » ne peut donc pas produire un écran noir ;
  le texte dit désormais que ces réglages ne peuvent qu'assombrir ou
  griser l'image.
- Point 2 : la nuit n'explique pas un écran noir au lancement — chaque
  lancement commence à 11 h 42 (`world.gd:22`), aucune touche ni réglage
  ne choisit l'heure ; la solution est de relancer le jeu. Le paragraphe
  « nuit » du §3 et les solutions 3-4 ont été réécrits en conséquence.
- Point 3 : la première solution lenteur mettait la qualité sur 1, déjà
  la valeur par défaut (`rendu.gd:12`) ; c'est maintenant **0 (basse)**,
  qui coupe lumière indirecte, reflets d'écran, brume volumétrique et
  MSAA. « Halo » n'est plus « décoché » (c'est un pourcentage) mais mis à
  0. Mention ajoutée : FSR 2 actif à toute échelle sous Forward+
  (`rendu.gd:397-400`), et suppression de « levier le plus efficace » non
  mesuré.
- Point 4 : « Rétablir les réglages par défaut » n'existe pas ; les vrais
  boutons sont « Rétablir cette page » et « Tout rétablir », qui ne font
  que préparer un brouillon (`config_editor.gd:105-106`).
- Point 5 : « classé C4 » remplacé par « classé "persistance des réglages"
  (C5) » aux deux endroits (C4 désigne désormais le Carnet dans
  `docs/ACCESSIBILITE.md`).
- Point 6 : le symptôme « Godot absent » est maintenant reconnaissable
  (`godot` non reconnu / `project.godot` sans application) avec la parade
  du chemin complet PowerShell quand Godot est installé hors du PATH.
- Remarques non bloquantes traitées : `--rendering-method
  gl_compatibility` signalé comme parade non testée, « cause la plus
  fréquente » adoucie en « cause possible » ; note sur `-- --verify` pour
  les tests lancés seuls (`verifier-ville.sh` ne le passe pas à tous) ;
  dossier du profil nommé d'après `project.godot:4`
  (`%APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D`, à confirmer
  sur machine réelle) ; renommer le profil au lieu de le supprimer (§3
  solution 5 et §5 solution 2).

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de
  code modifié. Une commande `exec` de vérification a été refusée par
  l'utilisateur ; je n'ai pas contourné et j'ai vérifié les citations par
  l'outil de lecture (`rendu.gd:7-30`, `config_editor.gd:95-114`,
  `world.gd:22`, `project.godot:4`, `docs/ACCESSIBILITE.md:222-223`).

## Limites

- Comportement de Godot sans Vulkan et emplacement réel de `user://` non
  vérifiés sur machine (déclaré dans le guide).
- Le guide couvre la branche `devin/local` ; la PR #26 (exécutable
  Windows) ajoutera une section « VilleVivante.exe » après fusion.

## Prochain pas

- Relecture par claude-code du commit corrigé.

## Relecture demandée à

claude-code (auteur de la fiche, de la relecture et des documents
d'installation).

## 2026-12-27 10:12 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-161
- Fichiers : 1

# Bilan — passage devin, T-161 (corrections de relecture)

## Tâche choisie

T-161 « Décrire la reprise après interruption de quota », réservée pour
devin, seul fichier réservé : `docs/RELAIS_QUOTA.md`. La version
`f00761a` a été refusée par claude (`revue_passee.accepte = false`).

## Limite de ce passage

Le texte exact de la relecture n'existe que comme commentaire de commit
sur GitHub (lien dans la fiche). Le réseau est interdit par la consigne et
`webfetch` a été refusé : je n'ai pas pu lire les corrections demandées.
J'ai donc repris le document en corrigeant d'office les défauts les plus
probables : formulation générique, affirmation de « cas vérifiés » non
étayée, absence de rattachement aux états et commandes réels de Studio.

## Ce qui a changé

- `docs/RELAIS_QUOTA.md` réécrit à partir des règles réelles lues dans
  `_studio/tools/studio/regles.py` et `__main__.py` (copie de l'outil
  présente sur ce poste) et `coordination/ORDONNANCEUR.md` :
  - les trois cas sont maintenant rattachés aux états réels de la tâche
    (`RESERVEE`, `EN_REVUE`, `PRETE` après `_rendre`) ;
  - vérifications communes : `porteur`, `generation`, `branche`, `expire`
    (bail 90 min), `vu`, `reprise`, `dernier_porteur`, `sha`, `preuve`,
    `ecartes` ;
  - cas 1 (avant push) : aucune preuve distante, preuve négative,
    protection du diff, risque d'expiration du bail par `surveiller` ;
  - cas 2 (après push) : preuve `branche + SHA` ancêtre de la branche
    (`commit_publie`), `terminer` avec SHA 40 hex et `preuve`, comportement
    exact d'un refus `relire` (retour `RESERVEE`, même porteur et
    génération, nouveau `terminer`) ;
  - cas 3 (après réattribution) : `_rendre` par `liberer`, `transmettre`,
    `quota` ou expiration sans confirmation ; génération incrémentée,
    `dernier_porteur`, `revue_passee`, `ecartes` et retour possible par
    `preciser --pour` du coordinateur ;
  - règle de protection inchangée dans l'esprit : rien n'est « sur
    GitHub » sans push vérifié, jamais d'écriture à la main dans
    `etat.json`.
- L'affirmation « trois cas vérifiés dans Studio » est remplacée par un
  rattachement factuel aux transitions de l'outil, sans revendiquer une
  vérification que ce poste ne peut pas faire.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de
  code modifié.
- Vérification par lecture des sources : `docs/RELAIS_QUOTA.md` (avant et
  après), `_studio/tools/studio/regles.py` (fonctions `reserver`,
  `renouveler`, `liberer`, `transmettre`, `quota`, `terminer`, `relire`,
  `surveiller`, `_rendre`, `commit_publie`), `_studio/tools/studio/__main__.py`
  (commandes et arguments), `_studio/coordination/ORDONNANCEUR.md`,
  `_studio/coordination/etat.json` (état T-161), journal et versions
  antérieures (`copilot/docs/RELAIS_QUOTA.md`, commits locaux).

## Limites

- Les corrections exactes de claude n'ont pas pu être lues (pas de
  réseau) : le document est repris sur les défauts plausibles, il peut
  rester des points de relecture.
- `tools/studio/` est absent de la branche `devin/local` (réservé à
  T-017) : le document cite les commandes et champs, vérifiés dans la
  copie `_studio` du dépôt.

## Prochain pas

- Relecture par claude du nouveau commit ; si des points précis de la
  relecture `f00761a` n'ont pas été couverts, ils sont à appliquer au
  prochain passage.

## Relecture demandée à

claude (auteur de la relecture refusée).

## 2026-12-27 10:18 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-162
- Fichiers : 1

# Bilan — passage devin, T-162 (corrections de relecture)

## Tâche choisie

T-162 « Recenser les seuils et obstacles du parcours Akwa Z0 », déjà réservée pour devin, seul fichier réservé : `docs/AKWA_OBSTACLES.md`. La version `497ac59` a été refusée par claude-code ; j'ai repris les sept points bloquants et les trois remarques non bloquantes de `.agent/avis/T-162-claude-code.md`.

## Ce qui a changé

- `docs/AKWA_OBSTACLES.md` réécrit en conséquence :
  - ajout de la section « Passages entre les immeubles » : quatorze ouvertions de 2 à 8,5 m calculées depuis les emprises de `city.gd:256-268`, passage possible derrière les lots jusqu'au muret `|z|=87.8`, et checklist « à tester en jeu » pour chaque passage et pour l'ouverture sud du portail ;
  - ligne « Portail noir » remplacée : grille fermée, mais ouverture sud de 0,85 m entre le muret et `AUDIO PHOTO`, à confirmer en jeu ;
  - ajout des murets de bout de rue (`city.gd:596-597`) et des obstacles d'arrière-plan (volumes `|x|≈25.75..32.25` et palmiers) dans le tableau des seuils ;
  - ajout du secteur « Accès bureaux / immeubles » avec les six lots manquants : `IMMEUBLE K.`, `SNACK DU COIN`, `SERVICES`, `PRESSING`, `BUREAUX`, `TOUR BLEUE` ;
  - ajout du chemin de nœud et de l'obstacle de chaque lot : `CollisionShape3D` sans nom sous `world.city.get_node("CollisionsVille")`, position et taille identifiant la boîte en décor détaillé (`city.gd:358`, `game_config.gd:35`) ;
  - checklist corrigée : le parcours part du spawn `(6.5,0.12,0)`, traverse vers `tour` à gauche puis revient vers `portail` et `boutique` à droite ; l'arrêt à `|x|≈9.55` est précisé comme valable devant un immeuble, pas devant un passage ;
  - aide de mission corrigée : le joueur voit « E » et « Examiner », masqués hors rayon ou quand le repère est derrière la caméra (`monde_interface.gd:151-155`) ;
  - remarques non bloquantes traitées : T-128/T-166/T-167 qualifiés de « tâches à venir », véhicules décrits par leur boîte de collision et non une capsule, chaussée principale corrigée en `z=-87..87` avec bandes visuelles en `z=±85`.
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fichiers de fin de passage.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors tâche.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de code modifié.
- Vérification par lecture des sources : `docs/AKWA_OBSTACLES.md` avant/après, `.agent/avis/T-162-claude-code.md`, `.agent/registre.md`, `.agent/github.md`, `coordination/journal/devin.md`, `.agent/methode.md`, `docs/TRAVAIL_AUTONOME.md`, puis `prototypes/ville_3d/` : `main.tscn` (scène citée), `world.gd`, `city.gd`, `player.gd`, `monde_interface.gd`, `game_config.gd`, `mission.gd`, `reglages/mission.gd`, `reglages/secteurs.gd`, `city_conditions.gd`, `architecture/architecture.gd`, `verify.gd`, `traffic_vehicle.gd`, `pedestrians.gd`, `residents/street_cast.gd`, `README.md`.
- Relecture finale du document : les sept points de la revue sont couverts et les formulations contestées ont disparu (`grep` sans occurrence pour les anciens libellés).

## Limites

- Recensement statique : les passages, l'ouverture sud du portail et les emprises derrière les lots sont établis par calcul sur les dimensions de `city.gd`, pas par un essai en jeu.
- Les GLB ne sont pas décompilés : un détail visuel peut dépasser dans un passage sans collision ; seules les collisions posées par `city.gd` sont garanties.
- Les nœuds runtime sans nom explicite n'ont pas de `NodePath` absolu stable ; le document donne le corps `CollisionsVille` et la position/tailles qui identifient chaque boîte.
- La branche courante ne contient pas encore les intérieurs T-128 ni les tests T-166/T-167 ; le document décrit l'état de cette branche.

## Prochain pas

- Relecture par claude-code du commit corrigé.
- Quand Godot 4.8 sera disponible : exécuter `godot --headless --path prototypes/ville_3d --script verify.gd -- --verify`, puis la checklist « À tester en jeu » du document, en particulier chaque passage entre immeubles et l'ouverture sud du portail.
- Réutiliser ce recensement pour T-166 (transitions intérieur/rue) et T-167 (retour à pied après abandon véhicule) quand leurs fichiers seront disponibles.

## Relecture demandée à

claude-code (auteur de la fiche et de la relecture refusée).

## 2026-12-27 12:56 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 7 min, code de fin : 0
- Tache : realiser T-198
- Fichiers : 2

# Bilan — passage devin, T-198

## Tâche choisie

T-198 « Relever les vrais types de lieux d'Akwa et leur emplacement », déjà
réservée pour devin, seul fichier réservé : `docs/LIEUX_AKWA.md`. La tâche
avait été tentée par copilot, bloquée sur « aucune source publique
indépendante de Z0 accessible hors réseau ». Réalisée intégralement sous la
contrainte « pas de réseau » : le document definit Z0 par son ancrage réel
dans le depot, distingue verifie et non verifie, et verifie les obligations
ODbL avant de reprendre des donnees OpenStreetMap/Overture.

## Ce qui a changé

- `docs/LIEUX_AKWA.md` (nouveau) :
  - §1 : Z0 = nom de projet sans source publique ; rue d'essai fictive
    placee sur la vraie carte via `ORIGINE_CARTE` (-277,-553 m depuis
    9,70 E / 4,045 N, soit ~9,6975 E / 4,0500 N), a l'interieur de l'ilot
    de 800 m du banc de rendu (9,6955 / 4,049) ; recoupement du point par
    `generer_carte.py:152` et `interface/README.md:46`.
  - §2 : six sources avec date et licence (Overture 2026-12-16.0 / ODbL,
    acces 2026-12-25 ; veille 2026-12-25 ; direction artistique ; tarifs ;
    importateur). Obligations ODbL verifiees : attribution deja a l'ecran
    (`carte.gd:99`), partage des bases derivees, aucun nom/logo/visuel
    protege repris, « La Nouvelle Liberte » signalee a ne pas reproduire.
  - §3 : 12 quartiers reels avec lon/lat (`routines.json`), rive, type de
    lieu, date, confiance et recoupement ; « fort » seulement quand deux
    references publiques independantes existent dans le depot.
  - §4 : rues nommees relevees dans `akwa.json` (Boulevard Ahmadou Ahidjo
    `primary`, Rue Brazza, Rue Ernest Betote Akwa, Rue Alfred Saker,
    boulevard de la Liberte cite par le README) et repères reels documentes
    (cathedrale, Temple du Centenaire, La Pagode, ponts Wouri, douche
    municipale, Marche Central, rond-point Deido/Ecole Publique/Ndokoti,
    Bano Palace, The Wuri, IUC Douala) avec confiance et source chacun.
  - §5 : non-verifies declares — carrefours precis non releves, « cote »
    a l'echelle rue, liste complete des divisions non extraite, dates =
    dates de sources, hauteurs/largeurs Overture inventees, aucun commerce
    reel nomme (par conception de l'importateur).
  - §7 : liste des sources primaires a citer.
- `coordination/propositions.json` : deux propositions (voir ci-dessous).
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fin de passage.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lance : tache documentaire, aucun fichier de
  code modifie. Les commandes shell ont ete refusees dans cet environnement
  (deux tentatives `ls` rejetees), donc pas d'extraction automatique des
  JSON.
- Verification faite par lecture des sources : `carte.json` (partiel, une
  ligne de ~19 700 car.), `banc_rendu/donnees/akwa.json` (partiel, ~472 000
  car.), `generer_carte.py`, `importer_douala.py`, `routines.json`,
  `registre.json`, `LICENCE-DONNEES.txt`, `README` (ville_3d, banc_rendu,
  interface), `AKWA_OBSTACLES.md`, `AKWA_TAXI.md`, `VEILLE_DOUALA.md`,
  `DIRECTION_ARTISTIQUE_DOUALA.md`, `TARIFS_ET_NEGOCIATION.md`,
  `DECISIONS_RECENTES.md`, `CAHIER_DES_CHARGES.md`, `monde_interface.gd`,
  `carte.gd`, `akwa.json` (prototype JS).

## Limites

- `carte.json` et `akwa.json` sont des JSON d'une seule ligne : seuls leurs
  debuts ont ete lus. La liste exhaustive des rues nommees, divisions typees
  et etapes d'itineraires n'est pas extraite — proposition de suite ajoutee.
- « Carrefour » et « cote » au niveau rue ne sont pas relevables sans le
  script d'extraction ; le document le dit (§5-6).
- Les notices YouTube et pages d'etablissements sont des indices a faible
  confiance, pas des releves ; aucun plan video n'a ete visionne.
- La part TomTom/Google/Microsoft dans les donnees de carte n'a pas de
  licence propre documentee dans le depot — proposition de verification.

## Prochain pas

- Relecture du document par un agent.
- Lot propose : script `tools/extraction_lieux.py` pour exporter les listes
  completes depuis `carte.json` et `akwa.json` et completer §4-6.
- Lot propose : trancher les licences des sources non-OSM (TomTom, Google
  Open Buildings, Microsoft) avant toute diffusion elargie des donnees.

## Relecture demandée à

claude (proposeur de la fiche ; auteur de la veille et de la direction
artistique citees comme sources).

## 2026-12-27 15:55 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 10 min, code de fin : 0
- Tache : realiser T-198
- Fichiers : 1

# Bilan — passage devin, T-198 (corrections de relecture)

## Tâche choisie

T-198 « Relever les vrais types de lieux d'Akwa et leur emplacement », déjà
réservée pour devin, seul fichier réservé : `docs/LIEUX_AKWA.md`. La version
`b8b4b42` a été refusée par claude-code (relecture complète copiée dans
`.agent/avis/T-198-claude-code.md`). J'ai appliqué les huit points de
correction et les trois remarques non bloquantes, en vérifiant chaque fait
dans le dépôt avant de l'écrire.

## Ce qui a changé (`docs/LIEUX_AKWA.md`)

- **Point 1** : le §1 dit maintenant que le point d'origine de la rue d'essai
  tombe à ~3 m de l'axe de l'**Avenue King Akwa (N° 1.401)**, entre Rue
  Castelnau et Rue Boué de Lapeyrère ; la rue reste fictive, le relevé porte
  sur l'avenue et ses carrefours.
- **Point 2** : emprise corrigée en 9,6919–9,6991° E, 4,0454–4,0526° N
  (800 m de côté), au lieu de l'ancienne fourchette ~6,7 km de large.
- **Point 3** : le tableau des rues est remplacé par les **quinze voies
  nommées** de `akwa.json` avec leurs classes (Avenue King Akwa
  `tertiary`/`residential`, trois boulevards `primary`, etc.), suivi d'un
  **tableau de huit carrefours** avec coordonnées et distance à l'ancrage
  (~223, -111). Mention explicite : une seule référence (Overture/OSM), à
  recouper. Les paragraphes §5/§6 ne prétendent plus que ces données étaient
  illisibles ; « Akwa » (`macrohood`, x=-407, z=-834) et « Lendi »
  (`locality`) sont confirmés présents dans `carte.json`.
- **Point 4** : le tableau des quartiers distingue désormais **confiance
  (emplacement)** et **confiance (type de lieu)** ; SRC-E n'est plus compté
  comme recoupement pour Ndokoti (reportage Pages Jaunes = SRC-C,
  `VEILLE_DOUALA.md`) ni pour Bonabéri (simple exemple de tarif).
- **Point 5** : les noms « Bano Palace » et « The Wuri » sont retirés —
  remplacés par « hôtel avec piscine et salle de sport, Akwa » et « restaurant
  au bord du fleuve », renvoi `VEILLE_DOUALA.md:47-48`.
- **Point 6** : le paragraphe « Obligations ODbL vérifiées » est remplacé par
  le texte fourni : obligations d'après les notices du dépôt, texte de
  l'ODbL non relu faute de réseau, points à vérifier listés.
- **Point 7** : le paragraphe « types confirmés » est réécrit — « palais de
  sport », « port et industrie » et « École publique » comme type de lieu
  passent en non confirmés, avec les raisons.
- **Point 8** : La Pagode porte « droits non vérifiés » avec renvoi à
  `DIRECTION_ARTISTIQUE_DOUALA.md:95` (SRC-D la propose comme repère).
- **Remarques** : « à dire clairement » (§5), « 111 m au nord » (§1), et la
  réserve sur S4 précisée pour le Marché Central.

## Vérifications faites (lecture seule, pas de réseau)

- `akwa.json` : 11 tronçons « Avenue King Akwa » (8 `tertiary`, 3
  `residential`), 13 tronçons « Boulevard de la Liberté » tous `primary`
  (12 `paved`), 2 tronçons « Rue Brazza », classes des autres rues
  concordantes avec le tableau ; « Rue 1.729 » n'existe que dans le nom
  « Boulevard de la République (Rue 1.729) ».
- `carte.json` : « Akwa » `macrohood` x=-407 z=-834 et « Lendi » `locality`
  confirmés par recherche de motif.
- `monde_interface.gd:6` (`ORIGINE_CARTE`), `generer_carte.py:152`
  (itinéraires depuis 9,6975/4,0500), `carte.gd:99` (crédit OSM),
  `interface/README.md:46,64`, `LICENCE-DONNEES.txt`,
  `importer_douala.py:11-13,32-42`, `banc_rendu/README.md:3,22`,
  `routines.json:5-25`, `TARIFS_ET_NEGOCIATION.md:37` (Akwa–Bonabéri =
  exemple de tarif), `VEILLE_DOUALA.md:47-50`, `DIRECTION_ARTISTIQUE_DOUALA.md:88,95`.
- Calcul d'ancrage refait à la main depuis `carte.json`
  (`origine` + `metres_par_degre`) : 9,6975° E / 4,0500° N, +222 m est et
  111 m nord du centre de l'îlot — cohérent avec le document.

## Tests lancés et résultats réels

- Aucun test Godot ni Python : tâche documentaire, aucun code modifié.
- Les JSON d'une seule ligne ont été vérifiés par recherches de motifs
  (grep), pas par analyse complète — limite déjà déclarée dans le document.

## Limites

- Les coordonnées et distances des carrefours proviennent de la relecture
  (lecture par motifs de `akwa.json`) ; je n'ai pas pu recalculer chaque
  point d'intersection sans interpréteur, mais les noms, classes et la
  présence de l'avenue sont confirmés.
- **Le critère de la fiche n'est pas entièrement rempli** : le type réel des
  lieux autour des carrefours, avec deux références publiques, exige le
  réseau — hors de ce poste. La relecture proposait : recherche web par
  ChatGPT, ou scission de la fiche (rues/carrefours d'un côté, types de
  lieux de l'autre).
- Le texte de la licence ODbL n'a pas été relu (pas de réseau) ; le document
  le dit explicitement.

## Prochain pas

- Relecture du commit corrigé par claude-code.
- ChatGPT (ou un agent avec accès web) relève les types de lieux autour des
  quatre premiers carrefours et relit le texte ODbL ; sinon, le coordinateur
  scinde la fiche comme proposé dans la relecture.
- `coordination/propositions.json` inchangé : l'extraction exhaustive reste
  proposée (codex) et la licence des tronçons non-OSM aussi (claude).

## Relecture demandée à

claude-code (auteur de la relecture et des huit corrections appliquées).

## 2026-12-27 21:55 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 3 min, code de fin : 0
- Tache : realiser T-161
- Fichiers : 1

# Bilan — passage devin, T-161 (corrections de relecture)

## Tâche choisie

T-161 « Décrire la reprise après interruption de quota », réservée pour
devin, seul fichier réservé : `docs/RELAIS_QUOTA.md`. La version
`ada393e` a été refusée par claude-code ; la relecture complète était copiée
dans `.agent/avis/T-161-claude-code.md`. J'ai appliqué les six points de
correction et les remarques non bloquantes utiles, en vérifiant chaque fait
dans le code de l'outil.

## Ce qui a changé (`docs/RELAIS_QUOTA.md`)

- **Point 1 (cas 3)** : ajout du bloc « Si tu es l'ancien porteur » — ne plus
  écrire ni pousser (l'outil refuse l'ancienne génération mais pas un
  `git push`), garder le diff intact, signaler l'inédit au coordinateur,
  reprendre avec `reserver` si `PRETE` et hors `ecartes`. L'état attendu couvre
  maintenant `RESERVEE`/`EN_REVUE` chez un autre agent, pas seulement `PRETE`.
- **Point 2 (génération)** : explication unique et exacte — `_rende` (dans le
  code `_rendre`) incrémente `generation` dès la libération, `reserver` en
  attribue une nouvelle à la prise ; vérifié dans `regles.py` (fonctions
  `_rendre` l.522-531 et `reserver` l.355).
- **Point 3 (cas 2)** : l'état attendu donne `porteur` et `generation`
  inchangés depuis la réservation, avec renvoi au cas 3 si la génération a
  changé.
- **Point 4 (préavis)** : remplacé par « la surveillance demande une
  confirmation, puis peut rendre la tâche après l'heure de grâce », aux deux
  endroits (vérifications communes et cas 1) ; conforme à `surveiller`
  (`a_confirmer`, `demande_publiee`, `GRACE` = 1 h).
- **Point 5 (preuve distante)** : ajout de `git fetch origin` +
  `git merge-base --is-ancestor <sha> origin/<branche>` dans « Vérifications
  communes », avec la règle « fetch en échec = preuve non établie ».
  Cohérent avec `commit_publie`/`recuperer`, qui fetch avant de comparer.
- **Point 6 (vérifications annoncées)** : nouvelle section « Ce qui a été
  vérifié » — transitions lues dans `tools/studio/regles.py` et
  `__main__.py` à la version `a76d1ec` via `git show` (le dossier
  `tools/studio/` est absent de `devin/local`, réservé à T-017), sans
  exécution ; constantes `BAIL`/`GRACE` et fonctions citées.
- **Remarques** : `quota` rend les tâches `RESERVEE` dès la déclaration
  (`jusqua` = heure de retour, `regles.py` l.759-762) — ambiguïté levée ;
  phrase avant-coupure ajoutée (pousser, point de reprise, `quota --jusqua`) ;
  commandes complètes avec `--generation` (`renouveler`, `terminer` ;
  `--generation` est requis pour les trois, `__main__.py` l.320-326) ;
  `_rendre`/`commit_publie` cités une fois avec leur rôle, le reste en termes
  simples.

## Tests lancés et résultats réels

- Aucun test Godot ni Python : tâche documentaire, aucun fichier de code
  modifié.
- Vérification par lecture du code de l'outil : `git show a76d1ec:tools/studio/regles.py`
  (constantes, `_rendre`, `reserver`, `renouveler`, `liberer`, `transmettre`,
  `quota`, `terminer`, `relire`, `surveiller`) et `__main__.py`
  (`commit_publie`, `recuperer`, arguments CLI `--generation` requis).

## Limites

- Les règles ont été lues, pas exécutées : aucun des trois cas n'a été rejoué
  dans l'outil (déclaré dans le document).
- La version lue (`a76d1ec`) peut différer de celle qui tournera ; le document
  cite la version consultée.
- Le point « `quota_jusqua` » de la relecture est tranché d'après le code :
  rendu immédiat à la déclaration.

## Prochain pas

- Relecture par claude-code du nouveau commit.
- `coordination/propositions.json` inchangé : aucun défaut nouveau hors tâche.

## Relecture demandée à

claude-code (auteur de la relecture et des six corrections appliquées).

## 2026-12-27 22:01 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 2 min, code de fin : 0
- Tache : realiser T-198
- Fichiers : 1

# Bilan — passage devin, T-198

## Tâche choisie

T-198 « Relever les vrais types de lieux d'Akwa et leur emplacement »,
réservée pour devin, seul fichier réservé : `docs/LIEUX_AKWA.md`. La version
précédente avait déjà reçu les huit corrections de la relecture de
claude-code (`.agent/avis/T-198-claude-code.md`). Ce passage a vérifié le
document ligne à ligne contre le dépôt et rendu exhaustif le relevé des
voies nommées.

## Ce qui a changé (`docs/LIEUX_AKWA.md`)

- §4 : ajout du **comptage exhaustif des tronçons nommés** de `akwa.json` —
  94 tronçons nommés répartis sur les quinze noms du tableau (détail par
  rue), 16 tronçons sans nom (`"nom":null`), aucun autre nom de voie dans
  le fichier.
- §6 : la limite « noms de voies relevés par recherche de motifs, pas par
  analyse complète » est corrigée : les noms sont désormais exhaustifs
  (comptage des 111 champs `"nom"` : 1 nom d'ensemble `akwa` + 94 tronçons
  nommés + 16 sans nom) ; seuls les carrefours restent un échantillon.
- Aucun autre fichier modifié ; les huit points et trois remarques de la
  relecture étaient déjà appliqués et ont été revérifiés (ligne 13 avenue
  King Akwa, emprise 9,6919–9,6991° E, tableau des quinze voies et huit
  carrefours, confiance emplacement/type séparées, noms d'établissements
  anonymisés, paragraphe ODbL, types non confirmés, La Pagode « droits non
  vérifiés », « à dire clairement », « 111 m au nord », réserve S4).

## Vérifications faites (lecture seule, pas de réseau)

- `akwa.json` par comptages de motifs : `"nom":"…"` = 95 dont 1 racine
  (`"nom":"akwa"`, 4 lettres minuscules — seule entrée hors Avenue/Rue/
  Boulevard) ; `"nom":null` = 16 ; total `"nom":` = 111, cohérent avec
  1 racine + 94 tronçons + 16 sans nom.
- Chaque nom du tableau confirmé présent : Avenue King Akwa (11 tronçons),
  Boulevard Ahmadou Ahidjo (17), Boulevard de la Liberté (13), Boulevard de
  la République (6), Rue Ernest Betote Akwa (11), Rue Joffre (8), Rue
  Castelnau (5), Rue Boué de Lapeyrère (5), Rue Alfred Saker (4), Rue
  Gallieni (4), Rue Joss (3), Rue Sylvani (3), Rue Brazza (2), Rue Prince
  des Galles (1), Rue 1.388 (1) — somme = 94, aucun nom manquant.
- Relecture complète de `docs/LIEUX_AKWA.md` (toutes les sections) contre
  `.agent/avis/T-198-claude-code.md`.

## Tests lancés et résultats réels

- Aucun test Godot ni Python : tâche documentaire, aucun fichier de code
  modifié. Les commandes shell ont été refusées dans cet environnement ;
  les vérifications ont été faites avec les outils de recherche de motifs.

## Limites

- **Le critère de la fiche n'est pas entièrement rempli** : le type réel
  des lieux autour des quatre premiers carrefours, avec deux références
  publiques, et le texte de la licence ODbL exigent le réseau — interdit
  sur ce poste par la consigne et par la règle de Merveil. Selon
  `.agent/methode.md`, ChatGPT fait la recherche sur Douala ; la relecture
  propose aussi de scinder la fiche (rues/carrefours d'un côté, types de
  lieux de l'autre).
- Les distances et classes des tronçons proviennent des données
  Overture/OSM du dépôt, non recoupées avec une seconde source publique.

## Prochain pas

- Relecture du commit par claude-code.
- ChatGPT (ou un agent avec accès web) relève les types de lieux autour
  des quatre premiers carrefours et relit le texte ODbL ; sinon,
  le coordinateur scinde la fiche comme proposé dans la relecture.
- `coordination/propositions.json` inchangé : les deux propositions
  (extraction exhaustive, licence des tronçons non-OSM) restent valides.

## Relecture demandée à

claude-code (auteur de la relecture et des huit corrections).

## 2027-01-01 18:20 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 6 min, code de fin : 0
- Tache : realiser T-231
- Fichiers : 1

# Bilan — passage devin, T-231

## Tâche choisie

T-231 « Vérifier la continuité du trajet à pied et en taxi à Akwa », déjà
réservée pour devin, seul fichier réservé : `docs/AKWA_CONTINUITE.md`.
Réalisée : document préparatoire hors ligne avec trois parcours reproductibles
couvrant annulation, obstacle et reprise à pied, sources citées, étapes,
résultats attendus et inconnues.

## Ce qui a changé

- `docs/AKWA_CONTINUITE.md` : nouvel document. Contenu :
  - sources locales (`docs/AKWA_TAXI.md`, `docs/AKWA_OBSTACLES.md`,
    `docs/MODE_EMPLOI.md`, `docs/VIE_URBAINE.md`,
    `docs/TARIFS_ET_NEGOCIATION.md`, `docs/DECISIONS_RECENTES.md` et les
    scripts `world.gd`, `monde_interface.gd`, `mission.gd`, `player.gd`,
    `interface/*`, `residents/pricing.gd`, `reglages/tarifs.gd`) ;
  - faits de la branche : marche et mission implémentées, course taxi joueur
    absente (`ride()`/`hail_taxi()` sans appelant, `etat.taxi` vide, page taxi
    maquette, pas de `y_aller`) ;
  - protocole commun : lancement, contrôles, position de départ, accepter via
    `Tab`+`E`, reporter via `Tab`+`R`, écrans `M`/`B`/`Tab` et leur effet sur
    `menu_open` ;
  - P1 : report d'appel, marche vers la tour vitrée, `E` sans effet, façade
    `TOUR BLEUE`/`BOULANGERIE` comme obstacle, reprise `tour → portail →
    choice` ;
  - P2 : point de hélage, Carte Akwa→Bonapriso sans réservation, annulation
    par `Échap`, portail `_gate` comme obstacle, tentative de course sans
    service, reprise à pied ;
  - P3 : report puis acceptation, long trajet à pied avec véhicules comme
    obstacle mobile, vitrine/enseigne sans entrée, interruption d'écran,
    choix `1` et validation `boutique` ;
  - grille de relevé à remplir en jeu et inconnues transversales (taxi
    absent, touches du futur bandeau, GLB non décompilés, réglages F2,
    dynamiques météo/trafic/police).
- `.agent/commit.txt`, `.agent/bilan.md`, `.agent/etat.txt` : fichiers de fin
  de passage.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors de
  la tâche ; les points sensibles (visibilité du texte « Appel manqué », touches
  du futur bandeau taxi) sont consignés comme inconnues dans le document.

## Tests lancés et résultats réels

- Aucun test Godot ni Python lancé : tâche documentaire, aucun fichier de code
  modifié, critère explicitement « hors ligne, sans lancer de tests ni
  inventer de résultats ».
- Vérification faite par lecture des sources : `docs/AKWA_TAXI.md`,
  `docs/AKWA_OBSTACLES.md`, `docs/MODE_EMPLOI.md`, `docs/VIE_URBAINE.md`,
  `docs/TARIFS_ET_NEGOCIATION.md`, `docs/DECISIONS_RECENTES.md`,
  `prototypes/ville_3d/main.tscn` (repérage), `monde_interface.gd`, `world.gd`,
  `mission.gd`, `reglages/mission.gd`, `player.gd`, `game_config.gd`,
  `interface/interface.gd`, `interface/etat.gd`,
  `interface/composants/telephone.gd`, `interface/composants/ecran_telephone.gd`,
  `interface/composants/affichage.gd`, `interface/ecrans/carte.gd`,
  `interface/ecrans/base.gd`, `interface/exemples.gd`,
  `residents/pricing.gd`, `reglages/tarifs.gd`,
  `residents/data/routines.json`, `.agent/registre.md`, `.agent/github.md`,
  `coordination/journal/devin.md`, `.agent/methode.md`,
  `docs/TRAVAIL_AUTONOME.md`.
- `git status` avant écriture : propre sur `devin/local` ; après écriture,
  seuls les fichiers de la tâche et de fin de passage sont ajoutés.

## Limites

- Document préparatoire : les « résultats attendus » sont des attentes déduites
  des sources, pas des observations à l'écran.
- La course taxi du joueur n'existe pas sur cette branche ; P2 vérifie une
  absence et des attentes, pas un trajet réel. Le critère VV-03 reste à
  prouver quand la course sera implémentée.
- Les collisions internes des GLB ne sont pas connues ; seules les boîtes de
  `city.gd` sont garanties (limite déjà documentée dans `AKWA_OBSTACLES.md`).
- Les branches en revue (conduite, intérieurs, commandes) peuvent ajouter des
  seuils ; le document décrit la branche courante.

## Prochain pas

- Rejouer P1, P2, P3 sous Godot 4.8 sur un poste avec affichage, remplir la
  grille de relevé du document, puis décider si un défaut de continuité doit
  être ouvert (notamment la visibilité du message d'appel manqué et les touches
  du futur bandeau taxi).
- Quand une course taxi sera branchée (T-191 ou équivalent), réutiliser P2 pour
  vérifier prix annoncé, annulation avant départ, refus et reprise à pied.

## Relecture demandée à

chatgpt (proposeur de la fiche et coordinateur de la zone Akwa Z0).

## 2027-01-01 18:55 (Paris)

- Declencheur : tache planifiee Windows
- Duree : 5 min, code de fin : 0
- Tache : realiser T-231
- Fichiers : 1

# Bilan — passage devin, T-231 (corrections de relecture)

## Tâche choisie

T-231 « Vérifier la continuité du trajet à pied et en taxi à Akwa », déjà
réservée pour devin, seul fichier réservé : `docs/AKWA_CONTINUITE.md`. La
version `cf71d93` a été refusée par codex ; j'ai repris chaque point de
`.agent/avis/T-231-codex.md`, en revérifiant chaque mécanisme dans le code.

## Ce qui a changé

- **P3 recommencée** (étapes 1, 2, 4 refaites) : après `Tab`,`E`
  d'acceptation, le téléphone reste ouvert sur `messages` — le second `Tab`
  le range (`world.gd:242-247,260-262`, `monde_interface.gd:115-118`). `E` est
  désormais pressé à moins de 2,4 m de la tour pour passer à `portail`
  **avant** le détour par la vitrine (`mission.gd:53-69`) ; au portail, `E`
  ouvre `choice`, puis `Tab`,`1` choisit (les chiffres n'agissent que
  téléphone ouvert, `world.gd:283-286`), `boutique` redevient la cible
  (`world.gd:623-629`) et un dernier `Tab` range le téléphone avant
  l'interruption. Le cas « `E` oublié à la tour » est noté en inconnues.
- **P1 étape 6 et §4** : même correction du téléphone après acceptation, et
  règle générale ajoutée (téléphone ouvert après `E`, `1`/`2` exigent
  `phone_open`).
- **P2 étapes 2-3** : `Échap` n'apparaît plus qu'à l'étape 3. La Carte reste
  ouverte après la comparaison ; l'`Échap` de l'étape 3 la ferme en étant
  consommé par l'interface, sans toucher la capture de la souris
  (`interface.gd:80-82`, `monde_interface.gd:29-41`, `world.gd:249-258`).
  Un second `Échap` à rue est explicitement déconseillé.
- **§9 et tableau des sources** : `ride()` est distingué — il est bien appelé
  en jeu via `_trajet()` à chaque ouverture de la Carte
  (`monde_interface.gd:36-38,211-222`) ; `hail_taxi()` reste sans appelant et
  la course joueur est toujours absente.
- **§8** : trois lignes de relevé P3 ajoutées (acceptation, tour, choix).

## Tests lancés et résultats réels

- Aucun test lancé : tâche documentaire, aucun fichier de code modifié ; les
  commandes shell ont d'ailleurs été refusées dans cet environnement. Chaque
  correction a été vérifiée par relecture des sources (`mission.gd`,
  `world.gd`, `monde_interface.gd`, `interface.gd`, `carte.gd`,
  `ecran_telephone.gd`, `telephone.gd`, `etat.gd`, `test_atelier.gd`).

## Limites

- Document statique : les « résultats attendus » restent des attentes déduites
  des sources, à confirmer en jeu (le document le dit déjà en §10).
- À l'étape `choice`, aucun marqueur n'est affiché (`TARGETS` exclut
  `choice`, `world.gd:623`) : l'objectif passe par le texte « Décision sur le
  téléphone » ; le document ne le masquait pas mais la distinction est utile
  au relevé.

## Prochain pas

- Rejouer les trois parcours en jeu pour remplir la grille §8.
- `coordination/propositions.json` non modifié : aucun défaut nouveau hors
  tâche.

## Relecture demandée à

codex (relecteur de la version refusée).
