# Catalogue des ressources libres

Recherche du 25 décembre 2026. « Dépôt public » indique si les fichiers bruts peuvent être versionnés dans ce dépôt. Les licences viennent des pages des auteurs, sauf mention contraire. À relire avant chaque ajout.

## À utiliser en premier

| Besoin | Ressource | Licence | Dépôt public | Remarque |
|---|---|---|---|---|
| Matériaux | [Poly Haven](https://polyhaven.com/license) | CC0 | oui | 16 ressources déjà listées dans `tools/ressources_akwa.json` : latérite, tôles, rideaux, enduits, bitume |
| Matériaux | [ambientCG](https://docs.ambientcg.com/license) | CC0 | oui | complément |
| Plan de Douala | [Overture Maps](https://docs.overturemaps.org/attribution) | ODbL | oui, avec attribution | importeur fourni ; toute base dérivée publiée reste ODbL |
| Corps humains | [MPFB 2](https://extensions.blender.org/add-ons/mpfb/) pour Blender | outil GPL 3 ; [ressources de base CC0](https://static.makehumancommunity.org/about/license.html) | oui avec les paquets CC0 | âges, morphologies, squelette ; [paquets de visèmes et d'expressions ARKit CC0](https://static.makehumancommunity.org/assets/assetpacks.html) |
| Base de sculpture | [Human Base Meshes](https://www.cgchannel.com/2023/06/download-blender-studios-free-human-base-meshes), Blender Studio | CC0 (selon CG Channel) | oui | corps, têtes et mains réalistes, pour les personnages principaux |
| Animations | [Universal Animation Library 1](https://quaternius.itch.io/universal-animation-library) et [2](https://quaternius.com/packs/universalanimationlibrary2.html) | CC0 | oui | version gratuite partielle (45 animations dans la 1) ; le reste est payant |
| Capture de mouvement | [CMU](https://data.4tu.nl/datasets/0448aab2-3332-449f-a8e2-d208cb58c7df) | usage commercial et partage permis, revente directe interdite | oui | marche, course, danse, sport ; nettoyage nécessaire |
| Sons | [Sonniss GDC](https://bedroomproducersblog.com/2026/03/16/sonniss-gdc-2026-bundle/) | libre de droits en jeu | non recommandé | moteurs, pluie, foule. Lire la licence jointe à l'édition téléchargée |

## Extensions Godot

| Extension | Licence | Versions annoncées | Avis |
|---|---|---|---|
| [Godot Road Generator](https://github.com/TheDuckCow/godot-road-generator) | MIT | 4.4 et plus | Voies pour le trafic et carrefours. À essayer pour la circulation, l'importeur donnant déjà les tracés |
| [Terrain3D](https://godotengine.org/asset-library/asset/5572) 1.1.0 | MIT | 4.5 à 4.8 et plus | Utile pour les berges et Lendi ; Akwa est presque plat |
| [LimboAI](https://github.com/limbonaut/limboai/releases) 1.8.1 | [MIT](https://store.godotengine.org/asset/limbonaut/limboai/) | 4.6 et plus | Arbres de comportement pour les PNJ. Compatibilité 4.8 à tester |
| [Easy Vehicle Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics) | MIT | 4.2 et plus, Jolt accepté | Meilleur point de départ pour la conduite. Demande au moins 120 pas de physique par seconde |
| [vehicle-physics](https://github.com/dicnunz/vehicle-physics) | MIT, textures CC0 | 4.7.1, Forward+ | Cage déformable à 63 nœuds : à étudier pour les chocs. Projet très jeune |
| [Active Ragdoll](https://github.com/DanilKhmyrov/godot-active-ragdoll) | MIT | 4.4 et plus | Chutes et perte d'équilibre. 3 commits seulement : lire le code avant usage |
| [Destruction plugin](https://github.com/Jummit/godot-destruction-plugin) | MIT, médias CC0 | 4.x | Vitrines et petits objets, morceaux préparés dans Blender |
| [Sky3D](https://store.godotengine.org/asset/tokisangames/sky3d/) 2.1 | MIT | 4.3 et plus | Solution de rechange à `atmosphere.gd`. Ne pas utiliser les deux |
| [Swell](https://forum.godotengine.org/t/swell-a-free-water-system-for-godot-4-7-2-some-4-8-features/146916) | non annoncée | 4.7.2 et plus, Forward+ | Prometteur pour le Wouri (houle, rives, flottaison). Sortie espérée au premier trimestre 2027 |

Aucune de ces extensions n'a été installée ni exécutée ici.

## À écarter

| Ressource | Raison |
|---|---|
| Mixamo | Jeu autorisé, mais [diffusion des fichiers bruts interdite](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) : incompatible avec un dépôt public |
| Megascans et Fab | De nouveau gratuits, mais [redistribution séparée interdite](https://digitalproduction.com/2026/11/13/quixel-megascans-free-again). Possible seulement hors du dépôt |
| Bandai Namco Motion Dataset | [CC BY-NC](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset/blob/master/README.md) : usage commercial exclu |
| Modèles extraits de jeux | Contrefaçon, même publiés sous une étiquette libre |
| Packs « low poly » | Contraires à la direction artistique |

## Ce qui n'existe pas en libre

Je n'ai trouvé aucune source libre et photoréaliste pour ces éléments. Ils sont à créer.

1. **Taxis jaunes, motos-taxis et camions courants à Douala.** [Mint](https://mint.gg/free-realistic-3d-car-models) propose 48 modèles CC0 d'environ 19 000 triangles, mais l'habitacle n'est pas mentionné et l'origine est peu claire. Ils peuvent servir de circulation lointaine, pas de voiture conduite.
2. **Visages et coiffures d'Afrique centrale.** Aucun paquet MakeHuman n'est dédié. Il faut sculpter les visages et peindre les peaux.
3. **Palmiers et manguiers.** Poly Haven n'a pas de palmier. Ses arbres comptent de 150 000 à 17 millions de polygones, donc inutilisables sans forte réduction.
4. **Façades, enseignes et étals de Douala.**

La source la plus authentique est **Douala elle-même** : des photos de murs, sols, tôles et portails prises au téléphone, de face, par temps couvert, sans visage, plaque ni marque lisible. Elles donnent des textures exclusives dont le projet possède les droits. Trente à soixante photos autour d'un objet suffisent pour un modèle par photogrammétrie dans Meshroom, gratuit et open source.
