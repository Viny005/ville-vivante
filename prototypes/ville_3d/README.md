# Akwa en 3D

Essai technique original du monde ouvert Ville Vivante, réalisé avec Godot 4.8 (rendu Forward+ ; Compatibility pour le web). Il teste les décisions de gameplay du 25 décembre. La carte et l'histoire complète restent à construire.

## Lancer

Depuis la racine du dépôt avec Godot 4 installé :

```sh
godot --headless --editor --path prototypes/ville_3d --import --quit
godot --path prototypes/ville_3d
```

- **ZQSD / WASD ou flèches** : marcher ; **Maj** : courir.
- **Souris** ou **IJKL** : faire tourner la caméra ; **Échap** : libérer ou capturer le pointeur.
- **Tab** : sortir/ranger le téléphone. Le monde continue de tourner.
- **E** : accepter l'appel de Béa lorsque le téléphone est ouvert ou examiner un repère proche.
- **R** : remettre l'appel à plus tard ou ranger le téléphone.
- **1 / 2** : choisir une solution depuis le téléphone.
- **G** : saluer un passant proche ou tenter de rejoindre une conversation. Les réactions ne bloquent pas le déplacement.
- **C** : passer au protagoniste suivant. La mission reste liée au personnage qui l'a acceptée.
- **H / N** : répondre à une rencontre spontanée ou décliner ; ignorer en poursuivant son chemin.
- **B** : carnet (missions, situation et démarches, comptes). **M** : carte et prix des trajets. **A / E** : onglet voisin, **Échap** : retour à la rue. Le monde continue pendant ce temps.
- **Manette** : stick gauche pour marcher, droit pour la caméra, RT pour courir, A pour agir, X pour saluer, Y pour le téléphone, Start pour la carte, Select pour le carnet. Réglable dans F2.
- **F2** : atelier de configuration local, quinze pages avec recherche.

L'appel peut rester en attente pendant toute l'exploration. Pour « Je suis devant. », le joueur traverse la rue jusqu'à la tour vitrée, trouve le portail puis choisit entre transmettre un repère photographique ou corriger les tickets au commerce. Le jeu reste contrôlable pendant ces décisions. Les trois personnages Maya, Idriss et Nadia et leurs rôles sont des propositions fictives, non canoniques.

Le décor d'un axe de 180 m est construit à partir de géométrie et textures originales (asphalte, enduit, béton et feuillage), avec façades, vitrages, silhouettes humaines articulées et végétation. C'est une adaptation fictive inspirée d'Akwa, non géolocalisée. Dix passants autonomes, dont deux groupes de conversation, saluent, discutent, continuent leur trajet ou réagissent à l'approche du joueur. Selon le contexte, un salut peut recevoir une réponse, une invitation, un refus ou rester sans réponse. Un modèle de conditions urbaines différencie trois secteurs, la demande de trafic et les interruptions temporaires d'eau et d'électricité. L'interface affiche les événements de test ; ils ne sont pas la reproduction d'événements réels.

L’horloge avance à raison d’une journée virtuelle par heure de jeu actif (hors pause). La circulation autonome sur deux voies utilise six véhicules génériques profilés, dont deux taxis, avec plaques de jeu uniques, roues animées, feux de freinage et arrêt devant les piétons. Les extrémités de l’îlot sont encore fermées ; les voitures sont réintroduites à distance du joueur. Conduite et appels de taxi, intérieurs, horaires complets des activités et richesse de la population restent à construire. Les personnages et véhicules détaillés remplacent les silhouettes simples à moins de 40 m. La sauvegarde Python existe séparément ; l'intégration de la sauvegarde persistante dans cette scène reste à faire. Les ressources tierces libres de l'interface (polices, icônes, carte, objets) et leurs licences sont listées dans [interface/README.md](interface/README.md).

## Contrôles automatisés

```sh
godot --headless --path prototypes/ville_3d --script verify.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_pedestrians.gd
godot --headless --path prototypes/ville_3d --script test_city_conditions.gd
godot --headless --path prototypes/ville_3d --script test_traffic.gd
godot --headless --path prototypes/ville_3d --script test_incidents.gd
godot --headless --path prototypes/ville_3d --script test_encounters.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_config.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_weather.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_rendu.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_architecture.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_realisme.gd -- --verify
godot --headless --path prototypes/ville_3d --script residents/test_residents.gd -- --verify
godot --headless --path prototypes/ville_3d --script residents/test_tarifs.gd
godot --headless --path prototypes/ville_3d --script test_atelier.gd -- --verify
godot --headless --path prototypes/ville_3d --script test_atelier_missions.gd -- --verify
godot --headless --path prototypes/ville_3d --script interface/test_interface.gd
```

Le test lance la scène et la physique réelles, simule les commandes de déplacement et de téléphone, vérifie les changements de protagoniste, les collisions et les deux solutions sans second paiement. Les trajets jusqu'aux repères sont positionnés directement dans le test pour accélérer la vérification des interactions. Le rendu graphique interactif, les performances et le confort de la caméra en jeu doivent encore être examinés sur une machine disposant d'un affichage.

