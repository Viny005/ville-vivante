# Relecture de T-101, protocole de mesure des performances

- Branche : `antigravity/propositions`, issue #11
- Commit relu : `b571d40cc3537dbdc1eb5172ffc4ff320450b919`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Une correction bloquante, trois corrections demandées.

## Méthode

**Relecture du code seulement : aucun test n'a été lancé.** Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les résultats annoncés (61 tests Python, 23 contrôles Godot) n'ont pas été reproduits. Les chiffres du constat 1 sont calculés à partir du code, pas mesurés.

Lus : les cinq fichiers de la tâche, et les fichiers du jeu dont ils dépendent (`world.gd`, `monde_interface.gd`, `player.gd`, `rendu.gd`, `game_config.gd`, `weather.gd`, `project.godot`, une partie de `traffic.gd`).

## Le refus précédent (commit `9819fb0`)

D'après le code, les points sur les temps CPU décrits dans le journal d'Antigravity sont traités : chauffe d'au moins 1,5 s, relevés renouvelés seulement, « non mesuré » sous deux relevés, contrôle contre les temps de chargement. Je n'ai pas pu lire le commentaire d'origine, absent de l'extrait GitHub fourni.

## À corriger

### 1. Bloquant : le parcours mesuré change avec la vitesse de la machine

- `mesure_performances.gd:389` : `_piloter_trame()` change de sens de marche toutes les 60 **images** et de rotation toutes les 45 **images**.
- `world.gd:299` : le jeu tourne la caméra de 1,8 radian par **seconde**. La marche est aussi en mètres par seconde (3,2 m/s par défaut).

L'amplitude dépend donc du nombre d'images par seconde :

| Cadence | Rotation avant changement de sens | Marche avant demi-tour (théorique) |
|---:|---:|---:|
| 30 images/s | 155° | 6,4 m |
| 60 images/s | 77° | 3,2 m |
| 144 images/s | 32° | 1,3 m |

La rotation change aussi la direction de marche. Les trajets, les vues et les objets affichés ne sont donc pas les mêmes d'une machine à l'autre, ni entre Basse et Ultra sur la même machine. Trois scénarios sur quatre sont touchés ; seul `jour_clair` est immobile.

Or le protocole se dit « reproductible » et « déterministe », et il compare les qualités et les versions, avec une alerte à +10 % d'appels de dessin. Une version plus rapide ou plus lente peut déclencher ou cacher cette alerte sans que la ville ait changé.

**Correction proposée** :

1. Calculer les phases avec le temps écoulé depuis le début du scénario, par exemple 1 s de marche et 0,75 s de rotation.
2. Remettre position, orientation et horloge au départ à la fin de la chauffe, dont la durée varie aussi.
3. Mettre le calcul de phase dans une fonction statique, et contrôler qu'à temps égal elle donne les mêmes commandes à 30 et à 144 images/s.
4. Utiliser `--duree` dans les commandes de comparaison : 180 images durent 6 s à 30 images/s, et 1,25 s à 144.

### 2. La commande sans affichage peut finir sans rapport

`docs/PROTOCOLE_PERFORMANCES.md:78` associe `--quit-after 1800`, compté en images, à quatre scénarios de 6,5 s, soit 26 s. Au-delà d'environ 69 images/s, Godot s'arrête avant l'écriture du JSON, a priori avec le code 0. L'essai d'Antigravity tournait à quelques images par seconde et ne pouvait pas le montrer.

**Correction proposée** : une limite bien plus haute, et une phrase demandant de vérifier que le fichier existe. Le test interne a plus de marge : 3000 images pour 18 s, soit 167 images/s.

### 3. Un profil F2 absent est annoncé comme utilisé

`game_config.gd:182` : `load_file()` renvoie `true` quand le fichier n'existe pas. Avec `--profil-utilisateur` et sans profil, le rapport inscrit donc `profil_f2_source = "profil_utilisateur"` sans avertissement, alors que ce sont les valeurs par défaut (`mesure_performances.gd:308` et `:615`).

**Correction proposée** : tester `FileAccess.file_exists(Config.FILE)` d'abord, inscrire la vraie source et ajouter un avertissement.

### 4. La comparaison accepte des rapports qui ne se comparent pas

`tools/analyser_performances.py:276` ne vérifie que les modes sans affichage, logiciel et GPU. Deux cas passent sans message :

- résolution, carte graphique, durée ou réglages différents : un essai en 1280×720 peut paraître meilleur qu'une base en 1920×1080 ;
- scénarios manquants : seuls les couples communs sont comparés (ligne 286). Un nouveau rapport avec un scénario sur quatre peut donner « OK ».

**Correction proposée** : refuser une résolution ou des paramètres de mesure différents, sauf option explicite. Signaler une carte graphique différente et lister les scénarios absents. Ajouter un test pour chaque cas.

## Remarques non bloquantes

- **Verdict global** : il prend le pire p95 de toutes les qualités. Avec `--qualites=0,1,2,3`, Ultra peut donner `HORS_CIBLE` alors que la cible documentée porte sur Moyenne en 1080p. Un verdict par qualité serait plus juste.
- **Temps CPU** : de mémoire, Godot publie dans `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` le **maximum** de la dernière seconde, pas une valeur courante. À vérifier pour la 4.8. Si c'est le cas, écrire que p50 et p95 portent sur des maximums par seconde.
- **Horloge du jeu** : elle avance de 0,4 minute par seconde. En 150 s, `marche_rue` passe de 17:30 à environ 18:30, et les lampadaires s'allument à 18:00. Le rapport n'indique que l'heure de départ ; ajouter l'heure de fin.
- **Sortie Python sous Windows** : les textes contiennent `→` et `Δ`, absents de l'encodage cp1252. Si la sortie est redirigée vers un fichier avec cet encodage, `UnicodeEncodeError` est une `ValueError` : l'outil répondrait code 2, comme pour un rapport invalide. Non vérifié ici ; `sys.stdout.reconfigure(encoding="utf-8")` l'éviterait.

## Points vérifiés à la lecture

- Aucun chiffre GPU n'est inventé : sans affichage ou en rendu logiciel, le verdict reste « non mesuré », et l'analyseur refuse l'inverse.
- Le script n'appelle jamais `save_file()` : le profil F2 du joueur n'est pas modifié.
- Les scénarios forcent la météo et l'heure par des valeurs que `weather.gd` et `world.gd` acceptent.
- Avec `--verify`, `rendu.gd` ne change ni la synchronisation verticale ni la limite d'images : les choix du script restent en place.
- Les limites sont annoncées, dont l'absence de mesure sur une vraie carte graphique.

## Pour accepter

1. Piloter le parcours avec le temps et ajouter le contrôle à deux cadences.
2. Corriger la commande sans affichage, la source du profil F2 et les règles de comparaison.
3. Relancer les tests Python et `test_mesure_performances.gd` avec Godot 4.8 sur le nouveau commit, et donner les résultats.
