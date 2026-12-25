# Ville Vivante : archive complète de la pull request 4

Copie du commit `20965ff0143802c4c975da299ad3535d24826d41` de `claude/project-thread-c84qu9`, avec toutes les ressources graphiques. GitHub refuse les fichiers de plus de 100 Mo : l'archive est donc en quatre parties.

1. Télécharger `partie-1.zip` à `partie-4.zip`.
2. Les décompresser **toutes les quatre dans le même dossier**. Chaque partie est un zip normal, il n'y a rien à recoller. Le dossier `ville-vivante` se complète à chaque fois.
3. Avec Godot 4.8, Python et Node.js, depuis `ville-vivante` : `GODOT=chemin/vers/godot bash scripts/verifier-ville.sh`

Résultat attendu : 53 contrôles Python, 17 JavaScript, 507 Godot, aucun échec.

`SHA256SUMS` permet de vérifier les téléchargements : `sha256sum -c SHA256SUMS`.

Cette branche sert seulement au transfert. Ne pas la fusionner : le code à relire est dans la [pull request 4](https://github.com/Viny005/ville-vivante/pull/4).
