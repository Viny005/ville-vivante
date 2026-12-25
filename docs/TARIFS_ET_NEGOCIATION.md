# Prix et négociation

Tous les prix, facteurs et répliques sont dans `prototypes/ville_3d/reglages/tarifs.gd`. `pricing.gd` ne contient que le calcul. Recherche faite le 25 décembre 2026. Les prix sont des repères de jeu en FCFA, à faire vérifier par des habitants de Douala.

## Transports

| Mode | Calcul par défaut | Origine |
|---|---|---|
| Taxi partagé | 250 F jusqu'à 2,5 km, 350 F ensuite, 400 F de 22 h à 5 h | 350 et 400 F : arrêté du 26 février 2024 [1][2]. 250 F pour un trajet court : [3] |
| Taxi partagé au-delà de 8 km | + 50 F par km | Estimation, calée sur les 250 à 500 F de [3] |
| Dépôt | 1 000 F, + 250 F par km, plafond 3 000 F le jour et 3 500 F la nuit | Plafonds : [1][2]. Progression par km : estimation |
| Moto-taxi | 100 F le premier km, + 55 F par km | Droite ajustée sur les courses relevées par [4] en décembre 2023 ; relevé ancien |
| Bus | 375 F, fixe | [5] |

Exemples de jour, par temps sec et hors pointe :

| Trajet | Distance estimée | Moto | Taxi partagé | Dépôt |
|---|---|---|---|---|
| Akwa, Bonanjo | 2,0 km | 150 F | 250 F | 1 250 F |
| Deïdo, Akwa | 3,2 km | 225 F | 350 F | 1 550 F |
| Akwa, Bonapriso | 3,9 km | 250 F | 350 F | 1 700 F |
| Akwa, Ndokoti | 7,0 km | 450 F | 350 F | 2 500 F |
| Akwa, Bonabéri par le pont | 10,9 km | 650 F | 500 F | 3 000 F |

[4] donne 250 à 300 F pour Deïdo, Akwa : la formule est légèrement en dessous. La distance est celle du vol d'oiseau entre centres de quartiers, multipliée par 1,3. Elle sert aussi aux temps de trajet des habitants. Aucune hausse officielle du taxi en 2026 n'a été trouvée.

## Articles

| Article | Fourchette | Statut |
|---|---|---|
| Plat au tourne-dos | 300 à 500 F | Relevé [6] (moins de 500 F) ; plancher estimé |
| Plat au restaurant local | 1 000 à 3 000 F | Relevé [7] |
| Bière au bar, 50 cl et 65 cl | 600 à 700 F, 700 à 900 F | Relevé [8] ; hauts de fourchette estimés |
| Tomates, le kilo | 500 à 800 F | Relevés [5][9], prix plus hauts de décembre à mars [10] |
| Maquereau, le kilo | 2 000 à 2 300 F | Relevé [11] |
| Riz, poulet, huile, œuf | 700 à 800 F, 2 500 à 3 200 F, 1 200 à 1 500 F, 100 à 125 F | Relevé [9] ; haut de l'œuf estimé |
| Beignet, poisson braisé, plantain, tresses, coupe, crevaison, retouche | voir le fichier | **Estimations** |

Le champ `statut` porte la même distinction dans l'atelier.

## Ce qui fait varier un prix

Distance, nuit, pluie, heure de pointe, pénurie de carburant, niveau de vie du quartier, fin de marché, caractère du vendeur, opinion qu'il a du client, salut préalable, réaction du quartier au joueur. Les facteurs existent dans les sources ([3] cite la météo et les bouchons, [4] un doublement en pénurie), mais **les pourcentages sont des estimations**. Le bus et les articles non négociables échappent au marchandage. `niveau_general` fait évoluer tous les prix d'un coup.

## Négocier

```gdscript
var talk = residents.pricing.open_haggle("maquereau", vendeur, "akwa", minute,
    {"opinion":12.0, "hausse":standing.effects("akwa").hausse_prix, "femme":true, "salue":true})
residents.pricing.offer(talk, 1800)     # modifie talk : etat, prix, replique
residents.pricing.walk_away(talk)       # le vendeur rappelle parfois, une fois
```

`etat` vaut `ouvert`, `dernier`, `accepte` ou `rompu`. Le vendeur ne remonte jamais et ne descend pas sous son plancher. Une offre inférieure à la moitié du plancher le vexe.

Taxi : `ride("taxi_depot", "akwa", "makepe", minute)` donne `prix`, `plafond`, `minutes` et `details` (chaque motif et son montant). `hail_taxi(offre, trajet, numero_du_taxi, effects.taxis)` simule un taxi qui ralentit : il klaxonne s'il accepte [12], sinon il repart. Le klaxon est documenté à Yaoundé en 2016, à confirmer pour Douala.

Les termes « asso », « patron », « ma sœur », « mon frère » sont attestés [13]. Les répliques sont écrites pour le jeu, sans relecture par un locuteur de Douala.

**Pas encore dans la scène** : le joueur entend un vrai prix en saluant un vendeur ou un moto-taxi (G), mais il n'a ni argent, ni inventaire, ni écran de négociation.

## Sources

1. [Journal du Cameroun, tarifs de transport 2024](https://fr.journalducameroun.com/cameroun-augmentation-du-carburant-voici-les-nouveaux-tarifs-de-transports/)
2. [Stopblablacam, taxi de 300 à 350 F](https://www.stopblablacam.com/societe/2702-11991-transport-urbain-le-tarif-du-taxi-passe-officiellement-de-300-a-350-fcfa)
3. [Cyril Jarnias, transports en commun au Cameroun](https://www.cyriljarnias.com/expatriation/installer-cameroun-expatrie-guide-complet/transports-en-commun-cameroun-guide-pratique/), guide d'expatriation
4. [Télé'Asu, 11/12/2023](https://teleasu.tv/penurie-de-carburant-le-cout-du-transport-explose-a-douala/)
5. [Les Afriques, 11/2026](https://lesafriques.com/2026/11/cout-de-la-vie-cameroun-budget-douala-2026/)
6. [Camer.be, 12/02/2025](https://www.camer.be/amp/actualites/societe/cameroun-reportage-ces-restaurants-dits-tourne-dos-qui-dictent-leur-loi-dans-la-ville-de-douala-cameroon.html)
7. [Openshores, vivre à Douala](https://www.openshores.co/blog/cameroun/douala/vivre-a-douala-guide-complet)
8. [L'Économie, 06/05/2024](https://leconomie.info/douala-hausse-illegale-des-prix-des-bieres/)
9. [Beezy, 01/2026](https://blog.iambeezy.app/fr/cm-economiser-courses-alimentation/)
10. [Jangolo, 27/06/2026](https://blog.jangolo.cm/2026/06/27/prix-tomate-cameroun-2026/)
11. [DataCameroon, 05/2026](https://datacameroon.com/douala-le-prix-du-maquereau-aussi-en-hausse/)
12. [Le taxi camerounais, 2016](https://aventurepsychomotriceocameroun.wordpress.com/2016/11/10/le-taxi-camerounais/), blog
13. [Mulo Farenkia, PhiN 41, 2007](https://web.fu-berlin.de/phin/phin41/p41t2.htm)

Coordonnées des quartiers : © contributeurs OpenStreetMap, ODbL, via Overture Maps.
