# Motos 125 de Douala (T-219)

Deux motos de conception propre, inspirées de ce qui roule à Douala, sans copie, logo ni marque. Règle de Merveil du 27 décembre 2026.

![Circulation du jeu](visuels/motos-douala/rue-circulation.jpg)

La première image est la circulation telle qu'elle roule, sans rien placer. Pour les autres, une moto a été posée devant l'appareil.

![Moto-taxi occupée](visuels/motos-douala/moto-taxi-avant.jpg)
![Moto-taxi, arrière](visuels/motos-douala/moto-taxi-arriere.jpg)
![Moto-taxi garée](visuels/motos-douala/moto-taxi-garee.jpg)
![Moto de route](visuels/motos-douala/moto-route-avant.jpg)
![Moto de route, arrière](visuels/motos-douala/moto-route-arriere.jpg)
![Version éloignée](visuels/motos-douala/moto-taxi-loin.jpg)

Captures réelles de Godot 4.8, mode Compatibility, exposition 0,45. Les personnes sont celles déjà présentes ; les conducteurs habillés viendront avec T-216.

| Modèle | De près | De loin |
|---|---|---|
| `moto_taxi_125` | 83 906 triangles, 68 pièces | 10 964 triangles au plus, une pièce |
| `moto_route_125` | 72 026 triangles, 64 pièces | 8 931 triangles au plus, une pièce |

## Équipements de la moto-taxi

| Équipement | Source |
|---|---|
| Parasol long sur quatre montants, au-dessus du conducteur et des clients | Photos de Wikimedia Commons ; article « La saison des motos-parasols », camer.be (1,56 m ou 2 m, 8 000 à 9 000 FCFA) |
| Pare-jambes chromé large, garde-boue chromés, phare rond, longue selle plate, jantes à rayons, bavette avant | Photos de Wikimedia Commons, catégorie « Motorcycles in Cameroon » |
| Porte-bagages chargé derrière la selle | Mêmes photos ; camer.be décrit des caisses de sonorisation posées dessus |

Fixation du parasol, couleurs de la toile et arceaux arrière : choix de dessin, à confirmer par des habitants. Les gilets numérotés par arrondissement (camer.be : bleu foncé, marron, jaune, rouge, vert pour Douala 1er à 5e) relèvent des tenues, T-216.

La moto de route se distingue par ses jantes à bâtons, son frein à disque, son petit carénage à deux optiques, sa selle à deux étages et son silencieux relevé.

## Dans la circulation

Les deux motos remplacent l'ancienne dans la rue, où le genre reste `moto_taxi` : chutes, sons et pose du conducteur en dépendent. L'ancienne moto ne sert plus que dans la galerie, dont la liste est tenue par la PR 38.

Dans F2, page « Caractère des modèles » :

- « Motos particulières » : part des motos sans client ni parasol, 25 % au départ, soit une moto sur quatre. **La flotte de départ ne compte que deux motos : ce sont donc deux motos-taxis.** La moto de route apparaît dès qu'on ajoute des motos ou qu'on augmente cette part. La flotte de départ est tenue par la PR 9.
- Vitesse, accélération, freinage, stabilité et solidité propres à chaque moto. Ces écarts sont des choix de jeu, pas des mesures.

## Poids d'une rue chargée

Mesures de T-219, avant l'allègement de T-222 décrit dans `ALLEGEMENT_VEHICULES.md`.

Même rue, 17 véhicules dont 8 motos aux mêmes places, 1280 × 720, avant (`bfedfbf`) et après :

| Vue | Appels de dessin de l'image | Triangles de l'image |
|---|---|---|
| le long du trottoir | 2 889 → 2 912 (+1 %) | 2 505 000 → 2 655 000 (+6 %) |
| en travers de la rue | 970 → 1 037 (+7 %) | 883 000 → 959 000 (+9 %) |

La version éloignée a été allégée de près de 30 % : crampons, vis et piqûres trop petits à 13 m ne sont plus gardés. Elle reste au-dessus de l'ancienne moto (15 652 triangles) à cause du parasol et des équipements, et pèse environ le tiers d'une voiture éloignée. Les images par seconde ne sont pas mesurées, faute de carte graphique.

![Rue chargée](visuels/motos-douala/rue-chargee.jpg)
![Moto de route et motos-taxis](visuels/motos-douala/rue-deux-motos.jpg)

Mise en place pour la mesure : huit motos, au lieu de deux dans la flotte de départ.

## Contrôles

`godot --headless --path prototypes/ville_3d --script test_motos.gd` : 85 contrôles, lancés aussi par `scripts/verifier-ville.sh`. Pièces, taille, mains sur les poignées, têtes sous le parasol, peinture, plaque, feux, roues, version éloignée, partage entre les deux motos et client seulement sur les motos-taxis.

## Limites

- La boîte de collision ne tient pas compte du parasol.
- Pièce `bequille` : repliée par défaut ; `rotation.x = -1.15` la déploie pour une moto garée. Aucune moto garée n'est encore placée dans la rue.

## Refaire les modèles

`tools/motos` utilise `cad.py` et `gltfx.py` de `tools/vehicules` (`pip install bpy scipy shapely pillow`).

```
python3 tools/motos/moto.py taxi      # puis route
cp /tmp/work/glb/moto_*_125.glb prototypes/ville_3d/modeles/motos/
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --headless --path prototypes/ville_3d --script res://vehicules_loin/assembler.gd -- moto_taxi_125 moto_route_125
```

`capture_motos.gd` refait les portraits, `capture_rue.gd` la circulation.

## Licence

Modèles, toile et scripts générés par le projet Ville Vivante. Aucune photo ni ressource de tiers dans le dépôt. Les sources ont seulement été observées. L'incertitude juridique décrite dans `VEHICULES_CAMEROUN.md` vaut aussi pour les motos.
