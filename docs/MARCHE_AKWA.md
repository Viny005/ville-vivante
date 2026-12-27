# Marché de rue d'Akwa (T-194)

**État : point de reprise du 27 décembre 2026. Aucun étal n'est encore construit, le jeu n'a pas changé.**

## Fait

- Photos de Douala observées sur Wikimedia Commons, sans rien copier dans le dépôt.
- Mesure de la rue et des modèles, choix d'implantation ci-dessous.
- `prototypes/ville_3d/marche/capturer.gd` : captures du moteur, et comptage des appels de dessin.
- Trois vues « avant », qualité moyenne, sur `0629782`. Rendu logiciel : elles durent environ 7 minutes, les images par seconde ne sont pas mesurables.

| Vue | Appels de dessin | Primitives |
| --- | ---: | ---: |
| 0 | 5 207 | 2 767 390 |
| 1 | 4 017 | 2 152 475 |
| 2 | 5 125 | 2 667 979 |

Ces chiffres varient avec les passants présents.

## Ce que montrent les photos

Noms des fichiers sur Wikimedia Commons, date indiquée par la page. Licence et auteur de chaque photo restent à relever avant de les citer comme sources définitives.

| Fichier | Date | Vu |
| --- | --- | --- |
| `Commercante_ambulant1.jpg` | 2017-10-27 | Charrette à roues de vélo, plateau incliné, toile cirée à fleurs, fruits verts, tabouret en bois |
| `Commercantes_ambulant.jpg` | 2017-11-02 | Arachides sur plateaux posés sur des seaux, arachides en bouteilles, foulards et pagnes |
| `Femme_qui_grille_du_plantain_et_prunes.jpg` | 2017-10-22 | Grille, plantains, prunes (safous), papier, panier |
| `Bayam_Sellam_woman_selling_green_banana_and_ripe_plantain.jpg` | 2017-10-22 | Tas de plantains verts et mûrs, manioc, au sol |
| `Bayam_sellam.jpg` | 2016-09-19 | Tomates en paniers tressés, carottes, sol mouillé |
| `Commercante_beignets.jpg` | 2017-09-06 | Marmite d'huile sur feu de bois, seaux |
| `Gérant_de_kiosque_Mobile_Money.jpg` | 2017-03-31 | Kiosque métallique grillagé, auvents relevés |
| `Commercant_ambulant2.jpg` | 2017-10-05 | Pile de couvertures et d'oreillers portée sur la tête |
| `Commerce_des_denrées_alimentaires_à_même_le_sol_-_Cameroun.jpg` | 2021-03-06 | Bâche rayée bleu, blanc et rouge, maïs, tubercules ; ville non précisée |
| `Rue_du_marché_Mboppi_à_Douala.jpg` | 2020-04-15 | Très nombreux parasols multicolores au bord de la chaussée |
| `DansMes100Pas_dans_la_ville_de_Douala._01.jpg` et `_08.jpg` | 2024-02-16 | Boulevard, quelques parasols groupés devant les boutiques |

Les marques visibles sur ces photos ne doivent pas être reprises.

## Choix d'implantation

- Façades à x = ±9,55 m. Passants entre 6,2 et 7,1 m, habitants immobiles à 7,55 m.
- Étals contre la façade au-delà de 7,95 m, ou petits étals au bord de la chaussée entre 4,65 et 5,6 m. Passage d'au moins 1,5 m.
- À éviter : lampadaires (4,97 m), poteaux (5,05 m), arbres (8,5 m), bancs (8,3 m), poubelles (8,6 m), et les lieux de mission en z = -30, 12 et -18.
- Emplacements dans une liste facile à changer, car le relevé T-198 manque. Tous les commerces sont fictifs.

## Reste à faire

1. Modèles originaux sous Blender (`bpy`), une seule matière par étal : charrette de fruits, parasol, arachides, plantains et prunes braisés, bâche de vivres, tomates, kiosque de transfert d'argent et de crédit, friperie et pagnes, beignets.
2. Enseignes peintes originales, dans une seule image.
3. Vendeurs avec les personnages existants, animés de près et allégés au loin (voir la PR 46).
4. `marche/marche.gd`, collisions simples, heures d'ouverture. Branchement minimal dans `rendu.gd`.
5. Réglages dans `reglages/marche.gd`, inclus dans la page `affichage.gd`. Ne pas toucher à `world.gd`, `registre.gd`, `secteurs.gd`, `city.gd` ni `routes/`.
6. `test_marche.gd`, sa ligne dans `scripts/verifier-ville.sh`, registre des ressources, captures après, suite complète, PR.

**Prochaine étape : le point 1, en commençant par la charrette de fruits et le parasol.**
