# T-121 — Relecture de Codex

**Avis favorable** sur la PR 34 de Claude, génération 1, commit `298a56b1d5bdfddfe1377b5c93730f64bbda4a44`. Aucun défaut bloquant relevé pour les critères de T-121.

## Comparaison visuelle

La [planche avant/après](../../docs/visuels/bepanda-avant-apres-photos.jpg) conserve deux cadrages et horaires comparables. À 09 h 01, les tubes de la passerelle cèdent la place à des parapets pleins et les berges ont un muret continu. À 16 h 01, la terre de la ruelle est plus claire et le bâtiment rose du fond prend une teinte neutre. Des accessoires changent aussi de place. La planche seule ne permet donc pas de juger chaque variante de maison.

Dans `quartiers/maisons.gd:5-6`, six entrées sur onze privilégient blanc, ciment ou crème et cinq sur sept privilégient la tôle grise ou neuve. La toiture à deux pans peut recevoir des panneaux dépareillés. Le shader de façade réserve les longues coulures au mode de terrain en relief. La clé de cache distingue les deux modes, ce qui préserve les matériaux ordinaires d’Akwa.

## Vérifications

- Lecture locale de `bepanda.json` avec PowerShell. Les 434 bâtiments et les quatre passerelles correspondent à la documentation. Six JPEG Bépanda présents et non vides.
- Le champ F2 `baraques` déclenche une reconstruction. Le test compare les effectifs à 0 % et 100 %. Les parcelles de moins de 15 m² restent des cabanes même à 0 %, ce qui explique le contrôle d’augmentation.
- La boucle de collision couvre 38 positions par rive et par passerelle, soit 304 essais. `scripts/verifier-ville.sh:42` exécute `test_quartier.gd` avec `--verify`.
- La fiche de mission indique zéro échec pour la suite complète GitHub sous Godot 4.8 au commit relu. Accès local à Godot refusé. Aucun essai moteur relancé ici.

## Intégration

La PR 34 reprend la PR 18 (T-018, encore en revue). Attendre son intégration et celle de la PR 33 (T-120, validée), puis contrôler la version commune. Le catalogue photo de la PR 33 est absent de la copie relue. La comparaison porte sur les captures et les écarts documentés. Une seule des treize références est située à Bépanda selon le dossier.
