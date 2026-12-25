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

Les 33 sons sont **originaux et calculés** par `tools/sons/generer.py`. Aucun enregistrement, aucune musique, aucune voix réelle : les murmures sont des syllabes tirées au hasard, sans mots. Empreintes : `ressources/registre.json`.

```sh
pip install numpy scipy        # et ffmpeg
python tools/sons/generer.py            # tout refaire
python tools/sons/generer.py klaxon     # une partie
```

## Remplacer un son par un vrai enregistrement

Déposer un fichier Ogg Vorbis du même nom dans `sons/fichiers/`, puis inscrire sa fiche au registre (auteur, licence, empreinte) ; `tests/test_sons.py` le vérifie. Un son placé dans l'espace doit être en mono. Une boucle doit se raccorder sans claquement. Ne pas enregistrer de conversation reconnaissable ni de musique diffusée dans la rue.

À remplacer en premier, car ce sont les plus difficiles à imiter : `marche`, `foule`, `coq`, `chien`.

## Pour les autres modules

- Véhicule : l'ambiance lit `genre`, `speed`, `en_attente` et `damage`. Pour un nouveau genre, ajouter une ligne à `MOTEURS` dans `sons/ambiance.gd` ; sans ligne, il est muet.
- Quartier : si `world.quartier` n'est pas `akwa`, marché, voix et groupes se placent autour des passants et non le long de la rue droite.
- Une famille de volume = un bus audio (`Circulation`, `Rue`, `Meteo`, `Nature`, `Pas`), tous reliés à `Ambiance`.
- L'ambiance lit le monde et ne le modifie jamais.

## Contrôles

`sons/test_sons.gd` : 34 contrôles, lancés par `scripts/verifier-ville.sh`. Les autres tests tournent sans son.

## Limites

- Équilibre réglé par mesure des fréquences et des niveaux, **pas à l'oreille**. Les volumes de départ sont à ajuster en jouant.
- Les sons imitent des types de bruits ; ils n'ont pas été relevés à Douala.
- Les murs n'étouffent pas les sons. Les habitants n'ont ni voix propre ni bruit de pas.
- Coût sur une vraie machine non mesuré.
