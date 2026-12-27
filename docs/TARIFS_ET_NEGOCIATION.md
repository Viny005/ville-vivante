# Prix et négociation

Tous les prix, facteurs et répliques sont dans `prototypes/ville_3d/reglages/tarifs.gd`. `pricing.gd` ne contient que le calcul. Recherche faite le 25 décembre 2026. Les prix sont des repères de jeu en FCFA, à faire vérifier par des habitants de Douala.

Chaque prix porte dans F2 un statut :

- **Relevé** : prix publié et récent, à Douala ou pour l'ensemble du Cameroun.
- **Relevé partiel** : source ancienne, d'une autre ville, ou qui ne couvre qu'une partie de la valeur.
- **Estimation** : réglage de jeu, sans relevé.

## Ce qui reste estimé

- **Transports** : + 50 F par km du taxi partagé au-delà de 8 km ; progression du dépôt par km entre 1 000 F et le plafond ; supplément de nuit de la moto.
- **Articles** : beignet à 50 F, plancher du tourne-dos, hauts de fourchette de la bière et de l'œuf, crevaison à 500 F, régime de plantain à Douala même (les relevés récents viennent de Yaoundé).
- **Facteurs** : heure de pointe, pluie pour les taxis, quartier, marges, remises, surprix, fin de marché, politesse. Leur titre dans F2 finit par « (estimation) ».
- **Comportements** : nombre de tours avant la rupture, rappel du client qui s'en va, limite sous laquelle une offre vexe, part des taxis qui ne vont pas dans la bonne direction.
- **Répliques** : celles qui portent « Écrite pour le jeu » dans F2. Aucune n'a été relue par un locuteur de Douala.

## Transports

| Mode | Calcul par défaut | Origine |
|---|---|---|
| Taxi partagé | 250 F jusqu'à 2,5 km, 350 F ensuite, 400 F de 22 h à 5 h | Relevé partiel. 350 et 400 F : arrêté du 26 février 2024 [1][2]. 250 F pour un trajet court : [3] |
| Taxi partagé au-delà de 8 km | + 50 F par km | Estimation, calée sur les 250 à 500 F de [3] |
| Dépôt | 1 000 F, + 250 F par km, plafond 3 000 F le jour et 3 500 F la nuit | Relevé partiel. Plafonds : [1][2]. Progression par km : estimation |
| Moto-taxi | 100 F le premier km, + 50 F par km, + 50 F la nuit | Relevé partiel. Droite ajustée sur les courses relevées par [4] en 2023 et [14] en août 2026. Nuit : estimation |
| Bus | 375 F, fixe | [5] |

Exemples de jour, par temps sec et hors pointe :

| Trajet | Distance estimée | Moto | Taxi partagé | Dépôt |
|---|---|---|---|---|
| Akwa, Bonanjo | 2,0 km | 150 F | 250 F | 1 250 F |
| Deïdo, Akwa | 3,2 km | 200 F | 350 F | 1 550 F |
| Akwa, Bonapriso | 3,9 km | 250 F | 350 F | 1 700 F |
| Akwa, Ndokoti | 7,0 km | 400 F | 350 F | 2 500 F |
| Akwa, Bonabéri par le pont | 10,9 km | 600 F | 500 F | 3 000 F |

Écarts connus pour la moto : [4] donne 250 à 300 F pour Deïdo, Akwa en 2023, la formule 200 F ; [14] donne 300 F pour Akwa, Ndokoti en 2026, la formule 400 F. Une seule droite ne peut pas tomber juste sur les deux. À titre de comparaison, l'application Yango affiche pour ses motos à Douala un minimum de 260 F (1,5 km compris), puis au plus 59 F par km et 11 F par minute [15]. La distance est celle du vol d'oiseau entre centres de quartiers, multipliée par 1,3. Elle sert aussi aux temps de trajet des habitants. Aucune hausse officielle du taxi en 2026 n'a été trouvée.

## Articles

