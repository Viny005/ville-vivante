# Ville Vivante : personnages et véhicules détaillés

25 décembre 2026. Livré par le chantier « personnages et véhicules », à partir de `d3331f1`.

## Essayer

1. Importer le projet une première fois : `godot --headless --editor --path prototypes/ville_3d --import --quit`.
   Compter quelques minutes, une seule fois (2 min 43 s mesurées sur 4 cœurs), car les textures sont compressées.
2. Lancer le jeu : les trois protagonistes, les dix passants, les six voitures et leurs conducteurs utilisent les modèles.
3. Ouvrir `galerie.tscn` et appuyer sur F6 pour examiner chaque modèle : animations, expressions, dégâts, portes, feux.
4. F2, page « Modèles détaillés » : activation, distance d'affichage, bris des vitres, apparence des protagonistes.
   Plaque, peinture, taxi ou berline, vitesse et solidité de chaque véhicule sont dans « Véhicules et circulation ».

## Contenu

- **15 personnages** (`modeles/personnages`) : Maya, Idriss, Nadia, onze adultes et Junior, 12 ans. Environ 50 000 à
  87 000 triangles, squelette de 55 os, yeux mobiles, 11 formes de visage (clignement, sourire, surprise, colère,
  tristesse, douleur, peur, quatre positions de bouche).
- **18 animations chacun** : deux marches, trot, course, marche blessée, repos, conversation, salut, téléphone, danse,
  conduite auto et moto, nage, escalade, chute, relevé, besoin de secours, impact léger.
- **Taxi et berline** (environ 250 000 triangles) : habitacle complet, portes, capot et coffre ouvrants, vitres et roues
  séparées, quatre zones de déformation. **Moto-taxi** : 67 000 triangles, direction et roues séparées.

Junior est séparé des systèmes adultes, conformément à `DECISIONS_RECENTES.md`. Il représente seulement les écoliers de
13 ans ou moins du module habitants ; les autres mineurs gardent la silhouette simple, jamais un modèle d'adulte.

## Branchement

La logique existante reste maîtresse. `player.gd`, `pedestrians.gd`, `traffic.gd` et `vehicle_damage.gd` décident ;
les enveloppes affichent.

| Fichier | Rôle |
|---|---|
| `personnage_realiste.gd` | Allure selon la vitesse, gestes, expressions, clignement |
| `geste_telephone.gd` | Bras au téléphone superposé à la marche |
| `vehicule_realiste.gd` | Déformation, vitres, feux, plaque, conducteur, ouvrants |
| `reglages_visuels.gd` | Valeurs par défaut et validation pour F2 |

`vehicle_damage.gd` est inchangé : ses niveaux pilotent les formes `degat_avant`, `degat_arriere`, `degat_gauche` et
`degat_droite`. Attention, sa zone `right` est le côté x positif, donc la gauche du conducteur ; `FORMES` fait la
correspondance. Les anciennes silhouettes servent de repli et d'affichage lointain, au-delà de 40 m par défaut.
Un profil F2 enregistré avant cette version est complété automatiquement. Le taxi VV 0005, rouge, est devenu jaune.

Repères : personnages, avant -Z, origine au sol ; véhicules, avant +Z. L'anticrénelage MSAA 4x est activé, car les
cheveux et les cils en dépendent.

## Vérifications

`bash scripts/verifier-ville.sh` réussit entièrement, dont 45 contrôles nouveaux (`test_realisme.gd`) : contenu des
modèles, bris localisé, réparation, allures, téléphone, éloignement, réglages refusés ou appliqués. Vitesse du pied au
sol mesurée à 1,04 à 1,05 m/s pour 1,05 attendu sur la marche lente des neuf premiers personnages.

Captures réelles du moteur : `docs/visuels/personnages-vehicules/jeu-*.jpg` (scène placée pour la photo, passants
alignés) et `galerie-*.jpg`. Les fichiers `concept-*.jpg` sont des rendus Blender des mêmes modèles, **pas** des
captures du jeu.

**Non mesuré : la fluidité.** Le conteneur n'a pas de carte graphique. Si le jeu ralentit, réduire d'abord la distance
d'affichage dans F2, puis masquer les conducteurs.

## Niveau de réalisme

Le progrès est net par rapport aux silhouettes, mais ce n'est pas encore photoréaliste. Il manque des visages issus de
scans, des peaux 4K, des cheveux et tissus simulés et de vraies captures de mouvement. Les T-shirts sont trop lisses.
Le rendu actuel (`gl_compatibility`) limite aussi les reflets et l'éclairage indirect ; Forward+ rend mieux ces modèles.

Défaut connu : dans l'habitacle, des surfaces couleur carrosserie apparaissent sur la planche de bord, à reprendre avant
une vue à la première personne.

À valider avec des habitants : coupe de la kaba, format des plaques, numéro et devise de portière.

## Suite recommandée

1. **Rayures et saleté** : masque de peinture par zone, dont l'intensité suit les mêmes niveaux de dégâts.
2. **Panne, réparation, remorquage** : états `en_marche`, `en_panne`, `en_reparation`, `remorque`. Immobiliser quand
   `speed_factor()` vaut 0, puis appeler `repair_damage()` au garage. Capot ouvert et triangle signalent la panne.
3. **Conduite par le joueur** : nœud `VehicleBody3D` distinct ; les roues avant acceptent déjà un angle de braquage.
4. **Chutes** : `Chute_arriere` et `Se_relever` existent ; ajouter `PhysicalBoneSimulator3D` pour les chocs plus libres.
5. **Mouvements capturés** : cartographier les os vers `SkeletonProfileHumanoid` avant d'importer des captures libres.
6. **Modèles à créer** : 4x4 de luxe, camion, vélo. `cad.py` permet de les dériver ; ils ne sont **pas** livrés ici.

## Régénérer

Les scripts sont dans `tools/modeles` (Python, `bpy` 5.3.1, numpy, scipy, shapely, pillow). Ils écrivent dans
`/tmp/work` et lisent les données MakeHuman depuis `MH_ASSETS`. Exemple : `python3 cast.py maya`, `python3 taxi.py taxi`,
puis `python3 alleger.py entree.glb sortie.glb`. Chaque personnage prend environ 30 secondes.
