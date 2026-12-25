# État réel des quinze exigences

Ce guide compare le jeu tel qu'il est sur `developpement/regles-missions` (commit `29bf913`) aux quinze exigences VV-01 à VV-15 de [CAHIER_DES_CHARGES.md](CAHIER_DES_CHARGES.md). Il ne décrit que ce qui est fusionné dans le tronc : ce qui attend dans une pull request est cité à part, comme travail à venir.

## Comment lire

Chaque exigence est découpée en critères, repris de la phrase du cahier des charges. Chaque critère reçoit un état et une preuve.

| État | Sens |
|---|---|
| **Fait** | Le critère est rempli dans le jeu 3D et un contrôle de la suite le vérifie. |
| **Partiel** | Une partie existe : sans contrôle, hors du jeu 3D, ou en quantité insuffisante. La ligne dit laquelle. |
| **Absent** | Rien dans le tronc. |

Une preuve est soit un fichier avec sa ligne, soit un contrôle de la suite cité entre guillemets avec son fichier. Sauf mention contraire, les chemins partent de `prototypes/ville_3d/`.

« Fait » veut dire « vérifié sans affichage, par la suite ». Personne n'a encore joué ces critères manette en main sur une machine indépendante : c'est la tâche T-104.

## Vue d'ensemble

81 critères : **18 faits, 37 partiels, 26 absents.** Aucune des quinze exigences n'est entièrement remplie.

| Exigence | Faits | Partiels | Absents | En une phrase |
|---|---:|---:|---:|---|
| VV-01 Déplacements et caméra | 2 | 3 | 2 | On marche, on court, la caméra se règle ; ni obstacle ni escalier. |
| VV-02 Monde continu | 0 | 2 | 2 | Un seul îlot ; pas de secteurs reliés, pas de chargement, pas de persistance. |
| VV-03 Mobilité | 0 | 1 | 3 | Le prix d'une course est calculé ; on ne monte dans aucun véhicule. |
| VV-04 PNJ et circulation | 3 | 2 | 1 | Habitants, passants et circulation tiennent ; pas d'essai de trente minutes. |
| VV-05 Horaires et météo | 5 | 1 | 0 | L'exigence la plus avancée. |
| VV-06 Interactions | 1 | 2 | 2 | On parle et on examine un repère ; ni objet à utiliser ni lieu où entrer. |
| VV-07 Histoire | 0 | 2 | 2 | Une mission, deux fins, sur douze missions et trois issues attendues. |
| VV-08 Missions annexes | 1 | 2 | 1 | Quatre missions écrites, jouables hors du jeu 3D ; aucune activité. |
| VV-09 Relations et économie | 1 | 4 | 3 | Réputation et prix en place ; l'économie réelle est sur une autre branche. |
| VV-10 Carte et journal | 1 | 4 | 0 | Carte, mini-carte et carnet fonctionnent, avec une seule destination. |
| VV-11 Sauvegarde | 0 | 4 | 1 | La sauvegarde existe en Python ; le jeu 3D sait copier des états en mémoire, pas les écrire. |
| VV-12 Réglages et accessibilité | 2 | 5 | 2 | Texte, contraste et souris réglables ; pas de manette, pas de son. |
| VV-13 Identité sonore et visuelle | 0 | 2 | 2 | Aucun son dans le jeu. |
| VV-14 Robustesse | 1 | 3 | 0 | Les réglages invalides sont refusés ; le journal est celui du moteur, non réglé. |
| VV-15 Livraison et entretien | 1 | 0 | 5 | Le lancement est documenté ; aucune construction exportable. |

## Détail par exigence

### VV-01 · Déplacements et caméra

