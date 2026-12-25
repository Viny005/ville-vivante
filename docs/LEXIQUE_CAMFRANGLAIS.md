# Lexique du français de Douala et du camfranglais dans le jeu

Relevé du 25 décembre 2026 sur la version commune (`developpement/regles-missions`, commit `29bf913`). Ce guide s'adresse à la personne ou à l'assistant qui écrit ou relit des répliques, et à l'habitant de Douala qui voudra bien les corriger.

Il liste les mots et tournures locales **réellement présents** dans le jeu, leur sens, l'endroit où ils apparaissent et la source qui les décrit. Il ne change aucune réplique.

**Constat principal.** Le jeu parle aujourd'hui le français courant du Cameroun. Il ne contient presque pas de camfranglais au sens strict (l'argot mêlant français, anglais, pidgin et langues camerounaises [11]). Une recherche d'une trentaine de mots usuels (*wanda*, *mola*, *njoh*, *nkap*, *mbom*, *tchop*, *kwat*, *ndolo*, *mbeng*…) ne trouve rien dans le code ni dans les données. Le réglage « Langue des dialogues : Français et camfranglais / Français seul / English » existe (`interface/ecrans/reglages.gd:12`), mais aucune réplique ne le lit : le changer ne change rien.

## Lire les tableaux

Les chemins partent de `prototypes/ville_3d/`. `social.json`, `routines.json` et `activities.json` sont dans `residents/data/`.

| Confiance | Sens |
|---|---|
| **Sourcé** | La définition a été lue dans une source, citée entre crochets. |
| **Partiel** | La source ne donne qu'un exemple, parle d'une autre ville, est ancienne, ou n'a pas pu être relue. |
| **À vérifier** | Aucune source lue. Le mot vient de l'usage supposé : à confirmer par un habitant de Douala. |

## S'adresser à quelqu'un

