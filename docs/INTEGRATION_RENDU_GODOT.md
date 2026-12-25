# Guide d'intégration du rendu réaliste dans Godot

Pour ChatGPT et toute personne qui code le jeu. Moteur vérifié : **Godot 4.8 stable** (10 décembre 2026). Le code cité tourne dans `prototypes/banc_rendu`. Le choix des ressources est dans [CATALOGUE_RESSOURCES.md](CATALOGUE_RESSOURCES.md).

Captures réelles du moteur, sans retouche, sur l'îlot d'essai (sans habitants ni véhicules) : [jour](visuels/banc-forward-jour.jpg), [fin d'après-midi](visuels/banc-forward-dore.jpg), [pluie](visuels/banc-forward-pluie.jpg), [nuit](visuels/banc-forward-nuit.jpg), [vue aérienne](visuels/banc-forward-aerien.jpg).

## 1. Ce que Godot permet vraiment

Une rue convaincante, de jour, de nuit et sous la pluie, est atteignable. L'égalité avec GTA VI ne l'est pas : ce résultat dépend surtout de milliers de modèles faits à la main et de captures d'acteurs. **La qualité des modèles limitera le jeu avant le moteur.**

| Besoin | Godot 4.8 | Conséquence |
|---|---|---|
| Éclairage indirect en monde ouvert | SDFGI, Forward+ seulement | Les objets mobiles reçoivent la lumière mais n'en renvoient pas |
| Reflets | SSR refait en 4.6, sondes, ciel | Une flaque ne reflète que ce qui est à l'écran ; ajouter une sonde aux carrefours importants |
| Petites ombres | ombres de contact, nouveauté 4.8 | À activer : elles posent les objets au sol |
| Textures lourdes | streaming de mipmaps, nouveauté 4.8 | À activer avec un budget de mémoire vidéo |
| Géométrie très dense | pas d'équivalent de Nanite | LOD et imposteurs obligatoires |
| Ville entière | pas de streaming de monde intégré | À écrire, voir section 5 |
| Lancer de rayons | base technique 4.7 ; fork NVIDIA expérimental | Ne rien planifier dessus |

## 2. Première décision : passer à Forward+

Le prototype utilise `gl_compatibility`, qui n'a ni SDFGI, ni SSIL, ni brouillard volumétrique, ni anticrénelage temporel. Aucun modèle ne compensera cela. Dans `prototypes/ville_3d/project.godot` :

```ini
[rendering]
renderer/rendering_method="forward_plus"
renderer/rendering_method.web="gl_compatibility"
textures/streaming/enabled=true
textures/streaming/memory_budget_enabled=true
textures/streaming/memory_budget_mb=1536
lights_and_shadows/directional_shadow/size=4096
lights_and_shadows/contact_shadow/enabled=true
lights_and_shadows/multi_bounce_occlusion/enabled=true
occlusion_culling/use_occlusion_culling=true
[physics]
3d/physics_engine="Jolt Physics"
```

Relancer `scripts/verifier-ville.sh` après le changement. Passer Jolt dans un commit distinct : il peut modifier les résultats des tests d'incidents.

## 3. Ordre d'intégration

Une étape = un commit. Ne pas commencer la suivante si le contrôle échoue.

| # | Travail | Contrôle |
|---|---|---|
| 1 | Passer `ville_3d` en Forward+ | `verifier-ville.sh` vert, capture avant et après |
| 2 | Copier `atmosphere.gd`, `shaders/` et la section `[shader_globals]` ; retirer le `WorldEnvironment` et le soleil créés par `world.gd` | une seule source de soleil, quatre captures |
| 3 | Relier `ambiance.gd` (heures et météos, fil des quartiers) à `atmosphere.gd` : le premier décide, le second affiche | pluie et nuit déclenchées par l'horloge du jeu |
| 4 | Lancer `telecharger_ressources.py`, remplacer les textures provisoires | `--verifier` sans erreur |
| 5 | Charger l'îlot réel avec `ilot.gd` à la place de l'axe fictif | la mission de Béa reste jouable, repères replacés |
| 6 | Un personnage glTF skinné à la place des quelque 90 maillages actuels | un squelette, marche et course |
| 7 | Une voiture glTF complète, puis le taxi | roues, vitres et portes séparées |
| 8 | Streaming par dalles, puis deuxième quartier | mémoire stable après 10 minutes de trajet |

Pour l'étape 3 :

```gdscript
# Dans world.gd, après ambiance.etat(...)
atmosphere.heure = game_minute() / 60.0
atmosphere.jour_annee = jour_depart
atmosphere.pluie = etat.pluie
atmosphere.couverture = 1.0 if etat.pluie > 0.0 else 0.45
```

Le sol se mouille en 40 secondes et sèche en plusieurs minutes, sans autre code. Tout nouveau matériau extérieur doit lire `vv_humidite`, sinon il restera sec sous la pluie.

## 4. Réglages établis par essai

- **SDFGI.** Laisser `sdfgi_use_occlusion` à `false` : activé, il noircit les rues étroites de l'îlot. Compter environ 30 images avant qu'il se stabilise : masquer ce délai par un fondu après un chargement ou une téléportation.
- **Tirages aléatoires dans un shader.** Passer la graine en `varying flat`. Interpolée, elle change d'un pixel à l'autre et couvre les murs de points noirs.
- **Relief des textures.** Réduire la normale avec la distance (45 m pour la chaussée), sinon l'image scintille.
- **Garde-corps, grilles, clôtures.** Les dessiner par découpe sur un rectangle. Modéliser chaque barreau faisait passer la scène de 0,57 à 4,07 millions de primitives.
- **Tons.** AgX, contraste 1,5, saturation 1,12. Ne pas compenser une image terne par un soleil plus fort.
- **Pluie.** Un ciel de pluie est clair, pas noir : c'est lui qui éclaire la rue.

- **Repli Compatibility.** Vérifié de jour : image correcte, ciel sans nuages. De nuit, les flaques sont noires : garder `fixer_sol(0, 0)` ou baisser `flaques` dans ce mode.

## 5. Budgets et découpage de la ville

Mesuré sur la vue de rue du banc, qualité élevée : **environ 580 appels de dessin et 0,57 million de primitives**, contre environ 3 240 et 1,8 million pour l'axe de 180 m de `ville_3d`. La comparaison a une limite : le banc n'a ni piétons ni véhicules. Les images par seconde ne sont **pas mesurées**, faute de carte graphique ici.

Objectifs de départ, à corriger sur la machine cible (1080p, qualité moyenne, 30 images par seconde) :

| Élément | LOD proche | Au loin | Textures |
|---|---|---|---|
| Protagoniste | 60 000 triangles | 15 000 | 2K, visage 2K |
| Passant | 20 000 | 5 000, puis 1 200 | atlas 2K partagés |
| Voiture | 60 000 avec habitacle | 12 000, puis 2 000 | 2K, peinture par shader |
| Bâtiment repère | 40 000 | 5 000 | trims 2K partagés |
| Bâtiment courant | façade du banc | même maillage | matériau partagé |
| Arbre | 15 000 | 3 000, puis imposteur | atlas 2K |
| Image complète | | 2 500 appels, 4 millions de primitives | 3 Go de mémoire vidéo |

Pour le streaming, garder les dalles de 80 m d'`ilot.gd`, regroupées en fichiers de 400 m. Charger 3 × 3 fichiers autour du joueur avec `ResourceLoader.load_threaded_request`, libérer au-delà de 700 m. Convertir le JSON en scènes `.scn` **à l'édition**, pas en jeu : la construction de l'îlot prend plusieurs secondes. La vie des PNJ hors écran doit rester une simulation de données, sans nœud 3D.

Au-delà d'environ 4 km de l'origine, la précision des nombres fait trembler les objets. Prévoir dès maintenant un recentrage du monde sur le joueur.

## 6. Étendre la carte à d'autres quartiers

```sh
pip install pyarrow "shapely>=2.1"
python tools/importer_douala.py --lon 9.6955 --lat 4.0490 --cote 800 --nom akwa \
    --sortie prototypes/banc_rendu/donnees/akwa.json
```

Changer `--lon`, `--lat` et `--nom` pour un autre quartier. L'emprise vérifiée (longitude 9,60 à 9,90, latitude 3,95 à 4,20) contient **521 409 bâtiments et 39 464 tronçons**. Avec `--cache`, l'outil lit aussi les fichiers déjà extraits par le projet, dans la limite de leur emprise. Seuls 6 bâtiments ont une hauteur et 54 un nombre d'étages : chaque repère doit être corrigé à partir de photos.

## 7. Chaîne Blender vers Godot

1. Unité mètre, avant du modèle vers -Y dans Blender, échelle et rotation appliquées, origine au sol. Pour un véhicule, origine au centre des essieux.
2. Export **glTF 2.0 binaire (.glb)**, tangentes incluses, modificateurs appliqués sauf l'armature.
3. Une carte ARM par matériau : R = occlusion, V = rugosité, B = métal. Normales au format **OpenGL**.
4. Suffixes reconnus par Godot : `-col` (collision fidèle), `-convcol` (collision convexe), `-occ` (occulteur).
5. À l'import : LOD automatiques, compression VRAM, mipmaps. Pour les feuillages, activer la conservation de couverture alpha (4.8) au même seuil que le matériau.
6. Personnages : profil `SkeletonProfileHumanoid` à l'import, pour partager les animations entre tous les corps.
7. Véhicules : nœuds séparés `Caisse`, `Porte_AVG`, `Porte_AVD`, `Capot`, `Coffre`, `Roue_AVG`, `Roue_AVD`, `Roue_ARG`, `Roue_ARD`, `PareBrise`, `Vitre_*`, `Phare_*`, `Feu_*`, `Plaque_AV`, `Plaque_AR`, `Volant`.
8. Dégâts : le champ `CUSTOM0` peut porter la zone de choc, lue par un shader qui enfonce la tôle. C'est moins coûteux que de reconstruire le maillage à chaque impact.

Peau : `StandardMaterial3D`, `subsurf_scatter_enabled`, force de 0,1 à 0,25 et mode peau, rugosité de 0,35 à 0,55. Sur une peau foncée, le réalisme vient surtout des **reflets** : varier la rugosité (front, nez, lèvres) et ne pas éclaircir la couleur de base. Cheveux crépus courts : maillage et texture de relief. Tresses et locks : tubes modélisés plutôt que cartes de mèches.

## 8. Règles de licence

- Toute ressource entre d'abord dans `ressources/registre.json`. `python tools/telecharger_ressources.py --verifier` signale ce qui manque, a changé ou n'est pas inscrit.
- Le dépôt est **public** : une licence qui permet l'usage dans un jeu ne permet pas forcément d'y publier les fichiers bruts. Mixamo et Fab l'interdisent.
- Crédits du jeu, obligatoires : `© OpenStreetMap contributors, Overture Maps Foundation`.
- Le dépôt n'a pas de fichier `LICENSE`. Ce choix revient au propriétaire.
- Les modèles de marques réelles posent un problème de marque même quand le fichier est CC0. Dessiner des véhicules originaux.