| Critère | État | Preuve ou manque |
|---|---|---|
| Marcher | Fait | `player.gd:407` ; `verify.gd:44` « déplacement physique sans ouvrir le téléphone ». |
| Courir | Partiel | `player.gd:410`, touche Maj `world.gd:161`. La vitesse de course est réglable, `test_atelier.gd:139` « déplacement et caméra modifiés », mais aucun contrôle n'appuie sur Maj pour mesurer une course. |
| Tourner | Partiel | Souris `world.gd:250`, touches J et L `world.gd:163`. Aucun contrôle ne fait tourner la caméra. |
| Franchir un petit obstacle | Absent | Ni saut ni enjambement : `player.gd:50` ne fait que coller au sol. |
| Monter des escaliers | Absent | Aucun escalier dans le décor ni dans un contrôle ; seule une pente de 48° est tolérée, `player.gd:51`. |
| Caméra qui évite les murs | Partiel | Le rayon existe, `world.gd:410`, mais aucun contrôle ne le vérifie. |
| Caméra réglable | Fait | Distance, hauteur, épaule, champ, sensibilité, inversion : `reglages/joueur.gd:13` ; `test_atelier.gd:139`. |

### VV-02 · Monde continu

| Critère | État | Preuve ou manque |
|---|---|---|
| Cinq secteurs parcourus sans rupture | Absent | Le jeu contient un seul îlot. Les « secteurs » de `reglages/secteurs.gd:10` sont des zones de cette rue, pas les cinq quartiers du cahier des charges. Bépanda attend dans la pull request 18. |
| Chargement anticipé | Absent | Tout le décor est construit au démarrage. |
| État persistant du monde | Partiel | Plusieurs états savent se copier et se relire en mémoire, mais rien n'est écrit sur disque : voir VV-11. |
| Ni trou ni collision manquante sur les parcours testés | Partiel | `verify.gd:91` « collision bâtiment / joueur », `verify.gd:92` « joueur reste au niveau du trottoir » : un seul parcours, dans un seul îlot. |

### VV-03 · Mobilité

| Critère | État | Preuve ou manque |
|---|---|---|
| Entrer et sortir d'une voiture ou d'une moto | Absent | Tâche T-127, libre. |
| Accélérer, freiner, diriger | Absent | Idem. Les véhicules du jeu sont ceux de la circulation, conduits par le jeu. |
| Trajet en taxi, coût et arrivée corrects | Partiel | Le prix est calculé, `residents/pricing.gd:46`, et affiché sur la carte, `monde_interface.gd:215` ; `residents/test_tarifs.gd:92` « taxi partagé au tarif officiel ». Aucune course n'est effectuée : le joueur n'est ni transporté ni débité. |
| Récupération après blocage | Absent | Rien pour le joueur. La circulation, elle, repart : voir VV-04. |

### VV-04 · PNJ et circulation

| Critère | État | Preuve ou manque |
|---|---|---|
| Cycles horaires et destinations | Fait | `residents/test_residents.gd:41` « 600 habitants générés », `residents/test_residents.gd:57` « horaires croissants dans chaque journée type ». |
| Interactions contextuelles | Fait | `test_pedestrians.gd:53` « salut contextuel immédiat ». |
| Véhicules et piétons s'évitent | Fait | `test_traffic.gd:55` « arrêt pour un passant sans collider », `test_traffic.gd:56` « distance d'arrêt préservée ». |
| Simulation simplifiée hors champ | Partiel | `test_realisme.gd:107` « silhouette simple au loin ». Les 600 habitants vivent en données ; la rue en incarne jusqu'à 14, `residents/street_cast.gd:41`, `residents/test_residents.gd:316` « habitants incarnés dans la rue d'Akwa », en plus de dix passants écrits et de six véhicules. Le coût de la simulation hors champ n'est pas mesuré. |
| Essai de 30 minutes sans accumulation | Absent | Tâche T-103, libre. |
| Population bornée | Partiel | `test_traffic.gd:32` « six véhicules, flotte bornée », `test_traffic.gd:83` « pas de création supplémentaire ni changement d'identité » : vrai sur la durée d'un contrôle, pas sur trente minutes. |

### VV-05 · Horaires et météo

