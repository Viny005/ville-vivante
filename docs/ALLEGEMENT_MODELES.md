# Allègement des modèles GLB hors du jeu (T-158)

Ce document décrit l'outil Python autonome placé dans [`tools/allegement/`](../tools/allegement/) pour :

1. **Réunir les matières et surfaces** d'un modèle `.glb` en un seul maillage à atlas de textures (**version `proche`**), afin de réduire fortement les appels de dessin sans modifier la silhouette de près.
2. **Produire une version éloignée simplifiée** (**version `loin`**), avec moins de surfaces, des atlas plus compacts, l'élagage des micro-détails intérieurs invisibles à distance et une décimation géométrique par regroupement spatial respectant les frontières de matières et les coutures UV.

> **Périmètre strict (T-158)** : aucun modèle du jeu (`prototypes/ville_3d/modeles/`) n'est remplacé ni modifié ici. L'outil interdit explicitement d'écraser le fichier source. L'intégration dans le jeu relève des lots dédiés (T-155 / T-175).

---

## 1. Contenu de `tools/allegement/`

- `tools/allegement/glb.py` : lecture/écriture GLB (glTF 2.0), décodage des accesseurs (y compris normalisés et épars), calcul des matrices monde de hiérarchie, gestion des déterminants négatifs et inspection chiffrée.
- `tools/allegement/atlas.py` : extraction des canaux `baseColor` (conversion linéaire -> sRGB des facteurs), `ORM` (occlusion/rugosité/métallique), `normal` et `emissive`, empaquetage par étagères avec priorité aux textures (les aplats sont rangés en pastilles compactes), bordure anti-bavure mipmap et remappage UV strictement borné.
- `tools/allegement/allegement.py` : ligne de commande principale produisant `<nom>_proche.glb` et `<nom>_loin.glb` ainsi qu'un rapport JSON :
  - **Version `proche`** : fusion par `alphaMode` (`OPAQUE`, `MASK`, `BLEND` — au plus 3 surfaces), préservation de 100 % des triangles, des normales, du squelette (`skin`), des poids d'ossature (`JOINTS_0`/`WEIGHTS_0`), des animations et des *morph targets* alignés par nom.
  - **Version `loin`** : fusion de `BLEND` vers `OPAQUE` (vitres/verres teintés sombres opaques sans surcoût de transparence, option `--garder-blend-loin` disponible), atlas `512×512` sans carte de normales, préférence automatique des variantes `<nom>_loin` existantes (ex. `barbe_loin` plutôt que `barbe`), élagage des micro-détails intérieurs (option `--sans-elagage`), décimation par regroupement spatial calibrée par dichotomie sur `--ratio-loin` (défaut `0,12`) en préservant squelette et animations.
- `tools/allegement/apercu/` : mini-projet Godot 4.8 autonome (`project.godot`, `captures.gd`) chargeant directement un `.glb` via `GLTFDocument`/`GLTFState` pour compter les surfaces et triangles réels dans le moteur et produire les captures de près et de loin.
- `tools/allegement/planche.py` : assemble les captures en planches comparatives annotées.
- `tools/allegement/test_allegement.py` : suite automatisée (`unittest`, 7 tests).

### Dépendances

