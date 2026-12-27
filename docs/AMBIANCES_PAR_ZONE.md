# Un son différent dans chaque zone

Ce module dose l'[ambiance sonore](AMBIANCE_SONORE.md) selon l'endroit où se trouve le personnage. Il est dans `prototypes/ville_3d/ambiances/` et se règle dans F2, page « Sons selon la zone ».

## Akwa

| Zone | Fond | Ce qui la distingue |
|---|---|---|
| Marché et commerces | Rumeur de la ville | Voix et marché à plein volume, pluie forte sur les tôles |
| Bureaux | Ville étouffée par les immeubles | Peu de voix, pas de marché, calme dès le soir |
| Habitations | Voisinage calme | Peu de klaxons, coqs, chiens et insectes, plus vivant le soir |
| Grand axe | Circulation dense | Klaxons et motos-taxis plus nombreux, encore actif la nuit |

Le mélange change peu à peu sur 14 m autour de chaque limite. Après un saut de lieu, il met 2,5 secondes. Le grand axe passe devant les zones qu'il traverse : il domine sur la chaussée et baisse sur le trottoir.

La vie de chaque zone varie entre quatre moments : matin, journée, soir et nuit. Ces dosages sont des choix de jeu, pas des mesures faites à Douala.

## Ajouter un quartier ou une ville

Dans `reglages/zones_sonores.gd` :

1. Ajouter le quartier à `QUARTIERS`, par exemple `"bepanda":"Douala, Bépanda"`.
2. Ajouter ses zones à `defaults().zones` : limites en mètres et ambiance. L'identifiant commence par celui du quartier.
3. Si aucune ambiance ne convient, en ajouter une à `PROFILS` et à `defaults().profils`. Un nouveau fond se déclare aussi dans `FONDS`, et son fichier va dans `ambiances/fichiers/`.

Le quartier actif est lu dans `world.quartier` ; sans cette variable, c'est `akwa`. Un quartier sans zone garde l'ambiance d'origine. Les anciens profils F2 reçoivent les nouvelles zones automatiquement.

## Provenance des trois fonds

Aucun nouvel enregistrement n'a été téléchargé : les fonds viennent de sources déjà utilisées pour les autres sons. Aucun n'a été enregistré à Douala.

- `fond_axe`, `fond_bureaux` : « traffic heavy dense close city big street center throaty mopeds horns Casablanca, Morocco MS » par kyles, https://freesound.org/people/kyles/sounds/451118/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `fond_habitations` : « African Town : BAMAKO » par felix.blume, https://freesound.org/people/felix.blume/sounds/176385/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `fond_habitations` : « Market in Africa, in the small village of Diafarabé (Mali) » par felix.blume, https://freesound.org/people/felix.blume/sounds/173153/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié

```sh
python tools/ambiances/monter.py DOSSIER_DES_SOURCES
```

## Contrôles et limites

- `ambiances/test_ambiances.gd` est lancé par `scripts/verifier-ville.sh`. `tests/test_ambiances.py` vérifie les empreintes et les crédits.
- Équilibre réglé par mesure, pas à l'oreille.
- Les moteurs des véhicules et le groupe électrogène restent placés dans la rue ; leur volume ne dépend pas de la zone.