| Critère | État | Preuve ou manque |
|---|---|---|
| Cycle jour et nuit accéléré, configurable | Fait | `verify.gd:49` « une heure active égale une journée virtuelle », `test_config.gd:103` « durée modifiée réellement utilisée ». |
| Jour de la semaine | Fait | `test_encounters.gd:60` « événement le samedi ». |
| Pluie et éclaircies | Fait | `test_weather.gd:50` « transition pluie puis éclaircie accessible ». |
| Les commerces réagissent | Fait | `residents/test_residents.gd:101` « sous l'averse, les étals sont couverts », `test_city_conditions.gd:20` « commerce avec solution de secours ». |
| Les flux réagissent | Fait | `test_weather.gd:139` « circulation réellement ralentie sous la pluie », `test_city_conditions.gd:15` « pointe du matin ». |
| La météo n'empêche pas de reprendre une mission | Partiel | Rien ne l'empêche dans le code, mais aucun contrôle ne joue la mission sous l'orage. |

### VV-06 · Interactions

| Critère | État | Preuve ou manque |
|---|---|---|
| Parler | Fait | `verify.gd:81` « salutation de proximité depuis le monde », `test_encounters.gd:131` « touche H répond réellement à la rencontre ». |
| Utiliser les objets prévus | Absent | L'écran Sac existe, `interface/ecrans/sac.gd`, mais le jeu ne lui fournit aucun objet. La pull request 15 y travaille. |
| Entrer et sortir des lieux | Absent | Tâche T-128, libre. |
| Indication claire à proximité | Partiel | La touche E et le verbe s'affichent dans le rayon du repère, `monde_interface.gd:154`. Aucun contrôle ne lit cette indication. |
| Retour d'action | Partiel | Le repère validé change l'objectif affiché ; aucun son, aucune vibration, aucun contrôle dédié. |

### VV-07 · Histoire

| Critère | État | Preuve ou manque |
|---|---|---|
| Nouvelle partie jusqu'aux trois issues | Absent | Aucune campagne. |
| Au moins douze missions principales | Partiel | Une seule : « Je suis devant », `mission.gd:1`, décrite dans [MISSION_REFERENCE.md](MISSION_REFERENCE.md). |
| Plusieurs fins | Partiel | Deux fins pour cette mission, `verify.gd:116` ; les trois issues du jeu n'existent pas. |
| Épilogue et exploration après la fin | Absent | Aucun épilogue. |

### VV-08 · Missions annexes

| Critère | État | Preuve ou manque |
|---|---|---|
| 24 missions distinctes | Partiel | Quatre, dans `content/mission_proposals.json`. Elles tournent dans le moteur Python, `tools/mission_runtime.py`, pas dans le jeu 3D. Six autres sont à écrire : tâche T-131. |
| Six activités | Absent | Aucune. |
| Accepter, suspendre, reprendre, terminer | Partiel | En Python : `tests/test_runtime.py:29`. En 3D, seul le report d'un appel existe : `verify.gd:57` « appel différé sans délai imposé ». |
| Récompense non duplicable | Fait | `verify.gd:117` « récompense non répétable » ; en Python `tests/test_runtime.py:22`. |

### VV-09 · Relations et économie

| Critère | État | Preuve ou manque |
|---|---|---|
| Contacts | Partiel | L'écran Gens existe, `interface/ecrans/gens.gd`, mais reçoit une liste vide, `interface/etat.gd:27`. Les liens entre habitants sont simulés : `residents/test_residents.gd:68` « relations réciproques ». |
| Réputation relative | Fait | `test_atelier.gd:171` « la rue réagit, la police ne sait rien », `residents/test_tarifs.gd:102` « un client apprécié paie moins ». |
| Emploi et activités | Absent | Aucun. |
| Budget en FCFA | Partiel | La poche vaut la récompense de la mission moins les dépenses, `monde_interface.gd:63`. Le vrai portefeuille est sur la branche `chatgpt/economie`, non intégrée. |
| Achats | Partiel | Prix et marchandage calculés : `residents/test_tarifs.gd:147` « marchander fait vraiment baisser le prix ». Aucun achat de marchandise ne débite le joueur. |
| Inventaire | Absent | Voir VV-06. |
| Logement | Absent | Aucun. |
| Transactions indivisibles, pas de solde négatif | Partiel | Le seul paiement du jeu est une démarche du carnet : elle vérifie le solde avant de débiter, `monde_interface.gd:71`, sans être indivisible avec ses effets. `test_atelier.gd:212` « retour à la normale depuis le niveau 5, sans argent » vérifie qu'on n'est pas bloqué sans argent. |

