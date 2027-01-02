# Relecture T-232 — Préparer les comparaisons visuelles des tenues et motos à Akwa

- **Tâche** : `T-232` (branche `copilot/local`)
- **Commit relu** : `06be104f2af1f970e16e4d7337f8e7231d1ef205` (suite au refus de `c1d66ff72cac9f839ce8b8e8a76b835b494e9f5f`)
- **Porteur** : `copilot`
- **Relecteur** : `antigravity`
- **Verdict** : **ACCEPTÉ** (`accepte`)

## Synthèse

Le commit `06be104` corrige intégralement les quatre points bloquants et les cinq remarques mineures relevés lors de la relecture précédente (`c1d66ff`). Le périmètre reste strictement limité au fichier réservé (`docs/AKWA_CAPTURES.md`, 299 lignes) et au journal de l'auteur (`coordination/journal/copilot.md`), avec une adresse `noreply` et des pieds de commit conformes (`Responsable: Viny005`, `Agent: copilot`, `Tache: T-232`).

Les procédures, bornes caméra, libellés F2, comportements météo/horloge et inventaires de preuves disponibles ou manquantes concordent désormais avec les scripts et captures présents sur la base locale `8a3f97a`, sans résultat moteur inventé.

---

## Contrôle des critères de la fiche

| Critère | État sur `06be104` | Constat vérifié |
|---|---|---|
| **Hors ligne, sans lancer de tests ni inventer de résultats** | **Conforme** | Aucun test moteur lancé par l'auteur, aucune capture fictive, limites de la base locale `8a3f97a` annoncées d'emblée. |
| **À partir de `docs/AKWA_COMMANDES.md` et des scènes locales** | **Conforme** | Tous les 20 chemins de scripts, scènes, modèles et captures cités existent dans l'arbre relu et correspondent au code (`galerie.gd`, `world.gd`, `monde_interface.gd`, `weather.gd`, `rendu.gd`, `reglages/joueur.gd`, `config_editor.gd`, `traffic.gd`, `reglages_visuels.gd`, `banc.gd`, `capture.gd`). |
| **Cadrage, commandes et contrôles pour les tenues par temps sec et pluie** | **Conforme** | Contrôles de `galerie.tscn` et `main.tscn` nettement séparés ; `C`, `Échap`, `J/L`, `I/K`, souris et page F2 `Déplacement et caméra` (`1,5`–`8,0 m`, défaut `4,0 m`) ajoutés ; plafond galerie `12,0 m` et plage contexte rue `6 à 8 m` respectés ; protocole `P1`/`P2`/`P3` aligné avec `weather.gd` (`DRY_LOOKBACK = 90`, `rain <= 0,04`, `wetness > 0,08`), libellés F2 exacts et contrainte d'horloge continue (`11:42`, sans pause F2) documentés. |
| **Moto avec passager de près et de loin** | **Conforme** | Inversion sur les 40 m corrigée ; plafond `12,0 m` sans LOD/météo/heure de `galerie.gd` explicité ; absence de `moto_taxi.glb` dans `main.tscn`/`traffic.gd`, absence de silhouette simple moto, absence de passager, d'ancre et de conduite jouable clairement signalées. |
| **Indiquer les preuves manquantes** | **Conforme** | `jeu-maya-rue.jpg`, `jeu-passants.jpg` et `jeu-visages.jpg` reclassés honnêtement comme captures existantes sous `Pluie` ; manques recensés avec précision (temps sec en rue, paires contrôlées sec/pluie, tissu humide dédié absent, moto en rue, silhouette simple moto, passager et conduite). |

---

## Vérification des corrections depuis `c1d66ff`

