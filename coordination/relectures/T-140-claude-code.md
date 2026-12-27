# Relecture de T-140, guide de dépannage (deuxième passage)

- Branche : `copilot/local`
- Commit relu : `cced67cbca318c2c61742142b01ab1e3cd9c7663`
- Relecteur : claude-code, le 27 décembre 2026
- Relecture précédente : refus de `689e567`, publiée dans `81d5919`
- **Verdict : refusé.** Les six corrections demandées sont faites. Mais un conseil du guide fait perdre au joueur tous ses réglages, et deux affirmations sont fausses. Trois textes à recopier suffisent.

## Méthode

Lecture de `docs/DEPANNAGE.md`, comparé au code du même commit. Les chemins du code partent de `prototypes/ville_3d/`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal. Les commandes du guide n'ont pas été exécutées.

## Suivi du premier refus

| Point | État |
|---|---|
| 1. Exposition jamais à 0 | corrigé |
| 2. Départ à 11 h 42, heure non réglable | corrigé |
| 3. Qualité 0, halo en pourcentage | corrigé |
| 4. Noms des boutons de rétablissement | corrigé |
| 5. C4 devenu C5 | corrigé |
| 6. Symptôme de « Godot absent » | corrigé |

## Corrections demandées

1. **Le conseil sur un profil invalide efface les réglages du joueur** (§3, lignes 117-119 ; §5, lignes 177-179). Quand le profil est refusé au démarrage, le jeu garde les valeurs par défaut (`game_config.gd:21-22,150-154`). F2 affiche donc ces valeurs, pas celles du fichier (`world.gd:566-568`) : il n'y a rien à y corriger. « Enregistrer » remplace alors tout l'ancien fichier par ces valeurs (`world.gd:586`, `game_config.gd:195-206`). « L'atelier garde les réglages valides » est faux aussi, et contredit le §5.

   Ce défaut existait déjà en partie dans la version précédente, et ma première relecture ne l'avait pas vu.

2. **Les fichiers `.import` ne sont pas ignorés par Git** (§1, lignes 14-15). `.gitignore:1` contient `.godot/`. Aucune règle ne vise les `.import`, et ils sont présents dans la copie du commit, par exemple `materiaux/beton_couleur.jpg.import`. C'est le dossier `.godot/`, avec les ressources importées, qui manque après un clonage.

3. **La distance des modèles détaillés agit tout de suite** (§4, lignes 142-145). Elle est relue pendant la partie (`world.gd:149-155`) et rien n'est reconstruit au lancement suivant. Le guide se contredit d'ailleurs à la ligne 152. Seul « Bâtiments et arbres détaillés », dans « Rue et enseignes », attend le prochain lancement (`config_editor.gd:573`). Les noms des réglages sont aussi à corriger.

## Textes à recopier

### Point 1

Remplacer les lignes 117-119 par :

```md
3. Si F2 affiche une erreur de profil dès son ouverture, ne pas enregistrer :
   suivre d'abord le **§5**, « Profil refusé au démarrage ».
```

Remplacer les lignes 177-179 par :

```md
5. Si un message refuse une valeur au moment d'enregistrer, corriger le
   réglage nommé, puis enregistrer de nouveau. Rien n'a été écrit entre-temps.

### Profil refusé au démarrage

Un seul réglage hors limites fait refuser tout le fichier. Le jeu démarre
alors avec les valeurs par défaut, et F2 affiche l'erreur avec ces valeurs,
pas avec les vôtres. **Ne pas appuyer sur « Enregistrer »** : l'ancien fichier
serait remplacé et vos réglages perdus.

1. Noter le message, fermer l'atelier sans appliquer et quitter le jeu.
2. Copier `ville_vivante_config.json` ailleurs (dossier indiqué plus bas).
3. Dans le fichier d'origine, corriger la valeur nommée par le message, puis
   relancer le jeu. Les pourcentages de la page « Graphismes » y sont écrits
   en fraction : 50 % s'écrit `0.5`.
4. Si le fichier est illisible ou l'erreur introuvable, le renommer et repartir
   des valeurs par défaut, comme ci-dessous.
```

### Point 2 : remplacer les lignes 13-15

```md
**Cause vérifiée** : le dépôt doit être importé une première fois avec Godot
4.8. Le dossier `.godot/`, qui contient les ressources importées, est ignoré
par Git (`.gitignore:1`) : il manque après un clonage et Godot le recrée.
```

### Point 3 : remplacer les lignes 142-145

```md
3. Baisser « Densité du feuillage (%) » (page « Graphismes ») et « Distance
   d'affichage des modèles détaillés (m) » (page « Modèles détaillés »), de 40
   par défaut (`reglages_visuels.gd:13`). Au-delà de cette distance, des
   silhouettes simples les remplacent. L'effet est immédiat après
   enregistrement.
```

## Remarques non bloquantes

1. **Trois phrases sont difficiles à comprendre** et peuvent être supprimées : « Revenir à l'opération précédente dès que sa version est vérifiable » (lignes 50-51), « Les doubles lignes de commande… » (lignes 68-69) et « N'écrasez pas un profil plus rapide que nécessaire » (lignes 152-153). Pour la dernière, garder seulement « Changer un réglage à la fois pour comparer ».
2. **Le paragraphe C4/C5** (lignes 195-197) n'aide pas un joueur, et l'audit cité n'est pas dans cette branche. À supprimer.
3. **« Solutions vérifiées »** (ligne 109) : le repli `gl_compatibility` n'a pas été exécuté, d'après le bilan de l'auteur. Écrire « Solutions », et préciser que ce repli n'a pas été essayé.

## Points vérifiés et exacts

- Commande d'import identique au README ; `project.godot:12,14` ; nom du dossier de profil tiré de `project.godot:4`.
- Départ à 702 minutes (`world.gd:22`) et rythme par défaut d'une journée par heure.
- Qualité, résolution interne, exposition, saturation, halo et reflets (`rendu.gd:12-18,30,356-406`).
- Limite de 256 000 octets et migration des versions 1 et 2 (`game_config.gd:49-80,185`).
- `test_rendu.gd -- --verify` et usage de `GODOT` (`scripts/verifier-ville.sh:5,32`).

## Limites de cette relecture

- Seul `docs/DEPANNAGE.md` est jugé. Les autres documents du diff relèvent d'autres tâches.
- La perte des réglages est établie en lisant le code, pas reproduite dans le jeu.
- Le repli graphique et l'emplacement réel du profil restent à essayer sur une machine.