### VV-10 · Carte et journal

| Critère | État | Preuve ou manque |
|---|---|---|
| Position | Fait | `monde_interface.gd:100`, mini-carte `interface/composants/mini_carte.gd` ; `test_atelier.gd:182` « la zone reste où l'on t'a vu ». |
| Destinations et itinéraires indicatifs | Partiel | Une seule destination, écrite en dur : Bonapriso, `monde_interface.gd:215`. `test_atelier.gd:218` « carte : prix calculés par le jeu ». |
| Objectifs suivis | Partiel | `monde_interface.gd:150`, distance en mètres comprise. Aucun contrôle dédié. |
| État des missions | Partiel | Le carnet liste la mission en cours, `monde_interface.gd:184` ; comptes, dettes et njangi restent vides, `monde_interface.gd:182`. |
| Masquer les indications | Partiel | Mini-carte, réactions, police et retour au calme : `reglages/affichage.gd:14`. Aucun contrôle ne vérifie qu'une indication masquée disparaît. |

### VV-11 · Sauvegarde

| Critère | État | Preuve ou manque |
|---|---|---|
| Sauvegarde locale atomique | Partiel | En Python : `tools/save_store.py`, `tests/test_save_store.py:30`. Dans le jeu 3D, seuls les réglages sont enregistrés, par fichier temporaire : `game_config.gd:198`. |
| Sauvegarde automatique aux transitions sûres | Absent | Aucune. |
| Trois emplacements et copie de secours | Partiel | En Python : `tests/test_save_store.py:18`, `tests/test_save_store.py:24`. |
| Restaurer monde, PNJ, inventaire, heure, position, missions | Partiel | Les habitants et les rencontres savent se copier et se relire en mémoire : `residents/test_residents.gd:290` « sauvegarde relue », `test_encounters.gd:77` « état invalide refusé atomiquement ». Rien n'est écrit sur disque ni branché dans le monde : quitter le jeu 3D fait tout perdre, sauf les réglages. |
| Mission et récompense conservées après relecture | Partiel | En Python : `tests/test_save_store.py:51`. |

Le portage de la sauvegarde dans le jeu 3D appartient à ChatGPT (tâche T-ECO).

### VV-12 · Réglages et accessibilité

| Critère | État | Preuve ou manque |
|---|---|---|
| Clavier AZERTY et QWERTY, remappable | Partiel | Les deux dispositions marchent en même temps, `world.gd:159`. Aucune touche n'est remappable. |
| Manette | Absent | Aucune entrée manette dans le tronc. La pull request 15 l'ajoute. |
| Souris configurable | Fait | Sensibilité et inversion, `reglages/joueur.gd:17`. |
| Sous-titres | Partiel | Le réglage et l'affichage existent, `interface/ecrans/reglages.gd:8`, `interface/composants/affichage.gd:59`. Le jeu envoie les répliques des rencontres et des passants, `monde_interface.gd:164`, `monde_interface.gd:172`. Aucun contrôle ne le vérifie, et l'option « Dialogues et bruits » n'a aucun bruit à sous-titrer. |
| Taille du texte | Fait | Trois tailles, `interface/ecrans/reglages.gd:6`, appliquées par `interface/style.gd:55`. |
| Contraste lisible | Partiel | Un fond renforcé existe, `interface/ecrans/reglages.gd:33`. Les rapports de contraste n'ont pas été mesurés : tâche T-135. |
| Volume séparé | Absent | Le jeu n'a pas de son. |
| Réduction des secousses | Partiel | Le réglage est déclaré, `interface/ecrans/reglages.gd:10`, puis masqué, `interface/ecrans/reglages.gd:20` : la caméra ne tremble jamais. |
| Pause hors cinématiques | Partiel | L'atelier F2 suspend le jeu : `test_config.gd:91` « édition volontaire suspend horloge et déplacement ». Il n'y a pas de pause ordinaire : Échap libère seulement la souris, `world.gd:253`. |