| Article | Fourchette | Statut |
|---|---|---|
| Plat au tourne-dos | 300 à 500 F | Relevé partiel [6] (moins de 500 F) ; plancher estimé |
| Plat au restaurant local | 1 000 à 3 000 F | Relevé [7] |
| Poisson braisé, repas complet | 2 000 à 5 000 F | Relevé [16], mai 2026, Cameroun en général |
| Bière au bar, 50 cl et 65 cl | 600 à 700 F, 700 à 900 F | Relevé partiel [8] ; hauts de fourchette estimés |
| Tomates, le kilo | 500 à 800 F | Relevés [5][9], prix plus hauts de décembre à mars [10] |
| Maquereau, le kilo | 2 000 à 2 300 F | Relevé [11] |
| Riz, poulet, huile | 700 à 800 F, 2 500 à 3 200 F, 1 200 à 1 500 F | Relevé [9] |
| Œuf | 100 à 125 F | Relevé partiel [9] ; haut estimé |
| Beignet, la pièce | 25 à 50 F | Relevé partiel : 10 F le petit et 25 F le gros à Douala en 2017 [17], 25 F à Yaoundé en 2020 [18]. 50 F : estimation |
| Plantain, le régime | 3 000 à 6 000 F | Relevé partiel, Yaoundé : 3 000 à 4 000 F d'habitude, 4 800 à 15 000 F pendant la flambée de juin 2025 [19] ; 2 500 à 8 000 F selon la taille en 2020 [20] |
| Tresses sans mèches | 1 500 à 5 000 F | Relevé [21], 2026, du quartier populaire au salon moyen. Avec mèches : 3 000 à 25 000 F, pas encore proposé |
| Coupe homme | 500 à 2 000 F | Relevé [21], 2026, Cameroun en général |
| Crevaison de moto | 300 à 500 F | Relevé partiel : 300 F à Douala en 2016 [22]. 500 F : estimation |
| Retouche | 200 à 2 000 F | Relevé partiel : retouche dès 200 F et couture à 2 000 F, marché central de Douala, 2022 [23] |

Le champ `statut` porte la même distinction dans l'atelier.

## Ce qui fait varier un prix

Distance, nuit, pluie, heure de pointe, pénurie de carburant, niveau de vie du quartier, fin de marché, caractère du vendeur, opinion qu'il a du client, salut préalable, réaction du quartier au joueur. Les facteurs existent dans les sources ([3] cite la météo et les bouchons). Deux pourcentages s'appuient sur des relevés :

- **Pluie, moto : + 40 %.** En août 2026, Ndokoti, Yassa passe de 500 à 700 F ; un client offre 600 F au lieu de 300 F pour Akwa, Ndokoti [14]. En 2013, des conducteurs disaient déjà doubler leur prix [24]. La valeur choisie est la plus basse de ces relevés.
- **Pénurie de carburant : x 2** [4].

**Les autres pourcentages sont des estimations.** Le bus et les articles non négociables échappent au marchandage. `niveau_general` fait évoluer tous les prix d'un coup.

## Négocier

```gdscript
var talk = residents.pricing.open_haggle("maquereau", vendeur, "akwa", minute,
    {"opinion":12.0, "hausse":standing.effects("akwa").hausse_prix, "femme":true, "salue":true})
residents.pricing.offer(talk, 1800)     # modifie talk : etat, prix, replique
residents.pricing.walk_away(talk)       # le vendeur rappelle parfois, une fois
```

`etat` vaut `ouvert`, `dernier`, `accepte` ou `rompu`. Le vendeur ne remonte jamais et ne descend pas sous son plancher. Une offre inférieure à la moitié du plancher le vexe.

Taxi : `ride("taxi_depot", "akwa", "makepe", minute)` donne `prix`, `plafond`, `minutes` et `details` (chaque motif et son montant). `hail_taxi(offre, trajet, numero_du_taxi, effects.taxis)` simule un taxi qui ralentit : il klaxonne s'il accepte, sinon il accélère et repart. Le klaxon qui veut dire « oui, monte » et l'accélération qui veut dire non sont décrits à Douala en 2012 [25], et à Yaoundé en 2016 [12]. Annoncer son prix en même temps que sa destination n'est décrit qu'à Yaoundé [26].

### D'où viennent les tournures

| Tournure | Source |
|---|---|
| « asso », « patron », « ma sœur », « mon frère » | [13][27]. « Asso » se dit dans les deux sens, du vendeur au client et du client au vendeur |
| « Ce n'est pas le prix », « ajouter » | Dialogue de marché d'un cours de français du Cameroun [28] |
| « Dernier prix », « tu veux me tuer » (*You want kill me?* en pidgin) | [29] |
| « Il faut parler » (négocier), « On va faire comment ? », « C'est comment ? », « Ça va un peu », « On dit quoi ? », « Assia » | [30][31] |
| « Toi aussi » (appel à la modération) | [31] |
| « Je t'amène ou tu laisses » | Parole d'un conducteur de moto sous la pluie, Douala, 2013 [24] |
| « -là » après un nom (« la pluie-là ») | [32] |

