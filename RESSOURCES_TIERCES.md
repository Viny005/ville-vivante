# Ressources de tiers

Ces éléments n'appartiennent pas à Merveil Kamadjou et ne sont pas couverts par le copyright du projet ([LICENSE](LICENSE)). Chacun garde sa licence.

## Dans le dépôt

| Élément | Emplacement | Auteurs | Licence | Obligation |
|---|---|---|---|---|
| Données de carte de Douala | `prototypes/banc_rendu/donnees/akwa.json`, `prototypes/ville_3d/interface/carte/carte.json`, `prototypes/ville_3d/interface/carte/batiments.bin` | Contributeurs OpenStreetMap, Overture Maps Foundation, Google, Microsoft, TomTom | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) | Afficher le crédit ci-dessous ; laisser ces données, même modifiées, sous ODbL |
| Images de la carte | `prototypes/ville_3d/interface/carte/*.webp` | Dessin du projet, d'après les données ci-dessus | Projet pour le dessin, ODbL pour les données | Afficher le même crédit |
| Corps, peaux, yeux, dents, cils, vêtements, chaussures, squelette | Dans `prototypes/ville_3d/modeles/personnages/` | MakeHuman et ses contributeurs, liste dans [LICENCES.md](prototypes/ville_3d/modeles/LICENCES.md) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Aucune |
| WaterBottle, Avocado, BarramundiFish, BoomBox | `prototypes/ville_3d/interface/objets/` | [Khronos glTF Sample Assets](https://github.com/KhronosGroup/glTF-Sample-Assets) | CC0 1.0, logos et marques exclus | Remplacer l'étiquette de WaterBottle avant toute diffusion |
| Icônes Phosphor 2.1.1 | `prototypes/ville_3d/interface/icones/` | Phosphor Icons | [MIT](prototypes/ville_3d/interface/icones/LICENCE-Phosphor-MIT.txt) | Joindre le texte de la licence au jeu |
| Police Ojuju | `prototypes/ville_3d/interface/polices/Ojuju.ttf` | The Ojuju Project Authors | [SIL OFL 1.1](prototypes/ville_3d/interface/polices/OFL-Ojuju.txt) | Joindre la licence ; ne pas vendre la police seule |
| Police Noto Sans | `prototypes/ville_3d/interface/polices/NotoSans.ttf` | The Noto Project Authors | [SIL OFL 1.1](prototypes/ville_3d/interface/polices/OFL-NotoSans.txt) | Idem |
| Police Mynerve | `prototypes/ville_3d/interface/polices/Mynerve.ttf` | The Mynerve Project Authors | [SIL OFL 1.1](prototypes/ville_3d/interface/polices/OFL-Mynerve.txt) | Idem |

## Hors du dépôt, à créditer dans le jeu distribué

[Godot Engine](https://godotengine.org/license/) est sous licence MIT : joindre sa notice et celles de ses composants à chaque version distribuée.

## Consultées seulement, hors du dépôt et du jeu

Photos de Douala sur Wikimedia Commons, sous CC BY-SA 4.0 : ni copiées ni transformées en texture. Auteurs et liens dans `docs/REFERENCES_PHOTOS_DOUALA.md` et `ressources/references_photos.json`.

## Crédit obligatoire dans le jeu

> © OpenStreetMap contributors, Overture Maps Foundation

## À régler avant toute diffusion

- `prototypes/akwa/preview/akwa.png` : provenance non confirmée. L'image n'est pas revendiquée ; la confirmer ou la remplacer. Elle apparaît aussi dans `docs/visuels/akwa-appel.jpg` et `docs/visuels/akwa-reperes.jpg`.
- Étiquette de WaterBottle : elle porte un dessin de marque, à remplacer par un dessin original.
- Notices et crédits : les afficher dans un écran du jeu et les joindre à l'archive.

## Ajouter une ressource

Vérifier d'abord que la licence permet l'usage commercial **et** la publication du fichier dans un dépôt public. Dans la même pull request, compléter ce tableau et `ressources/registre.json`, et joindre le texte de la licence s'il est exigé. Sans licence identifiée, la ressource n'entre pas.
