# Ville Vivante — Cahier des charges du jeu complet

**État : proposition de conception à valider · 24 décembre 2026.** Ce document définit une seule cible de livraison complète, pas une série de versions réduites. Les lots techniques sont des dépendances internes de réalisation. Aucun code ni test d'exécution n'existe encore. Les chiffres ci-dessous sont des objectifs proposés, à valider et à mesurer, pas des résultats acquis.

## 1. Vision et principes non négociables

Ville Vivante est un jeu 3D solo en monde ouvert, à la troisième personne, situé dans une Douala contemporaine reconnaissable. Le joueur suit une histoire originale avec un début, un développement, un dénouement et un épilogue jouable, mais peut à tout moment suspendre l'histoire pour vivre, explorer et rencontrer des gens. Le plaisir vient de la liberté, de la surprise et du sentiment d'appartenir à cette ville, pas de l'obligation de gagner des points ou de faire des tâches répétitives.

- **Réel avant fiction** : étudier les lieux, les déplacements, les gestes, les commerces et les rythmes de vie à partir de sources locales. Recréer les situations de manière originale, sans reproduire les vidéos, personnages réels identifiables, œuvres ou assets d'autres jeux.
- **Immersion** : cadrage à hauteur de rue, caméra troisième personne souple, échelles plausibles, matériaux ordinaires, mouvements crédibles, rues tantôt calmes tantôt denses. Éviter les compositions de carte postale, l'éclairage artificiellement cinématique et les clichés.
- **Liberté avec conséquences** : missions principales et secondaires accessibles dans un journal; exploration et activités autonomes; décisions visibles dans les relations, ressources et lieux. Pas de compte à rebours global imposé.
- **Livraison complète** : toutes les fonctionnalités annoncées comme obligatoires doivent fonctionner ensemble; un système incomplet n'est jamais compté comme terminé.
- **Soutenabilité** : pas de service payant ni d'abonnement nécessaire pour jouer en solo; pas de dépense sans autorisation, pas d'infrastructure superflue.

## 2. Cible fonctionnelle et limites proposées

Cible réaliste à confirmer avant production : une zone urbaine continue d'environ 1,5 km² à échelle adaptée au jeu, articulée en cinq secteurs inspirés d'Akwa, Bonanjo, Deïdo, New Bell/Marché Central et Bonapriso. Les distances sont compressées, la géographie et la toponymie doivent rester plausibles; les intérieurs sont sélectionnés (12 minimum), non généralisés à tous les immeubles. Trois familles de mobilité (marche/course, voiture, moto), taxis utilisables comme passager. Au moins 12 missions principales réparties en 4 actes, 24 secondaires singulières, 6 activités rejouables, 20 personnages nommés, 3 issues narratives distinctes et un épilogue continuant la vie libre. Objectif de 3 à 5 heures de campagne principale sur un premier parcours, à vérifier avec les joueurs; la liberté et la densité priment sur les kilomètres et les nombres.

Hors périmètre proposé : multijoueur, carte intégrale 1:1, toutes les façades visitables, monde en ligne permanent, génération de dialogues par un service IA, boutiques d'achats réels, contenu destructible systématique. Une extension future est possible sans rendre ces fonctions nécessaires à la livraison initiale complète. La simulation n'exige pas un arsenal ou un système de criminalité emprunté à d'autres jeux.

## 3. Proposition d'histoire originale — « Les promesses de la ville » (à valider)

Le personnage revient à Douala avec un objectif simple : trouver sa place et construire son avenir. Plusieurs proches veulent transformer une cour et ses locaux sous-utilisés en lieu utile à la ville : ateliers, petites entreprises, événements et rencontres. Ce lieu est fictif. Le joueur n'est ni obligé de devenir chauffeur, ni d'exercer une profession unique. Il rencontre ceux qui y voient des futurs différents, de l'emploi à la culture en passant par les obligations familiales. Une décision sur l'avenir du lieu cristallise les engagements et les amitiés qui se seront tissés, et reflète ce que le joueur a construit dans la ville. Il n'y a pas de victoire unique imposée : le joueur choisit sa trajectoire.