| Mot | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| asso | Client habituel. Diminutif d'« associé ». | Le vendeur à un client qu'il apprécie (`reglages/tarifs.gd:43`) ; appel d'un vendeur (`social.json:13`) | [1] ; exemple dans [2] : « l'asso est un client régulier » | Sourcé |
| mon frère, ma sœur | Adresse familière à un inconnu, sans lien de parenté. | Le vendeur à un client jeune (`reglages/tarifs.gd:43`) | Citées par [TARIFS](TARIFS_ET_NEGOCIATION.md) d'après [12], non relu ici. Exemple dans [2] : « je suis là, mon frère ! » | Partiel |
| patron | Adresse à un client qui paraît aisé. | `reglages/tarifs.gd:43` | [12], non relu ici | Partiel |
| chef | Adresse d'un conducteur à son client. | « On va où, chef ? » (`social.json:14`) | Un exemple dans [2], dans un autre contexte | À vérifier |
| Tonton, Mama, Tantine | Titre de respect devant un prénom, pour un aîné, parent ou non. | Tonton Ebelle, Mama Odile (`interface/exemples.gd:14`, `:21`, `:46` : données d'exemple, jamais chargées par le jeu) ; Tantine Rose (test de la pull request 15) | Aucune | À vérifier |

## Saluer et causer

| Tournure | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| C'est comment ? | Comment ça va ? Sert aussi de bonjour. | `social.json:10` | [2], [3] | Sourcé |
| Ça va un peu | Ça va plus ou moins. | « Bonjour. Ça va un peu ? » (`social.json:10`) | [2] et [3] la donnent comme une **réponse**, pas comme une question | Partiel, voir doute 1 |
| On est là | Réponse à un salut : on tient bon. | `social.json:10` | [2] n'a que « je suis là, mon frère ! » | Partiel |
| On dit quoi ? | Quoi de neuf ? | `social.json:11` | [3] ; variante de « c'est comment ? » dans [2] | Sourcé |
| Toi aussi ! | Reproche amical, appel à la mesure. | `social.json:11`, `reglages/tarifs.gd:51` | Exemple dans [2] : « j'étais pressée, toi aussi ! » | Partiel |
| On va faire comment ? | Résignation : on n'a pas le choix. | Pendant une coupure (`social.json:16`) | [3] | Sourcé |
| Assia | Courage, je compatis. | À une personne à terre (`social.json:30`) | [1] (écrit « Assiah »), [2], [3] | Sourcé |
| Pardon | S'il te plaît ; adoucit une demande ou un refus. | `social.json:8`, `:9`, `:24` | [1], [2] | Sourcé |
| Ça donne ? | Ça marche ? Les affaires vont ? | `social.json:14` | [3] | Sourcé |
| -là après un nom | Démonstratif d'insistance : « la pluie-là », « à ce prix-là ». | `social.json:15`, `reglages/tarifs.gd:51`, `:57` | Exemples dans [1] et [2] ; cité par TARIFS d'après une étude non relue ici | Partiel |
| Là là | Tout de suite, en ce moment. | « Là là, je ne peux pas. » (`social.json:8`) | Entrée signalée dans [2], non lue mot à mot | Partiel |
| hein | Particule d'insistance en fin de phrase. | « Merci hein » (`social.json:31`) | Exemple dans [2] | Partiel |
| causer | Discuter. | « Viens, on cause. » (`social.json:11`, `:16`) | [1] l'emploie pour définir un autre mot | Partiel |
| d'abord | « Pour commencer », souvent sans idée d'ordre. | « Viens d'abord voir » (`social.json:13`), « va d'abord voir ailleurs » (`reglages/tarifs.gd:52`) | Exemple dans [1] | Partiel |

## Marchander

| Tournure | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| Il faut parler | On va négocier. **Autre sens : demande de pot-de-vin.** | Le vendeur rappelle le client (`reglages/tarifs.gd:53`) | [3] donne les deux sens | Sourcé, voir doute 9 |
| Ce n'est pas le prix ; Ajoute un peu | Refus d'une offre trop basse. | `reglages/tarifs.gd:47`, `:48` | Cités par TARIFS, non relus ici | Partiel |
| Tu veux me tuer ? ; Dernier prix | Protestation du vendeur ; prix plancher. | `reglages/tarifs.gd:47`, `:49` | Cités par TARIFS, non relus ici | Partiel |
| Je t'amène ou tu laisses | À prendre ou à laisser, dit par un conducteur de moto. | Sous la pluie (`reglages/tarifs.gd:57`) | Cité par TARIFS, non relu ici | Partiel |
| C'est parce que c'est toi ; Tu prends pour combien ? ; On va s'arranger | Formules de vente. | `reglages/tarifs.gd:50`, `social.json:13` | Aucune | À vérifier |

## Se déplacer

| Mot | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| ramassage | Taxi collectif, jusqu'à six passagers. | « Taxi partagé (ramassage) » (`reglages/tarifs.gd:18`) | [6], qui décrit **Yaoundé** | Partiel |
| dépôt | Taxi pour soi, d'un point à un autre. | `reglages/tarifs.gd:19`, « Commander un dépôt » (`interface/composants/ecran_telephone.gd:187`) | [6], Yaoundé | Partiel |
| course | Dans [6] : taxi loué à l'heure. | Le jeu l'emploie autrement : « fait ses courses en taxi » pour un chauffeur au travail (`activities.json:23`) | [6], Yaoundé | Partiel, voir doute 4 |
| moto-taxi | Français courant. Le mot local relevé est « ben sikin » (benskin, bendskin) ; le conducteur, « ben sikineur ». | `reglages/tarifs.gd:20`, `routines.json:39` | [1], [2] pour le mot local, absent du jeu | Voir doute 3 |

## Métiers et lieux

| Mot | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| bayam-sellam | Revendeuse de vivres : elle achète pour revendre. Du pidgin, de l'anglais *buy and sell*. | Métier (`routines.json:36`) | [7], lu seulement en extrait | Partiel |
| call-box | Petit point de vente sous parasol : appels, crédit, transferts. Son tenancier : « call boxeur ». | « Agente de call-box et argent mobile » (`routines.json:45`), « tient son call-box » (`activities.json:25`) | [8], article de 2008 | Partiel, voir doute 6 |
| tourne-dos | Restaurant de rue en plein air, où l'on mange le dos à la route. | « Plat au tourne-dos » (`reglages/tarifs.gd:25`), « mange au tourne-dos » (`activities.json:46`) | [4], Douala, 2025 | Sourcé, voir doute 5 |
| snack | Petit bar où l'on mange. | Enseigne « SNACK DU COIN » (`game_config.gd:15`), répliques (`encounters.gd:17`, `reglages/passants.gd:27`), lieu des habitants | Aucune | À vérifier |
| chantier | Dans le jeu : lieu de construction, où travaille le maçon (`routines.json`). | Attention : [1] donne aussi « chantier » pour une gargote tenue chez l'habitant. | [1] | Ambigu |
| braiseuse de poisson | Femme qui grille et vend le poisson. | Métier (`routines.json:81`) | [5] atteste « poisson braisé », pas le nom du métier | À vérifier |
| beignets-haricots | Beignets servis avec des haricots, repas de rue. | « Vendeuse de beignets-haricots » (`routines.json:33`), « Beignets haricots » (`interface/exemples.gd:13`) | Aucune pour la graphie ; [1] a « bems » pour beignets | À vérifier |
| délestage | Coupure de courant. | Bandeau du jeu (`interface/composants/affichage.gd:37`), torche « pour les délestages » (`interface/ecrans/sac.gd:38`) ; « Ils ont encore coupé » (`social.json:16`) | Aucune lue | À vérifier |

## Argent, entraide, rumeur

| Mot | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| njangi | Tontine : chacun cotise, la somme va à un membre, à tour de rôle. | Carnet du joueur (`interface/ecrans/page_carnet.gd:239`) | [1] (« Ndjangui »), [2] (« Djangui »), [9] | Sourcé pour le sens, voir doute 2 pour la graphie |
| réunion | La séance de la tontine. | « est à la réunion » (`activities.json:48`) | [9] décrit la séance sans ce mot | Partiel |
| kongossa | Commérage, rumeur. | Nom de l'application de rumeurs du téléphone (`interface/composants/ecran_telephone.gd:8`, `:164`) | [1], [10] | Sourcé, voir doute 10 |
| F | Franc CFA, écrit après le montant : « 350 F ». | Tous les prix (`residents/pricing.gd:42`) | Usage des sources de TARIFS | Sourcé |

## Manger

| Mot | Sens | Dans le jeu | Source | Confiance |
|---|---|---|---|---|
| miondo | Bâton de manioc, servi avec le poisson braisé ou le ndolè. | Pas encore dans la version commune : « Mange avec le miondo, ça passe. » (`reglages/vie_rue.gd`, pull request 7) | [5] | Sourcé |
| poisson braisé | Poisson grillé sur la braise. | `reglages/tarifs.gd`, `activities.json:17` | [5] | Sourcé |

## Noms inventés pour le jeu

**MoniSawa** (argent mobile), **Crédit Sawa** (banque) et **Kongossa** (l'application) sont des noms inventés, comme le rappelle `interface/README.md`. « Sawa » désigne, sauf erreur, les peuples de la côte, dont les Douala ; aucune source n'a été lue sur ce point : voir doute 11.

## Doutes à trancher par un habitant de Douala

Une réponse par oui, non ou « on dit plutôt… » suffit.

1. « Bonjour. Ça va un peu ? » se dit-il comme **question** ? Les sources donnent « ça va un peu » comme réponse.
2. Écrit-on **njangi**, **ndjangui** ou **djangui** à Douala ? Les sources francophones lues écrivent les deux dernières ; [9] situe « ndjangui » dans la région du Centre et « tontine » dans l'Ouest.
3. Dit-on encore **benskin** pour la moto-taxi ? Faut-il l'employer dans les répliques et garder « moto-taxi » dans les menus ?
4. **Ramassage**, **dépôt**, **course** : ces trois mots ont-ils à Douala le sens relevé à Yaoundé ? « Faire ses courses en taxi », pour un chauffeur, est-il compris ?
5. **Tourne-dos**, **snack**, **circuit** : lequel pour quel endroit ? L'article [4] dit que « tourne-dos » désigne aujourd'hui des lieux jugés insalubres : le mot est-il gênant sur un menu de prix ?
6. Dit-on encore **call-box** en 2026 pour le kiosque d'argent mobile ? Des articles de 2016 à 2018, vus en extrait seulement, décrivent le métier en recul.
7. **Tonton**, **Tantine**, **Mama** devant un prénom : l'usage est-il juste pour un voisin plus âgé ?
8. **Asso**, **patron**, **chef** : qui le dit à qui ? TARIFS note qu'« asso » va du vendeur au client et du client au vendeur.
9. « Eh, asso ! Reviens. **Il faut parler.** » : au marché, la phrase peut-elle être prise pour une demande de pot-de-vin ?
10. **Kongossa** : [1] le fait venir du douala (« converser »), [10] de l'akan *konkonsa*. Ne pas afficher d'étymologie dans le jeu tant que ce n'est pas tranché.
11. **MoniSawa**, **Crédit Sawa** : donner à des services fictifs le nom d'un peuple convient-il ?
12. **Assia**, **assiah** ou **ashia** ? **Beignets-haricots** avec ou sans trait d'union ? **Braiseuse** se dit-il ?
13. **Bayam-sellam** se dit-il aussi d'un homme ? Le métier du jeu n'a pas de genre fixé.

## Mots relevés dans les sources, absents du jeu

Pour qui écrira des répliques en camfranglais. Tous viennent de [1], un lexique collaboratif : à faire valider avant usage. Les dialogues du jeu restent originaux ([DECISIONS_RECENTES](DECISIONS_RECENTES.md)).

| Mot | Sens donné par [1] |
|---|---|
| ben sikin | Taxi à deux roues |
| circuit | Gargote, « plus souvent à Douala » |
| kolo | Billet de 1 000 FCFA |
| nkap, do | L'argent |
| njoh | Gratuit |
| mola, tara, mbom | Gars |
| sauveteur | Marchand ambulant |
| tchop | Manger ; la nourriture |
| kwatt | Quartier |
| soya | Viande de bœuf braisée, vendue dans la rue |
| bobolo | Bâton de manioc |
| ndolo | Amour, emprunt au douala |

## Limites

- Document seul : aucun code, aucune réplique modifiés. Godot n'est pas installé dans l'environnement de rédaction ; la suite Godot n'a pas été lancée. Les contrôles Python (53) et JavaScript (17) passent.
- Les sources sont des lexiques collaboratifs, des blogs et des articles de presse. Deux études n'ont pas pu être relues : [12] (site indisponible) et [7] (accès refusé, extrait seulement). [1] a été lu de A à T ; [2] aux trois cinquièmes.
- Les numéros de ligne valent pour le commit `29bf913`.
- Le relevé couvre le code et les données, pas les images ni les textes des guides.

## Sources

Consultées le 25 décembre 2026.

1. [Wiktionnaire, annexe « Camfranglais »](https://fr.wiktionary.org/wiki/Annexe:Camfranglais), lexique collaboratif
2. [Cheikh Kemit Tsimi, « Camerounismes (1) », 11/03/2023](https://cheikhkemittsimi.com/2023/03/11/camerounismes-1/), blog
3. [Destination Cameroun, petit dictionnaire des expressions camerounaises](https://www.tumblr.com/destinationcameroun/117508122527/petit-dictionnaire-des-expressions-camerounaises), blog, sans date
4. [Camer.be, les restaurants « tourne-dos » de Douala, 12/02/2025](https://www.camer.be/amp/actualites/societe/cameroun-reportage-ces-restaurants-dits-tourne-dos-qui-dictent-leur-loi-dans-la-ville-de-douala-cameroon.html)
5. [Afrik.com, « Miondo, bobolo et mintoumba », 08/02/2022](https://www.afrik.com/miondo-bobolo-et-mintoumba-l-art-de-transformer-le-manioc)
6. [Mobilité Verte Yaoundé, diagnostic du transport artisanal par taxis, 24/06/2026](https://www.mobiliseyourcity.net/sites/default/files/2026-06/DIAGNOSTIC%20DU%20TRANSPORT%20ARTISANAL%20PAR%20TAXIS%20A%20YAOUNDE_0.pdf), page 4
7. [Revue Francisola, article sur le français du Cameroun](https://ejournal.upi.edu/index.php/FRANCISOLA/article/download/2565/1719), lu en extrait seulement
8. [Afrik.com, « Call box, ce violeur d'intimité », 29/11/2008](https://www.afrik.com/call-box-ce-violeur-d-intimite)
9. [Le360 Afrique, « Ndjangui, tontine, ndjanga », 16/03/2024](https://afrique.le360.ma/societe/cameroun-ndjangui-tontine-ndjanga-lepargne-solidaire-des-petites-bourses-se-porte-bien_T3XTF4UDDJHGBAV23TNDFX24LE/)
10. [Wikipédia en anglais, « Kongossa »](https://en.wikipedia.org/wiki/Kongossa), sans référence pour l'étymologie
11. [Wikipédia, « Camfranglais »](https://fr.wikipedia.org/wiki/Camfranglais), article signalé comme peu sourcé
12. [Mulo Farenkia, PhiN 41, 2007](https://web.fu-berlin.de/phin/phin41/p41t2.htm), cité par TARIFS, site indisponible le jour du relevé
