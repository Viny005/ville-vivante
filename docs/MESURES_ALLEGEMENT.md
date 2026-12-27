# T-176 — Fluidité avant et après l’allègement des personnages

**Mesures en attente sur le PC de Merveil.** Le 27 décembre 2026, Windows a refusé l’accès au chemin de Godot. Chaque tiret indique une valeur non mesurée. Aucun gain ne peut encore être établi.

| Version | Vue | Qualité | Images/s | Pire image (ms) | Appels de dessin |
|---|---|---|---:|---:|---:|
| Avant · cd26ffb (PR 45) | Rue de jour | Basse | — | — | — |
| Après · c18e2ba (PR 46) | Rue de jour | Basse | — | — | — |
| Avant · cd26ffb (PR 45) | Rue de jour | Moyenne | — | — | — |
| Après · c18e2ba (PR 46) | Rue de jour | Moyenne | — | — | — |
| Avant · cd26ffb (PR 45) | Pluie de nuit | Basse | — | — | — |
| Après · c18e2ba (PR 46) | Pluie de nuit | Basse | — | — | — |
| Avant · cd26ffb (PR 45) | Pluie de nuit | Moyenne | — | — | — |
| Après · c18e2ba (PR 46) | Pluie de nuit | Moyenne | — | — | — |

## Reproduire la comparaison

1. Préparer deux copies locales complètes et isolées des révisions indiquées. Dans chacune, placer le même fichier `prototypes/ville_3d/mesurer_fluidite.gd` extrait de `c25e1d5` (PR 30). Conserver le rendu propre à chaque révision.
2. Depuis la racine de chaque copie, lancer Godot 4.8 avec affichage, dans les mêmes conditions de charge. Limiter chaque processus à 180 secondes et signaler tout dépassement comme un échec.

   ```powershell
   & $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script res://mesurer_fluidite.gd -- --verify --qualites=0,1 --attente=60 --images=120
   ```

3. Avant le lancement suivant, conserver le rapport final de la console avec sa révision. Le script réécrit `user://fluidite.txt`. Vérifier dans l’en-tête la même carte graphique et une fenêtre de 1920 × 1080. Écarter le rendu logiciel. Attendre quatre lignes distinctes par version.
4. Reporter les colonnes 3, 4 et 7 pour chaque couple vue et qualité. Après 60 images de stabilisation, le script calcule le débit sur 120 images et retient la durée maximale. Les appels correspondent au compteur de fin de série. La circulation et les passants continuent de bouger, donc répéter les séries en cas d’écart incertain.

L’option séparée `--postes` fige la rue de jour en qualité moyenne pour isoler les appels par groupe. Elle ne fournit pas les mesures du tableau.