| Acte | Trois missions structurantes (titres de travail) | Conséquence jouable |
|---|---|---|
| I · Reprendre pied | Le retour / Un premier rendez-vous / La cour ouverte | logement, contacts, repères, accès aux activités libres |
| II · Les possibilités | Des idées qui circulent / Deux promesses / Les portes ouvertes | explorer marchés, bureaux, commerces et lieux de rencontre; alliances différentes |
| III · Les choix | Journée de pluie / Une offre inattendue / Paroles et actes | prioriser des engagements; résoudre les difficultés par plusieurs routes |
| IV · Construire demain | Le rendez-vous de la ville / Faire un choix / Un nouveau matin | dénouement selon les relations et engagements; au moins 3 issues, puis vie libre |

Le scénario est une proposition à approuver, pas un fait sur Douala. Les personnages sont des créations composites et fictives. Les missions ne demandent pas toutes de transporter un objet : observation, discussion, organisation, négociation, recherche, conduite, mini-jeux et exploration. Chaque objectif doit comporter une raison narrative, un feedback et une conséquence. Pour les choix importants : deux options viables minimum, conséquences lisibles sans moralisation, possibilité de reprendre une mission interrompue sans blocage. Les chapitres ne ferment pas définitivement la ville; les missions secondaires peuvent être replanifiées lorsqu'un PNJ est indisponible.

## 4. Monde et missions

| Secteur candidat | Fonction urbaine de référence | Intention de design (fiction originale) |
|---|---|---|
| Akwa | commerces et services | flux piétons, rendez-vous, boutiques, petites entreprises, contrastes dimanche/semaine |
| Bonanjo | centre administratif et affaires, proximité du Wouri | places ouvertes, bâtiments modernes et anciens, parcours professionnels |
| Deïdo | carrefour et vie de quartier | sociabilité, transports, activités collectives et itinéraires alternatifs |
| New Bell / Marché Central | pôle marchand | achat, dialogue, travail, négociation non obligatoire, flux variables |
| Bonapriso | mixité résidentielle et commerciale à documenter | logement, cafés, loisirs, relations et fins de journée |

Les limites exactes, l'ordre topologique et l'emplacement des repères sont à vérifier avec des données cartographiques autorisées et des habitants; ce tableau n'est pas une carte finale. Pas de copie automatique d'images Google Maps ni d'immeubles privés depuis des photos sans droit. OpenStreetMap peut fournir la base géographique sous ODbL, avec attribution et séparation de la base dérivée; vérifier les obligations avant diffusion. Tous les bâtiments d'histoire, enseignes et personnages inventés sont explicitement fictifs.

Exemples originaux de secondaires : trouver un fournisseur alternatif avant qu'une boutique ouvre; accompagner un proche au premier entretien; jouer un match de quartier; organiser un repas avec un budget de jeu; résoudre un malentendu entre deux personnes; aider un atelier à préparer une exposition; rendre visite à un voisin le dimanche; tester deux trajets vers un événement; retrouver un objet égaré via des indices publics dans le jeu; aménager son logement. Les 24 missions auront des fiches avant implémentation (ID, lieu, déclencheur, étapes, options, échec/reprise, récompense, effets, dialogue, tests). Les 6 activités récurrentes proposées : conduite libre, sport, achats/cuisine simplifiée, personnalisation, petits travaux rémunérés, exploration photographique fictive. Aucune activité récurrente ne doit être nécessaire pour finir l'histoire.

## 5. Exigences vérifiables

