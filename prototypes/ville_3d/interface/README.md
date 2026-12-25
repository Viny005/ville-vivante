# Interface de Ville Vivante

Interface en GDScript pour Godot 4.8, rendu Compatibility, base 1920 x 1080. Elle affiche ce que calculent les systèmes du jeu et leur transmet des demandes ; elle ne contient aucune règle.

**Reliée à la scène** par `monde_interface.gd`, qui étend `world.gd` et sert de script à `main.tscn`. L'ancien affichage est encore calculé, mais invisible.

| Écran | Dans le jeu | Dans la visionneuse seulement |
|---|---|---|
| Rue | lieu, heure, coupures, santé, objectif, repère, saluts, rencontres, sous-titres, réputation, population, police | conduite, héler un taxi |
| Téléphone | appel, messages, choix de mission | accueil, MoniSawa, Kongossa, taxi |
| Carte | position, prix et durée calculés d'Akwa à Bonapriso, faits du moment | « Y aller », repère |
| Carnet | missions en cours, à rappeler et terminées, situation, démarches, argent de poche | comptes détaillés, dettes, njangi |
| Gens | connaissances, lien, souvenirs, ce qu'on leur a dit, rejoindre quelqu'un dans la rue | appeler |
| Sac | objets portés, poids, poser, offrir | objets d'exemple |

Le jeu ne montre jamais les données d'exemple : elles sont dans `exemples.gd`, que seule la visionneuse charge.

## Lancer

```sh
godot --path prototypes/ville_3d                                        # le jeu : B carnet, M carte, Tab téléphone, F2 atelier
godot --path prototypes/ville_3d res://interface/demo.tscn              # la visionneuse : Page préc./suiv.
godot --path prototypes/ville_3d res://interface/demo.tscn -- --capture /tmp/ecrans
godot --headless --path prototypes/ville_3d --script interface/test_interface.gd
```

## Trois systèmes, trois lectures

| | Réputation | Population | Police |
|---|---|---|---|
| Signe | une règle tracée à la main, par quartier | oreille rouge, cercles autour du joueur | gyrophare bleu, zone en tirets |
| Sur la mini-carte | non | suit le joueur | reste là où il a été vu en dernier |
| À l'écran | seulement quand elle change | dès le niveau 1 | dès qu'un témoin appelle |

Le niveau se compte en points, sans dépendre de la couleur. Sous chaque alerte figurent le motif, ce qui la ferait redescendre et le temps à rester calme. La page « situation » du carnet liste les démarches, leur coût et leur durée. Un test part du niveau 5 sans argent et revient à 0. Noms, seuils et coûts viennent de `reglages/consequences.gd`, par `standings[i].etat()`, `quote()` et `resolve()`.

## Utiliser

```gdscript
ui.etat.definir({"heure":"11:42", "police":{"niveau":2, "motif":"Dégradation"}})
ui.ouvrir_telephone("messages")
ui.ouvrir("Carnet")
ui.demande.connect(func(action, valeur): pass)   # "demarche", "mediation"
if ui.traiter(event): return                     # dans _unhandled_input
```

Toutes les clés sont dans `etat.gd`. `commandes` liste les touches de menu réellement reliées : une commande absente n'est pas proposée. Les positions de carte sont en mètres depuis 9,70° E, 4,045° N, x vers l'est, y vers le sud. `ORIGINE_CARTE` place la rue d'essai sur la vraie carte ; cette rue est fictive.

## Refaire les images et la carte

```sh
godot --path prototypes/ville_3d --script interface/outils/capturer_jeu.gd -- --verify --q jeu --sortie /tmp/captures   # ou menu, f2
python3 prototypes/ville_3d/interface/outils/telecharger_carte.py /tmp/overture
python3 prototypes/ville_3d/interface/outils/generer_carte.py /tmp/overture
```

Importer le projet une fois avant de capturer (`godot --headless --editor --path prototypes/ville_3d --import --quit`). Dans `docs/visuels/interface/`, `jeu-*` et `atelier-*` sont des captures du prototype, situations déclenchées pour l'image ; `maquette-*` montre des écrans pas encore reliés au jeu ; `planche-*` est un document de conception.

## Manette

Les boutons de la rue se choisissent dans F2. Dans les menus ils sont fixes : bouton du bas pour valider, de droite pour revenir, LB et RB pour changer d'onglet, X et Y pour les actions de l'écran. Au téléphone, la croix choisit la réponse : gauche, haut, droite. L'affichage passe des touches aux boutons selon ce que le joueur utilise. Dans F2, LB et RB changent de page, la croix règle les nombres et Start enregistre ; les textes demandent un clavier.

## Règles de conception

- Pas de panneau : texte posé sur la rue avec une ombre douce, fond noir en option.
- Ni le téléphone ni les menus n'arrêtent le monde. Seul l'atelier F2 le suspend.
- Les menus sont des objets : ville en maquette, cahier d'écolier, sac vidé sur une natte.
- Les liens et la réputation se disent en mots. Francs CFA entiers, par `VV.montant()`.
- Couleurs et polices dans `style.gd`. Ojuju et Noto Sans couvrent ɓ, ɗ, ɛ, ɔ, ŋ et les tons.

## Limites

Performances non mesurées sur une carte graphique : essais en rendu logiciel. La maquette compte 134 991 bâtiments en une seule instance multiple, sans niveaux de détail. Les secousses de caméra et la langue des dialogues sont cachées en jeu, faute de système. L'argent affiché se limite à la récompense de mission, moins les démarches payées.

## Provenance et licences

| Élément | Source | Licence |
|---|---|---|
| `carte/` | Overture Maps 2026-12-16.0 : OpenStreetMap, Google Open Buildings, Microsoft ML Buildings, quelques tronçons TomTom | ODbL pour les données OSM : garder « © contributeurs OpenStreetMap » à l'écran, partager `carte.json` et `batiments.bin` sous ODbL |
| Hauteurs de bâtiments | Inventées par `outils/generer_carte.py` | sans objet |
| WaterBottle, Avocado, BarramundiFish, BoomBox | Khronos glTF Sample Assets, textures réduites à 1024 px | CC0 1.0, hors logos |
| Icônes | Phosphor 2.1.1 | MIT, texte dans `icones/` |
| Ojuju, Noto Sans, Mynerve | Google Fonts | SIL OFL 1.1, textes dans `polices/` |
| Natte, papier, reflets, téléphone, torche, clés, pièces, carnet, stylo, tickets | Créés pour le projet (`outils/generer_textures.py`, `composants/objets.gd`) | celle du projet |
| `decor/` (non versionné) | Recréé localement depuis `prototypes/akwa/preview/akwa.png` par `outils/generer_textures.py --decors` | **provenance à confirmer**. Référence provisoire de la visionneuse, jamais chargée par le jeu ; un test le vérifie |

L'étiquette du modèle WaterBottle porte un dessin de marque fictive : la remplacer avant diffusion. MoniSawa, Crédit Sawa et Kongossa (l'application) sont des noms inventés ; une recherche rapide n'a rien trouvé pour les deux premiers, sans vérification juridique.
