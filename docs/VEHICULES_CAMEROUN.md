# Véhicules fidèles à ceux qui roulent à Douala (T-200)

Règle de Merveil (27 décembre 2026) : s'inspirer des vrais véhicules sans les recopier exactement. Aucun logo, aucun nom de marque.

## Fait : le taxi

![Taxi, avant](visuels/vehicules-cameroun/taxi-akwa-avant.jpg)
![Taxi, arrière](visuels/vehicules-cameroun/taxi-akwa-arriere.jpg)

Captures réelles de Godot 4.8, mode Compatibility, exposition réduite à 0,45, caméra placée pour la photo.

- Voiture à hayon incliné des années 1990, forme vue sur plusieurs photos de taxis au Cameroun : pare-chocs noirs, étoiles blanches, pastille ronde numérotée, jantes en tôle, baguettes fines, petite enseigne.
- Plaques orange à caractères noirs pour tous les véhicules (`FOND_PLAQUE` et `plaque_caracteres.png`). Texte « VV » toujours fictif.
- 212 600 triangles de près, contre environ 250 000 selon `PERSONNAGES_ET_VEHICULES.md` ; 57 004 en version éloignée, en une pièce.
- Mêmes noms de pièces : dégâts, vitres, portes, feux et conducteur gardés.

Contrôles lancés : `test_traffic`, `test_incidents`, `test_vehicules_loin` (167 contrôles), `test_realisme`, sans échec. **Suite complète non lancée, fluidité non mesurée.**

## Refaire le modèle

Depuis `tools/vehicules` (`pip install bpy scipy shapely pillow`, dossiers `/tmp/work/tex` et `/tmp/work/glb` créés) :

```
python3 voiture.py taxi
python3 alleger.py /tmp/work/glb/taxi.glb ../../prototypes/ville_3d/modeles/vehicules/taxi.glb
```

Puis réimporter le projet et lancer `vehicules_loin/assembler.gd -- taxi`. `capture_taxi.gd` refait les captures.
`voiture.py`, `cad.py`, `gltfx.py` et `alleger.py` partent de copies de `tools/modeles`.

## Sources observées, jamais copiées dans le dépôt

- Photos de Wikimedia Commons, catégories « Taxis in Cameroon », « Motorcycles in Cameroon », « Transport in Douala ».
- Annonces CoinAfrique et Bazarafrique. Voitures fréquentes : Corolla (plusieurs générations), Yaris, Yaris Verso, Corolla Verso, Avensis, RAV4, Vitz ; plus chères : Prado, Land Cruiser, Highlander. Motos : Nanfang, Haojue, TVS, Senke, Sanili, Lifan, Bajaj Boxer.
- « 5T » et « Family », cités à la voix par Merveil, n'ont pas été retrouvés dans ces annonces.
- Modèles 3D libres : `kayquer/rally-cars-low-poly-3d-models` (89 voitures, CC0) écarté, style de console 64 bits trop simple.

## Droit : ce qui reste incertain

Dans l'affaire Ferrari contre Take-Two (GTA 4), la justice française n'a pas retenu la contrefaçon, car la voiture du jeu avait une physionomie propre. La Cour de cassation (8 avril 2014) a en revanche censuré le rejet des demandes de concurrence déloyale, d'après le résumé public du Monde du Droit. Une ressemblance trop forte reste donc un risque, même sans logo. Aucun juriste n'a relu ce point.

## Reste à faire

1. Taxi : bords un peu irréguliers au-dessus des roues et au bas du hayon ; carrosserie trop propre au soleil ; ouverture du hayon à regarder ; alléger encore.
2. Attendre la fusion de la PR 48 (squash), intégrer `developpement/regles-missions` par un merge, lancer la suite complète, ouvrir la PR.
3. Lots suivants : petite voiture, berline, monospace, motos 125, minibus, 4x4, voitures de luxe plus rares.
4. Demande de Merveil : vitesse, bruit de moteur, stabilité, forme et solidité propres à chaque modèle, réglables dans F2. `gabarits.gd` et `reglages/vehicules.gd` ne sont pas réservés à cette tâche : à voir avec le fil des agents. Moteurs : fil des sons.

**Prochaine étape** : corriger le point 1, puis dessiner la petite voiture en ajoutant une variante à `voiture.py`.
