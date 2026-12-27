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
  Lancé tel quel, il ne passe pas `--verify` à tous les tests Godot ; pour
  un test lancé seul, ajouter l'option :
  `godot --headless --path prototypes/ville_3d --script <test> -- --verify`.
- `docs/MODE_EMPLOI.md` décrit le paquet `depot-complet.zip` pour relancer
  les contrôles sans Git.

## 2. Godot n'est pas installé

**Symptôme** : le terminal répond que `godot` n'est pas reconnu ou est
introuvable, ou Windows ne sait pas avec quoi ouvrir `project.godot`.

Si Godot est déjà téléchargé, il n'est sans doute pas dans le PATH : donner
son chemin complet. Dans PowerShell :

`& "C:\chemin\vers\Godot.exe" --path prototypes/ville_3d`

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
- **Nuit dans le jeu** : chaque lancement commence à 11 h 42
  (`world.gd:22`). La nuit n'explique donc pas un écran noir au lancement.
  Avec la durée par défaut, une journée par heure réelle, elle tombe après
  environ un quart d'heure de jeu. Une coupure de courant éteint aussi les
  lampadaires de son secteur (`docs/CONFIGURATION_ET_EVENEMENTS.md`).
- **Réglages graphiques** : ils peuvent assombrir ou ternir l'image, pas la
  rendre noire. L'exposition descend au plus à 50 % (`rendu.gd:15`) et une
  saturation à 0 donne une image en gris (`rendu.gd:17`). Un profil hors de
  ces limites est refusé en entier (voir §5).

Solutions :

1. Relancer sans `--headless` : `godot --path prototypes/ville_3d`.
2. Forcer le rendu de compatibilité en ligne de commande (parade standard
   de Godot, non testée ici) :
   `godot --rendering-method gl_compatibility --path prototypes/ville_3d`.
   Si l'écran reste noir, mettre à jour les pilotes graphiques : une cause
   possible, non mesurée dans ce dépôt.
3. Si l'image s'est assombrie en cours de partie, lire l'heure affichée. La
   nuit, attendre le matin ou relancer le jeu, qui repart à 11 h 42 (la
   partie en cours n'est pas sauvegardée). Aucun réglage ne choisit l'heure.
4. Si l'image est seulement trop sombre ou grise : F2 → « Graphismes » →
   « Rétablir cette page », puis « Enregistrer ».
5. Si le problème persiste, renommer le profil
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
- Le réglage « Résolution interne » passe par FSR 2 sous Forward+
  (`rendu.gd:397-400`), à toute échelle, pas seulement sous 100 % ; il
  n'y a donc pas de levier mesuré pour le rendre plus fluide, et les FPS
  réels ne sont pas connus (voir plus haut).
- « Bâtiments détaillés » (`architecture.detailed`, `game_config.gd:35`)
  ne s'applique qu'au prochain lancement
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`, tableau de l'atelier).

Solutions, dans l'atelier F2 :

1. Page « Graphismes » : mettre « Qualité graphique » sur **0 (basse)**.
   La valeur par défaut est déjà 1 (moyenne). Le niveau 0 coupe la lumière
   indirecte, les reflets d'écran et la brume volumétrique, et réduit les
   ombres (`rendu.gd:356-406`). Baisser ensuite « Résolution interne (%) »,
   de 77 par défaut à 60 par exemple (minimum 50).
2. Page « Modèles détaillés » : réduire « Distance » d'affichage des
   modèles détaillés (0 à 150 m) ; décocher conducteurs si inutile.
3. Page « Rue et enseignes » : décocher « Bâtiments détaillés », puis
   **relancer le jeu** pour que ça prenne effet.
4. Pour rester en qualité 1 : page « Graphismes », décocher « Reflets de
   la rue dans l'eau et les vitres » et mettre « Halo autour des lumières
   (%) » à 0. En qualité 0, les reflets d'écran sont déjà coupés.
5. Consulter `docs/RENDU_REALISTE.md` pour comprendre ce que chaque
   réglage change ; les valeurs sont enregistrées d'un lancement à l'autre
   (voir §5).

## 5. Réglages F2 perdus au redémarrage

**Symptôme** : les réglages de l'atelier F2 (ou de l'écran Réglages)
reviennent aux valeurs par défaut après fermeture ou relance.

Causes vérifiées :

- **L'atelier n'enregistre que sur « Enregistrer ».** « Échap » ou
  « Fermer sans appliquer » ferme sans rien écrire
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`). « Rétablir cette page » et
  « Tout rétablir » préparent seulement un brouillon : il faut encore
  enregistrer (`config_editor.gd:105-106`).
- **Le profil est un fichier local** : `user://ville_vivante_config.json`
  (`game_config.gd:13`), relu au démarrage (`world.gd:74-76`). Sous
  Windows, `user://` désigne le dossier de données utilisateur de Godot ;
  d'après `project.godot:4`, ce serait
  `%APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D` (à confirmer sur
  une vraie machine). Si ce dossier est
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
  tests avec `--verify` : `verifier-ville.sh` ne le passe pas à tous les
  tests, donc pour un test lancé seul ajouter `-- --verify` (voir §1).
- **L'écran « Réglages » n'est pas persisté du tout** : taille du texte,
  contraste, sous-titres, clavier AZERTY/QWERTY et autres choix vivent
  dans `interface/etat.gd` et ne sont écrits nulle part — ils sont perdus
  à chaque lancement, défaut connu et classé « persistance des réglages »
  (C5) dans `docs/ACCESSIBILITE.md` (§6, tableau des corrections). Ce
  n'est donc pas
  une panne : la persistance de ces réglages n'existe pas encore.

Solutions :

1. Dans l'atelier F2 : modifier, puis cliquer **« Enregistrer »** avant de
   fermer. Vérifier le message d'erreur éventuel dans l'atelier.
2. Si le profil est corrompu : fermer le jeu, **renommer**
   `ville_vivante_config.json` (par exemple en
   `ville_vivante_config.json.ancien`) dans le dossier `user://`, relancer —
   le jeu repart des valeurs par défaut et réécrit le fichier au prochain
   enregistrement ; le renommer plutôt que le supprimer permet de le
   remettre.
3. Ne pas supprimer le dossier utilisateur entier : il contient aussi les
   autres données locales du projet.
4. Pour les réglages de l'écran « Réglages » (texte, contraste,
   sous-titres) : ils seront hélas reperdus à chaque partie tant que la
   correction « persistance des réglages » (C5) n'est pas implémentée —
   c'est une limite connue, pas un bug à contourner.

## 6. Quand rien de ceci ne suffit

Noter la commande exacte lancée, le message d'erreur complet et la
version de Godot (`godot --version`, doit être 4.8), puis le signaler via
une issue ou `coordination/propositions.json`. Ne pas modifier
`project.godot` ni les scripts de réglages pour « réparer » un symptôme :
les réglages passent par l'atelier F2.
