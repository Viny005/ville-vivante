# Validation documentaire de Douala — schéma v1

Cet outil Python standard lit **sans modifier** le fichier ../douala_sectors.json.
Il ne télécharge aucune source, n'attribue aucune coordonnée, ne construit
aucune carte et n'affirme pas avoir vérifié les documents distants.

## Exécuter

Depuis ce dossier :

    python -B validate_sectors.py
    python -B -m unittest -v test_validate_sectors.py

Le CLI retourne 0 pour un catalogue documentaire valide, 1 pour un fichier
absent/illisible/invalide, 2 pour un catalogue valide mais non routable si
--require-runtime est demandé. Ce dernier contrôle doit empêcher de traiter
accidentellement le catalogue v1 comme une carte opérationnelle. Le rapport
JSON donne la qualification et les limites.

Une comparaison facultative avec une ancienne version documentaire v1
permet de bloquer la disparition des identifiants :

    python -B validate_sectors.py nouveau.json --baseline precedent.json

Cette comparaison préserve les IDs, mais n'établit pas à elle seule qu'une
modification de libellé conserve le même lieu : toute migration d'identité
nécessite un contrôle documentaire. Une future migration géographique devra
définir un nouveau contrat et des règles explicites de versionnement.

## Résultat sur le catalogue privé fourni

- 6 arrondissements (les six identifiants du catalogue sont stables).
- 38 références de noms documentés dans le fichier, 19 sources déclarées.
- 9 corridors candidats, dont les références, les types de preuve et les
  sources sont contrôlés, mais **aucune adjacence routable n'est attestée**.
- 3 demandes non résolues, notamment PK30, Somewhere/Someware et autres PK.
- 1 lieu fictif explicitement non géoréférencé.
- **0 géométrie importée, 0 arête routable.** Limites administratives, CRS,
  ancrage et données géographiques ne sont pas importés.
- Proposition de streaming uniquement : les anneaux ont un ordre valide,
  le format d'ID de tuile est cohérent et les tableaux runtime restent vides.

Les contrôles de coordonnées et de limites appliquent donc le contrat réel
du schéma v1 : la géométrie doit rester null, les lieux non navigables, les
identifiants de tuiles runtime vides et la provenance ne doit pas revendiquer
un import non effectué. Même une coordonnée numériquement valide n'est pas
acceptée sans changement de phase. Aucun périmètre numérique de Douala n'a
été inventé.

**42 tests Python réussis**, incluant des corruptions de schéma, IDs, limites,
preuves, références de corridors, coordonnées, tuiles, ancrages et
tentatives de promotion fiction → réalité / documentation → runtime.
Les sources citées sont contrôlées syntaxiquement et par catégorie uniquement ;
leur authenticité, leur actualité et leur contenu restent à confirmer.

validation_catalogue.json et validation_tests.log conservent les résultats.