« Attestée » veut dire que la tournure principale est décrite dans une source, pas que la phrase entière a été relevée. « Il faut parler » peut aussi désigner un pot-de-vin [30] : le contexte de la réplique ne doit pas prêter à confusion. Les sources [29][30][31] sont des sites et blogs, pas des études. Le marchandage est décrit comme presque inévitable pour les vivres et la friperie [13].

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
12. [Le taxi camerounais, 2016](https://aventurepsychomotriceocameroun.wordpress.com/2016/11/10/le-taxi-camerounais/), blog, Yaoundé
13. [Mulo Farenkia, PhiN 41, 2007](https://web.fu-berlin.de/phin/phin41/p41t2.htm)
14. [Glob'Média, motos-taxis à parapluie, 24/08/2026](https://globmedia.online/2026/08/24/saison-des-pluies-la-periode-de-gloire-des-mototaxis-a-parapluie/)
15. [Yango, tarif moto à Douala, 12/2026](https://yango.com/douala/tariff/moto/)
16. [Sacré Voyage, prix pratiques au Cameroun, 14/05/2026](https://sacrevoyage.com/quelques-prix-si-vous-voulez-voyager-au-cameroun/), guide de voyage
17. [Dans les papilles de mon bled, beignets à Akwa, 10/2017](https://mafaimetmoi.mondoblog.org/2017/10/01/beignets-de-a-akwa-douala/), blog
18. [237online, beignets et bouillie à la Briqueterie, 05/2020](https://www.237online.com/cameroun-beignets-bouillie-et-bouillon-au-menu/)
19. [Journal du Cameroun, plantain à Yaoundé, 25/06/2025](https://fr.journalducameroun.com/camerouneco/yaounde-le-prix-du-plantain-senvole-sur-le-marche/)
20. [Cameroon Tribune, plantain à Yaoundé, 15/07/2020](https://www.cameroon-tribune.cm/article.html/33622/fr.html/consommation-les-prix-du-plantain)
21. [LeFisk, prix des salons de coiffure, 08/2026](https://lefisk.cm/blog/ouvrir-salon-coiffure-cameroun-business-plan-meches-prix-guide-complet)
22. [Camer.be, dépannage des pneus à Douala, 04/03/2016](https://www.camer.be/50133/12:1/cameroun-depannage-des-pneus-ca-roule-cameroon.html)
23. [La Plume de l'Aigle, marché central de Douala, 07/2022](https://laplumedelaigle.com/marche-central-de-douala-immersion-dans-le-business-du-rafistolage-des-vetements/)
24. [Hervé Villard Njiélé, motos avec parapluie, 08/2013](https://hervevillard.over-blog.com/article-douala-la-pluie-double-la-recette-des-conducteurs-de-motos-avec-parapluie-119539047.html), blog
25. [Prendre le taxi à Douala, 08/2012](http://dcc-doualalouis.over-blog.com/article-prendre-le-taxi-108885887.html), blog
26. [Partir voir le monde, Yaoundé](https://www.partirvoirlemonde.com/visiter-yaounde-que-faire-que-voir/), blog
27. [Mulo Farenkia, TRANS 16](https://www.inst.at/trans/16Nr/01_5/farenkia16.htm)
28. [Peace Corps Cameroon, leçons de français](https://files.peacecorps.gov/multimedia/audio/languagelessons/cameroon/CM_French_Language_Lessons.pdf)
29. [NKENNE, vocabulaire du marché](https://www.nkenne.com/blog/food-and-market-vocabulary-in-cameroonian-french)
30. [Destination Cameroun, petit dictionnaire](https://www.tumblr.com/destinationcameroun/117508122527/petit-dictionnaire-des-expressions-camerounaises), blog
31. [Camerounismes, 03/2023](https://cheikhkemittsimi.com/2023/03/11/camerounismes-1/), blog
32. [Mulo Farenkia, NJAS 18(1), 2009](https://njas.fi/njas/article/download/229/217/436)

Coordonnées des quartiers : © contributeurs OpenStreetMap, ODbL, via Overture Maps.