| ID | Système obligatoire | Critère d'acceptation |
|---|---|---|
| VV-01 | Déplacements et caméra | marcher, courir, tourner, franchir un petit obstacle et monter des escaliers; caméra évite les obstacles, ne traverse pas les murs, réglable et réactive |
| VV-02 | Monde continu | parcourir les cinq secteurs sans rupture entre rues; chargement anticipé et état persistant; aucun trou de décor ou collision sur les parcours testés |
| VV-03 | Mobilité | entrer/sortir d'une voiture ou moto autorisée, accélérer, freiner, diriger; effectuer un trajet en taxi avec coût et arrivée corrects; récupération après blocage |
| VV-04 | PNJ et circulation | cycles horaires et destinations, interactions contextuelles, véhicules et piétons évitent les collisions autant que possible; simulation simplifiée hors champ; test 30 min sans accumulation incontrôlée |
| VV-05 | Horaires et météo | cycle jour/nuit accéléré configurable, jour de semaine, pluie et éclaircies; commerces et flux réagissent; météo n'empêche pas de reprendre une mission |
| VV-06 | Interactions | parler, utiliser objets prévus, entrer/sortir des lieux interactifs; indication claire à proximité et retour d'action |
| VV-07 | Histoire | nouvelle partie jusqu'à chacune des 3 issues sans commande de debug; au moins 12 missions principales; épilogue et exploration après la fin |
| VV-08 | Missions annexes | 24 missions distinctes et 6 activités accessibles selon conditions explicites; accepter, suspendre, reprendre et terminer; récompense non duplicable |
| VV-09 | Relations et économie | contacts, réputation relative, emploi/activités, budget en FCFA, achats, inventaire et logement; transactions indivisibles, pas de solde négatif involontaire ni blocage par manque d'argent |
| VV-10 | Carte et journal | position, destinations, itinéraires indicatifs, objectifs suivis et état des missions; joueur peut masquer les indications |
| VV-11 | Sauvegarde | sauvegarde locale atomique et autosave aux transitions sûres; 3 slots, copie précédente de secours; restaurer monde, PNJ importants, inventaire, heure, position sûre, missions et fins après redémarrage |
| VV-12 | Réglages/accessibilité | clavier AZERTY/QWERTY remappable, manette à tester, souris configurable, sous-titres, taille de texte, contraste lisible, volume séparé, réduction des secousses caméra; pause hors cinématiques |
| VV-13 | Identité sonore et visuelle | assets originaux/licenciés, ambiance spatialisée originale (circulation/pluie/vie de rue), sans musique ou enregistrements protégés copiés; contrôle visuel par parcours matin/soir/pluie |
| VV-14 | Robustesse | refus clair d'un contenu ou état invalide, récupération d'une sauvegarde corrompue, pas de plantage sur le parcours de campagne, erreurs journalisées localement sans données sensibles |
| VV-15 | Livraison et entretien | build reproductible, installation/lancement documentés, test sur machine indépendante, notes de sortie, procédure de mise à jour et de retour arrière |

## 6. Architecture proposée — décision critique D-01

Recommandation : Godot 4.x stable + GDScript typé, Blender pour les assets originaux, formats glTF 2.0 et textures PBR. Choisir et épingler précisément les versions après validation et test de l'environnement. Godot est adapté au projet modulaire et accessible sans licence moteur payante; ses trois rendus permettent des compromis. **Jeu natif Windows PC comme cible principale**, hors connexion. Un export Web de la même base de jeu est désirable pour les revues sur navigateur, mais le rendu Compatibility/WebGL et les mémoires des navigateurs peuvent imposer des réductions de qualité; ne pas promettre un rendu équivalent. Android/iOS natifs sont une décision de portée, pas un support garanti. Si le navigateur est la cible finale impérative, reconsidérer les budgets graphiques et tester très tôt plutôt que migrer en fin de projet. Unreal Engine serait une autre option si la priorité absolue était le rendu PC haut de gamme (World Partition), avec une chaîne matérielle/production plus lourde. Pas de changement de moteur après le test de faisabilité sans justification et accord.