- Python 3 (bibliothèque standard + Pillow, déjà présent dans l'environnement local).
- Godot 4.8 (optionnel, uniquement pour les captures et la vérification moteur via `tools/allegement/apercu/captures.gd`).
- Aucune installation réseau, aucune dépendance propriétaire, aucun Blender requis.

---

## 2. Mode d'emploi

### Alléger un modèle

```bash
python -m tools.allegement.allegement chemin/modele.glb \
    --sortie-dossier tools/allegement/sortie \
    --rapport-json tools/allegement/sortie/modele.json
```

Options principales :
- `--modes proche,loin` : produire l'une ou les deux variantes.
- `--taille-atlas 2048` / `--taille-atlas-loin 512` : dimension maximale des atlas.
- `--ratio-loin 0.12` : part cible des triangles d'origine en version éloignée.
- `--sans-morphs` : ne pas recopier les *morph targets* en version `proche` (réduit nettement la taille disque).
- `--sans-elagage` : désactiver le filtrage des micro-détails en version `loin`.
- `--garder-blend-loin` / `--surface-unique-loin` : ajuster le traitement des surfaces transparentes ou masquées en version `loin`.

### Vérifier et capturer dans Godot 4.8

```bash
"$GODOT" --path tools/allegement/apercu --script captures.gd --resolution 800x600 --quit-after 300 -- \
    --glb=chemin/modele.glb \
    --sortie-pres=avant_pres.png \
    --sortie-loin=avant_loin.png \
    --profil=auto \
    --rapport-json=mesures_godot.json
```

### Lancer les tests unitaires

```bash
python -m unittest tools/allegement/test_allegement.py -v
```

---

## 3. Essais réels sur les modèles de `claude/visages-realistes` (`40124e1`)

Les trois modèles ci-dessous ont été extraits directement depuis le commit `40124e1` (`origin/claude/visages-realistes`) en local sans réseau, traités par `tools.allegement.allegement`, puis chargés et rendus dans **Godot 4.8 (`4.8.stable.official.6b1d9928d`, OpenGL 3.3 Compatibility sur `Intel(R) Iris(R) Xe Graphics`)**.

### Sources exactes (`40124e1`)

| Modèle | Chemin dans `40124e1` | Objet Git (blob SHA-1) | Type |
|---|---|---|---|
| Passant (`passant_armand`) | `prototypes/ville_3d/modeles/personnages/passant_armand.glb` | `4ae41a82471061ac67bae8c035139fbaaa649285` | Squelette (1 skin, 30 animations, 66 morphs) |
| Véhicule (`taxi`) | `prototypes/ville_3d/modeles/vehicules/taxi.glb` | `838968b96465a90b3015d44a041d97de5234cab1` | Rigide hiérarchique (118 nœuds, 154 morphs) |
| Véhicule complémentaire (`moto_taxi`) | `prototypes/ville_3d/modeles/vehicules/moto_taxi.glb` | `9fb8bead718100b72f94a8c5c069150da340e0fa` | Rigide hiérarchique (47 nœuds) |

### Tableau des mesures (glTF et Godot 4.8 concordants)

| Modèle | Variante | Nœuds Mesh (Godot) | Surfaces | Matières | Images | Triangles | Sommets | Animations | Taille GLB |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| **`passant_armand`** | Avant (`40124e1`) | 11 | **11** | 11 | 14 | **85 378** | 80 772 | 30 | 15 928,5 Ko |
| **`passant_armand`** | Proche (matières réunies) | 1 | **3** (-72,7 %) | 3 | 7 | **85 378** (0 %) | 80 772 | 30 | 22 172,6 Ko* |
| **`passant_armand`** | Loin (simplifiée) | 1 | **2** (-81,8 %) | 2 | 4 | **10 244** (-88,0 %) | 5 887 | 30 | 4 435,6 Ko** |
| **`taxi`** | Avant (`40124e1`) | 117 | **117** | 39 | 7 | **253 184** | 163 293 | 0 | 10 681,3 Ko |
| **`taxi`** | Proche (matières réunies) | 1 | **3** (-97,4 %) | 3 | 7 | **253 184** (0 %) | 163 293 | 0 | 16 048,8 Ko* |
| **`taxi`** | Loin (simplifiée) | 1 | **2** (-98,3 %) | 2 | 5 | **30 141** (-88,1 %) | 17 491 | 0 | **824,9 Ko** (-92,3 %) |
| **`moto_taxi`** | Avant (`40124e1`) | 45 | **45** | 13 | 1 | **67 066** | 48 648 | 0 | 1 865,4 Ko |
| **`moto_taxi`** | Proche (matières réunies) | 1 | **2** (-95,6 %) | 2 | 5 | **67 066** (0 %) | 48 648 | 0 | 1 950,1 Ko |
| **`moto_taxi`** | Loin (simplifiée) | 1 | **1** (-97,8 %) | 1 | 3 | **7 967** (-88,1 %) | 4 348 | 0 | **207,0 Ko** (-88,9 %) |

\* *Note sur la taille disque en version `proche`* : la recopie dense des *morph targets* alignés sur le maillage unifié (11 expressions pour `passant_armand`, 4 déformations pour `taxi`) augmente la taille du fichier par rapport à des sous-maillages séparés ; l'option `--sans-morphs` ou un stockage épars glTF supprime ce surcoût.  
\*\* *Note sur `passant_armand_loin.glb`* : les 30 animations d'ossature intégrées représentent ~3,6 Mo sur les 4,4 Mo du fichier ; la géométrie et les atlas pèsent moins de 0,8 Mo.

---

## 4. Captures réelles Godot 4.8 (avant / proche / loin)

Toutes les images ci-dessous sont des captures réelles du moteur Godot 4.8 (800×600, `gl_compatibility`, `Intel(R) Iris(R) Xe Graphics`), stockées dans `tools/allegement/captures/`.

### Passant de `40124e1` : `passant_armand.glb`

De près (visage, yeux, barbe, cheveux, t-shirt) :

![Comparaison de près de passant_armand](../tools/allegement/captures/planche_passant_armand.jpg)

Captures individuelles de près :
- [Avant (11 surfaces, 85 378 triangles)](../tools/allegement/captures/passant_armand_avant_pres.png)
- [Proche — matières réunies (3 surfaces, 85 378 triangles)](../tools/allegement/captures/passant_armand_proche_pres.png)
- [Loin — simplifié (2 surfaces, 10 244 triangles)](../tools/allegement/captures/passant_armand_loin_pres.png)

À distance :

![Comparaison à distance de passant_armand](../tools/allegement/captures/planche_loin_passant_armand.jpg)

### Véhicule de `40124e1` : `taxi.glb`

De près (carrosserie, salissures, enseigne, plaque, vitres et intérieur) :

![Comparaison de près de taxi](../tools/allegement/captures/planche_taxi.jpg)

Captures individuelles de près :
- [Avant (117 surfaces, 253 184 triangles)](../tools/allegement/captures/taxi_avant_pres.png)
- [Proche — matières réunies (3 surfaces, 253 184 triangles)](../tools/allegement/captures/taxi_proche_pres.png)
- [Loin — simplifié (2 surfaces, 30 141 triangles)](../tools/allegement/captures/taxi_loin_pres.png)

À distance :

![Comparaison à distance de taxi](../tools/allegement/captures/planche_loin_taxi.jpg)

### Vérification complémentaire sur un deuxième véhicule de `40124e1` : `moto_taxi.glb`

De près (45 surfaces -> 2 surfaces en proche, 1 surface unique en loin) :

![Comparaison de près de moto_taxi](../tools/allegement/captures/planche_moto_taxi.jpg)

---

## 5. Constats visuels et limites connues

### Ce qui est vérifié et fidèle
- **Version `proche` (matières réunies)** : visuellement indiscernable de l'original sur `passant_armand` (yeux avec pupille de `40124e1`, barbe, grain de peau, plis du tissu), `taxi` (peinture jaune, salissures, enseigne `TAXI`, plaque `VV 204 DL`, numéro `DL 0427`, transparence des vitres et habitacle) et `moto_taxi` (rayons, moteur, peinture rouge, clignotants), tout en divisant le nombre de surfaces par **3,7×** (passant) à **39×** (taxi).
- **Version `loin` (simplifiée)** : réduction de **88 %** des triangles et de **82 à 98 %** des surfaces. La prise en compte des frontières de matières et des coutures UV dans le regroupement spatial évite tout étirement de texture (notamment à la jonction t-shirt/jean). L'ossature et les 30 animations du passant restent fonctionnelles.

### Limites connues
1. **Pièces mobiles de véhicule** : la fusion `proche` réunit toutes les pièces statiques et mobiles (`roue_*`, `porte_*`, `capot`, `coffre`) en un seul maillage ; pour un véhicule roulant de près dont les roues doivent tourner indépendamment, il faudra conserver les nœuds de roues séparés lors de l'intégration dans le jeu (T-155 / T-200).
2. **Qualité du visage en version `loin` vue de très près** : attendue pour un modèle destiné à être affiché au-delà de 10–15 m (la silhouette, la coiffure, la barbe et les vêtements restent nets à distance, comme le montre la planche éloignée).
3. **UV répétées hors `[0, 1]`** : aucun des modèles de `40124e1` testés ne possède d'UV en dehors de `[0, 1]`. Sur un modèle futur utilisant un pavage UV répétitif, le bornage actuel dans l'atlas nécessiterait de découper ou conserver cette matière hors atlas.
4. **Taille disque des *morph targets* en `proche`** : stockés en accesseurs denses pour une compatibilité maximale avec tous les chargeurs glTF ; le passage en accesseurs épars (`sparse`) ou l'option `--sans-morphs` peut réduire la taille disque si nécessaire.
5. **Aucun fichier du jeu modifié** : conformément à la consigne T-158, les GLB générés restent hors dépôt (`.gitignore` dans `tools/allegement/`), seuls les scripts, tests, captures et ce guide sont versionnés.
