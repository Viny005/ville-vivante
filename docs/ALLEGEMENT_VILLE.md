# T-223 — Coût du décor d’Akwa

Le banc autonome réduit les appels de dessin cumulés de 872 à 817 (−6,3 %) et de 1 244 à 1 185 (−4,7 %). Tout le gain vient des ombres. Aucun changement dans le jeu livré. Ces chiffres ne mesurent ni le temps GPU ni la fréquence d’images.

Godot 4.8 stable 6b1d9928d, Forward+ Vulkan, Intel Iris Xe, 1 280 × 720. La rue détaillée et les dix passants sont figés, sans trafic, résidents, interface ni habillage de world.gd. Le soleil est à (−48°, −34°, 0°), portée 90 m. Cette scène réduite ne reproduit pas les 2 400 appels de la fiche.

## Mesure avant intervention

Chaque cellule des deux dernières colonnes indique les appels visibles puis les appels d’ombres économisés en masquant le groupe seul. Les triangles sont ceux des maillages entiers instanciés, hors textes, avant sélection des niveaux de détail et du champ de vision.

| Groupe | Triangles | Vue 0 | Vue 1 |
|---|---:|---:|---:|
| Façades et blocs | 128 510 | 148 / 448 | 270 / 538 |
| Sol | 6 300 | 12 / 48 | 12 / 48 |
| Arbres | 477 280 | 13 / 25 | 16 / 31 |
| Câbles | 432 | lot mixte | lot mixte |
| Mobilier et fond | 2 304 | 14 / 48 | 14 / 46 |
| Lots mixtes | déjà répartis | 3 / 12 | 3 / 12 |
| Piétons | 614 272 | 40 / 61 | 111 / 143 |
| Étals | absents | — | — |
| Toutes les ombres | — | 0 / 642 | 0 / 818 |

Le banc marque les formes à leur création dans city.gd. Les 36 segments de câble partagent le matériau des traverses. Isoler leur coût de dessin exigerait de scinder le lot et changerait la référence. Aucun étal autonome dans cette version de la rue. Les différences par masquage ne sont pas nécessairement additives.

## Comparaison à caméra fixe

Après les mesures, le banc coupe la projection des ombres des lots exclusivement au sol et des maillages d’arbres dont l’origine est à plus de 65 m de la caméra. Ils restent visibles et reçoivent les ombres. Les valeurs initiales sont restaurées entre les vues.

| Caméra en mètres, champ 70° | Appels visibles | Appels d’ombres | Primitives visibles | Captures |
|---|---:|---:|---:|---|
| 0 (6,5 / 1,72 / 0), vers −Z | 230 | 642 → 587 | 235 244 | [avant](../tools/allegement_ville/avant_0.png) · [après](../tools/allegement_ville/apres_0.png) |
| 1 (−6,5 / 1,72 / −35), vers +Z | 426 | 818 → 759 | 374 292 | [avant](../tools/allegement_ville/avant_1.png) · [après](../tools/allegement_ville/apres_1.png) |

Sur 921 600 pixels par vue, 49 puis 6 dépassent 10 niveaux sur 255 après conversion en gris de la différence absolue RVB (Pillow, ImageChops.difference puis convert("L")). Maximum 35 puis 11. Ces écarts très localisés ne garantissent pas la continuité en déplacement ni au soleil rasant.

## Reproduire depuis la racine sous PowerShell

```powershell
$script = (Resolve-Path tools/allegement_ville/mesurer.gd).Path
& $env:GODOT --path prototypes/ville_3d --script $script --resolution 1280x720 --quit-after 300 -- --verify
```

Le rendu remplace les quatre PNG. Attendre la marque FIN et contrôler les erreurs. Chaque ligne après six images donne les appels visibles, les appels d’ombres puis les primitives visibles du viewport. Voir [sortie brute](../tools/allegement_ville/rendu.txt). Avec --headless, seul l’inventaire et le nombre d’émetteurs retirés sont disponibles.

Avant intégration, réserver les fichiers du jeu et coordonner les façades avec T-128. Refaire le parcours avec les étals, les résidents et les réglages de rendu du jeu. Tester une transition progressive autour du seuil en mouvement et à plusieurs heures. Exposer tout nouveau réglage permanent dans F2. Le seuil actuel est uniquement une hypothèse du banc.
