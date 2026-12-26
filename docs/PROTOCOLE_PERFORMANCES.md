# Protocole de mesure des performances

25 décembre 2026 · VV-15 et Cahier des charges §7.

Ce protocole permet de mesurer de façon reproductible les performances de `prototypes/ville_3d` sous **Godot 4.8**, sans modifier le code du jeu ni écraser le profil F2 du joueur (`user://ville_vivante_config.json`).

> **Règle d'honnêteté.** Un essai lancé avec `--headless` ou sur un pilote logiciel (`llvmpipe`, `SwiftShader`, `Microsoft Basic Render Driver`) mesure uniquement le temps CPU/simulation et la mémoire. Le rapport inscrit alors `rendu_valide_gpu = false` et `verdict.fluidite_gpu = "NON_MESURE_HEADLESS"` (ou `"NON_MESURE_LOGICIEL"`). Aucun chiffre GPU n'est déclaré tant que la mesure n'a pas tourné sur une vraie carte graphique.

## 1. Outils fournis

- `prototypes/ville_3d/mesure_performances.gd` : script Godot 4.8 autonome qui charge la scène, applique successivement des scénarios déterministes et écrit un rapport JSON (plus un CSV par trame si demandé).
- `tools/analyser_performances.py` : outil Python (bibliothèque standard uniquement) pour valider un rapport JSON, produire une synthèse Markdown et comparer deux mesures avec détection de régression.
- `prototypes/ville_3d/test_mesure_performances.gd` et `tests/test_analyser_performances.py` : contrôles automatisés du protocole et de l'analyseur.

## 2. Scénarios et métriques

Par défaut, quatre scénarios couvrent les situations critiques décrites dans [CAHIER_DES_CHARGES.md](CAHIER_DES_CHARGES.md) (§7) en qualité F2 **Moyenne** (`--qualites=1`) :

| Scénario | Heure virtuelle | Météo | Charge sollicitée |
|---|---|---|---|
| `jour_clair` | 12:30 | Clair (`clear`) | Référence statique de jour sur la rue principale |
| `marche_rue` | 17:30 | Clair (`clear`) | Heure de pointe, marche aller-retour, rotation caméra, LODs `update_detail()` |
| `orage_jour` | 14:00 | Orage (`storm`) | Pluie dense, flaques réfléchissantes, brouillard volumétrique et vent |
| `nuit_orage` | 21:30 | Pluie (`rain`) | Lampadaires, fenêtres éclairées, lune et réflexions nocturnes |

Pour chaque couple `(qualité F2, scénario)`, le script enregistre :

- **Temps de trame (`frame_ms`)** : `min`, `moyenne`, `p50`, `p95`, `p99`, `max`, plus `fps_moyen` et `fps_1_pourcent_bas`.
- **Temps CPU moteur** : `cpu_process_ms` (`TIME_PROCESS`) et `cpu_physics_ms` (`TIME_PHYSICS_PROCESS`). **Cadence Godot (~1 Hz)** : Godot ne renouvelle ces deux compteurs qu'environ une fois par seconde, et non à chaque trame. La chauffe de chaque scénario dure donc au moins **1,5 s réelle** (en plus de `--warmup`) pour écarter le chargement et le scénario précédent, et seuls les relevés renouvelés pendant la mesure sont retenus. S'il y a moins de deux relevés renouvelés (par exemple sur un essai court en `--frames`), le rapport écrit `"non mesuré"` au lieu d'un percentile. Pour obtenir des percentiles CPU chiffrés, utiliser `--duree` (au moins quelques secondes, par exemple `--duree=10` ou `--duree=150`).
- **Charge de rendu** : appels de dessin (`RENDER_TOTAL_DRAW_CALLS_IN_FRAME`), primitives et objets rendus (moyenne et maximum).
- **Mémoire et scène** : mémoire statique moyenne/max, pic mémoire (`MEMORY_STATIC_MAX`), mémoire vidéo max (`RENDER_VIDEO_MEM_USED`), nombre maximal de nœuds et évolution des nœuds orphelins (`orphelins_debut` → `orphelins_fin`).
- **Démarrage** : temps de chargement et d'initialisation de la scène (`demarrage_ms`).
- **Contexte exact** : version Godot, OS, pilote d'affichage, méthode de rendu, nom/API de la carte graphique, CPU, résolution, VSync et paramètres F2 actifs.

## 3. Cibles de référence (Cahier des charges §7)

| Indicateur | Cible retenue |
|---|---|
| Démarrage de la scène | `<= 30 000 ms` (30 s) |
| Temps de trame p95 (1080p, qualité Moyenne, GPU réel) | `<= 33,33 ms` (30 FPS minimum soutenus) ; `<= 16,67 ms` souhaité (60 FPS) |
| Pic mémoire du processus | `<= 8 192 Mo` (8 Go) |
| Fuites de nœuds | `orphelins_fin <= orphelins_debut` |

## 4. Commandes prêtes à l'emploi

Sur un clone neuf, exécuter une seule fois l'import des ressources Godot 4.8 avant la première mesure :

```powershell
& $env:GODOT --headless --editor --path prototypes/ville_3d --import --quit
```

Toujours passer `-- --verify` pour partir de la configuration F2 par défaut sans lire ni modifier `user://ville_vivante_config.json`. Ajouter `--profil-utilisateur` uniquement pour évaluer un profil F2 personnalisé existant (en lecture seule).

