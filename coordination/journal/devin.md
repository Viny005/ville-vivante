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
