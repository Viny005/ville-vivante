# Akwa Z0 — états du taxi, de la demande à la descente

Recensement statique des transitions d'une course de taxi demandée par le joueur, demandé pour préparer le branchement sans inventer de règle. Le « taxi » ici est une course de passager : héler au bord de la rue ou commander un dépôt. Ce n'est ni le métier « chauffeur de taxi » des habitants, ni la circulation ambiante, ni le point de repère « Le taxi jaune » du prototype JS.

Le critère demande de référencer les transitions existantes, l'annulation et le refus, de distinguer **implémenté** de **absent**, et de définir les observations attendues sans inventer de tarif. Ce document ne remplace pas un parcours réel sous Godot.

## Repérage

- Scène jouable : `prototypes/ville_3d/main.tscn`, racine `VilleVivante` (`Node3D`) avec `res://monde_interface.gd`, qui étend `world.gd` (`main.tscn:3-6`, `monde_interface.gd:1`).
- `world._ready()` crée la simulation des habitants, `residents` (`street_cast.gd`) et `traffic`, puis `apply_modules()` → `configure_residents()` → `residents.pricing.setup(sim, modules.tarifs)` (`world.gd:94-100`, `world.gd:129-130`, `world.gd:536-543`, `reglages/registre.gd:5`). Les tarifs sont donc un module F2, pas une constante du document.
- Interface : `ui.demande` est connecté à `_demande`, qui ne traite que l'action `"demarche"` (`monde_interface.gd:27`, `monde_interface.gd:68-81`). `etat.taxi` existe vide (`interface/etat.gd:28`) ; `affichage._taxi()` le dessine s'il est rempli (`interface/composants/affichage.gd:139-166`), mais `update_hud()` ne le renseigne jamais (`monde_interface.gd:95-110`).
- Téléphone : la page `"taxi"` affiche « Commander un dépôt » avec des valeurs en dur (`interface/composants/ecran_telephone.gd:185-203`), l'application est listée (`ecran_telephone.gd:6-9`) et la planche de référence la montre (`interface/ecrans/planche_telephone.gd:4`, `planche_telephone.gd:15-25`). En jeu, `update_hud()` n'ouvre que `"appel"` ou `"messages"` (`monde_interface.gd:115-118`) ; `interface.traiter()` ne consomme les touches que pour un écran plein cadre (`interface/interface.gd:74-95`) et `telephone.gd` n'a pas de navigation (`interface/composants/telephone.gd:42-49`). La page taxi n'est donc pas un service.
- `prototypes/akwa/contenu/akwa.json:10` place « Le taxi jaune » comme repère de mission, sans course.
- Cible : VV-03 exige « effectuer un trajet en taxi avec coût et arrivée corrects » (`docs/CAHIER_DES_CHARGES.md:54`) ; `docs/VIE_URBAINE.md:10`, `docs/VIE_URBAINE.md:21` et `docs/VIE_URBAINE.md:30` listent trajets taxi, prix annoncé, interruption et « restent à programmer » ; `docs/DECISIONS_RECENTES.md:11-15` prévoit taxis commandables et paiement des trajets.

## Implémenté aujourd'hui

| Brique | Ce qui est fait | Source | Limite |
|---|---|---|---|
| Devis `ride()` | Calcule distance, base, trajet court, distance incluse, prix au km, plafond, nuit, niveau général, pluie, pointe, pénurie et relation ; renvoie `mode`, `nom`, `km`, `prix`, `plafond`, `negociable`, `minutes`, `statut`, `details`. | `residents/pricing.gd:47-80`, `reglages/tarifs.gd:17-22`, `world.gd:542`, `monde_interface.gd:211-222`, `residents/test_tarifs.gd:92-95`, `test_atelier.gd:144`, `test_atelier.gd:218` | Aucun choix joueur : sert à la Carte et aux tests. `taxi_ramassage` et `taxi_depot` ne sont pas sélectionnés en jeu. |
| Réponse à une offre `hail_taxi()` | Fonction pure : accepte ou refuse avec `raison` (`recherche`, `route`, `prix`) et `replique`. | `residents/pricing.gd:91-100`, `reglages/tarifs.gd:58-61`, `residents/test_tarifs.gd:104-110` | Aucun appelant dans le jeu : seuls `pricing.gd` et `test_tarifs.gd` le citent. Pas de véhicule assigné, pas d'animation, pas de son. |
| Durée abstraite `travel_minutes()` | Attente + distance/vitesse, pointe et pluie ; vitesses dans `routines.json` (`taxi` 18 km/h, `attente_min` 6). | `residents/resident_sim.gd:148-156`, `residents/data/routines.json:18`, `pricing.gd:79` | Sert aux PNJ et au devis, pas à animer une voiture de course. |
| Taxis en circulation | Deux taxis dans la flotte F2, enseigne `TAXI`, modèle détaillé avec conducteur. | `reglages/vehicules.gd:11-13`, `reglages/vehicules.gd:23`, `traffic.gd:24-44`, `traffic_vehicle.gd:182-195`, `traffic_vehicle.gd:205-211`, `test_traffic.gd:31-40`, `test_realisme.gd:99-100` | Boucle de circulation/recyclage : aucun passager, arrêt client ni course. |
| Chauffeurs taxi PNJ | Métier `taxi`, routine `conduire_taxi` au `gare_taxi` ; `state_at()` peut donner `trajet` avec `mode=taxi`. | `residents/data/routines.json:42-44`, `resident_sim.gd:161-173`, `resident_sim.gd:184-191`, `residents/data/activities.json:22-24`, `activities.json:59-60`, `test_residents.gd:92` | `conduire_taxi` est exclu de la rue (`street_cast.gd:75-82`) ; un `trajet` mode taxi reste une marche rapide sur le trottoir, pas un passager dans une voiture ; aucun `attendre_client` pour taxi (`pricing.gd:203-211` ne vise que `mototaxi`). |
| Bandeau « héler » | Composant prêt : destination, prix, durée, prix courant, réplique, touches `Q D Z S E R`. | `interface/composants/affichage.gd:139-166`, `interface/demo.gd:15` | `etat.taxi` jamais rempli par le jeu ; la situation `02-heler-un-taxi` est une démo, pas le parcours. |
| Carte des trajets | Compare les moyens avec durée, prix et note ; `Z/S` change le choix affiché. | `interface/ecrans/carte.gd:8-9`, `carte.gd:13`, `carte.gd:22-35`, `carte.gd:79-90`, `monde_interface.gd:211-222`, `test_atelier.gd:216-218` | `etat.commandes` n'a que `"demarche"` (`etat.gd:26`) ; `_demande()` ignore tout sauf `"demarche"` (`monde_interface.gd:68-70`) ; `"y_aller"` n'existe que dans les exemples (`interface/exemples.gd:52`). |

