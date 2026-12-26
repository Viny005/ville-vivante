# Relecture de T-135, audit d'accessibilité

- Branche : `devin/local`
- Commit relu : `7e22c7747f2bd238ecad0b465bcaba304ff74840`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Quatre corrections de fond et quatre précisions, toutes dans `docs/ACCESSIBILITE.md`. Le plan et la plupart des constats sont bons, il n'y a pas à tout réécrire.

## Méthode

Lecture du document, puis comparaison de ses citations avec le code du même commit. Les chemins ci-dessous partent de `prototypes/ville_3d/`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, donc ni Godot ni capture. Les constats viennent de la lecture du code ; les tailles en pixels sont calculées, pas mesurées.

## À corriger

### 1. Le Carnet ignore la taille du texte, et l'audit dit le contraire

Ligne 57 du document : le réglage est « appliqué à toutes les tailles ». C'est faux pour le Carnet. `interface/ecrans/page_carnet.gd:18-21` et `:96-111` remettent `VV.echelle_texte` à 1.0 avant chaque écriture. Missions, situation et comptes gardent donc la même taille en « Très grande ».

C'est le défaut le plus net de l'axe « taille du texte », et aucune correction ne le couvre.

**Correction** : ajouter ce défaut et une correction classée. Citer aussi ce qui existe déjà : « Écriture du carnet : Police de lecture » (`interface/ecrans/reglages.gd:9`, `page_carnet.gd:9-10`), absent de l'audit.

### 2. Deux exemples de chevauchement sont faux

| Ligne du document | Affirmation | Code |
|---:|---|---|
| 66 | Le pas de 88 px de l'écran Réglages gêne à grande échelle | `ecrans/reglages.gd:38` dessine la liste à l'échelle 1.0 : elle ne grossit pas. Le défaut réel est que cette liste ignore le réglage |
| 67 | Les positions des actions (`affichage.gd:130-137`) sont constantes | Les lignes 135 et 137 multiplient par `VV.echelle_texte` |

Le vrai problème des actions est ailleurs : `monde_interface.gd:168` place « Décliner » 50 px sous « Répondre ». À 1.4, une touche mesure environ 56 px de haut (`style.gd:157,165`), donc les deux se recouvrent d'environ 6 px.

L'exemple du quartier et de la rue (`affichage.gd:31-33`) et celui des sous-titres restent plausibles.

**Correction** : remplacer ces deux exemples et ajouter `monde_interface.gd:168` à C2.

### 3. L'inventaire des touches est incomplet, donc C9 est sous-estimée

- **M (carte) et B (carnet) manquent.** Elles sont testées directement dans `monde_interface.gd:35-38`, hors `InputMap`.
- Échap (`world.gd:253`) et toutes les touches de menu (`interface/interface.gd:17-21,80-88`) sont aussi hors `InputMap`.
- Les lettres affichées sont écrites en dur : E, H, N et G dans `monde_interface.gd:155,167,168,179`, Q, D, Z, S, E et R dans `affichage.gd:163`, « Q D » dans `ecrans/reglages.gd:21`. Cette dernière aide reste « Q D » même en QWERTY.

C9 annonce « actions via `InputMap` déjà en place ». Un agent qui la suivrait laisserait M, B et les menus non remappables, avec des aides fausses à l'écran.

**Correction** : compléter le §4, puis ajouter à C9 `monde_interface.gd`, `interface/interface.gd` et `affichage.gd`, ainsi que l'affichage de la touche réellement choisie.

### 4. L'atelier F2 suspend déjà la simulation

Le §6 (ligne 155) dit que la pause n'existe pas. Or `world.gd:293-294` quitte `_physics_process` tant que F2 est ouvert : l'horloge, les passants, les habitants et la circulation ne sont plus mis à jour. Les animations de `personnage_realiste.gd:107` passent par `_process` et ne sont pas arrêtées par ce test.

De plus, les trois tests cités vérifient le téléphone et les rencontres, pas les menus : `test_interface.gd:66`, `verify.gd:52`, `test_encounters.gd:129`. Rien dans ces lignes n'interdit donc une pause dans les menus.

**Correction** : décrire les trois cas (F2 suspend, menus non, téléphone non) et corriger la portée des tests. C7 peut partir du mécanisme de F2.

## Précisions courtes

5. **Durée des sous-titres** (lignes 86 et 98) : « 4-5 s fixes » ne vaut que pour les réponses. L'invitation d'une rencontre reste jusqu'à 5 minutes de jeu (`encounters.gd:8,96`), soit environ 12,5 s avec une journée d'une heure. Elle dépend donc de la durée du jour réglée dans F2, et disparaît plus tôt si le joueur s'éloigne.
6. **Paragraphes du carnet** (§1, défaut sur `paragraphe()`) : le carnet a sa propre fonction et s'écrit sur du papier. Seuls trois appels de `VV.paragraphe` dans l'affichage de rue sont concernés : `affichage.gd:63,103,106`. Le défaut est réel, C1 reste juste.
7. **Vérification de C2** : `demo.gd -- --texte` ne montre ni sous-titre, ni couple Répondre/Décliner. Aucune situation de `demo.gd:13-29` ne les contient. Demander d'ajouter ces deux situations, et citer la commande avec `--capture <dossier>`.
8. **Nom du champ dans C4** : `etat.reglages` n'existe pas, c'est `etat.valeurs.reglages`. Au démarrage, il faut appeler `Reglages.appliquer()` (`ecrans/reglages.gd:31`), sinon l'échelle et le fond ne sont pas rétablis.

## Points vérifiés, exacts

- `VV.paragraphe` ne lit pas `contraste_fort` (`style.gd:126-127` et `135-143`).
- « Dialogues » et « Dialogues et bruits » ont le même effet (`affichage.gd:59`).
- Aucun son, aucune manette et aucune secousse de caméra dans ce commit ; le réglage des secousses est masqué en jeu (`reglages.gd:20`, `etat.gd:26`). L'audit cite `etat.gd:31`, qui est la valeur du réglage ; la liste `commandes` est ligne 26.
- Les choix de l'écran Réglages ne sont pas enregistrés : le seul fichier `user://` du jeu est celui de F2 (`game_config.gd:13`).
- L'écran du téléphone est fixe, 540 × 1170 (`telephone.gd:18`).
- Souris et caméra réglables dans F2 (`reglages/joueur.gd:13-18`).
- Aucun fichier du jeu n'est modifié et les limites de l'audit sont annoncées honnêtement.

## Pour accepter

1. Corriger les points 1 à 4 dans le texte **et** dans le tableau des corrections.
2. Reprendre les points 5 à 8, une ou deux lignes chacun.
3. Mettre à jour la proposition d'implémentation : ajouter `interface/ecrans/page_carnet.gd` et `interface/demo.gd` à ses fichiers.
