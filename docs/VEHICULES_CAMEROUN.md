# Véhicules fidèles à ceux qui roulent à Douala (T-200)

Règle de Merveil (27 décembre 2026) : s'inspirer des vrais véhicules sans les recopier exactement. Aucun logo, aucun nom de marque.

## Fait : le taxi

![Taxi, avant](visuels/vehicules-cameroun/taxi-akwa-avant.jpg)
![Taxi, arrière](visuels/vehicules-cameroun/taxi-akwa-arriere.jpg)
![Taxi, hayon ouvert](visuels/vehicules-cameroun/taxi-akwa-hayon.jpg)

Captures réelles de Godot 4.8, mode Compatibility, exposition réduite à 0,45, caméra placée pour la photo.

- Voiture à hayon incliné des années 1990, forme vue sur plusieurs photos de taxis au Cameroun : pare-chocs noirs, étoiles blanches, pastille ronde numérotée, jantes en tôle, baguettes fines, petite enseigne.
- Plaques orange à caractères noirs pour tous les véhicules (`FOND_PLAQUE` et `plaque_caracteres.png`). Texte « VV » toujours fictif.
- 181 058 triangles de près au lieu de 253 184 (28 % de moins), en 121 pièces au lieu de 117 ; 57 276 en version éloignée, en une pièce.
- Mêmes noms de pièces : dégâts, vitres, portes, feux et conducteur gardés.

Contrôles : tous ceux de `scripts/verifier-ville.sh`, lancés un par un, sans échec. **Fluidité non mesurée**, faute de carte graphique.

## Fait : la petite voiture de ville

![Petite voiture, avant](visuels/vehicules-cameroun/citadine-akwa-avant.jpg)
![Petite voiture, arrière](visuels/vehicules-cameroun/citadine-akwa-arriere.jpg)

Même façon de photographier ; la voiture est posée dans la rue pour l'image.

- Genre `citadine` dans `gabarits.gd` : environ 3,5 m, cinq portes, hayon droit, peinture au choix. 194 842 triangles de près, 55 442 en version éloignée.
- Elle apparaît dans F2, « Véhicules et circulation », champ « Genre de véhicule ». **Elle ne roule pas encore d'elle-même** : la flotte de départ est dans `reglages/vehicules.gd`, tenu par la PR 9.
- Pas encore de bruit de moteur (demandé au fil des sons), ni de place dans la galerie.
- Contrôles concernés réussis (dix scripts, dont `test_vehicules_loin` et `test_realisme`).

À ajouter dans `VEHICULES` de `reglages_visuels.gd` après la fusion de la PR 38 : `"citadine":"Petite voiture de ville",`

## Fait : le monospace familial

![Monospace, avant](visuels/vehicules-cameroun/monospace-akwa-avant.jpg)
![Monospace, arrière](visuels/vehicules-cameroun/monospace-akwa-arriere.jpg)
![Monospace, hayon ouvert](visuels/vehicules-cameroun/monospace-akwa-hayon.jpg)

- Genre `monospace` dans `gabarits.gd` : environ 4,25 m, pare-brise couché, longue vitre arrière, feux hauts, barres de toit. Silhouette de la même famille que les petits monospaces japonais vus dans les annonces, dessin original.
- 205 185 triangles de près en 109 pièces, 65 479 en version éloignée, en une pièce.
- Même situation que la petite voiture : dans F2, pas encore dans la flotte de départ ni dans la galerie. Deux rangées de sièges seulement.
- Tous les contrôles de `scripts/verifier-ville.sh` sur `ville_3d`, Akwa et les outils réussis, avec les trois modèles en place. Banc de rendu, non modifié, pas relancé.

À ajouter dans `VEHICULES` après la fusion de la PR 38 : `"monospace":"Monospace familial",`

## Refaire un modèle

Depuis `tools/vehicules` (`pip install bpy scipy shapely pillow`, dossiers `/tmp/work/tex` et `/tmp/work/glb` créés) :

```
python3 voiture.py taxi
python3 alleger.py /tmp/work/glb/taxi.glb ../../prototypes/ville_3d/modeles/vehicules/taxi.glb
```

Pour la petite voiture et le monospace : `voiture.py citadine` ou `monospace`, puis `alleger.py ... --teintable`. Le `.import` d'un nouveau modèle doit reprendre `embedded_image_handling=2` et `texture_map_mode=0`.

Puis réimporter le projet et lancer `vehicules_loin/assembler.gd -- taxi` (ou `citadine`, `monospace`). `capture.gd` refait les captures.
`voiture.py`, `cad.py`, `gltfx.py` et `alleger.py` partent de copies de `tools/modeles`.

## Sources observées, jamais copiées dans le dépôt

- Photos de Wikimedia Commons, catégories « Taxis in Cameroon », « Motorcycles in Cameroon », « Transport in Douala ».
- Annonces CoinAfrique et Bazarafrique. Voitures fréquentes : Corolla (plusieurs générations), Yaris, Yaris Verso, Corolla Verso, Avensis, RAV4, Vitz ; plus chères : Prado, Land Cruiser, Highlander. Motos : Nanfang, Haojue, TVS, Senke, Sanili, Lifan, Bajaj Boxer.
- « 5T » et « Family », cités à la voix par Merveil, n'ont pas été retrouvés dans ces annonces.
- Modèles 3D libres : `kayquer/rally-cars-low-poly-3d-models` (89 voitures, CC0) écarté, style de console 64 bits trop simple.

## Droit : ce qui reste incertain

Dans l'affaire Ferrari contre Take-Two (GTA 4), la justice française n'a pas retenu la contrefaçon, car la voiture du jeu avait une physionomie propre. La Cour de cassation (8 avril 2014) a en revanche censuré le rejet des demandes de concurrence déloyale, d'après le résumé public du Monde du Droit. Une ressemblance trop forte reste donc un risque, même sans logo. Aucun juriste n'a relu ce point.

## Reste à faire

1. Taxi : la rouille et les éraflures se voient peu en plein soleil.
2. Attendre la fusion de la PR 48 (squash), intégrer `developpement/regles-missions` par un merge, relancer la suite, ouvrir la PR.
3. Mettre la petite voiture et le monospace dans la flotte de départ après la PR 9. Lots suivants : berline, motos 125, minibus, 4x4, voitures de luxe plus rares.
4. Demande de Merveil : vitesse, bruit de moteur, stabilité, forme et solidité propres à chaque modèle, réglables dans F2. Réglages à mettre dans `reglages/modeles_vehicules.gd`, car `reglages/vehicules.gd` est tenu par la PR 9. Moteurs : fil des sons.

**Prochaine étape** : les caractéristiques propres à chaque genre (point 4).