Architecture **modulaire en un seul jeu**, orientée données, scènes autonomes, dépendances injectées, contrats/événements typés, aucune dépendance circulaire. Le cœur de règles (états de mission, économie, choix, horloge) ne dépend pas du rendu; les adaptateurs moteur rendent les scènes, entrées et sauvegardes. Une horloge centralisée et un générateur pseudo-aléatoire avec seed permettent de reproduire les scénarios. Le streaming de cellules de 128 m (hypothèse à profiler) charge les rues proches et enregistre l'état des entités persistantes; versions légères à distance. Le joueur, l'UI et l'orchestrateur restent chargés; navigation par graphe routier, navmesh locale, files de spawn limitées et pool d'entités.

Organisation envisagée : game/project.godot; game/core/ (horloge, événements, IDs, validateurs); game/world/ (cellules, navigation, streaming, météo); game/player/ (mouvement, caméra, interaction); game/actors/ (PNJ et véhicules); game/systems/ (missions, dialogue, économie, relations, sauvegarde); game/ui/ (HUD, carte, journal, réglages); game/content/ (données et scènes par secteur); game/assets/ (modèles, matériaux, animations); tests/ (unitaires, intégration et scénarios); tools/ (validation de contenu et export); docs/ (cahier unique, décisions et observations); .github/workflows/ (CI). Pas de base serveur ni de backend pour le solo : état local, pas de compte obligatoire, API réseau absente. Une interface de sauvegarde abstraite permet une éventuelle option sync future sans l'ajouter au périmètre.

Contrats de données : IDs stables indépendants du chemin d'asset; MissionDef {id, prerequis, nodes, choices, rewards, effects}; MissionState {id, node, status, flags}; NPCDef {id, schedule, dialogue, spawn_zone}; ZoneDef {id, cells, entrances, routes}; ItemDef {id, price_fcfa, category}; SaveData {schema_version, game_build, player, clock, missions, inventory, wallet, relationships, world_deltas, rng_seed}. Séparer définitions immuables et état mutable; monnaie en entier FCFA; transitions de mission explicites locked/available/active/completed/failed/retry. Refuser les références orphelines et les graphes sans fin atteignable à l'import. Sérialiser des données uniquement, jamais de script, et contrôler taille/type/IDs au chargement.

## 7. Direction artistique et performance

Repère visuel approuvé comme intention : rue ordinaire d'Akwa, lumière neutre, proportions crédibles, personnage entier à la troisième personne; l'image de concept n'est pas un screenshot de moteur. Caméra proposée à environ 3–5 m derrière, hauteur ajustable et FOV réglable; tests manuels à pied et en véhicule. Éviter le photoréalisme absolu comme promesse : préférer crédibilité lisible, matériaux cohérents et textures à résolution adaptée. Construire un kit architectural modulaire puis varier façades, boutiques génériques, balcons, climatiseurs, sols, vêtements et mobilier sans répétition visuelle excessive.

Cible de mesure proposée : 1080p, réglage moyen, 30 fps minimum soutenus et 60 fps souhaités sur PC de référence à convenir (16 Go RAM, SSD, GPU dédié milieu de gamme à identifier précisément). Scénario de 10 min : centre dense, traversée en voiture, pluie, soir, transitions de cellule, avec mesure du temps de frame p95 (cible <= 33,3 ms), pic mémoire (cible <= 8 Go RAM totale du processus), temps de démarrage (cible <= 30 s). Ces budgets sont à ajuster une fois par benchmark avant de produire les assets définitifs. LOD, instanciation, occlusion, éclairage adapté, compression de textures, simulation des PNJ par distance, nombre d'objets actifs borné. Aucun objectif de performance ne sera déclaré atteint par une capture statique.

## 8. Méthode de production et définition de terminé