Pour obtenir la géométrie de la scène sous forme de données pour un rendu hors moteur :

```sh
godot --headless --path prototypes/ville_3d --script export_preview.gd -- --verify --export-geometry /tmp/ville-scene.json
blender -b --python prototypes/ville_3d/render_preview.py -- /tmp/ville-scene.json /tmp/ville-rendus
```

Les rendus utilisent la géométrie effective, les maillages et les textures de la scène Godot, avec un éclairage et une caméra Blender. Les textures peuvent être régénérées avec Python, NumPy et Pillow via `textures/generate.py`. Ils ne constituent pas des captures du jeu en exécution.

La documentation de recherche est disponible dans [la veille de Douala](../../docs/VEILLE_DOUALA.md) et les activités prévues dans [la conception de la vie urbaine](../../docs/VIE_URBAINE.md).

[Vue à hauteur du joueur](../../docs/visuels/akwa-3d-rue-amelioree.jpg) · [Vue générale de l'îlot](../../docs/visuels/akwa-3d-ilot-ameliore.jpg).

### Contrôle circulation (25 décembre 2026)

Le banc de tests vérifie le mouvement, les voies, les distances d'arrêt, la file, la reprise, les feux, les identifiants fictifs, le recyclage borné et un ralentissement lors d'un événement urbain. Le test d'intégration vérifie également que la circulation tourne pendant le déplacement et que l'horloge respecte 1 h active = 1 jour virtuel. Résultats locaux sur Godot 4.8 : 47 tests Python, 17 JS et 86 contrôles Godot (28 intégration, 25 passants, 11 conditions, 22 circulation), sans échec ni erreur moteur. Les textures régénérées sont identiques aux blobs GitHub. Le trafic reste une démonstration de rue à deux voies, sans conduite joueur, sans carrefour piloté ni simulation d'accident. Les carrosseries génériques ne sont pas photoréalistes ; le rendu hors moteur ne représente pas les performances en jeu.

### Incidents, carrosserie et mobilité

Les collisions imprévues de voitures appliquent désormais des dégâts fictifs localisés aux maillages de carrosserie. Les phares, la vitesse et les états de mobilité des adultes peuvent être affectés. Une réparation restaure le modèle original ; un soin fictif restaure la mobilité. Ces systèmes restent des prototypes : le collider original ne se déforme pas, aucune animation ragdoll ni conduite du joueur n'est livrée et les méthodes d'état ne sont pas encore reliées à une sauvegarde du monde. Le freinage anticipé devant les passants reste actif. Voir [physique et réalisme](../../docs/PHYSIQUE_ET_REALISME.md) pour les sources libres de recherche, les critères et les limites.


### Rencontres contextuelles et atelier (25 décembre 2026)

Sept rencontres facultatives utilisent des passants existants, selon le secteur, l'heure, le jour et le contexte. Un intervalle, des délais et une probabilité évitent de solliciter constamment le joueur ; une scène unique ne se répète pas si ignorée. L'éclairage jour/nuit élémentaire et les coupures de courant influencent les lampadaires. Les rencontres ne modifient pas encore les missions, l'économie ou la mémoire durable de la partie.

L'atelier F2 permet de modifier les noms des trois protagonistes, le rythme du temps, les conditions, fréquences et dialogues des rencontres, puis d'enregistrer un profil local validé. Ce n'est pas encore un éditeur intégral du monde. Les noms visibles ne sont pas les identifiants des missions. Voir [configuration et événements](../../docs/CONFIGURATION_ET_EVENEMENTS.md) pour les règles et limites.


### Météo et matériaux (25 décembre 2026)

Le temps automatique génère des périodes pluvieuses et sèches, avec transitions et séchage. Le soleil, le ciel, le brouillard, l'humidité de la route, les flaques et la pluie sont réglés par la même simulation ; la circulation ralentit. Le visuel des gouttes et flaques peut être désactivé sans désactiver la météo. Les réglages F2 (format v2, migration depuis v1) permettent aussi de forcer les modes pour comparer les effets. Voir [météo et éclairage](../../docs/METEO_ET_ECLAIRAGE.md) pour les commandes d'export, résultats et limites.

## Rendu réaliste

Matières, lumière, ciel, eau et réglages graphiques : [docs/RENDU_REALISTE.md](../../docs/RENDU_REALISTE.md). Contrôle : `godot --headless --path prototypes/ville_3d --script test_rendu.gd -- --verify`.

### Habitants

Six cents habitants fictifs ont un foyer, un métier, des horaires, des proches et des souvenirs. Quatorze au plus apparaissent dans la rue, selon l'heure, le jour et les coupures. Bousculer quelqu'un en courant le fait réagir ; **G** permet de s'excuser avant que l'incident ne soit signalé. Saluer un vendeur ou un moto-taxi donne son prix du moment. Leurs corps reprennent les modèles détaillés ; seules les poses « téléphone » et « discuter » ont une animation. Voir [le guide d'intégration](../../docs/HABITANTS.md) et [les prix et leurs sources](../../docs/TARIFS_ET_NEGOCIATION.md).
