# T-223 — Coût du décor d’Akwa

Le banc autonome économise **8 appels visibles et 48 appels d’ombres** à chacun des 20 arrêts avec la variante « lots ». Aucun changement dans le jeu livré. Ces chiffres ne mesurent ni le temps GPU ni la fréquence d’images.

Godot 4.8 stable 6b1d9928d, Forward+ Vulkan, Intel Iris Xe, 1 280 × 720. La rue détaillée et les dix passants sont figés, sans trafic, résidents, interface ni habillage de world.gd. Le soleil est à (−48°, −34°, 0°), portée 90 m. Cette scène réduite ne reproduit pas les 2 400 appels de la fiche.

## Regrouper les couleurs du sol

Après inventaire, le banc coupe les ombres des 12 émetteurs du sol et réunit les cubes unis exclusivement routiers dans un MultiMesh. Chaque instance reprend sa transformation et sa couleur convertie en espace linéaire. La rugosité reste à 0,88. Les surfaces texturées, les lots mixtes et les arbres restent intacts. Le banc masque les originaux pour pouvoir les restaurer entre deux essais. Dans le jeu, construire directement le lot dans la génération de la route éviterait ce doublon.

| Vue et soleil | Appels visibles | Appels d’ombres | Pixels > 10 | Captures à 0 m |
|---|---:|---:|---:|---|
| 0 à −48° | 230 → 222 | 642 → 594 | 29 | [avant](../tools/allegement_ville/origine_0_48.png) · [après](../tools/allegement_ville/lots_0_48.png) |
| 1 à −48° | 426 → 418 | 818 → 770 | 16 | [avant](../tools/allegement_ville/origine_1_48.png) · [après](../tools/allegement_ville/lots_1_48.png) |
| 0 à −12° | 230 → 222 | 1 281 → 1 233 | 16 | [avant](../tools/allegement_ville/origine_0_12.png) · [après](../tools/allegement_ville/lots_0_12.png) |
| 1 à −12° | 426 → 418 | 987 → 939 | 11 | [avant](../tools/allegement_ville/origine_1_12.png) · [après](../tools/allegement_ville/lots_1_12.png) |

Sur les [20 arrêts](../tools/allegement_ville/lots.txt), les primitives visibles restent identiques. Au pire, 29 pixels sur 921 600 dépassent 10 niveaux sur un canal contre 14 pour le témoin. L’écart maximal atteint 67 dans les deux cas. Vérifier en déplacement et hors de l’axe de la rue avant intégration, car un lot plus large peut rester visible plus longtemps.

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

## Parcours échantillonné du 28 décembre 2026

Les 12 émetteurs du sol représentent 48 appels d’ombres sur chacun des 20 essais. Retirer aussi les arbres lointains économise 6 à 27 appels supplémentaires, mais à −48° l’écart atteint 99 niveaux sur un canal. Conserver les ombres des arbres en attendant une vérification en mouvement continu.

Pour chaque trottoir, le banc avance de −4 à +4 m par pas de 2 m selon le regard. À chaque arrêt, il compare trois images à la référence locale après six images de stabilisation par état. Le témoin répète la référence sans intervention. Les appels visibles et les primitives visibles restent identiques dans les 60 comparaisons.

| Soleil | Variante | Appels d’ombres économisés | Pixels au-dessus de 10, pire vue | Écart maximal |
|---|---|---:|---:|---:|
| −48° | Témoin | 0 | 16 | 26 |
| −48° | Sol | 48 | 23 | 14 |
| −48° | Sol et arbres | 54 à 64 | 86 | 99 |
| −12° | Témoin | 0 | 10 | 67 |
| −12° | Sol | 48 | 18 | 67 |
| −12° | Sol et arbres | 62 à 75 | 14 | 67 |

Ici, un pixel compte dès qu’un canal RVB dépasse 10 niveaux de différence absolue sur 255. Les deux maxima sont indépendants. Cette métrique diffère de la conversion en gris des PNG ci-dessus. Le témoin montre une variabilité entre images. Ces mesures ne prouvent donc pas l’absence d’artefacts. Le [journal du parcours](../tools/allegement_ville/parcours.txt) conserve les erreurs de démarrage du moteur et les compteurs jusqu’à FIN.

## Reproduire depuis la racine sous PowerShell

```powershell
$script = (Resolve-Path tools/allegement_ville/mesurer.gd).Path
& $env:GODOT --path prototypes/ville_3d --script $script --resolution 1280x720 --quit-after 300 -- --verify
```

Le rendu remplace les quatre PNG. Attendre la marque FIN et contrôler les erreurs. Chaque ligne après six images donne les appels visibles, les appels d’ombres puis les primitives visibles du viewport. Voir [sortie brute](../tools/allegement_ville/rendu.txt). Avec --headless, seul l’inventaire et le nombre d’émetteurs retirés sont disponibles.

Pour refaire le parcours sans remplacer les PNG, utiliser la même variable `$script`. Le vérificateur lit le journal enregistré, contrôle les compteurs et imprime les deux bornes du gain, puis les deux maxima. Examiner séparément toute erreur de démarrage.

```powershell
& $env:GODOT --path prototypes/ville_3d --script $script --resolution 1280x720 --quit-after 600 -- --verify --parcours 2>&1 | Set-Content -Encoding ascii tools/allegement_ville/parcours.txt
# Variante avec regroupement, remplace les huit PNG origine_* et lots_*
& $env:GODOT --path prototypes/ville_3d --script $script --resolution 1280x720 --quit-after 600 -- --verify --parcours --lots 2>&1 | Set-Content -Encoding ascii tools/allegement_ville/lots.txt
python tools/allegement_ville/verifier.py
```

Avant intégration, réserver les fichiers du jeu et coordonner les façades avec T-128. Refaire le parcours avec les étals, les résidents et les réglages de rendu du jeu. Tester une transition progressive autour du seuil en mouvement et à plusieurs heures. Exposer tout nouveau réglage permanent dans F2. Le seuil actuel est uniquement une hypothèse du banc.