Une cible de livraison, pas de série de produits intermédiaires. Ordonnancement interne : (A) valider les décisions et les preuves de faisabilité moteur/asset/export/sauvegarde; (B) réaliser les systèmes de base et leurs tests (état, déplacements, monde, streaming) avec contrats stables; (C) intégrer simulation, véhicules, interactions, missions et UI ensemble; (D) produire les secteurs et toutes les missions/fins, tester la cohérence; (E) vérifier tous les critères et empaqueter le jeu. Les branches courtes peuvent avancer en parallèle uniquement si les contrats sont compatibles. Le prototype technique de faisabilité n'est pas une autre version du produit à livrer.

Chaque tâche GitHub a un ID VV, un résultat concret et des critères de test; un changement non critique se décide et s'exécute sans multiplier les réunions. Les décisions structurelles sont consignées une fois avec raison et condition de réouverture. Avant toute fusion : revue du diff, validation automatique des données, tests unitaires des règles, tests d'intégration, vérification de la scène concernée et aucune régression connue; ne jamais écraser le travail concurrent. Main reste intégrable. Les ressources et scripts temporaires restent hors du dépôt. Les gros binaires sont versionnés avec un stockage approprié et un manifeste de hachages; utiliser Git LFS seulement après avoir vérifié quotas et coûts. Aucun achat automatique.

Tests critiques : transactions (échec atomique et double récompense), graphe de missions (3 fins atteignables, abandon/reprise), temps/horaires, chargement/déchargement des cellules (positions et état), navigation piéton/route, entrées/caméra, reprise après crash pendant sauvegarde, migration de sauvegarde, intégrité des assets et références, export et démarrage sur PC propre. CI sur PR : installation des dépendances épinglées, import headless, test runner headless, validation contenu, build de contrôle et rapport JUnit/artifacts si faisable. Les tests visuels et manette sont des vérifications réelles, pas des checks fictifs. Mesurer la progression sur les critères acceptés, pas sur le nombre de commits. Pas de lancement public sans campagne intégralement jouable, 0 défaut bloquant/critique, 100 % des tests bloquants réussis, budgets vérifiés, vérification licences, documentation et retours de joueurs. Les objectifs de quantité sont soumis à une revue de faisabilité initiale; il est interdit de les réduire en silence.

## 9. Installation, distribution et maintenance prévues dès le départ

Développement local : clone, installation de la version moteur épinglée, import et lancement du projet, test par une commande documentée. Build utilisateur natif Windows emballé avec binaire, données, notices et instructions; exécution sans Internet après téléchargement. Distribution via GitHub Releases (ou canal approuvé si la taille dépasse les limites vérifiées); téléchargement manuel et hachage du package. Nul serveur permanent requis. Si export Web retenu : hébergement statique HTTPS des fichiers export, cache par numéro de build, sauvegarde locale export/import optionnelle, test navigateurs cibles; choisir hébergeur et limites de bande passante avant code spécifique. Pas de télémétrie par défaut. Coût opérationnel cible : 0 € récurrent côté moteur/serveur; matériel, licences d'assets, publication store ou hébergement supplémentaire uniquement après estimation et accord.

Sauvegardes : écrire un fichier temporaire, valider, remplacer par renommage atomique sur le support cible, conserver dernier fichier valide; prévoir tests de panne et migrations successives documentées, ne jamais écraser une sauvegarde incompatible. Export/import local pour que le joueur puisse faire une copie. Mise à jour : conserver une copie du package précédent et les notes; vérifier les migrations sur copies de sauvegardes avant release; retour arrière avec backup correspondant à la version et documentation. Rapport de bug : build, OS, matériel, étapes, logs expurgés et capture facultative; tri bloquant/majeur/mineur; correctif sur branche, test de non-régression, release taguée, note de changement; aucune collecte personnelle silencieuse. Dépendances revues mensuellement, mises à jour testées d'abord sur branche, inventaire des licences et sources. Sauvegarder sources et assets autorisés via Git + second emplacement approuvé; tester la restauration. Délai de maintenance et canal de support à fixer avant publication.

