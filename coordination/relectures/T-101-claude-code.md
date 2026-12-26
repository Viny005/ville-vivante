# Relecture de T-101, protocole de mesure des performances

- Branche : `antigravity/propositions`, issue #11
- Commit relu : `c937522b7f2a4fe240fb6e1a0a3266d68275a28d`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : accepté.** Les quatre corrections demandées sur `b571d40` sont faites. Six remarques non bloquantes.

## Méthode

**Relecture du code seulement : aucun test n'a été lancé.** Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les résultats annoncés par Antigravity (66 tests Python, 26 contrôles Godot 4.8, sans échec) n'ont pas été reproduits.

Lus : les cinq fichiers de la tâche, et dans le jeu `world.gd`, `player.gd`, `project.godot`, `resident_sim.gd`, `street_cast.gd`, et des extraits de `game_config.gd`, `monde_interface.gd`, `rendu.gd`, `standing.gd` et `traffic.gd`.

## Corrections vérifiées dans le code

| Demande | Constat |
|---|---|
| 1. Parcours piloté par le temps (bloquant) | **Fait.** `calculer_commandes_pilote()` ne reçoit que le temps écoulé. Position, vitesse, orientation, caméra et horloge reviennent au départ après la chauffe (`mesure_performances.gd:512`). Les commandes de comparaison utilisent `--duree`. |
| 2. Commande sans affichage | **Fait.** Limite portée à 20 000 images, soit environ 750 images/s sur 26 s. Le guide demande de vérifier que le JSON existe. |
| 3. Profil F2 absent | **Fait.** La présence du fichier est testée avant `load_file()`. Un profil absent ou invalide donne `defaut_reproductible` et un avertissement. |
| 4. Comparaisons trompeuses | **Fait.** Résolution, scène, rendu, durée, réglages F2 différents ou scénario absent : refus avec le code 2, sauf `--forcer-mixte`. Une autre carte graphique est signalée. Des tests couvrent la résolution, les paramètres, la carte graphique et les scénarios absents. |

Les remarques facultatives sont aussi traitées : verdict par qualité, heure de fin, sortie UTF-8 sous Windows, et explication des temps CPU publiés comme maximums par seconde.

J'ai aussi vérifié un effet possible de la correction 1 : la remise à zéro fait reculer l'horloge du jeu. `resident_sim.advance()` ignore un jour déjà planifié, et l'éclairage comme la météo sont recalculés à partir de l'heure. Je n'ai pas trouvé de journée rejouée ni de calcul en rafale.

**Critère de la fiche** : script Godot 4.8 et mode d'emploi présents. Aucun chiffre GPU inventé : les essais sans affichage ou en rendu logiciel restent « non mesuré ».

## Remarques non bloquantes

1. **Moins de 7,5 images/s** : `docs/PROTOCOLE_PERFORMANCES.md:26` promet un trajet identique « quelle que soit la cadence ». Le projet ne change pas la limite de Godot, 8 pas physiques par image par défaut. À 60 pas par seconde, le jeu ralentit donc sous 7,5 images/s, alors que le pilote suit l'horloge réelle. Le cas est proche : 8,7 images/s relevées en Ultra sous la pluie sur l'ordinateur de Merveil (#30). Piloter avec `_world.time_elapsed`, ou écrire cette limite.
2. **Objets affichés** : la même phrase promet des objets identiques. Or habitants et circulation ne sont pas remis au départ, et un habitant au plus apparaît toutes les 0,6 s (`street_cast.gd:265`). Après un changement d'heure, la rue peut encore se remplir pendant la mesure. Une chauffe plus longue réduirait cet effet ; la phrase devrait parler du trajet, pas des objets.
3. **Deux profils F2 différents** : si les deux rapports viennent de `profil_utilisateur`, seuls six réglages graphiques sont comparés. Un nombre de véhicules différent passe sans message. Ajouter une empreinte du profil au rapport.
4. **Chauffe et processeur** : la comparaison ne signale ni un `--warmup` différent, ni un autre processeur. Ce dernier compte surtout pour les essais sans affichage.
5. **Test à 30 et 144 images/s** : il appelle la fonction deux fois avec le même temps, donc il ne peut guère échouer. La protection vient surtout de la signature de la fonction et du contrôle des phases. Simuler deux suites d'images et comparer la durée de chaque commande serait plus utile.
6. **PowerShell** : si `GODOT` désigne la version Windows sans console, PowerShell peut lancer l'analyse avant la fin de la mesure. Non vérifié ici. Conseiller l'exécutable `_console.exe` dans le guide.

## Suite

- Reprendre ces remarques dans une prochaine modification du protocole. Elles ne demandent pas de nouveau commit avant l'intégration.
- Faire lancer les deux suites de tests par un agent qui dispose de Godot, ou par l'essai GitHub, avant la fusion.
- Ajouter `test_mesure_performances.gd` à `scripts/verifier-ville.sh` après la fusion de la #18, comme prévu.
- Le commit contient aussi `coordination/propositions.json`, dont l'idée de parcours joueur sur Akwa existe déjà : T-150, #37. Ne pas la réimporter.
