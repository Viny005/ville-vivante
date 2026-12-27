# Motos 125 de Douala (T-219)

Deux motos de conception propre, inspirées de ce qui roule à Douala, sans copie, logo ni marque. Règle de Merveil du 27 décembre 2026.

![Moto-taxi occupée](visuels/motos-douala/moto-taxi-avant.jpg)
![Moto-taxi, arrière](visuels/motos-douala/moto-taxi-arriere.jpg)
![Moto-taxi garée](visuels/motos-douala/moto-taxi-garee.jpg)
![Moto de route](visuels/motos-douala/moto-route-avant.jpg)
![Moto de route, arrière](visuels/motos-douala/moto-route-arriere.jpg)
![Version éloignée](visuels/motos-douala/moto-taxi-loin.jpg)

Captures réelles de Godot 4.8, mode Compatibility, exposition 0,45. Chaque moto est posée à la place d'une autre pour la photo. **Elles ne sont pas encore branchées dans le jeu.** Les personnes sont celles déjà présentes ; les conducteurs habillés viendront avec T-216.

| Modèle | De près | De loin |
|---|---|---|
| `moto_taxi_125` | 83 906 triangles, 68 pièces | 26 730 triangles, une pièce |
| `moto_route_125` | 72 026 triangles, 64 pièces | 25 092 triangles, une pièce |

## Équipements de la moto-taxi

| Équipement | Source |
|---|---|
| Parasol long sur quatre montants, au-dessus du conducteur et des clients | Photos de Wikimedia Commons ; article « La saison des motos-parasols », camer.be (1,56 m ou 2 m, 8 000 à 9 000 FCFA) |
| Pare-jambes chromé large, garde-boue chromés, phare rond, longue selle plate, jantes à rayons, bavette avant | Photos de Wikimedia Commons, catégorie « Motorcycles in Cameroon » |
| Porte-bagages chargé derrière la selle | Mêmes photos ; camer.be décrit des caisses de sonorisation posées dessus |

Fixation du parasol, couleurs de la toile et arceaux arrière : choix de dessin, à confirmer par des habitants. Les gilets numérotés par arrondissement (camer.be : bleu foncé, marron, jaune, rouge, vert pour Douala 1er à 5e) relèvent des tenues, T-216.

La moto de route se distingue par ses jantes à bâtons, son frein à disque, son petit carénage à deux optiques, sa selle à deux étages et son silencieux relevé.

## Contrôles

`godot --headless --path prototypes/ville_3d --script test_motos.gd` : 74 contrôles. Pièces et matières attendues par le jeu, taille, mains sur les poignées, têtes sous le parasol, peinture, plaque, feux, roues, version éloignée. À ajouter dans `scripts/verifier-ville.sh` au branchement. Fluidité non mesurée, faute de carte graphique.

## Branchement, après la fusion de la PR 59

Les deux motos gardent le genre `moto_taxi` : circulation, chutes, sons et pose du conducteur en dépendent. Seul le modèle affiché change.

1. `gabarits.gd` :

```gdscript
const MOTOS := ["moto_taxi_125","moto_route_125"]

static func genre_du_modele(nom: String) -> String:
    return "moto_taxi" if nom in MOTOS else nom if TOUS.has(nom) else DEFAUT
```

2. `vehicule_realiste.gd`, à utiliser dans `disponible()`, `installer()` et `assembler.gd` à la place de `DOSSIER % modele` :

```gdscript
static func chemin(modele: String) -> String:
    return ("res://modeles/motos/%s.glb" if modele in Gabarits.MOTOS else DOSSIER) % modele
```

3. `vehicules_loin/figure_vehicule.gd`, dans `disponible()` et `installer()` : même choix, avec `res://modeles/motos/%s.res` au lieu de `CHEMIN`.

4. `traffic.gd`, dans `configurer()` : passer à `habiller()` le modèle de moto choisi au lieu de `Gabarits.modele(...)`. Une moto-taxi sur deux ou selon la fiche F2 : ajouter alors un champ « Modèle de moto » dans `reglages/vehicules.gd` (tenu par la PR 9).

5. `traffic_vehicle.gd` : pas de client sur `moto_route_125`, qui n'est pas une moto-taxi.

6. `reglages/modeles_vehicules.gd` : une ligne par moto, et `caractere()` lit alors le modèle affiché.

Pièce `bequille` : repliée par défaut ; `rotation.x = -1.15` la déploie pour une moto garée.

## Refaire les modèles

`tools/motos` utilise `cad.py` et `gltfx.py` de `tools/vehicules` (`pip install bpy scipy shapely pillow`).

```
python3 tools/motos/moto.py taxi      # puis route
cp /tmp/work/glb/moto_*_125.glb prototypes/ville_3d/modeles/motos/
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --headless --path prototypes/ville_3d --script $PWD/tools/motos/assembler_motos.gd
```

`capture_motos.gd` refait les captures.

## Licence

Modèles, toile et scripts générés par le projet Ville Vivante. Aucune photo ni ressource de tiers dans le dépôt. Les sources ont seulement été observées. L'incertitude juridique décrite dans `VEHICULES_CAMEROUN.md` vaut aussi pour les motos.
