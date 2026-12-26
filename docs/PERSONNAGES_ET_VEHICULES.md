# Ville Vivante : personnages et véhicules détaillés

25 décembre 2026. Première livraison à partir de `d3331f1`, complément à partir de la version commune `387dadb`.

## Essayer

1. Importer le projet une première fois : `godot --headless --editor --path prototypes/ville_3d --import --quit`.
   Compter quelques minutes, une seule fois (2 min 43 s mesurées sur 4 cœurs), car les textures sont compressées.
2. Lancer le jeu : les trois protagonistes, les dix passants, les onze véhicules et leurs conducteurs utilisent les modèles.
3. Ouvrir `galerie.tscn` et appuyer sur F6 pour examiner chaque modèle : animations, expressions, dégâts, portes, feux.
4. F2, page « Modèles détaillés » : activation, distance d'affichage, bris des vitres, apparence des protagonistes.
   Genre, plaque, peinture, taxi ou berline, vitesse et solidité de chaque véhicule sont dans « Véhicules et circulation ».

## Contenu

- **21 personnages** (`modeles/personnages`) : Maya, Idriss, Nadia, douze adultes, deux enfants, deux adolescents et deux agents. Environ 50 000 à
  87 000 triangles, squelette de 55 os, yeux mobiles, 11 formes de visage (clignement, sourire, surprise, colère,
  tristesse, douleur, peur, quatre positions de bouche).
- **30 animations chacun** : deux marches, trot, course, marche blessée, repos, conversation, salut, téléphone, danse,
  conduite auto et moto, nage, escalade, chute, relevé, besoin de secours, impact léger, conduite à vélo, charge sur la tête, appel, négociation, rire, assis, s'asseoir, réparer,
  pousser, passager de moto, arrêt à moto et à vélo.
- **Taxi et berline** (environ 250 000 triangles) : habitacle complet, portes, capot et coffre ouvrants, vitres et roues
  séparées, quatre zones de déformation. **Moto-taxi** : 67 000 triangles, direction et roues séparées.
- **4x4** (272 000 triangles) : hayon relevable, barres de toit, marchepieds, habitacle, quatre zones de déformation.
- **Camion à ridelles** (284 000 triangles) : cabine avancée, plateau en bois chargé de sacs, ridelle arrière qui
  s'abaisse, devise peinte, quatre zones de déformation. **Vélo** (17 500 triangles) : pédalier, roues et direction mobiles.

## Complément du 25 décembre

- **Vêtements** : plis calculés sur le corps porté (`plis.py`), en relief et en ombre, avec grain du tissu.
- **Visages** : côtés gauche et droit légèrement différents, paupières et sourcils au repos plus naturels, nuances de
  peau et pores plus visibles, lumière diffusée sous la peau en Forward+. Épaules abaissées, sans effet de rembourrage.
- **Regards** (`regard.gd`) : tête et yeux se tournent vers la personne la plus proche, à moins de 3,6 m, avec de petites
  saccades. C'est un affichage ; aucune relation ni décision sociale n'en dépend.
- **Circulation** : deux motos-taxis, un 4x4, un camion et un vélo s'ajoutent aux six voitures. `gabarits.gd` donne à
  chaque genre ses dimensions : collision, distance entre véhicules et zones de dégâts en tiennent compte. Le vélo roule
  au bord et peut être doublé. Les jambes du cycliste suivent le pédalier.
- **F2** : champ « Genre de véhicule », jusqu'à huit véhicules par sens. Un ancien profil sans ce champ reste accepté,
  ses véhicules sont des voitures.
- **Nuit** : chaque véhicule détaillé, sauf le vélo, éclaire la route.
- **Planche de bord** : les surfaces jaunes ont disparu, compteurs et radio sont dessinés.

Junior est séparé des systèmes adultes, conformément à `DECISIONS_RECENTES.md`. Les mineurs du module habitants ont leurs
propres modèles (`junior_ecolier`, `mireille_ecoliere`, `lyceen_boris`, `lyceenne_aicha`), jamais un modèle d'adulte.

Matières de peau, yeux, cheveux et tissus : `docs/APPARENCE_PERSONNAGES.md`.

## Agents de patrouille

`patrouille_femme` et `patrouille_homme` : chemise bleu-vert à empiècement sombre, bande safran, casquette à frise,
insigne en laiton, écussons d'épaule, matricule, ceinturon, radio et lampe. Aucune arme.

- La « Garde urbaine » est **inventée** : écu avec soleil levant, vagues et pirogue. Les couleurs ont été choisies pour ne
  pas imiter une tenue camerounaise ; un habitant doit encore confirmer qu'aucune confusion n'est possible.
- Mêmes 30 animations et expressions que les autres. Ils ne figurent pas parmi les apparences des protagonistes.
- Utilisation : `corps.habiller("patrouille_femme")`. Les rondes le font dans `residents/patrol.gd` ;
  F2, page « Patrouilles », choisit femmes, hommes ou les deux. Les rondes suivent aussi la distance
  d'affichage et les regards.
- Création : `tools/modeles/uniforme.py`.

## Incidents de la route et vie de la rue

`aleas_route.gd` décide, `vehicule_realiste.gd` montre, `traffic.gd` garde les déplacements.

- **Rayures** (`rayures.gdshader`) : traits et peinture arrachée aux endroits touchés, selon les niveaux de
  `vehicle_damage.gd`. **Vitres** : étoiles et petits éclats au moment du bris.
