# Allègement des personnages et des véhicules

Tâche T-158. L'outil `tools/allegement/` fabrique, **à côté** des modèles du jeu, une version proche aux matières réunies et une version éloignée simplifiée. Les remplacer dans le jeu est la tâche T-155.

> **État : écrit, jamais exécuté.** Le poste qui l'a écrit n'avait pas de terminal. Ni les tests, ni l'essai sur un passant et un véhicule de `40124e1`, ni les captures n'ont été faits. La partie « À exécuter » donne les commandes.

## Point de départ

Relevé dans l'en-tête des fichiers de la branche `claude-code/local`, **pas** de `40124e1`, dont les modèles ont été régénérés.

| Modèle | Surfaces | Matières | Triangles |
|---|---|---|---|
| `vehicules/taxi.glb` | 114 | 37 | non relevé |
| `personnages/passant_joel.glb` | 9 | 9 | 51 494 |

Chaque surface visible coûte au moins un appel de dessin, et d'autres pour les ombres. Le gain se trouve donc surtout dans les surfaces des véhicules. Godot simplifie déjà les triangles au loin lors de l'import, mais il ne réunit pas les surfaces.

## Ce que fait l'outil

| | Version proche `_pres.glb` | Version éloignée `_loin.glb` |
|---|---|---|
| Triangles | tous conservés, sinon rien n'est écrit | objectif de 6 000, réglable |
| Matières | réunies dans un atlas, sauf celles que le jeu modifie | réunies, sauf peinture, feux rouges et ampoules |
| Pièces | roues, ouvrants et vitres restent séparés | une seule maille |
| Expressions | conservées | retirées |
| Dégâts | conservés | conservés |
| Vitres | transparentes | opaques, habitacle retiré |
| Animations du squelette | conservées | conservées |
| Textures | 4 096 pixels au plus pour l'atlas | 512 pixels au plus |

La simplification réunit les sommets voisins et garde, dans chaque groupe, le sommet d'origine le plus fidèle à la surface. Les os et les dégâts restent donc valables.

## À exécuter

Il faut Python avec `numpy` et `Pillow`, et Godot 4.8 avec un affichage. Blender n'est pas nécessaire. Depuis la racine du dépôt, en PowerShell :

```powershell
# 1. Tests de l'outil
python -m unittest discover -s tools/allegement -v

# 2. Modèles de 40124e1, sans changer de branche
#    (.godot est ignoré par git : rien de ces essais n'est publié)
$t = "$PWD\.godot\allegement"
New-Item -ItemType Directory -Force $t | Out-Null
git archive -o "$t\visages.zip" 40124e1 prototypes/ville_3d/modeles
Expand-Archive "$t\visages.zip" "$t\visages" -Force
$m = "$t\visages\prototypes\ville_3d\modeles"
$s = "$t\sortie"

# 3. Production et mesures
python tools/allegement/allegement.py produire "$m\personnages\passant_joel.glb" $s --profil personnage
python tools/allegement/allegement.py produire "$m\vehicules\taxi.glb" $s --profil vehicule

# 4. Images de près et de loin, avant et après
& $env:GODOT --path tools/allegement/apercu --script res://captures.gd --quit-after 3000 -- "$s\images" "$m\vehicules\taxi.glb" "$s\taxi_pres.glb" "$s\taxi_loin.glb"
& $env:GODOT --path tools/allegement/apercu --script res://captures.gd --quit-after 3000 -- "$s\images_joel" "$m\personnages\passant_joel.glb" "$s\passant_joel_pres.glb" "$s\passant_joel_loin.glb"

# 5. Écart entre deux images
python tools/allegement/allegement.py comparer "$s\images\taxi_detail.png" "$s\images\taxi_pres_detail.png"
```

Arrêter Godot au bout de trois minutes s'il ne rend pas la main.

T-158 est remplie quand :

1. les tests passent ;
2. ce document contient les surfaces et triangles avant et après, pour les deux modèles de `40124e1` ;
3. les images de près avant et après ont été regardées, sans différence gênante.

## Points à vérifier en priorité

- **Matières de `40124e1`.** La peau, les yeux, les cheveux et les tissus y ont leurs propres shaders, que ce poste n'a pas pu lire. S'ils sont choisis par nom de matière, réunir les vêtements les ferait perdre. Relancer alors avec `--garder-matiere "*nom*"`, autant de fois que nécessaire.
- **Vernis et reflets.** Un atlas ne garde pas `clearcoat` ni `specular`. L'outil liste les matières touchées et les écrit dans `_mesures.json`.
- **Poils et cils.** Les seuils de découpe sont ramenés à 0,5. Regarder le bord des cheveux.
- **Coutures.** Chaque case de l'atlas a 4 pixels de marge ; une ligne de couleur peut apparaître à distance moyenne.
- **Doigts et visage de loin.** Ils sont les premiers à se déformer. Augmenter `--triangles` si cela se voit à 25 m.

## Pour T-155

- La version éloignée n'a plus de noeuds `roue_*`, `parebrise` ou `porte_*`. `vehicule_realiste.gd` les lit sans vérifier leur présence : il faut une enveloppe à part, pas un simple changement de fichier.
- Les noms `peinture`, `feu_rouge` et `ampoule` sont conservés. Une berline se teinte donc toujours, et ses feux s'allument.
- Une vitre cassée ou une porte ouverte ne se voit pas sur la version éloignée.
- La distance de bascule est à rendre réglable dans F2, comme les autres réglages du jeu.
- Mesurer le gain dans la rue avec `mesurer_fluidite.gd -- --verify --postes` (PR 30). Référence : 4 781 appels de dessin.

## Fichiers refusés

L'outil s'arrête avec un message si le modèle utilise la compression Draco, des données hors du fichier, plus de quatre os par sommet ou des surfaces sans normales. Il refuse aussi d'écrire dans `prototypes/…/modeles`.
