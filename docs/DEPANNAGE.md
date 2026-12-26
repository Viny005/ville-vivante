# Dépannage de l'installation et du jeu

Guide pour les symptômes courants. Chaque cause est vérifiée dans le dépôt ;
quand une limite est connue, elle est signalée. Le jeu 3D demande
**Godot 4.8** ; la version web et l'ancien essai illustré n'ont pas les
mêmes exigences.

## 1. Import et lancement avec Godot

**Symptôme** : le projet ne s'ouvre pas, erreurs « ressource introuvable »,
textures ou modèles manquants.

Causes vérifiées :

- Le premier import compresse les textures et prend **plusieurs minutes, une
  seule fois** (`docs/MODE_EMPLOI.md`, §1). Ouvrir `project.godot` dans
  l'éditeur avant l'import produit des erreurs ; c'est normal, laisser
  l'import se terminer.
- Le dossier `.godot/` (cache d'import) est ignoré par Git
  (`.gitignore:1`) : il n'est jamais livré avec le dépôt. Après un
  rafraîchissement ou une mise à jour, l'import doit être refait.
- Godot **4.8** est requis (`docs/MODE_EMPLOI.md`, §1 ; README racine). Une
  version plus ancienne peut refuser le projet ou importer des ressources
  différemment.

Solutions :

```sh
# Import complet, sans affichage (première fois ou après mise à jour)
godot --headless --editor --path prototypes/ville_3d --import --quit
# Puis lancer le jeu
godot --path prototypes/ville_3d
```

- Si l'import semble bloqué : compter plusieurs minutes la première fois ;
  ensuite, supprimer `prototypes/ville_3d/.godot/` et recommencer.
- Pour la vérification complète (Python + Node.js + Godot) :
  `GODOT=chemin/vers/godot bash scripts/verifier-ville.sh`
  (`scripts/verifier-ville.sh`). Le script exige aussi Python et Node.js.
- `docs/MODE_EMPLOI.md` décrit le paquet `depot-complet.zip` pour relancer
  les contrôles sans Git.

## 2. Godot n'est pas installé

**Symptôme** : impossible de lancer le jeu 3D.

Causes vérifiées :

- Sur cette branche, **aucun exécutable Windows** n'est fourni :
  `export_presets.cfg` n'existe pas ici. La fabrication de
  `VilleVivante.exe` est le travail de la PR #26
  (`docs/JOUER_SOUS_WINDOWS.md` et `scripts/construire-windows.sh` vivent
  sur cette branche, pas sur `devin/local`).
- Le jeu 3D (`prototypes/ville_3d`) exige Godot ; il n'existe pas de build
  autonome dans ce paquet.

Solutions :

- Installer **Godot 4.8** (version standard, pas .NET nécessaire) puis
  suivre §1.
- Sans Godot, deux alternatives existent, avec un contenu **différent** :
  - `node prototypes/akwa/preview/assembler.mjs` puis ouvrir `Akwa.html`
    : l'ancien essai illustré « Je suis devant. », avec Node.js 22 ou 24
    (README racine). Ce n'est pas le monde 3D.
  - Les contrôles Python (`python -m unittest discover -s tests`) et
    JavaScript (`node --test prototypes/akwa/tests/mission.test.js`)
    tournent sans Godot.

## 3. Écran noir ou rien à l'écran

**Symptôme** : fenêtre noire, image figée, ou écran vide au lancement.

Causes vérifiées :

- **`--headless` n'affiche rien par conception** : tous les tests
  automatisés tournent en `--headless`
  (`scripts/verifier-ville.sh`, README `prototypes/ville_3d`). Si le jeu a
  été lancé avec cette option, aucun rendu n'est produit — normal.
- **Moteur de rendu** : `project.godot` impose `forward_plus` sur
  ordinateur (`project.godot:12` ; `gl_compatibility` seulement pour le
  web, ligne 14). Sur une machine sans Vulkan fonctionnel, Godot peut
  refuser de créer la fenêtre ou produire un écran noir. La couche de
  rendu dégrade déjà ses effets hors Forward+
  (`rendu.gd:90-91,348`), mais le moteur lui-même reste Forward+.
- **Nuit dans le jeu** : l'horloge avance à raison d'une journée virtuelle
  par heure réelle (`docs/MODE_EMPLOI.md` §2). En pleine nuit, la scène
  est sombre ; les lampadaires ne couvrent que leur secteur
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`). Ce n'est pas un plantage.
- **Réglages graphiques** : un profil F2 peut contenir une exposition ou
  une saturation à 0 (`rendu.gd` `CHAMPS`, bornes dans `rendu.gd:11-25`) ;
  « Rendu réaliste » décoché rend l'ancien aspect clair
  (`rendu.gd:28`, `docs/RENDU_REALISTE.md`).

Solutions :

1. Relancer sans `--headless` : `godot --path prototypes/ville_3d`.
2. Forcer le rendu de compatibilité en ligne de commande :
   `godot --rendering-method gl_compatibility --path prototypes/ville_3d`.
   Si l'écran reste noir, mettre à jour les pilotes graphiques : c'est la
   cause la plus fréquente hors du projet.
3. Si l'écran est sombre mais le jeu répond (ZQSD, F2), attendre ou avancer
   l'heure : l'horloge du HUD indique le moment de la journée.
4. F2 → page « Graphismes » : remettre « Exposition » à 100 % et
   « Rendu réaliste » coché, puis « Enregistrer ».
5. Si le problème persiste, supprimer le profil
   `user://ville_vivante_config.json` (voir §5) pour revenir aux réglages
   par défaut, puis relancer.

## 4. Lenteur et baisses d'images par seconde

**Symptôme** : saccades, temps de chargement longs, jeu peu fluide.

Causes vérifiées :

- **Les images par seconde n'ont jamais été mesurées sur carte graphique**
  (`docs/RENDU_REALISTE.md`, « Limites » ; `docs/MODE_EMPLOI.md` §7).
  La vue de rue demande environ 3 100 appels de dessin, comme avant la
  couche de rendu.
- Le premier chargement après l'import peut être long (textures
  compressées au premier accès).
