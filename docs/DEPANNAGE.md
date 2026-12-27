# Guide de dépannage pour l'installation

Ce guide porte sur le prototype 3D de Ville Vivante. Les solutions ci-dessous
s'appuient sur les fichiers du dépôt et sur les commandes disponibles. Un
réglage donné pour la qualité ou le rendu est aussi accessible dans l'atelier
F2 tant que le jeu ouvre cet atelier.

## 1. L'import échoue ou prend beaucoup de temps

**Symptôme** : les premiers dossiers sont absents, les textures ne sont pas
chargées, ou le lancement reste bloqué sur l'import.

**Cause vérifiée** : le dépôt doit être importé une première fois avec Godot
4.8. Les fichiers `.import` sont ignorés par Git (`.gitignore:1`) : ils sont
recréés localement.

**Solution** :

1. Depuis la racine du dépôt, vérifier que Godot 4.8 est accessible.
2. Lancer une fois :

```sh
godot --headless --editor --path prototypes/ville_3d --import --quit
```

3. Attendre la fin de l'import. Cette opération peut prendre plusieurs minutes
   et ne remplace pas le lancement suivant.
4. Lancer le prototype :

```sh
godot --path prototypes/ville_3d
```

Si l'import produit une erreur, conserver son premier message complet. Ne pas
le remplacer par une tentative plus rapide : il indique généralement une texture,
un fichier ou une version de moteur incompatible.

## 2. Godot est absent ou introuvable

**Symptôme** : le terminal répond que `godot` n'est pas reconnu ou est
introuvable, ou Windows ne sait pas avec quelle application ouvrir
`project.godot`.

**Cause vérifiée** : Godot 4.8 n'est pas installé, n'est pas disponible dans
le chemin de recherche `PATH`, ou `project.godot` n'est pas associé à son
exécutable.

**Solution** :

1. Télécharger ou installer Godot 4.8. Revenir à l'opération précédente dès que
   sa version est vérifiable.
2. Si Godot est déjà téléchargé, il n'est probablement pas dans le `PATH`.
   Donner son chemin complet à la commande. Dans PowerShell :

```powershell
& "C:\chemin\vers\Godot.exe" --path prototypes/ville_3d
```

Remplacer `C:\chemin\vers\Godot.exe` par l'emplacement réel. Le chemin
`project.godot` doit se trouver dans `prototypes\ville_3d`.

Pour lancer une importation complète depuis le même exécutable :

```powershell
& "C:\chemin\vers\Godot.exe" --headless --editor --path prototypes/ville_3d --import --quit
```

Les doubles lignes de commande ne sont pas des alternatives à tester en boucle :
si l'une fonctionne, vérifier avec elle toutes les autres étapes.

## 3. L'image est noire ou fortement assombrie

**Symptômes** :

- rien n'apparaît après le lancement ;
- l'écran reste noir mais le moteur ne semble pas arrêté ;
- l'image devient grise, très sombre ou normale puis sombre.

### Vérifier une cause générale

1. Fermer les autres lancements du prototype.
2. Relancer avec l'affichage Forward+ prévu par `project.godot:12,14`.
3. Si l'écran reste noir avec une carte graphique incompatible ou une ancienne
   fonction graphique, essayer le rendu de compatibilité :

```sh
godot --rendering-method gl_compatibility --path prototypes/ville_3d
```

Cette solution est un repli possible, pas une modification permanente du
profil.

4. Si l'import n'a jamais été lancé, retourner au **§1** avant de modifier les
   réglages.

### Vérifier l'heure et la lumière

- **Nuit dans le jeu** : chaque lancement commence à 11 h 42
  (`world.gd:22`, 702 minutes). La nuit n'explique donc pas un écran noir au
  lancement. Avec la durée par défaut, une journée par heure réelle, elle tombe
  après environ un quart d'heure de jeu. Une coupure de courant éteint aussi
  les lampadaires de son secteur
  (`docs/CONFIGURATION_ET_EVENEMENTS.md`).
- **Réglages graphiques** : ils peuvent assombrir ou ternir l'image, pas la
  rendre noire. L'exposition descend au plus à 50 % (`rendu.gd:15`) et une
  saturation à 0 donne une image en gris (`rendu.gd:17`). Un profil hors de
  ces limites est refusé en entier (voir **§5**).

**Solutions vérifiées** :

1. Si l'image s'est assombrie en cours de partie, lire l'heure affichée. La
   nuit est une cause possible si elle est devenue visible. Attendre le matin
   ou relancer le jeu, qui repart à 11 h 42 ; la partie en cours n'est pas
   enregistrée comme partie complète. Aucun réglage ne choisit l'heure.
2. Si l'image est seulement trop sombre ou grise : F2 → « Graphismes » →
   « Rétablir cette page », puis « Enregistrer ».
3. Si un profil invalide a déjà été enregistré : ouvrir F2, corriger les
   limites indiquées dans le message et enregistrer. L'atelier garde les
   réglages valides en cas de fichier invalide.
