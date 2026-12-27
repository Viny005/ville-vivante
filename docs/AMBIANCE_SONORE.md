# Ambiance sonore

La rue s'entend selon le lieu, l'heure, la météo et les gens présents. Tout est dans `prototypes/ville_3d/sons/`, réglable dans F2, page « Sons et ambiance ».

## Ce que l'on entend

| Son | Quand | Placé dans l'espace |
|---|---|---|
| Rumeur de la ville | Toujours ; suit l'affluence du secteur, plus basse la nuit | Non |
| Voix | Selon le nombre de personnes à moins de 24 m | Oui, au milieu d'elles |
| Marché | Secteur des commerces, pendant l'ouverture | Oui |
| Moteurs | Un par véhicule ; le régime suit la vitesse et les rapports. Le vélo est muet | Oui |
| Klaxons | Surtout à l'heure de pointe, de préférence un véhicule arrêté | Oui |
| Motos-taxis | Passages dans les rues voisines | Oui |
| Pluie fine, pluie forte sur les tôles, tonnerre | Selon l'intensité ; tonnerre pendant l'orage | Tonnerre seulement |
| Insectes, grenouilles, chiens | La nuit ; grenouilles sur sol mouillé | Chiens seulement |
| Oiseaux, coq | Le jour, surtout le matin ; coq de 04:45 à 07:00 | Coq seulement |
| Groupe électrogène | Pendant une coupure de courant du secteur | Oui |
| Pas du personnage joué | À chaque foulée, sec ou mouillé | Non |

## Provenance

Dix sons viennent de **vrais enregistrements libres**, les autres restent calculés en attendant mieux. Aucun n'a été enregistré à Douala : aucune prise de rue camerounaise sous licence libre n'a été trouvée.

Les voix sont celles de lieux publics d'Afrique. Plusieurs passages sont superposés pour qu'aucune conversation ne reste compréhensible ; musique et voix d'enfants ont été écartées à l'aide d'un détecteur automatique, pas encore à l'oreille.

### Crédits, à reprendre dans l'écran de crédits du jeu

- `marche` : « AMBTraf Ambience market hawker traffic near road BY SKY SOUND LIBRARY » par SFXAFRIK, https://freesound.org/people/SFXAFRIK/sounds/582962/, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), modifié
- `marche`, `foule` : « Market in Africa, in the small village of Diafarabé (Mali) » par felix.blume, https://freesound.org/people/felix.blume/sounds/173153/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `ville` : « African Town : BAMAKO » par felix.blume, https://freesound.org/people/felix.blume/sounds/176385/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `ville` : « traffic heavy dense close city big street center throaty mopeds horns Casablanca, Morocco MS » par kyles, https://freesound.org/people/kyles/sounds/451118/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `moteur_moto` : « Jerry Honda 125 Kickstart & ride off » par 3bagbrew, https://freesound.org/people/3bagbrew/sounds/574322/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `moto_passage` : « Passing motorcycle » par JanIsAGuy, https://freesound.org/people/JanIsAGuy/sounds/432804/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `klaxon_1` : « car horn » par keweldog, https://freesound.org/people/keweldog/sounds/182474/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `coq` : « Rooster Crow 3 » par BenjaminNelan, https://freesound.org/people/BenjaminNelan/sounds/435506/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `chien` : « Dogs barking far with echo in a small village at night » par felix.blume, https://freesound.org/people/felix.blume/sounds/705299/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `insectes` : « Night in Haiti: crickets, dogs, some sounds of the city far away » par felix.blume, https://freesound.org/people/felix.blume/sounds/395939/, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/), modifié
- `pluie_forte` : « Rain on Corrugated Iron » par Benboncan, https://freesound.org/people/Benboncan/sounds/132823/, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), modifié

Fichiers récupérés sur les pages indiquées, en qualité d'écoute publique ; les originaux demandent un compte Freesound. Un fichier original du même numéro, en MP3, améliore le résultat sans rien changer d'autre.

```sh
pip install numpy scipy        # et ffmpeg
python tools/sons/monter.py DOSSIER_DES_SOURCES    # vrais enregistrements
python tools/sons/generer.py                       # sons encore calculés
```

Les deux outils tiennent à jour `ressources/registre.json`, avec l'empreinte de chaque fichier.

## Remplacer un son par un vrai enregistrement

Ajouter la source et le montage dans `tools/sons/monter.py`, puis le crédit ci-dessus ; `tests/test_sons.py` le vérifie. Licences admises : CC0 ou CC BY, jamais NC, ND ni SA. Un son placé dans l'espace doit être en mono. Une boucle doit se raccorder sans claquement. Ne pas enregistrer de conversation reconnaissable ni de musique diffusée dans la rue.

Encore calculés : `groupe`, `pluie_fine`, `tonnerre`, `grenouilles`, `oiseaux`, `klaxon_2`, `klaxon_3`, `moteur_voiture`, `moteur_camion`, pas. Une minute de rue ou de marché enregistrée à Douala, avec l'accord des personnes audibles, serait la meilleure amélioration.

## Pour les autres modules

- Véhicule : l'ambiance lit `genre`, `speed`, `en_attente` et `damage`. Pour un nouveau genre, ajouter une ligne à `MOTEURS` dans `sons/ambiance.gd` ; sans ligne, il prend le bruit de la voiture. Seul `velo` est muet.
- Quartier : si `world.quartier` n'est pas `akwa`, marché, voix et groupes se placent autour des passants et non le long de la rue droite.
- Une famille de volume = un bus audio (`Circulation`, `Rue`, `Meteo`, `Nature`, `Pas`), tous reliés à `Ambiance`.
- L'ambiance lit le monde et ne le modifie jamais.

## Contrôles

`sons/test_sons.gd` : 47 contrôles, lancés par `scripts/verifier-ville.sh`. Les autres tests tournent sans son.

## Limites

- Équilibre réglé par mesure des fréquences et des niveaux, **pas à l'oreille**. Les volumes de départ sont à ajuster en jouant.
- Aucun son n'a été relevé à Douala ; les voix parlent d'autres langues que celles de la ville, rendues indistinctes.
- Les murs n'étouffent pas les sons. Les habitants n'ont ni voix propre ni bruit de pas.
- Coût sur une vraie machine non mesuré.
