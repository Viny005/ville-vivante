# Mesures de fluidité avant et après l'allègement des personnages (`T-176`)

> **Statut : BLOQUÉ (8 mesures GPU 1080p indisponibles hors ligne).**
> Sur le poste Windows de Merveil, **Godot 4.8 avec rendu matériel Vulkan Forward+ (`Intel(R) Iris(R) Xe Graphics`, `1920 × 1080`) fonctionne désormais normalement** (le blocage précédent sur l'accès au chemin de Godot est levé), et `prototypes/ville_3d/mesurer_fluidite.gd` (`c25e1d5`, PR #30) est disponible localement.
> En revanche, les commits cibles **`cd26ffb`** (PR #45) et **`c18e2ba`** (PR #46) ne peuvent pas être extraits ni exécutés dans ce clone Git partiel (`partialclonefilter=blob:none`) sans accès réseau : **13 blobs GDScript/documentation uniques manquent localement** (11 dans `cd26ffb`, 6 dans `c18e2ba`, dont 4 communs), ainsi que le fichier de reprise `docs/MESURES_ALLEGEMENT.md` de `25c89cb`. Aucun chiffre GPU n'est inventé ni extrapolé.

---

## 1. Objectif et périmètre (`T-176`)

Comparer la fluidité réelle de la rue d'Akwa avant et après l'allègement des personnages éloignés sur l'ordinateur Windows de Merveil :

- **Avant (`PR #45`, `T-174`)** : commit `cd26ffb948db6afe055fed92087af13546395417` (*« Faire balancer le bout des tresses, avec un réglage F2 »*).
- **Après (`PR #46`, `T-175`)** : commit `c18e2badc2709d725811a8e3a7c3f41814bdd241` (*« Alléger les personnages au loin : une seule pièce, poses espacées, ombres utiles »*).
- **Script de mesure (`PR #30`)** : `prototypes/ville_3d/mesurer_fluidite.gd` du commit `c25e1d531998b2ea0426cd48877e318c5e2b095d` (`616/616` objets présents localement).
- **Matrice des 8 mesures** : `1920 × 1080`, qualités **Basse (`0`)** et **Moyenne (`1`)**, vues **`rue de jour`** (`10 h 00`, météo `clear`, position `(6.2, 0.12, 35)`) et **`pluie de nuit`** (`20 h 00`, météo `storm`, position `(6.2, 0.12, 20)`).
- **Grandeurs attendues** : images par seconde (`images/s`), pire image (`ms`), appels de dessin (plus temps processeur, carte graphique, triangles et mémoire vidéo fournis par `mesurer_fluidite.gd`).

---

## 2. Environnement matériel et logiciel vérifié sur le poste cible

Relevé directement sous Godot 4.8 en mode fenêtré `--resolution 1920x1080` lors de ce passage :

| Paramètre | Valeur vérifiée |
|---|---|
| Moteur | `Godot Engine v4.8.stable.official.6b1d9928d` (`4.8-stable (official)`) |
| Système | Windows |
| Processeur | `13th Gen Intel(R) Core(TM) i5-1334U` |
| Carte graphique | `Intel(R) Iris(R) Xe Graphics` (`ADAPTER_TYPE = 1`, GPU intégré matériel) |
| API / Méthode de rendu | `Vulkan 1.4.323` — `forward_plus` |
| Fenêtre mesurée (`root.size`) | `(1920, 1080)` |
| Script de mesure (`c25e1d5`) | `prototypes/ville_3d/mesurer_fluidite.gd` (`807105c6...`, présent localement) |
| Compatibilité `rendu.gd` / `main.tscn` | `cd26ffb` et `c18e2ba` partagent `main.tscn` (`f64f3cd4...`) et `rendu.gd` (`d7b1260d...`, présent localement), qui expose `QUALITES = ["Basse", "Moyenne", "Élevée", "Ultra"]`, `defaults()`, `regler()` et `actualiser()` attendus par `mesurer_fluidite.gd` |

---

## 3. Diagnostic exact du blocage actuel

Le dépôt local est configuré en clone partiel (`remote.origin.promisor=true`, `remote.origin.partialclonefilter=blob:none`), et l'accès réseau à GitHub est interdit pendant le passage agent (`remote: Request to GET /Viny005/ville-vivante.git/info/refs on github.com not allowed by policy` / `fatal: unable to access 'https://github.com/Viny005/ville-vivante.git/': The requested URL returned error: 403`).

Contrôle exhaustif des arbres Git (`git ls-tree -r` + `git cat-file --batch-check` avec `GIT_NO_LAZY_FETCH=1`) :

| Commit / Référence | Objets totaux | Blobs présents | Blobs absents | Exploitable hors ligne ? |
|---|---:|---:|---:|---|
| `c25e1d5` (PR #30, source de `mesurer_fluidite.gd`) | 616 | 616 | **0** | Oui |
| `cd26ffb` (PR #45, avant allègement) | 703 | 692 | **11** | **Non** |
| `c18e2ba` (PR #46, après allègement) | 768 | 762 | **6** | **Non** |
| `25c89cb` (reprise précédente Codex) | 609 | 583 | **26** (dont `docs/MESURES_ALLEGEMENT.md`) | **Non** |
| `origin/claude/nattes-balancement` (`3adc1e31`, pour contrôle) | 783 | 773 | **10** | Non |
| `origin/claude/allegement-personnages` (`17bb2e33`, pour contrôle) | 848 | 844 | **4** | Non |

### Liste exacte des 13 blobs uniques manquants pour `cd26ffb` et `c18e2ba`

| Fichier | SHA-1 du blob manquant | Manquant dans `cd26ffb` | Manquant dans `c18e2ba` |
|---|---|---:|---:|
| `prototypes/ville_3d/world.gd` | `893d00123a32eaaa37d008f1fb1df67ee2e767f0` | Oui | — |
| `prototypes/ville_3d/world.gd` | `7f30cd2d89aae8bf8a9a194329ed156bae1520f4` | — | Oui |
| `prototypes/ville_3d/pedestrians.gd` | `bdb89d63949e17f8a21d28ad752067b8c4ee1215` | Oui | Oui |
| `prototypes/ville_3d/residents/patrol.gd` | `4055e19e8f86f564ff920da27c9eef50b0d5cd87` | Oui | Oui |
| `prototypes/ville_3d/residents/street_cast.gd` | `2e458f0889ced6ccc14dc48dcfed3f344faac053` | Oui | Oui |
| `prototypes/ville_3d/residents/test_rue.gd` | `0b449668199870cdce0adb888c3c8672bb5c7b42` | Oui | Oui |
| `prototypes/ville_3d/personnage_realiste.gd` | `e74dd4e529f352dd819f4dd2eedff1580f7bc116` | Oui | — |
| `prototypes/ville_3d/player.gd` | `015462e9d253276e1c2c1c41bd336ee67ebdd002` | Oui | — |
| `prototypes/ville_3d/apparence/matieres.gd` | `06f4ffaecfaf798b5f8fc5e30ea299a2b4329596` | Oui | — |
| `prototypes/ville_3d/reglages/apparence.gd` | `394a84669d6b980b42e76bb59b1f83bc87f10a1a` | Oui | — |
| `prototypes/ville_3d/test_realisme.gd` | `23a4e2104e360ea6a281bb770d994d18dbbde6e1` | Oui | — |
| `docs/APPARENCE_PERSONNAGES.md` | `7d369acec7a76931c2361321cb516412643dfbb0` | Oui | — |
| `prototypes/ville_3d/config_editor.gd` | `47f24376f7bfdce75e0dc1a93c885374f1b15b0a` | — | Oui |

S'y ajoute pour la reprise antérieure : `25c89cb:docs/MESURES_ALLEGEMENT.md` (`16e5be6dd1f8684f158338cdb1d87fa24a704dea`).

Ces scripts (`world.gd`, `pedestrians.gd`, `residents/street_cast.gd`, `residents/patrol.gd`, `personnage_realiste.gd`, `player.gd`, `apparence/matieres.gd`, `reglages/apparence.gd`, `config_editor.gd`) pilotent directement la rue, la population et le basculement des figures allégées : les remplacer par des versions d'un autre commit invaliderait la mesure. Aucune substitution n'a donc été tentée.

---

## 4. Changements vérifiés localement dans `c18e2ba` par rapport à `cd26ffb`

À partir des 762 objets locaux de `c18e2ba` (`git diff-tree -r --name-status cd26ffb c18e2ba` et lecture des blobs présents), la PR #46 apporte :

- **63 fichiers de silhouettes** dans `prototypes/ville_3d/modeles/silhouettes/` : `21` personnages × (`.res` + `.png` + `.import`), soit `7 729 359` octets (`7,37 Mio`), assemblés par `prototypes/ville_3d/apparence/assembler_silhouettes.gd` et affichés via `prototypes/ville_3d/apparence/silhouette.gdshader`.
- **Bascule de figure éloignée (`reglages/apparence.gd` et `apparence/matieres.gd`)** : nouveau réglage F2 `apparence.distance_figure` (défaut `10,0 m`, bornes `4,0` à `150,0 m`), remplaçant les pièces détaillées d'un personnage par une figure d'une seule pièce au-delà de cette distance.
- **Cadence de poses réduite à distance (`personnage_realiste.gd`)** : constante `CADENCES := [[45.0, 0.125], [20.0, 0.066]]` (environ `15` poses/s au-delà de `20 m`, `8` poses/s au-delà de `45 m`, et arrêt des expressions au-delà de `distance_figure + 3,0 m`).
- **Ombres allégées (`apparence/matieres.gd`)** : désactivation de la projection d'ombres (`SHADOW_CASTING_SETTING_OFF`) sur `_teeth_base`, `_tongue01`, `_eyelashes`, `_eyebrow`, `_high-poly`.

> **Repère déjà consigné dans `c18e2ba:docs/APPARENCE_PERSONNAGES.md` (mode Compatibility, hors PC GPU 1080p)** :
> Appels de dessin toute la scène `4 394 → 2 875`, triangles `2 554 000 → 2 034 000`, appels dus aux personnes `~1 640 → ~120` (images par seconde non mesurées). Ce repère ne remplace pas les 8 mesures Vulkan Forward+ 1920 × 1080 ci-dessous.

---

## 5. Tableau comparatif des 8 mesures (1920 × 1080, Vulkan Forward+)

### 5.1 Relevé par vue, qualité et commit

| Vue | Qualité | Version | Images/s | Pire image (ms) | Processeur (ms) | Carte graphique (ms) | Appels de dessin | Triangles | Mémoire vidéo (Mo) |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| rue de jour | Basse (`0`) | Avant — `cd26ffb` (PR #45) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| rue de jour | Basse (`0`) | Après — `c18e2ba` (PR #46) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| rue de jour | Moyenne (`1`) | Avant — `cd26ffb` (PR #45) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| rue de jour | Moyenne (`1`) | Après — `c18e2ba` (PR #46) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Basse (`0`) | Avant — `cd26ffb` (PR #45) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Basse (`0`) | Après — `c18e2ba` (PR #46) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Moyenne (`1`) | Avant — `cd26ffb` (PR #45) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Moyenne (`1`) | Après — `c18e2ba` (PR #46) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |

### 5.2 Synthèse des écarts (`c18e2ba` par rapport à `cd26ffb`)

| Vue | Qualité | Δ Images/s | Δ Pire image (ms) | Δ Appels de dessin | Δ Triangles | Δ Mémoire vidéo (Mo) |
|---|---|---:|---:|---:|---:|---:|
| rue de jour | Basse (`0`) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| rue de jour | Moyenne (`1`) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Basse (`0`) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |
| pluie de nuit | Moyenne (`1`) | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |

---

## 6. Protocole exact pour lever le blocage et exécuter les 8 mesures

### Étape 0 — Précharger les 13 blobs manquants (hors bac à sable, avec accès réseau Git)

À exécuter une fois sur le dépôt hôte (par le lanceur avant de relancer l'agent, ou directement par Merveil) :

```powershell
# Précharge tous les blobs des arbres cd26ffb et c18e2ba (c25e1d5 est déjà complet)
foreach ($c in @("cd26ffb", "c18e2ba")) {
    git ls-tree -r --object-only $c | git cat-file --batch-check | Out-Null
}
```

Contrôle local hors ligne confirmant que le blocage est levé (`Missing: 0` attendu sur les deux commits) :

```powershell
$env:GIT_NO_LAZY_FETCH = "1"
foreach ($c in @("cd26ffb", "c18e2ba")) {
    $blobs = git ls-tree -r --object-only $c
    $missing = ($blobs | git cat-file --batch-check="%(objectname) %(objecttype)" | Where-Object { $_ -match "missing" }).Count
    Write-Output "$c : total=$($blobs.Count) missing=$missing"
}
```

### Étape 1 — Extraire `cd26ffb` et `c18e2ba` dans deux dossiers isolés avec `mesurer_fluidite.gd` (`c25e1d5`)

```powershell
$base = Join-Path $env:TEMP "t176-mesures"
foreach ($tag in @("cd26ffb", "c18e2ba")) {
    $dir = Join-Path $base $tag
    if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    git archive $tag | tar -x -C $dir
    git show c25e1d5:prototypes/ville_3d/mesurer_fluidite.gd | Set-Content -Encoding UTF8 (Join-Path $dir "prototypes\ville_3d\mesurer_fluidite.gd")
}
```

### Étape 2 — Importer puis mesurer chaque version en 1920 × 1080 (qualités Basse et Moyenne)

Pour chaque dossier (`cd26ffb` puis `c18e2ba`), dans la limite de 3 minutes par commande Godot :

```powershell
foreach ($tag in @("cd26ffb", "c18e2ba")) {
    $proj = Join-Path $base "$tag\prototypes\ville_3d"
    & $env:GODOT --headless --path $proj --import --quit-after 3000
    & $env:GODOT --path $proj --resolution 1920x1080 `
        --script res://mesurer_fluidite.gd --quit-after 3000 -- `
        --verify --qualites=0,1 --attente=60 --images=120
}
```

Optionnel pour relever la part d'appels de dessin due aux passants/habitants/circulation/protagonistes (qualité Moyenne, `rue de jour`) :

```powershell
foreach ($tag in @("cd26ffb", "c18e2ba")) {
    $proj = Join-Path $base "$tag\prototypes\ville_3d"
    & $env:GODOT --path $proj --resolution 1920x1080 `
        --script res://mesurer_fluidite.gd --quit-after 1200 -- `
        --verify --postes
}
```

### Points de contrôle avant de valider les chiffres

1. Vérifier que l'en-tête imprimé par `mesurer_fluidite.gd` indique bien `Intel(R) Iris(R) Xe Graphics` (sans mention *« Rendu par le processeur »*) et `fenêtre (1920, 1080)`.
2. Conserver `--verify` pour ne lire ni modifier aucun profil F2 utilisateur.
3. `mesurer_fluidite.gd` désactive lui-même la synchronisation verticale (`VSYNC_DISABLED`) et `Engine.max_fps = 0`, attend 60 images de chauffe par combinaison puis mesure 120 images.
4. Sur portable Windows (i5-1334U + Iris Xe à enveloppe thermique partagée), lancer les deux séries sur secteur dans les mêmes conditions thermiques et, si possible, refaire un second passage alterné (`cd26ffb` → `c18e2ba` → `c18e2ba` → `cd26ffb`) pour contrôler la stabilité des images/s.
5. Reporter les 8 lignes exactes dans la section 5, vérifier les écarts, puis marquer `T-176` comme `termine`.