## Machine à états attendue

| État | Statut aujourd'hui | Transition(s) | Observation attendue |
|---|---|---|---|
| `S0 libre / circulation` | Partiel : taxis visibles, PNJ en `trajet` abstrait ; aucune course joueur. | `→ S1` par une demande joueur : **absente**. `→ fin` sans course. | Des taxis avec enseigne `TAXI` circulent ; aucun bandeau `etat.taxi`, aucun prix de course joueur ; un habitant peut être `trajet` mode `taxi` sans être passager. |
| `S1 demande / choix du moyen` | Partiel : la Carte affiche les moyens et prix ; le téléphone taxi est une maquette. | `→ S2` devis : partiel via la Carte, sans validation. `→ S0` abandon/fermeture d'écran. | Carte : moyens non vides de `ride()` avec prix, durée et note ; pas de sélection confirmée ; téléphone n'ouvre que `appel`/`messages`. |
| `S2 prix annoncé / devis` | Implémenté comme calcul (`ride()`) et affichage de note ; absent comme négociation taxi. | `→ S3` offre : **absente** en jeu. `→ S0` annulation avant offre. | `ride()` renvoie `prix`, `plafond`, `minutes`, `details` ; le montant attendu est celui de `pricing.ride()` pour la même entrée, avec plafond et détails, pas un autre tarif ; aucun débit. |
| `S3 offre / attente de réponse` | `hail_taxi()` implémenté en test ; absent en jeu. | `→ S4` accepte. `→ S2` ou `→ S0` refus. `→ S0` annulation joueur : **absente**. | `hail_taxi()` renvoie `accepte`, `raison`, `replique` ; raisons `recherche`, `route`, `prix` ; aucun véhicule ne change de cap, aucun klaxon visuel/sonore branché. |
| `S4 course / trajet avec passager` | Absent pour le joueur ; présent seulement comme abstraction PNJ (`trajet`). | `→ S5` arrivée. `→ interruption / accident` : absent. | Aucun lien joueur → taxi de la flotte ; aucun arrêt, embarquement, itinéraire de course ni temps de trajet joueur. |
| `S5 descente / paiement` | Absent. | `→ S0` fin de course. | Aucun débit de course ; `poche` = récompense de mission − `depenses` de démarches seulement (`monde_interface.gd:63-65`, `monde_interface.gd:74-78`, `monde_interface.gd:191-194`) ; aucun reçu taxi. |

## Refus et annulation — ce qui est branché

