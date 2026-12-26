# Relecture de T-018, quartier populaire de Bépanda

- Pull request : #18, branche `claude/quartier-populaire-douala`
- Commit relu : `9681809d233a3931b30566d84ddfc2cbf2dd6dd6`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Une correction bloquante, deux corrections demandées.

## Méthode

**Relecture du code seulement : aucun test n'a été lancé.** Ce passage n'avait pas de terminal, donc ni Godot ni Python. Les 21 contrôles annoncés n'ont pas été reproduits. Les constats 1 à 3 viennent de la lecture de toute la chaîne d'appel ; leur effet à l'écran reste à constater dans Godot.

Lus : les scripts, shaders et réglages du diff, `test_quartier.gd`, `extraire.py`, et les fichiers appelés (`world.gd`, `monde_interface.gd`, `street_cast.gd`, `resident_sim.gd`, `rendu.gd`, `interface/`). Deux des quatre captures ont été regardées (canal et nuit).

Les chemins ci-dessous partent de `prototypes/ville_3d/`.

## À corriger

### 1. Bloquant : la carte (touche M) provoque une erreur de script à Bépanda

- `quartiers/bepanda.gd:141` met `trajet["itineraire"] = ""`.
- `interface/ecrans/carte.gd:29` lit `maquette.donnees.itineraires[trajet.itineraire].points`. La seule protection est `trajet.is_empty()`, et le trajet n'est pas vide : il contient l'arrivée, le détail et les prix.
- `carte.json` ne contient que `akwa_bonapriso` et `akwa_deido`. La clé vide n'existe pas.

`construire()` s'arrête donc à la ligne 29. `dessiner()` s'arrête ensuite à la ligne 42, à chaque image : ni noms de quartiers, ni destination, ni prix, ni « Données © contributeurs OpenStreetMap » (ligne 99). Ce crédit est pourtant obligatoire. On arrive au même écran depuis le carnet, par les onglets.

Aucun test ne le voit : `test_atelier.gd:216` ouvre la carte à Akwa, et `test_quartier.gd` ne l'ouvre jamais.

**Correction proposée** : dans `carte.gd`, ne tracer le ruban et le repère d'arrivée que si `itineraires.has(trajet.itineraire)`, et garder les prix. Ajouter à `test_quartier.gd` l'ouverture de la carte avec M. L'erreur fera échouer `verifier-ville.sh`, qui cherche `SCRIPT ERROR`.

### 2. Les habitants suivent les coupures des commerces, pas celles de l'habitat

- `world.gd:308` appelle `set_power(quartier, … "commerces" …)`, puis `residents.tick()` ligne 312.
- `quartiers/bepanda.gd:137` rétablit la valeur de « cour » après `super(delta)`, donc après le calcul des habitants.

Pendant `tick()`, l'état lu est toujours celui des commerces. Cela contredit le commentaire de la ligne 136 et `docs/QUARTIER_BEPANDA.md`.

Cela se produit avec les réglages de départ : le « Délestage de midi » (commerces, premier lundi, 12:00 à 12:35) touche les activités électriques à Bépanda, alors que l'interface et les lampes y indiquent du courant. À l'inverse, une coupure réglée sur « Habitat » n'atteint pas les activités des habitants.

**Correction proposée** : une variable `secteur_courant` dans `world.gd`, « commerces » par défaut et « cour » à Bépanda, à la place de la correction après coup. Contrôle à ajouter : une coupure « cour » change l'activité d'un habitant, une coupure « commerces » ne la change pas.

### 3. Baisser le nombre d'habitants dans F2 ne retire personne

La documentation classe ce réglage « En direct ». `apply_modules()` change seulement `residents.limit`, et `street_cast.gd:264` ne s'en sert que pour ajouter des corps. Ceux qui sont déjà là restent jusqu'à ce que leur emploi du temps les fasse partir. Avec 0, la rue reste donc peuplée.

Le contrôle final de `test_quartier.gd` vérifie `limit==3`, pas le nombre de personnes présentes.

**Correction proposée** : faire partir les habitants en trop, hors de vue du joueur, et contrôler `cast.size()`. Sinon, écrire dans la documentation que la baisse est progressive.

## Remarques non bloquantes

- **Fuite** : `acteur["abri"]` n'est remis à zéro que pour les marcheurs et les personnes qui partent (`habitants_quartier.gd`, `_drive`). Un habitant immobile qui fuit une seconde fois reprend l'ancien abri, même s'il est près du nouveau danger.
- **Reconstruction du décor** : étals, arbres, clôtures et poteaux peuvent changer de place sans que les personnages soient déplacés. Risque de se retrouver dans un obstacle, non vérifié. Le test ne contrôle que `is_on_floor()`, après avoir réduit le nombre d'étals.
- **Provenance** : les quatre modèles de `quartiers/accessoires/` semblent venir de `tools/concepts_blender/accessoires.py`, qui porte les mêmes noms. Je n'ai trouvé aucune fiche de licence qui les cite. Une ligne suffit.
- **Périmètre** : `world.gd`, `monde_interface.gd`, `reglages/registre.gd`, `test_quartier.gd`, `scripts/verifier-ville.sh` et `tools/quartiers/` ne figurent pas dans les fichiers de la tâche. La pull request annonce les fichiers communs ; il reste à compléter la fiche, avec `interface/ecrans/carte.gd` si la correction 1 y est faite.

## Points vérifiés à la lecture

- Akwa garde `quartier = "akwa"` et la même origine de carte. Avec `sol_en_relief` à 0, les formules de `facade.gdshader` redonnent les valeurs d'avant.
- La grille du relief est cohérente : 341 points pour 2 × 170 m, et 697 686 octets pour six valeurs par point.
- Après une reconstruction, `rendu.gd` relit la liste des lampes ; il ne garde pas les anciennes.
- Données, attribution et licence ODbL sont décrites. Les parties inventées sont signalées clairement.
- Les limites de fluidité sont annoncées, sans chiffre inventé.

## Pour accepter

1. Corriger la carte et ajouter son contrôle.
2. Corriger le secteur électrique et ajouter son contrôle.
3. Retirer les habitants en trop, ou corriger la documentation.
4. Relancer `scripts/verifier-ville.sh` avec Godot 4.8 sur le nouveau commit et donner le résultat.

La #34 contient les commits de cette branche : y reporter les corrections.
