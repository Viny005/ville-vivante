# Jouer sous Windows

Version d'essai pour Windows 10 ou 11, 64 bits. Godot n'est pas nécessaire.

**Télécharger** : ouvrir la [liste des fabrications de la version commune](https://github.com/Viny005/ville-vivante/actions/workflows/construire-windows.yml?query=branch%3Adeveloppement%2Fregles-missions+is%3Asuccess), cliquer sur la première ligne, puis sur `VilleVivante-Windows-…` en bas de la page, partie « Artifacts ». Il faut être connecté à GitHub. Les fichiers disparaissent après 90 jours.

Les fabrications des pull requests ne sont pas dans cette liste : leur code n'est pas encore relu, elles servent aux essais et durent 7 jours.

## Installer

1. Clic droit sur le fichier .zip téléchargé, puis « Extraire tout ». Prévoir 1,5 Go libres.
2. Ouvrir le dossier obtenu et double-cliquer sur VilleVivante.exe.
3. Windows peut afficher « Windows a protégé votre ordinateur », parce que le jeu n'a pas de signature payante. Si le fichier vient bien de la page GitHub du projet, choisir « Informations complémentaires », puis « Exécuter quand même ».
4. Au premier lancement, l'image peut mettre un moment à apparaître : la carte graphique prépare le rendu.

Pour supprimer le jeu, effacer le dossier. Les réglages F2 restent dans %APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D.

## Commandes

- ZQSD, WASD ou flèches : marcher. Maj : courir. Souris : caméra.
- Tab : téléphone. B : carnet. M : carte.
- E : examiner ou accepter. G : saluer. H et N : répondre ou décliner.
- C : changer de protagoniste. F2 : réglages. Échap : libérer la souris. Alt+F4 : quitter.

## En cas de problème

- Écran noir ou fermeture immédiate : mettre à jour le pilote de la carte graphique.
- Toujours rien : dans le dossier du jeu, taper cmd dans la barre d'adresse, puis lancer
  VilleVivante.exe --rendering-method gl_compatibility
  L'image sera moins belle, mais demande moins à la carte graphique.
- Jeu lent : F2, page « Graphismes », baisser la qualité.
- Pour signaler un défaut, joindre le fichier godot.log du sous-dossier logs, dans le dossier des réglages.

## Fabriquer

GitHub Actions fabrique le jeu à chaque changement de `developpement/regles-missions`. Sur un ordinateur Linux, ou Windows avec Git Bash :

```sh
GODOT=chemin/vers/godot bash scripts/construire-windows.sh
```

Installer d'abord les modèles d'export de Godot 4.8 : éditeur Godot, menu « Éditeur », « Gérer les modèles d'exportation ». Les réglages d'export sont dans `prototypes/ville_3d/export_presets.cfg`. Un nouveau type de fichier lu directement par le jeu, autre que `.json` ou `.bin`, doit être ajouté à `include_filter`.

## Ce qui est contrôlé

| Contrôle | Où |
|---|---|
| Chaque modèle, texture, police, script et donnée s'ouvre depuis le fichier exporté | Linux, sans affichage |
| Le jeu exporté tourne 300 images sans erreur, en mode d'essai | Linux, sans affichage |
| Le même fichier démarre sous Windows en mode normal, puis y dessine la rue en Direct3D 12, sans erreur | Windows Server 2025, sans carte graphique |

L'image prise sous Windows est jointe à chaque exécution, sous le nom `essai-sous-windows`.

**Restent à vérifier sur un vrai ordinateur** : la fluidité, le rendu sur une carte graphique avec Vulkan, le son, la souris, la manette et l'avertissement de Windows.