4. Si Forward+ échoue, relancer avec `gl_compatibility`. Si Compatibility
   reste noire, vérifier la sortie du terminal pour une erreur GPU et retirer
   toute modification du profil avant le prochain essai.

## 4. Le jeu est lent

**Symptôme** : faible nombre d'images par seconde, saccades ou mauvaise
réactivité sur une carte graphique limitée.

**Cause vérifiée** : plusieurs effets graphiques peuvent être activés ensemble.
Le réglage par défaut est la qualité 1, moyenne. Les valeurs 0 à 3 sont définies
dans `rendu.gd:12-18`.

**Solutions**, dans cet ordre :

1. Page « Graphismes » : mettre « Qualité graphique » sur **0 (basse)**. La
   valeur par défaut est déjà 1 (moyenne). Le niveau 0 coupe la lumière
   indirecte, les reflets d'écran et la brume volumétrique, et réduit les
   ombres (`rendu.gd:356-406`). Baisser ensuite « Résolution interne (%) »,
   de 77 par défaut à 60 par exemple (minimum 50).
2. Dans « Graphismes », désactiver « Synchronisation verticale » si elle réduit
   trop la fluidité. Garder cette option selon les tests locaux de la carte.
3. Abaisser « Feuillage » ou « Distance des modèles détaillés » si ces pages
   sont disponibles. Les modèles détaillés au-delà de 40 m peuvent être
   remplacés, mais ils sont reconstruits au prochain lancement
   (`reglages_visuels.gd:13`).
4. Pour rester en qualité 1 : page « Graphismes », décocher « Reflets de la rue
   dans l'eau et les vitres » et mettre « Halo autour des lumières (%) » à 0.
   En qualité 0, les reflets d'écran sont déjà coupés.
5. Limiter les images par seconde uniquement si la cadence reste instable.
   Une valeur à 0 signifie illimité.

Ces changements sont immédiats après l'application. N'écrasez pas un profil
plus rapide que nécessaire : comparer chaque modification séparément.

« Résolution interne » n'est pas un résultat de mesure FPS : aucun nombre
de FPS n'est garanti sur une carte graphique non testée.

## 5. Les réglages F2 sont perdus ou ne s'appliquent pas

**Symptôme** : F2 ouvre l'atelier, mais les modifications disparaissent au
redémarrage, ou les réglages semblent enregistrés sans l'être.

**Cause vérifiée** : les réglages utilisent un profil local distinct de la
sauvegarde de progression :
`user://ville_vivante_config.json`. Le fichier est limité à 256 000 octets.
Sa migration reprend les profils des versions 1 et 2 ; un profil rejeté conserve
les valeurs par défaut validées. Voir `game_config.gd:181-201`.

**Solution** :

1. Ouvrir F2.
2. Modifier les réglages dans la page voulue.
3. Appuyer sur **Enregistrer**. « Rétablir cette page » ou « Tout rétablir »
   prépare seulement un brouillon : il faut encore enregistrer
   (`config_editor.gd:105-106`).
4. Fermer puis relancer le jeu. Les réglages doivent être relus au démarrage.
5. Si un profil apparaît invalide, corriger le champ nommé dans le message.
   Le fichier complet est refusé pour un réglage hors limites ; les anciennes
   valeurs validées ne sont pas appliquées comme mélange partiel.

Pour isoler un ancien profil sans effacer tous les réglages :

1. Quitter le jeu.
2. Dans le dossier des données utilisateur de Godot, retrouver un fichier nommé
   `ville_vivante_config.json`. Sur une installation standard sous Windows,
   il peut se trouver près de
   `%APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D`. Vérifier le dossier
   réel avant toute opération.
3. Renommer ce fichier, par exemple
   `ville_vivante_config.json.bak`, puis relancer le jeu.
4. Lorsqu'une configuration propre fonctionne, remettre les réglages souhaités
   depuis F2 et enregistrer. Ne pas supprimer l'ancien fichier si vous souhaitez
   garder une copie de repli.

Le statut « persistance des réglages » (C5) désigne cette fonction dans l'audit
d'accessibilité. Le carnet est une fonction différente (C4). Citer le sujet
évite toute ambiguïté si les numéros changent.

## 6. Les tests échouent ou ne démarrent pas

**Symptôme** : un test Godot, Python ou le script complet échoue avant
d'afficher un résultat.

**Solution** :

1. Vérifier que Godot 4.8 est accessible avec `GODOT`.
2. Depuis la racine, lancer le script complet :

```sh
GODOT=chemin/vers/godot bash scripts/verifier-ville.sh
```

3. Pour un test lancé seul, ajouter `-- --verify` comme le fait le script, sauf
   lorsqu'un test n'ouvre pas la scène principale :

```sh
godot --headless --path prototypes/ville_3d --script test_rendu.gd -- --verify
```

4. Conserver le texte complet de l'erreur. Ne pas supprimer le profil réel :
   les tests doivent utiliser leurs propres chemins ou profils temporaires
   lorsque cela est prévu.
