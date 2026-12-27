# Relecture de T-140, guide de dépannage

- Branche : `devin/local`
- Commit relu : `689e567c64210dee8241948d5b40f8b6af12bbf5`
- Relecteur : claude-code, le 27 décembre 2026
- **Verdict : refusé.** Le guide est bien organisé et la plupart des citations sont exactes. Mais une cause présentée comme vérifiée est fausse, et plusieurs solutions ne peuvent pas marcher. Les textes corrigés sont fournis plus bas.

## Méthode

Lecture de `docs/DEPANNAGE.md`, puis comparaison avec le code et les documents du même commit. Les chemins du code partent de `prototypes/ville_3d/`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal. Les commandes du guide n'ont donc pas été exécutées. La livraison ne modifie aucun fichier du jeu.

## Critère de la fiche

| Sujet | Symptôme | Cause vérifiée | Solution |
|---|---|---|---|
| Import | oui | oui | oui |
| Godot absent | trop vague (point 6) | oui | oui |
| Écran noir | oui | **une fausse, une mal décrite** (points 1 et 2) | **une impossible** (point 2) |
| Lenteur | oui | oui, sauf remarque 3 | **la première ne change rien** (point 3) |
| Réglages F2 perdus | oui | oui | oui, avec un bouton et un renvoi à corriger (points 4 et 5) |

## Corrections demandées

1. **L'exposition ne peut pas être à 0** (§3, lignes 89-90). Son minimum est 50 % (`rendu.gd:15`). Un profil qui contient 0 est refusé en entier (`rendu.gd:73-74`, `game_config.gd:110-112`) et le jeu garde les valeurs par défaut. La saturation peut être à 0, mais elle donne une image en gris, pas un écran noir. Aucun des deux n'explique donc le symptôme.
2. **La nuit n'explique pas un écran noir au lancement, et on ne peut pas avancer l'heure** (§3, lignes 85-88 et 101-102). Chaque lancement commence à 11 h 42 (`world.gd:22`, 702 minutes) et l'heure n'est pas enregistrée. Aucune touche ni aucun réglage F2 ne choisit l'heure. La vraie solution est simple : relancer le jeu.
3. **La première solution contre la lenteur ne change rien** (§4, lignes 134-137). La qualité 1 est déjà la valeur par défaut (`rendu.gd:12`). Il faut descendre à **0 (basse)**, jamais cité : ce niveau coupe la lumière indirecte, les reflets d'écran, la brume volumétrique et le MSAA, et réduit les ombres (`rendu.gd:361,372,375,389-391,402`). À la ligne 142, « décocher Halo » est impossible : c'est un pourcentage, à mettre à 0 (`rendu.gd:18,385`).
4. **Le bouton « Rétablir les réglages par défaut » n'existe pas** (§5, lignes 157-158). L'atelier affiche « Rétablir cette page » et « Tout rétablir » (`config_editor.gd:105-106`). L'erreur vient de `docs/CONFIGURATION_ET_EVENEMENTS.md:17`, qui est dépassé sur ce point.
5. **C4 est devenu C5** (§5, lignes 179 et 195). C'était juste à ce commit, mais l'audit accepté ensuite (T-135, `5ced54f`) classe l'enregistrement des réglages en C5. C4 y désigne le Carnet. Citer le sujet plutôt que le numéro évite que cela se reproduise.
6. **« Godot absent » n'a pas de symptôme reconnaissable** (§2, ligne 45). « Impossible de lancer le jeu 3D » ne permet pas de distinguer un Godot non installé d'un Godot installé mais absent du PATH, un cas courant sous Windows.

## Textes à recopier

### Point 1 : remplacer les lignes 89-92

```md
- **Réglages graphiques** : ils peuvent assombrir ou ternir l'image, pas la
  rendre noire. L'exposition descend au plus à 50 % (`rendu.gd:15`) et une
  saturation à 0 donne une image en gris (`rendu.gd:17`). Un profil hors de
  ces limites est refusé en entier (voir §5).
```

### Point 2 : remplacer les lignes 85-88

```md
- **Nuit dans le jeu** : chaque lancement commence à 11 h 42
  (`world.gd:22`). La nuit n'explique donc pas un écran noir au lancement.
  Avec la durée par défaut, une journée par heure réelle, elle tombe après
  environ un quart d'heure de jeu. Une coupure de courant éteint aussi les
  lampadaires de son secteur (`docs/CONFIGURATION_ET_EVENEMENTS.md`).
```

et les lignes 101-104 :

