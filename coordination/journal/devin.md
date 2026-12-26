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