- **Refus `recherche`** : `hail_taxi()` renvoie `accepte:false, raison:"recherche"` quand `taxis=false` (`pricing.gd:92-93`). La valeur vient de `standing.effects().taxis` ← `police.info().taxis` (`standing.gd:128-132`, `residents/consequences.gd:12-13`) ; les paliers `police_4` et `police_5` ont `taxis=false` (`reglages/consequences.gd:17-18`). Réplique `taxi_recherche` : « Le chauffeur te reconnaît et accélère. » (`reglages/tarifs.gd:61`). Couvert par `test_tarifs.gd:110` et `test_residents.gd:244`.
- **Refus `route`** : seulement pour `taxi_ramassage`, quand `Population.roll(passing,41) < .33` (`pricing.gd:94-96`). Réplique `taxi_route` : « Le taxi accélère et repart : ce n'est pas sa route. » (`tarifs.gd:60`). Comportement décrit comme estimé dans `docs/TARIFS_ET_NEGOCIATION.md:16` et `docs/TARIFS_ET_NEGOCIATION.md:82`.
- **Refus `prix`** : si l'offre est sous `prix * (.88 + .2 * roll(passing,42))` (`pricing.gd:97-99`). Réplique `taxi_prix` : « Le chauffeur secoue la tête : pas à ce prix. » (`tarifs.gd:59`).
- **Acceptation** : réplique `taxi_oui`, « Coup de klaxon : le chauffeur accepte. » (`tarifs.gd:58`). Le klaxon est un texte ; aucun son n'est branché.
- **Annulation** : aucune transition taxi. Fermer un écran est possible (`interface/interface.gd:60-66`, `interface.gd:80-82`) mais sans effet sur une course inexistante. `R`/`later` ne concerne que l'appel de mission entrant (`world.gd:279-286`) ; `walk_away()` ne concerne que le marchandage d'articles (`pricing.gd:188-196`), pas le taxi.

## Observations attendues, sans inventer de tarif

- **Au lancement** : `etat.taxi` vide, `etat.commandes` sans `"y_aller"` ; `trajet` n'est écrit qu'à l'ouverture de Carte/Carnet et tant qu'un écran est ouvert (`monde_interface.gd:35-38`, `monde_interface.gd:106-109`), donc il peut rester en cache après fermeture sans lecteur ; la flotte contient des taxis ; `residents.pricing.settings` reflète `modules.tarifs`.
- **Carte ouverte** : `trajet.moyens` contient les moyens non vides de `ride()` pour `akwa → bonapriso` au même `minute` et `avis` ; prix affiché = `Interface.VV.montant(ride().prix)`, durée = `"%d min" % ride().minutes`, note = motifs de `details` sauf la base (`monde_interface.gd:218-221`). Aucune validation de moyen n'est attendue.
- **Si un bandeau taxi apparaît un jour** : `etat.taxi` doit être écrit par le jeu, pas par `demo.gd` ; `affichage._taxi()` affiche `destination`, `prix`, `duree`, `usuel`, `reponse`, `verbe`, `ecran`, et écrit « Partagé » en dur (`affichage.gd:159`) — à vérifier avant de l'utiliser pour un dépôt. Les touches affichées `Q/D/Z/S/E/R` recouvrent déjà déplacement, interaction et « plus tard » (`world.gd:159-164`, `world.gd:279-286`) : une convention sans conflit reste à définir.
- **`hail_taxi()`** : pour une entrée fixe, le résultat est déterministe selon `passing` ; `taxis=false` ⇒ toujours `recherche` ; `taxi_ramassage` ⇒ une partie des graines donne `route` ; `prix` si `offre < prix * (.88 + .2 * roll)` ; `accepte` seulement si l'offre atteint le seuil, qui peut dépasser `prix` (`pricing.gd:94-100`). C'est une fonction pure : aucun effet de bord.
- **Refus police** : aux niveaux 4–5, `effects.taxis=false` ; `hail_taxi(..., taxis=false)` ⇒ `recherche` ; les taxis de la flotte continuent de circuler, ils ne disparaissent pas.
- **Course, si elle est implémentée plus tard** : un taxi de la flotte s'arrête près du joueur, le joueur monte, le véhicule suit un itinéraire choisi, la durée annoncée correspond à une règle explicite (`travel_minutes` ou autre), le prix débité égale le prix annoncé ou négocié, et une annulation avant départ ne débite rien. Ce sont des attentes de conception, pas des constats de cette branche.

## Tests existants utiles

- `residents/test_tarifs.gd:92-110` : `ride()` pour `taxi_ramassage`/`taxi_depot` et `hail_taxi()` sur 100 tirages.
- `residents/test_residents.gd:92` : des habitants passent du temps en `trajet` ; `test_residents.gd:244` : au niveau de police 5, `effects.taxis` est faux.
- `test_atelier.gd:144` : `ride()` applique le niveau général des prix ; `test_atelier.gd:216-218` : la Carte affiche trois moyens calculés par le jeu.
- `test_traffic.gd:31-40` : deux taxis dans la flotte ; `test_realisme.gd:99-100` : taxi détaillé avec conducteur.

Aucun de ces tests n'a été lancé dans ce passage : tâche documentaire, aucun fichier de code modifié.

## Limites de ce recensement

- Lecture statique uniquement : aucun lancement Godot, aucune capture ni parcours réel.
- `etat.taxi`, la page téléphone `"taxi"` et les touches `Q/D/Z/S/E/R` ne sont pas observés en jeu ; ils n'ont pas d'appelant.
- Les GLB ne sont pas décompilés : le détail visuel exact du taxi (portes, compteur, climatisation) n'est pas connu.
- Les branches en revue (T-127 conduite, T-128 intérieurs, T-163 commandes) peuvent ajouter des transitions ; ce document décrit la branche courante.
- Ne pas confondre `trajet` d'habitant (abstraction de temps) avec une course de joueur ; ne pas confondre la circulation taxi avec un service de transport.
