# Les métiers des habitants

Réglages : F2, page « Métiers des habitants », ou `prototypes/ville_3d/reglages/metiers.gd`. Ils s'appliquent au prochain lancement du jeu. Une partie reprise garde ses habitants.

## Ce qui a changé

- Chaque métier a sa part de femmes. Avant, elle était de 50 % partout, y compris sur les chantiers et les motos-taxis.
- Une part réglable de certains métiers travaille à Akwa, en un même lieu. Avec les 600 habitants livrés, une dizaine de moto-taxis partagent une station et les neuf maçons un chantier.
- Maçonner se voit maintenant depuis la rue, et la pluie fait s'abriter.

F2 refuse 0 et 100 % : aucun métier n'est fermé à personne. La part placée à Akwa, elle, peut être nulle.

## D'où viennent les parts

Aucun chiffre propre à Douala n'a été trouvé. Huit métiers s'appuient sur un relevé national et sont marqués « relevé partiel » dans F2. Les autres sont des estimations.

L'enquête EESI 3 de l'Institut national de la statistique [1], tableau 2.4, donne la part des petites activités informelles **dirigées** par une femme. Ce n'est pas la part de travailleuses.

| Branche | Relevé | Métiers du jeu | Part retenue |
|---|---|---|---|
| Restauration | 86,4 % | beignets, poisson braisé | 86 % |
| Confection | 81,4 % | couture | 81 % |
| Commerce | 57,2 % | boutique | 57 % |
| BTP | 1,0 % | maçonnerie | 3 % |
| Transport | 0,0 % | moto-taxi, taxi | 2 % |
| Réparation | 0,0 % | mécanique | 2 % |

Les 0 et 1 % sont relevés un peu pour que ces métiers restent ouverts à toutes. L'Organisation internationale du travail compte 15 % de femmes parmi les emplois permanents du BTP en 2018 [2], mais elle précise que plus de 95 % du secteur est informel.

Ces valeurs ont été lues le 27 décembre 2026 par extraction automatique des documents : les vérifier sur les pages d'origine avant de les citer ailleurs.

## Pas encore fait

- Il n'y a pas de décor de chantier ni de motos garées à la station : les personnes y sont, pas le matériel.
- La part de chaque métier dans la ville reste dans `residents/data/routines.json`, sans réglage F2.
- Les parts sont à faire relire par des habitants de Douala.

## Sources

1. [INS, EESI 3, rapport principal, secteur informel, 2023](https://ins-cameroun.cm/wp-content/uploads/2023/11/EESI3_Rapport-principal_Secteur-Informel_FR_28_09_2023.pdf), tableau 2.4, p. 12
2. [OIT, secteur de la construction au Cameroun, mai 2025](https://www.ilo.org/sites/default/files/2025-08/S2_Cameroon%20Construction%20Sector%20May%202025.pdf), tableau 10, p. 23