## 10. Recherche continue et traçabilité

Veille quotidienne programmée sur YouTube, complétée par sources publiques locales, TikTok/Instagram lorsque accessibles, photographies consultables, cartes autorisées et témoignages. Chaque entrée dans docs/observations-douala.md contient date, source/lien, quartier, type de preuve (vidéo effectivement visionnée / transcription / description / article / carte), constat, degré de confiance, idée fictive originale, ID VV concerné et test proposé. Une idée utile non critique se transforme en modification compatible sur une branche dédiée, avec revue et test quand le code existe. Les modifications majeures sont soumises à validation; pas de fusion automatique à partir de la veille. Aucun média tiers n'est incorporé par défaut; les données personnelles sont exclues. Une source ancienne n'atteste pas l'état actuel d'un lieu.

Premières sources consultées le 24/12/2026 (descriptions publiques et documents, pas de lecture vidéo complète vérifiée) :
- [Media SEMA, visite Akwa–Bonanjo–Bonapriso, 24/11/2023](https://www.youtube.com/watch?v=qoKwGWukvLY) : description d'un dimanche différent. Design : densité piétons et commerces selon semaine/dimanche; test VV-04/05 comparatif.
- [Ulrich BEng, retour à Douala, 13/08/2025](https://www.youtube.com/watch?v=X-go3CjFAqU) : description contrastant centre administratif et marché. Design : identité visuelle par secteur; test VV-02/13 sans changer la carte en cours de jeu.
- [ONU-Habitat, Profil spatial de Douala](https://unhabitat.org/sites/default/files/2024/02/profil_spatial_douala.pdf) : structure des centres d'activité et repères urbains; base de documentation, pas de relevé des rues actuel.
- [Étude sur les circuits maraîchers et les marchés de Douala](https://popups.ulg.ac.be/0770-7576/index.php?id=7467) : rôles distincts des marchés et supermarchés. Design : choix d'approvisionnement et horaires de commerces; test VV-08/09.
- [Godot : organisation du projet](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html) et [scènes autonomes](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html) : règles de modularité proposées.
- [Godot : export Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) et [performance 3D](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) : contraintes et techniques à convertir en tests mesurés.
- [Unreal : World Partition](https://dev.epicgames.com/documentation/unreal-engine/world-partition-in-unreal-engine) : alternative moteur à comparer techniquement, pas contenu à copier.
- [OpenStreetMap : droits et attribution](https://www.openstreetmap.org/copyright/fr) : source géodata candidate; licence à respecter.

## 11. Registre des vraies décisions critiques

| Décision | Proposition | Condition d'approbation |
|---|---|---|
| D-01 | Godot 4 + GDScript typé, Windows natif prioritaire; export Web de revue si faisable | valider plateforme finale et moteur, benchmark import/streaming/export |
| D-02 | Zone continue de cinq secteurs, env. 1,5 km²; quantités cibles §2 | accepter une Douala adaptée plutôt qu'une ville intégrale 1:1; carte et budget d'assets validés |
| D-03 | Histoire « Les promesses de la ville », quatre actes, 3 issues | valider le principe narratif avant rédaction définitive des 12 fiches |
| D-04 | Rendu 3D réaliste ordinaire, caméra troisième personne | direction visuelle déjà appréciée conceptuellement; valider une scène réellement rendue et mesurée |
| D-05 | Solo hors connexion, sans serveur ni dépenses récurrentes | confirmer qu'aucune synchronisation obligatoire/multijoueur/store n'est requise; budget matériel et diffusion approuvé |

Tout le reste relève de décisions d'exécution documentées par l'équipe. Avant d'implémenter le gros volume, sélectionner une machine de référence, tester la faisabilité et faire valider les points D-01 à D-05 en un seul échange. Les noms, seuils et quantités présentés sont des propositions autonomes, non des engagements déjà approuvés.