- Les modèles détaillés des personnages et véhicules sont affichés à moins
  de 40 m par défaut (`reglages_visuels.gd:13`, `distance:40.0`) ; la
  qualité « élevée » et « ultra » augmentent le coût sans gain garanti sur
  une machine modeste.
- Le réglage « Résolution interne » utilise FSR 2 sous 100 %
  (`rendu.gd:399-405`) : le réduire/alléger est le levier le plus
  efficace.
- « Bâtiments détaillés » (`architecture.detailed`, `game_config.gd:35`)
  ne s'applique qu'au prochain lancement
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`, tableau de l'atelier).

Solutions, dans l'atelier F2 :

1. Page « Graphismes » : « Qualité graphique » sur **1 (moyenne)** — le
   point de départ recommandé par `docs/MODE_EMPLOI.md` §7 — puis baisser
   « Résolution interne (%) » (ex. 60-70) si besoin ; « Images par seconde
   maximales » peut plafonner le rendu.
2. Page « Modèles détaillés » : réduire « Distance » d'affichage des
   modèles détaillés (0 à 150 m) ; décocher conducteurs si inutile.
3. Page « Rue et enseignes » : décocher « Bâtiments détaillés », puis
   **relancer le jeu** pour que ça prenne effet.
4. Page « Graphismes » : décocher « Reflets » et « Halo » si la machine
   peine encore.
5. Consulter `docs/RENDU_REALISTE.md` pour comprendre ce que chaque
   réglage change ; les valeurs sont enregistrées d'un lancement à l'autre
   (voir §5).

## 5. Réglages F2 perdus au redémarrage

**Symptôme** : les réglages de l'atelier F2 (ou de l'écran Réglages)
reviennent aux valeurs par défaut après fermeture ou relance.

Causes vérifiées :

- **L'atelier n'enregistre que sur « Enregistrer ».** « Échap » ou
  « Fermer sans appliquer » ferme sans rien écrire
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`). « Rétablir les réglages par
  défaut » prépare seulement un brouillon : il faut encore enregistrer.
- **Le profil est un fichier local** : `user://ville_vivante_config.json`
  (`game_config.gd:13`), relu au démarrage (`world.gd:74-76`). Sous
  Windows, `user://` désigne le dossier de données utilisateur de Godot
  (`%APPDATA%\Godot\app_userdata\<nom du projet>`). Si ce dossier est
  supprimé, vidé ou sur un autre compte, les réglages repartent à zéro.
- **Un profil invalide est ignoré** : version inconnue, valeur hors
  limites, fichier > 256 000 octets ou JSON illisible → les défauts sont
  conservés et l'erreur s'affiche dans l'atelier (`game_config.gd:82-86,
  181-193` ; `docs/CONFIGURATION_ET_EVENEMENTS.md`).
- **Les anciens profils migrent automatiquement** : version 1 → 2 → 3,
  sans perte des réglages reconnus (`game_config.gd:49-80`). Un profil v1
  ou v2 n'est donc pas perdu, mais une valeur d'une version inconnue
  plus récente serait refusée.
- **Les tests peuvent écraser le profil** : les contrôles lancés sans
  `-- --verify` peuvent écrire dans le vrai profil joueur
  (`docs/MODE_EMPLOI.md` §5 ; `world.gd:74,586`). Toujours lancer les
  tests avec `--verify`, comme `scripts/verifier-ville.sh`.
- **L'écran « Réglages » n'est pas persisté du tout** : taille du texte,
  contraste, sous-titres, clavier AZERTY/QWERTY et autres choix vivent
  dans `interface/etat.gd` et ne sont écrits nulle part — ils sont perdus
  à chaque lancement, défaut connu et classé C4 dans
  `docs/ACCESSIBILITE.md` (§6, tableau des corrections). Ce n'est donc pas
  une panne : la persistance de ces réglages n'existe pas encore.

Solutions :

1. Dans l'atelier F2 : modifier, puis cliquer **« Enregistrer »** avant de
   fermer. Vérifier le message d'erreur éventuel dans l'atelier.
2. Si le profil est corrompu : fermer le jeu, supprimer
   `ville_vivante_config.json` dans le dossier `user://`, relancer — le
   jeu repart des valeurs par défaut et réécrit le fichier au prochain
   enregistrement.
3. Ne pas supprimer le dossier utilisateur entier : il contient aussi les
   autres données locales du projet.
4. Pour les réglages de l'écran « Réglages » (texte, contraste,
   sous-titres) : ils seront hélas reperdus à chaque partie tant que la
   correction C4 n'est pas implémentée — c'est une limite connue, pas un
   bug à contourner.

## 6. Quand rien de ceci ne suffit

Noter la commande exacte lancée, le message d'erreur complet et la
version de Godot (`godot --version`, doit être 4.8), puis le signaler via
une issue ou `coordination/propositions.json`. Ne pas modifier
`project.godot` ni les scripts de réglages pour « réparer » un symptôme :
les réglages passent par l'atelier F2.