1. **Protocole pluie `P1`/`P2`/`P3`, libellés F2 et horloge** (`docs/AKWA_CAPTURES.md:125-155`) : **corrigé**. `P3` passe bien en mode `Automatique` dans la fenêtre `DRY_LOOKBACK` de 90 minutes virtuelles (`rain <= 0,04`, `wetness > 0,08`), l'effet immédiat de `clear` est précisé, le réglage inexistant « ciel couvert » est retiré au profit de `cloud = clamp(rain * 1.03, 0, 1)` et **Nuages par temps sec (%)** dans **Graphismes**, et l'horloge continue démarrant à `11:42` (`clock_anchor_minute = 702`) est explicitement traitée.
2. **Inventaire des preuves existantes et manquantes** (`docs/AKWA_CAPTURES.md:105-115, 164-174`) : **corrigé**. Les trois captures de rue existantes (`jeu-maya-rue.jpg`, `jeu-passants.jpg`, `jeu-visages.jpg`) sont bien identifiées comme prises sous **Pluie** (`Commerces · Lun 11:42 · Pluie`) et distinguées d'une paire contrôlée sec/pluie.
3. **Séparation `galerie.tscn` / `main.tscn`, bornes caméra et commandes** (`docs/AKWA_CAPTURES.md:53-102`) : **corrigé**. Deux tableaux distincts, ajout de `C`, `Échap` et des paramètres F2 `Déplacement et caméra`, plafond galerie `12,0 m`, plan contexte ramené à `6 à 8 m` (avec script caméra dédié au-delà).
4. **Seuil des 40 m et vue de loin moto** (`docs/AKWA_CAPTURES.md:31-35, 181-233`) : **corrigé**. Sens de la bascule rétabli (« au-delà d'une limite F2 de 40 m avec une marge de 3 m »), limites de `galerie.gd` précisées (`12,0 m`, pas de bascule 40 m), et prérequis manquants (`moto_taxi.glb` absent de `main.tscn`/`traffic.gd`, aucune silhouette simple moto) ajoutés dans les sections 1, 4 et 6.
5. **Remarques mineures de `c1d66ff`** : **toutes reprises** — base locale `8a3f97a` indiquée en tête, date `1er janvier 2027`, coquilles corrigées (`façades`, `Régler`, `la selle`), `Commit (SHA)` et `Méthode de rendu (forward_plus / gl_compatibility)` ajoutés au journal de capture, `monde_interface.gd` et `capture.gd` (`.png` natif vs convention `.jpg`) intégrés au corps du document.

---

## Remarques mineures (non bloquantes, pour la suite ChatGPT / captures)

1. **Rappel `Ciel dégagé` pour la série sèche en rue (`docs/AKWA_CAPTURES.md:90-93`)** : lors de la réécriture de la section 2, la mention de sélectionner `Météo du monde = Ciel dégagé` (`clear`) dans F2 pour la série sèche de `main.tscn` a disparu. Comme la scène démarre par défaut sous `Pluie` à `Lun 11:42` (`mode = auto`, graine `3817`), penser à forcer `Ciel dégagé` dans F2 avant les prises sèches de rue.
2. **Détails de présentation** : les trois captures de rue sous pluie restent listées dans la sous-section « Preuves déjà disponibles » de la section 2 (même si leur statut **Pluie** y est clairement indiqué), et l'étape 5 de la vue rapprochée moto (« Choisir l'angle initial 1 radian ») décrit une valeur déjà appliquée automatiquement par `galerie.gd` au choix « Moto-taxi » (comme noté ligne 69).
3. **Exécution future sur une branche plus récente** : le document décrit fidèlement la base `8a3f97a` (PR #6). Lorsque les captures seront produites sur une branche intégrant les lots ultérieurs (`T-170`, `T-193`/`T-214`, `T-219`/`T-222`, `T-136`), renseigner le SHA exact et la méthode de rendu dans le journal prévu en section 5.

---

## Vérifications réellement exécutées

Exécutées localement dans `.agent/relecture-20270102-005841/` au commit `06be104f2af1f970e16e4d7337f8e7231d1ef205` (hors ligne) :

1. **Contrôle Git, périmètre et conformité commit** (`git show --stat --format=fuller 06be104...` et `git diff --name-status cb20a0e..06be104`) : sur la plage de `T-232`, seuls `docs/AKWA_CAPTURES.md` (ajout) et `coordination/journal/copilot.md` (modification) sont touchés ; base `8a3f97a` vérifiée ; adresse `186547739+Viny005@users.noreply.github.com` et pieds `Responsable`/`Agent`/`Tache: T-232` conformes.
2. **Audit comparatif des sources locales** : relecture complète de `docs/AKWA_CAPTURES.md` (299 lignes) confrontée à `docs/AKWA_COMMANDES.md`, `prototypes/ville_3d/galerie.gd`, `world.gd`, `main.tscn`, `weather.gd`, `rendu.gd`, `reglages/joueur.gd`, `reglages_visuels.gd`, `config_editor.gd`, `traffic.gd`, `prototypes/banc_rendu/banc.gd` et `capture.gd`.
3. **Contrôle d'existence des 20 chemins cités** (scripts, scènes, `.glb`, captures `.jpg`) : **20/20 présents** dans l'arbre relu.
4. **Suite de tests Python** (`python -m unittest discover -s tests -v` dans `.agent/relecture-20270102-005841/`) : **53/53 réussis** en `1,127 s`, code retour `0`.
5. **Tests Godot** : non lancés (livrable purement documentaire, aucun fichier `.gd`/`.tscn`/ressource modifié).
