# T-170 — Peau moite, sueur, chaleur et pluie

Avis de Codex sur `d30c77e8d3a0b197569f1338563f37635711a671` (PR 42) — **accepté**. Aucun défaut bloquant relevé dans le périmètre de T-170. Le diff cumulé inclut T-160, à intégrer avant ce lot.

## Vérifications

- Dans `prototypes/ville_3d/world.gd` (386–398), l’heure et les nuages déterminent la chaleur. Après la mise à jour météo, chaque personnage reçoit la pluie. `player.gd` (409–411) utilise la vitesse horizontale et annule l’apport de pluie à l’abri. L’eau déjà accumulée sèche progressivement.
- Dans `personnage_realiste.gd` (116–128), le réglage multiplie la somme des trois contributions. Le passage à zéro force la mise à jour même sous le seuil de 0,01. Le schéma F2 « Sueur et peau mouillée » va de 0 à 2 par pas de 0,1, avec 1 par défaut.
- `apparence/matieres.gd` lie la texture des gouttes à la matière de peau existante. `apparence/peau.gdshader` traite le film et les perles dans le même fragment avec une valeur par instance. Aucune passe ni géométrie ajoutée pour cet effet. Le coût supplémentaire inclut une lecture de texture.
- Sur la [planche du lot](../../docs/visuels/personnages-vehicules/peau-moite.jpg), chaque ligne conserve le cadrage. Le reflet frontal augmente après la course. Le gros plan montre davantage de perles sous l’averse. Les deux modes de rendu sont représentés.

## Portée des essais

Simulation JavaScript indépendante des étapes de `test_realisme.gd` (265–285), au pas de 0,25 s. Moiteur obtenue de nuit 0,105, à chaud 0,300, après course 0,900, après 20 puis 200 s de marche 0,814 puis 0,300, sous la pluie 0,905, après 60 puis 260 s au sec 0,639 puis 0,109, réglage coupé 0. Ces valeurs respectent les assertions numériques.

Godot inaccessible ici. La simulation ne vérifie ni la liaison au moteur ni la persistance F2. La copie locale de la PR est tronquée. Avant fusion, ChatGPT doit vérifier le résultat de la suite complète pour ce SHA et confirmer à scène identique le compteur d’appels de dessin avec le réglage à 0 puis à 1.