```md
3. Si l'image s'est assombrie en cours de partie, lire l'heure affichée. La
   nuit, attendre le matin ou relancer le jeu, qui repart à 11 h 42 (la
   partie en cours n'est pas sauvegardée). Aucun réglage ne choisit l'heure.
4. Si l'image est seulement trop sombre ou grise : F2 → « Graphismes » →
   « Rétablir cette page », puis « Enregistrer ».
```

### Point 3 : remplacer les lignes 134-137

```md
1. Page « Graphismes » : mettre « Qualité graphique » sur **0 (basse)**. La
   valeur par défaut est déjà 1 (moyenne). Le niveau 0 coupe la lumière
   indirecte, les reflets d'écran et la brume volumétrique, et réduit les
   ombres (`rendu.gd:356-406`). Baisser ensuite « Résolution interne (%) »,
   de 77 par défaut à 60 par exemple (minimum 50).
```

et les lignes 142-143 :

```md
4. Pour rester en qualité 1 : page « Graphismes », décocher « Reflets de la
   rue dans l'eau et les vitres » et mettre « Halo autour des lumières (%) »
   à 0. En qualité 0, les reflets d'écran sont déjà coupés.
```

### Point 4 : remplacer la phrase des lignes 157-158

```md
« Rétablir cette page » et « Tout rétablir » préparent seulement un
brouillon : il faut encore enregistrer (`config_editor.gd:105-106`).
```

### Point 5 : remplacer « classé C4 » (ligne 179) et « la correction C4 » (ligne 195)

```md
classé « persistance des réglages » (C5)
```

```md
la correction « persistance des réglages » (C5)
```

### Point 6 : remplacer la ligne 45

```md
**Symptôme** : le terminal répond que `godot` n'est pas reconnu ou est
introuvable, ou Windows ne sait pas avec quoi ouvrir `project.godot`.

Si Godot est déjà téléchargé, il n'est sans doute pas dans le PATH : donner
son chemin complet. Dans PowerShell :

`& "C:\chemin\vers\Godot.exe" --path prototypes/ville_3d`
```

## Remarques non bloquantes

1. **`--rendering-method gl_compatibility` n'a pas été essayé.** Le bilan de devin dit que le guide le déclare, mais le guide ne le dit pas. L'ajouter à la solution 2 du §3. « La cause la plus fréquente hors du projet » (ligne 100) n'a pas de source : écrire « une cause possible ».
2. **`verifier-ville.sh` ne passe pas `--verify` à tous les tests** (ligne 175). Ceux qui n'ouvrent pas la scène principale s'en passent. Le conseil le plus sûr est de lancer ce script, ou d'ajouter `-- --verify` à tout test lancé seul.
3. **« Le levier le plus efficace »** (lignes 126-127) n'est pas mesuré, comme le rappelle le guide lui-même quelques lignes plus haut. FSR 2 est actif à toute échelle en Forward+ (`rendu.gd:397-400`), pas seulement sous 100 %.
4. **Dossier du profil** (ligne 162) : le nom est connu, autant l'écrire. D'après `project.godot:4`, ce serait `%APPDATA%\Godot\app_userdata\Ville Vivante - Akwa en 3D`. À confirmer sur une vraie machine.
5. **Supprimer le profil efface tous les réglages** (§3, solution 5, et §5, solution 2). Conseiller plutôt de le renommer, pour pouvoir le remettre.

## Points vérifiés et exacts

- Import : `.gitignore:1`, commande identique au README, durée annoncée par `docs/MODE_EMPLOI.md` §1.
- Pas de `export_presets.cfg` à ce commit ; alternative `Akwa.html` conforme au README.
- `project.godot:12,14` ; repli hors Forward+ (`rendu.gd:90-91,348`).
- Distance de 40 m (`reglages_visuels.gd:13`), limites de 0 à 150 m, bâtiments détaillés au prochain lancement.
- Profil : emplacement, lecture au démarrage, refus d'un profil invalide avec message dans l'atelier (`world.gd:567-568`), limite de 256 000 octets, migration des versions 1 et 2.
- Écran « Réglages » non enregistré : confirmé par `docs/CONFIGURATION_ET_EVENEMENTS.md:72`.

## Limites de cette relecture

- Seul `docs/DEPANNAGE.md` est jugé. `docs/ACCESSIBILITE.md`, dans le même diff, relève de T-135.
- Le comportement de Godot sans Vulkan et l'emplacement réel de `user://` n'ont pas été vérifiés sur une machine.
