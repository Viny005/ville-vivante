# Fluidité avant et après l'allègement des personnages (T-176)

**État : aucune mesure faite.** Le passage du 27 décembre 2026 n'avait pas de terminal : ni Godot, ni git. Ce document prépare l'essai et ne permet encore aucune conclusion sur le gain.

## Ce qui est comparé

| | Commit | Contenu |
|---|---|---|
| Avant | `cd26ffb` (PR 45) | Personnages détaillés |
| Après | `c18e2ba` (PR 46, T-175) | Au-delà de 10 m, chaque personne est affichée en une seule pièce |
| Banc | `c25e1d5` (PR 30) | `mesurer_fluidite.gd`, le même fichier pour les deux |

D'après sa description, la PR 46 contient la PR 45 et n'ajoute qu'un commit. L'écart mesuré viendrait donc de l'allègement seul ; l'étape 1 le vérifie.

Conditions : ordinateur de Merveil, 1920x1080, qualités basse (0) et moyenne (1), rue de jour et pluie de nuit.

## Repère déjà publié

Relevé de la PR 30 sur `c25e1d5`, Intel Iris Xe, 1920x1080, qualité basse, rue de jour : 16,5 puis 16,2 images par seconde. Il porte sur un autre commit et ne remplace pas la mesure « avant ».

## Déroulé

Ces commandes n'ont pas été exécutées. Le déroulé publié dans l'issue 10 n'était pas dans l'extrait fourni à ce passage : s'il diffère, c'est lui qui compte.

1. Depuis la racine du dépôt, contrôler les commits et trouver le banc :

```powershell
git log --oneline cd26ffb..c18e2ba
git ls-tree -r --name-only c25e1d5 | Select-String mesurer_fluidite
```

2. Créer deux copies de travail, sans changer de branche :

```powershell
git worktree add --detach .godot/mesures/avant cd26ffb
git worktree add --detach .godot/mesures/apres c18e2ba
```

3. Dans chaque copie, reprendre le même banc, avec le chemin trouvé à l'étape 1 :

```powershell
git -C .godot/mesures/avant checkout c25e1d5 -- <chemin du banc>
git -C .godot/mesures/apres checkout c25e1d5 -- <chemin du banc>
```

4. Lire l'en-tête du banc : options de qualité, d'heure et de pluie, fichiers dont il dépend. Seules `--verify` et `--postes` sont connues ici, citées dans `ALLEGEMENT_MODELES.md`.
5. Importer chaque projet avec `--headless --import`, puis faire un lancement non compté pour préparer les shaders.
6. Brancher l'ordinateur, fermer les autres programmes et garder la fenêtre visible.
7. Pour chaque situation, faire trois essais par version en alternant : avant, après, avant, après, avant, après. Trois minutes au plus par lancement ; un blocage se note comme un échec.
8. Remplir les tableaux, puis retirer les copies avec `git worktree remove`.

## À contrôler avant de conclure

- Le banc se charge sans erreur sur les deux commits, qui ne partent pas forcément de la PR 30. S'il faut l'adapter, utiliser la même adaptation des deux côtés et la noter ici.
- Taille réelle, qualité appliquée, caméra, heure, météo et nombre de personnes sont identiques.
- La synchronisation verticale est dans le même état. Active, elle peut cacher un gain.
- La distance d'allègement est bien de 10 m dans la version « après ».
- « Pire image » garde la définition du banc, à recopier ici.

## Résultats

Contexte à noter : carte graphique, pilote, version de Godot, moteur de rendu, synchronisation verticale, date.

Médiane des trois essais, avec le minimum et le maximum entre parenthèses.

| Qualité | Situation | Version | Images par seconde | Pire image (ms) | Appels de dessin |
|---|---|---|---|---|---|
| Basse | Rue de jour | avant | non mesuré | non mesuré | non mesuré |
| Basse | Rue de jour | après | non mesuré | non mesuré | non mesuré |
| Basse | Pluie de nuit | avant | non mesuré | non mesuré | non mesuré |
| Basse | Pluie de nuit | après | non mesuré | non mesuré | non mesuré |
| Moyenne | Rue de jour | avant | non mesuré | non mesuré | non mesuré |
| Moyenne | Rue de jour | après | non mesuré | non mesuré | non mesuré |
| Moyenne | Pluie de nuit | avant | non mesuré | non mesuré | non mesuré |
| Moyenne | Pluie de nuit | après | non mesuré | non mesuré | non mesuré |

## Lire les résultats

- Si les fourchettes « avant » et « après » se recouvrent, écrire « pas de gain démontré ».
- Moins d'appels de dessin sans gain d'images par seconde : la limite est ailleurs. Voir les pistes de `PROFILAGE_AKWA.md`.
- Les véhicules (PR 48) et les routes (PR 52) ne sont pas dans cette comparaison. Une demande de l'issue 10 veut joindre les routes à T-176 : les mesurer à part, pour ne pas mélanger deux effets.