- **Panne** : le véhicule se range, warnings, triangle, capot ouvert, fumée. Le conducteur descend et téléphone. Un
  moteur détruit est poussé au bord à la main. Les autres contournent l'obstacle sans passer l'axe de la rue.
- **Dépannage** : réparation sur place, ou remorquage à la corde par le 4x4 ou le camion qui passe dans le même sens. Le
  véhicule revient réparé par l'entrée de la rue, jamais sous les yeux du joueur.
- **Chute de deux-roues** : après un choc assez fort ou sous forte pluie. Personne n'est blessé ; conducteur et client se
  relèvent et repartent. À l'arrêt, un pied touche le sol.
- **Rue** : un client à l'arrière d'une moto-taxi, une négociation devant la boutique, une conversation sur des tabourets,
  une bassine portée sur la tête, des rires pendant les discussions.
- **F2** : fréquences, durées, part de remorquage, seuil de chute dans « Véhicules et circulation » ; attitude des
  conversations et bassine dans « Passants et conversations ».

Les tirages au sort suivent une graine fixe : la même rue rejoue les mêmes incidents, ce que les contrôles utilisent.

## Branchement

La logique existante reste maîtresse. `player.gd`, `pedestrians.gd`, `traffic.gd` et `vehicle_damage.gd` décident ;
les enveloppes affichent.

| Fichier | Rôle |
|---|---|
| `personnage_realiste.gd` | Allure selon la vitesse, gestes, expressions, clignement |
| `geste_telephone.gd` | Bras au téléphone superposé à la marche |
| `vehicule_realiste.gd` | Déformation, vitres, feux, plaque, conducteur, ouvrants |
| `gabarits.gd` | Dimensions, place et pose du conducteur par genre de véhicule |
| `regard.gd` | Tête et yeux tournés vers une personne proche |
| `reglages_visuels.gd` | Valeurs par défaut et validation pour F2 |

`vehicle_damage.gd` est inchangé : ses niveaux pilotent les formes `degat_avant`, `degat_arriere`, `degat_gauche` et
`degat_droite`. Attention, sa zone `right` est le côté x positif, donc la gauche du conducteur ; `FORMES` fait la
correspondance. Les anciennes silhouettes servent de repli et d'affichage lointain, au-delà de 40 m par défaut.
Un profil F2 enregistré avant cette version est complété automatiquement. Le taxi VV 0005, rouge, est devenu jaune.

Repères : personnages, avant -Z, origine au sol ; véhicules, avant +Z. L'anticrénelage MSAA 4x est activé, car les
cheveux et les cils en dépendent.

## Vérifications

`bash scripts/verifier-ville.sh` réussit entièrement, dont 127 contrôles de `test_realisme.gd` et 69 de `test_traffic.gd` : contenu des
modèles, bris localisé, réparation, allures, téléphone, éloignement, réglages refusés ou appliqués. Vitesse du pied au
sol mesurée à 1,04 à 1,05 m/s pour 1,05 attendu sur la marche lente des neuf premiers personnages.

Captures réelles du moteur : `docs/visuels/personnages-vehicules/jeu-*.jpg` (scène placée pour la photo, passants
alignés) et `galerie-*.jpg`. Les fichiers `concept-*.jpg` sont des rendus Blender des mêmes modèles, **pas** des
captures du jeu.

Images du complément : `jeu-circulation-*.jpg` et `jeu-camion-velo-moto.jpg` sont prises dans la rue du jeu, véhicules
placés pour la photo, avec le moteur de rendu Compatibility et une exposition de jour réduite. `banc-*.jpg` montrent les
modèles dans une scène vide sous Godot. **La rue complète n'a pas été vue en Forward+ avec ce complément** : le
chargement s'y fige dans le conteneur sans carte graphique, y compris avec la version commune seule. À contrôler sur une
vraie machine.

**Non mesuré : la fluidité.** Le conteneur n'a pas de carte graphique. Si le jeu ralentit, réduire d'abord la distance
d'affichage dans F2, puis masquer les conducteurs.

## Niveau de réalisme

Le progrès est net, mais ce n'est pas photoréaliste. Il manque des visages issus de scans, des peaux 4K, des cheveux et
tissus simulés, et de vraies captures de mouvement : les plis sont fixes et les gestes sont calculés.

Limites connues : la tôle de la moto et du vélo se raye mais ne se plie pas ; une chute est une animation, pas une
simulation physique ; le joueur ne peut pas encore intervenir dans un dépannage.

À valider avec des habitants : coupe de la kaba, format des plaques, numéro et devise de portière.

## Suite recommandée

1. **Conduite par le joueur** : nœud `VehicleBody3D` distinct ; les roues avant acceptent déjà un angle de braquage.
2. **Aide du joueur** : aider à pousser, appeler un mécanicien, négocier le prix du remorquage.
3. **Chutes physiques** : `PhysicalBoneSimulator3D` pour des chocs plus libres.
4. **Mouvements capturés** : cartographier les os vers `SkeletonProfileHumanoid` avant d'importer des captures libres.

## Régénérer

Les scripts sont dans `tools/modeles` (Python, `bpy` 5.3.1, numpy, scipy, shapely, pillow). Ils écrivent dans
`/tmp/work` et lisent les données MakeHuman depuis `MH_ASSETS`. Exemple : `python3 cast.py maya`, `python3 taxi.py taxi`,
`python3 taxi.py tout_terrain`, `python3 camion.py camion`, `python3 camion.py velo`, puis `python3 alleger.py entree.glb sortie.glb`. Chaque personnage prend environ 30 secondes.