### Essai rapide sur PC Windows avec carte graphique réelle (PowerShell)

```powershell
& $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script mesure_performances.gd -- --verify --warmup=30 --frames=180 --out=perf_windows_moyenne.json --csv=perf_windows_moyenne.csv
python -m tools.analyser_performances perf_windows_moyenne.json
```

### Protocole complet de 10 minutes (4 scénarios × 150 s, qualité Moyenne)

```powershell
& $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script mesure_performances.gd -- --verify --warmup=60 --duree=150 --qualites=1 --out=perf_windows_10min.json
python -m tools.analyser_performances perf_windows_10min.json
```

### Comparer les quatre niveaux de qualité F2 (Basse, Moyenne, Élevée, Ultra)

```powershell
& $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script mesure_performances.gd -- --verify --warmup=30 --frames=180 --qualites=0,1,2,3 --out=perf_qualites.json
python -m tools.analyser_performances perf_qualites.json
```

### Contrôle sans affichage (CPU, mémoire et validité du protocole uniquement)

```sh
"$GODOT" --headless --path prototypes/ville_3d --script mesure_performances.gd --quit-after 1800 -- --verify --warmup=5 --duree=5 --out=perf_headless.json
python -m tools.analyser_performances perf_headless.json
```

Sur un essai très court par nombre de trames (`--frames=30`), `frame_ms` et la mémoire sont mesurés normalement, mais `cpu_process_ms` et `cpu_physics_ms` affichent `"non mesuré"` dès que moins de deux relevés renouvelés (~1 par seconde) ont eu lieu pendant le scénario ; utiliser `--duree` pour les mesurer.

### Comparer deux rapports (détection de régression)

```sh
python -m tools.analyser_performances base.json --comparer nouveau.json
```

Code retour : `0` si tout reste sous les seuils (`+15 %` p95 avec au moins `+0,5 ms`, `+15 %` mémoire pic, `+10 %` appels de dessin, aucune fuite d'orphelins), `1` en cas de régression, `2` en cas de fichier invalide (schéma, doublon `(qualité, scénario)`, verdict incohérent) ou de comparaison entre modes incompatibles (GPU réel, rendu logiciel, headless) refusée.

### Options principales de `mesure_performances.gd`

- `--out=<chemin.json>` : chemin du rapport JSON (défaut : `mesure_performances.json`).
- `--csv=<chemin.csv>` : export détaillé trame par trame (optionnel ; les colonnes `cpu_process_ms` et `cpu_physics_ms` ne sont remplies que sur les trames où Godot renouvelle la valeur).
- `--warmup=<N>` : trames de chauffe ignorées avant la mesure (défaut : `30`), en plus d'une durée réelle minimale obligatoire de **1,5 s** par scénario pour purger le chargement et le scénario précédent.
- `--frames=<N>` : nombre de trames mesurées par scénario (défaut : `180`). Utile pour un contrôle rapide de `frame_ms`, mais souvent trop court pour renouveler au moins deux fois les temps CPU.
- `--duree=<secondes>` : durée réelle minimale par scénario (remplace `--frames` si `> 0`, au moins 10 trames). **Requis pour obtenir des percentiles fiables sur `cpu_process_ms` et `cpu_physics_ms`**, relevés environ une fois par seconde par Godot.
- `--qualites=<0,1,2,3>` : niveaux F2 à exécuter (`0` Basse, `1` Moyenne, `2` Élevée, `3` Ultra ; défaut : `1`).
- `--scenarios=<liste>` : sous-ensemble parmi `jour_clair,marche_rue,orage_jour,nuit_orage`.
- `--rendu-realiste=oui|non` : active ou coupe la couche `rendu.gd` (défaut : `oui`).
- `--synchro=oui|non` : active ou coupe la VSync pendant la mesure (défaut : `non` pour mesurer la cadence réelle).
- `--scene=<res://...>` : autre scène compatible à mesurer (ex. un nouveau quartier une fois intégré).

## 5. Tests automatisés

```sh
python -m unittest tests/test_analyser_performances.py -v
"$GODOT" --headless --path prototypes/ville_3d --script test_mesure_performances.gd
```

`tests/test_analyser_performances.py` est exécuté automatiquement par `python -m unittest discover -s tests -v`. L'ajout de `test_mesure_performances.gd` à `scripts/verifier-ville.sh` est laissé pour l'intégration afin d'éviter tout conflit avec la PR #18 qui modifie ce script.

## 6. Limites connues

- **Aucune mesure GPU matérielle réalisée ici** : les essais automatisés tournent en `--headless`. Les chiffres GPU de référence restent à produire sur le PC cible Windows (ou une machine avec carte graphique dédiée).
- Le rendu Forward+ peut se figer sur certains environnements virtuels sans carte graphique matérielle ; ne pas interpréter un essai logiciel comme mesure jouable.
- **Temps CPU relevés à ~1 Hz** : Godot actualise `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` environ une fois par seconde. Les essais courts avec `--frames` indiquent `"non mesuré"` pour ces deux blocs s'ils reçoivent moins de deux relevés renouvelés ; utiliser `--duree` pour obtenir des percentiles CPU représentatifs.
- Le protocole couvre aujourd'hui la scène d'Akwa (`main.tscn`), sans conduite par le joueur ni streaming entre secteurs (non encore présents sur la base commune).