Le réglage « Langue des dialogues », `interface/ecrans/reglages.gd:12`, n'est lu par aucune ligne du jeu : voir `docs/LEXIQUE_CAMFRANGLAIS.md`, dans la pull request 22.

### VV-13 · Identité sonore et visuelle

| Critère | État | Preuve ou manque |
|---|---|---|
| Ressources originales ou sous licence | Partiel | Licences notées dans `modeles/LICENCES.md` et `ressources/registre.json` (à la racine). Deux écarts connus : une étiquette de marque (T-124) et une image de provenance inconnue (T-125). |
| Ambiance sonore spatialisée | Absent | Aucun lecteur audio dans le jeu. Tâche T-129, réservée. |
| Aucune musique ni enregistrement copié | Absent | Sans objet tant qu'il n'y a pas de son : rien à vérifier, donc rien de prouvé. |
| Contrôle visuel matin, soir, pluie | Partiel | Vérifié par le calcul : `test_architecture.gd:110` « soleil à l'est le matin », `test_rendu.gd:113` « orage : lumière diffuse et visibilité réduite ». Aucun parcours visuel sur carte graphique. |

### VV-14 · Robustesse

| Critère | État | Preuve ou manque |
|---|---|---|
| Refus clair d'un contenu ou d'un état invalide | Fait | `test_config.gd:57` « nom vide rejeté sans changement », `test_atelier.gd:97` « la faute désigne son réglage », `test_encounters.gd:77` « état invalide refusé atomiquement ». |
| Récupération d'une sauvegarde corrompue | Partiel | En Python seulement : `tests/test_save_store.py:24`. |
| Pas de plantage sur le parcours de campagne | Partiel | La suite complète passe sans erreur de script (`scripts/verifier-ville.sh:14`), mais il n'y a pas de campagne à parcourir. |
| Erreurs journalisées localement | Partiel | Godot tient par défaut un journal local sur ordinateur (`user://logs/godot.log`). Rien dans le projet ne le règle, aucun contrôle ne le lit, et l'absence de données sensibles n'est pas vérifiée. |

### VV-15 · Livraison et entretien

| Critère | État | Preuve ou manque |
|---|---|---|
| Construction reproductible | Absent | Pas de `export_presets.cfg`. Tâche T-102, réservée. |
| Installation et lancement documentés | Fait | `README.md:7` et [MODE_EMPLOI.md](MODE_EMPLOI.md). |
| Essai sur une machine indépendante | Absent | Tâche T-104, libre. |
| Notes de sortie | Absent | Aucune. |
| Procédure de mise à jour | Absent | Aucune. |
| Procédure de retour arrière | Absent | Aucune. |

## Ce que ce tableau dit de la suite

Trois manques traversent plusieurs exigences à la fois. Les combler débloque plus de critères que n'importe quelle autre tâche.

| Manque | Exigences touchées | Porteur |
|---|---|---|
| Portefeuille et sauvegarde dans le jeu 3D | VV-02, VV-09, VV-11, VV-14 | ChatGPT (T-ECO) |
| Missions jouables en 3D au-delà de la première | VV-07, VV-08, VV-10 | À décider : le moteur Python sait déjà suspendre et reprendre |
| Véhicule conduit par le joueur et course en taxi | VV-03 | T-127, libre |

## Limites

- Lecture faite sur le tronc `29bf913`. Les pull requests ouvertes changeront plusieurs lignes : 15 (manette, écrans Gens et Sac), 18 (Bépanda), 5 et 9 (véhicules), 7 (pluie, relations).
- L'état d'un critère est un jugement. Les preuves, elles, sont vérifiables : chaque fichier, chaque ligne et chaque contrôle cités ont été relus par script.
- Je n'ai pas de carte graphique : rien ici ne parle de performances ni de qualité visuelle.
- Les contrôles cités ont tous réussi dans la suite complète lancée sur ce commit avec Godot 4.8 (code de sortie 0).
