# Ville Vivante — point de reprise privé (25 décembre 2026)

**Ne pas envoyer ce lot dans developpement/regles-missions avant fusion autorisée de la PR #4.**
Ce projet Godot minimal n'est ni la scène de Douala ni une livraison jouable. Il
préserve les travaux locaux et valide le domaine économique indépendamment du rendu.
La référence d'intégration examinée est PR #4 commit 387dadb0ec81b037fa0ae9830617d9a18ba0971d.

## Tests réels Godot 4.8
Depuis le dossier décompressé :
```sh
godot --headless --path . --script test_wallet.gd
godot --headless --path . --script test_world_save.gd
godot --headless --path . --script test_economy_session.gd
```
Résultats : portefeuille 68/68, sauvegarde disque 43/43, session économie 22/22.
Total : 133 contrôles locaux réussis. Ces résultats ne remplacent pas les 490
contrôles Godot de la PR #4. Schema.gd est la copie du schéma commun relu dans #4.

## Raccord après fusion
- Repartir du HEAD effectivement fusionné ; ne jamais écraser les fichiers de Claude.
- Récupérer wallet.gd, world_save.gd, economy_session.gd, les trois tests et
  reglages/economie.gd dans prototypes/ville_3d. Ajouter "economie" à DOMAINES de
  reglages/registre.gd ; conserver tous les autres modules.
- Les neuf champs de solde initial sont proposés à zéro, modifiables dans F2 et
  appliqués uniquement à la création d'une partie, jamais rétroactivement.
- Créer Session au démarrage (après chargement de la configuration). Sur chargement,
  restaurer depuis le snapshot et non les valeurs initiales. Conserver les slots
  stables même si les noms des protagonistes changent.
- Remplacer le calcul provisoire poche = récompense moins dépenses de
  monde_interface.gd par la valeur de cash du portefeuille. Exposer banque et
  mobile comme soldes fictifs dans l'état UI. Créditer la mission une fois au
  moment de la transition effective ; identifiant de mission stable et global.
  Ne pas créditer à chaque frame ni selon le nom du protagoniste.
- Pour les démarches, vérifier que l'opération et la dépense sont cohérentes
  avant de muter la réputation, la population et la police. Préparer l'offre,
  valider le paiement, et garantir une transition atomique ; ne pas se contenter
  de résoudre d'abord et de débiter ensuite. Aucune réécriture automatique.
- Adapter la sérialisation game_state.gd ancienne aux identifiants stables de la
  flotte et des habitants, à la météo, la réputation et aux trois systèmes
  séparés ; ne pas appliquer l'ancienne version telle quelle. Préparer la
  restauration de tous les systèmes avant mutation, vérifier positions et
  cohérence mission/récompense, conserver la config F2 distincte de la progression.
- Étendre scripts/verifier-ville.sh aux trois suites locales, lancer ensuite la
  totalité des tests et vérifier l'atelier dans la scène réelle. Aucun push
  avant fusion et tests de régression réussis.
- a-reconcilier/ contient les anciennes copies non intégrées et les données de
  secteurs. Ne pas les remplacer directement dans la version commune ; examiner
  les différences et migrer sélectivement. Les fichiers de ce dossier ne sont pas
  testés par le présent mini-projet.

## Limites
Pas d'intégration de la scène, pas de test GPU/web, pas de transfert interjoueurs
ou entre PNJ, pas de transaction réelle. Le journal garde un plafond technique de
4096 mouvements par portefeuille et refuse les nouveaux mouvements au-delà :
prévoir une stratégie de compactage testée avant une campagne longue.

## Nouveau jalon : économie autonome des habitants
Référence de test actualisée : PR #4 commit 20965ff0143802c4c975da299ad3535d24826d41.
Les sources communes copiées dans residents/ et les réglages schema.gd,
consequences.gd et tarifs.gd sont des fixtures de test de ce commit, non des
changements à pousser. Ne pas écraser la version après fusion avec ces copies.

Nouveaux fichiers à examiner puis intégrer : resident_economy.gd,
resident_economy_adapter.gd, reglages/economie_habitants.gd,
test_resident_economy.gd et test_resident_economy_adapter.gd. Inscrire le module
"economie_habitants" dans le registre F2. La configuration des montants de départ
ne modifie pas une partie chargée ; les autres règles prennent effet sur les
jours suivants. Les dépenses utilisent les prix du service pricing.gd, jamais
une deuxième grille de prix. Les budgets et revenus provisoires sont fictifs ;
aucun chiffre ne doit être présenté comme un relevé de Douala.

Contrôles supplémentaires :
```sh
godot --headless --path . --script test_resident_economy.gd
godot --headless --path . --script test_resident_economy_adapter.gd
```
36/36 et 14/14. Total du jalon : **183 contrôles locaux réussis sur cinq suites**
(68 + 43 + 22 + 36 + 14). Les 600 habitants du test adaptateur sont les
habitants fictifs générés par la simulation de la PR, pas des personnes réelles.
Le test sur un jour a produit 298 travailleurs prévus, 161 devis repas et 135
devis de transport avec la graine 2712. Un changement de tarif change le bilan.

Raccord futur :
- Initialiser ResidentEconomyAdapter avec residents.sim et residents.pricing
  une fois les deux prêts, et transmettre configuration.data.modules.economie_habitants.
- La méthode tick_to_minute clôture uniquement les jours précédents et accepte
  les appels répétés ; limiter les rattrapages à 31 jours par appel. Prévoir un
  plafond de travail par frame avant utilisation en scène ; aucune mesure GPU.
- F2 configure l'économie des habitants (sans réinitialiser leurs soldes).
- Persister le snapshot avant restauration atomique coordonnée avec l'horloge,
  les profils PNJ, les missions et les systèmes de réputation. Ne pas charger
  un snapshot avec une population différente.
- Les sources communes donnent des routines prévues ; ce prototype impute le
  revenu selon le travail prévu, pas la présence réellement observée. Il traite
  un repas extérieur et un trajet aller payant par jour, les prestations locales
  effectivement identifiées et le reste comme flux externe. Pas encore de
  stocks, loyers, emplois dynamiques, comptes bancaires des PNJ, prêts ou coûts
  de production. Les mineurs n'ont pas de compte actif dans cette tranche ;
  les dépenses de leur foyer seront un futur système séparé.
- L'adaptateur utilise deux méthodes internes de la simulation (_schedule,
  _place), à stabiliser lors du raccord. Le rattrapage utilise l'état météo et
  tarifaire disponible au moment du calcul ; historique météo/prix à prévoir
  avant de prétendre à une reproduction exacte des jours passés.
- Le règlement journalier valide les achats et les revenus dans une copie puis
  les applique atomiquement. Conservation de l'argent local vérifiée ; revenus
  et dépenses externes explicitement séparés. Pas de dette ni de solde négatif.

Ne pas publier ou fusionner motu proprio. Aucun changement de branche effectué.

## Jalon : stocks, commerces et achats
Le développement reste privé : PR #4 ouverte, HEAD 20965ff0143802c4c975da299ad3535d24826d41.
Nouveaux fichiers : business_ledger.gd, business_purchase.gd,
reglages/commerces.gd, test_business_ledger.gd, test_business_purchase.gd.

- Registre commercial : capital initial, inventaire multi-articles, valeur du
  stock au coût moyen pondéré entier, achats de gros, ventes, frais journaliers,
  résultat et identité actifs = capital initial + résultat. Les unités
  invendues, ruptures, pertes et rejets pour fonds insuffisants ont des effets
  explicites. Le prix de vente vient du service pricing.gd. Le taux de gros
  est un réglage fictif, pas une donnée réelle de Douala.
- Réapprovisionnement autonome par article et par jour à partir de l'heure F2,
  limité par le seuil, la quantité cible, la capacité et la caisse. Une seule
  commande effective par jour/article, même après chargement.
- Achat transactionnel client/commerce : préparer et valider les deux états,
  perte de stock et débit client cohérents, protection contre les relectures,
  paiements fictifs espèces/banque/mobile. Identifiants stables de commande
  fournis par l'appelant. Aucun crédit supplémentaire au compte personnel du
  commerçant : la caisse commerciale doit rester distincte.
- Restauration par rejeu du journal commercial ; frais déjà payés non redébités,
  même si les paramètres F2 changent. Les frais non provisionnés suspendent le
  commerce sans dette ni charge prétendument payée ; pas encore de financement
  ou recapitalisation permettant de relancer automatiquement une faillite.
- Inscrire le nouveau domaine "commerces" dans le registre après fusion.
  Initialiser chaque entreprise par ID stable. Adapter pricing.gd pour
  présenter les quantités disponibles, et utiliser BusinessPurchase pour les
  paiements du joueur. Pour les PNJ, ne pas compter en plus les anciennes
  recettes personnelles du même vendeur : préparer un règlement coordonné
  entre ResidentEconomy et ses entreprises. Les snapshots de l'économie, des
  entreprises et des stocks doivent être restaurés ensemble. Le raccord de
  sauvegarde globale n'est pas encore implémenté.
- Les limites techniques (64 produits, 4096 écritures par entreprise) sont
  internes ; compacter les journaux avant de viser une longue campagne.
  L'adaptateur d'achat prépare les deux snapshots intégralement, ce qui
  privilégie la cohérence ; à optimiser et mesurer dans la scène réelle.
- Ne pas présenter ces modules comme un commerce 3D déjà jouable. Pas de
  recrutement, de paie d'employés, de crédit ni d'interface de magasin intégrée.

Tests Godot 4.8 réellement exécutés :
```sh
godot --headless --path . --script test_business_ledger.gd
godot --headless --path . --script test_business_purchase.gd
```
43/43 et 13/13. Régression intégrale du mini-projet : **239/239** sur sept
suites (68 + 43 + 22 + 36 + 14 + 43 + 13). Les 490 contrôles de la PR #4
restent distincts.

Prochaine priorité : paie et contrats d'emploi, puis raccord atomique entre les
habitants autonomes et les entreprises. Toujours garder les tâches de Claude
sur sa branche, sans push ni fusion tant que Merveil n'a pas donné son accord.

## Jalon parallèle : emploi, financement, sauvegarde coordonnée
Trois sous-agents ont travaillé sur des fichiers disjoints, puis le coordinateur
a relancé les suites sur l'ensemble des sources. Aucun push ni fusion.
PR #4 toujours ouverte au dernier contrôle de cette session.

Nouveaux modules :
- employment_contracts.gd + reglages/emploi.gd : contrats adultes, jours et
  horaires, périodes, présence, rémunérations dues au prorata, rupture
  préservant les droits acquis, identifiants de paie stables et journal.
  Un contrat par jour, pas encore de poste traversant minuit ni d'heures sup.
- payroll_settlement.gd : préparation et règlement atomique entre deux
  portefeuilles fictifs, validation de l'employeur/employé selon un registre de
  portefeuilles fourni par l'appelant, refus du débit orphelin et de la
  confirmation sans mouvement. Si fonds insuffisants la créance subsiste.
  Le paiement depuis BusinessLedger nécessite une vraie écriture de charge
  salariale et son raccord (ne pas détourner une vente ou un achat de stock).
- business_financing.gd + reglages/financement.gd : réserve de capital
  distincte de la caisse opérationnelle, apports et retraits atomiques et
  bornés ; aucune création d'argent. La réserve n'est pas encore mobilisable
  par le registre des stocks et ne fait pas partie de ses recettes ou profits.
- economic_bundle.gd : agrégat des portefeuilles protagonistes, comptes des
  habitants et registres de boutiques, identifiants achat préfixés par boutique
  et slot, vérification bijective des paiements/ventes. Prépare toutes les
  instances avant adoption, utilise la sauvegarde disque avec validateur
  sémantique et secours. L'agrégat remplace les références à la restauration :
  les appelants doivent résoudre les instances depuis lui. Il n'inclut pas
  encore contrats, paie, réserves de financement ni l'horloge de la scène.
- Revue de régression indépendante : resident_economy refuse désormais un
  snapshot last_day=-1 avec comptes déjà mouvementés et business_ledger
  refuse le namespace restock usurpé lors du rejeu. Aucun changement de version.
  Un recul à un autre jour >=0 ne peut pas être détecté à partir de compteurs
  non datés : vérifier horloge globale avec l'agrégat. Les commerces fondés
  en milieu de campagne ont encore besoin d'une origine temporelle persistée.

Contrôles nouveaux :
```sh
godot --headless --path . --script test_economic_bundle.gd
godot --headless --path . --script test_business_financing.gd
godot --headless --path . --script test_employment_contracts.gd
godot --headless --path . --script test_economy_edge_cases.gd
godot --headless --path . --script test_payroll_settlement.gd
```
18 + 34 + 51 + 39 + 12 = 154 contrôles nouveaux réussis.
Total de régression des 12 suites Godot 4.8 : **393/393 réussis, zéro échec
inattendu**. Un cas de limitation connue (origine temporelle commerce) est
reproduit séparément dans l'audit et ne compte pas comme un contrôle réussi.
Les 490 contrôles de la scène de la PR #4 ne sont pas inclus.

Après fusion : adapter les API au HEAD intégré, inscrire tous les domaines
nouveaux au registre F2, raccorder les commerces aux PNJ sans créditer deux
fois les recettes, ajouter les opérations de capital et salaire au vrai
registre commercial, intégrer l'état financier/emploi/horloge au format global
versionné et relancer tous les contrôles. Aucun de ces modules ne constitue une
scène 3D complète déjà jouable.

## Jalon : capital d'exploitation, emploi des habitants et catalogue Douala

Régression complète Godot 4.8 : 471 contrôles réussis, zéro échec inattendu
(14 suites : 393 + 38 + 40), plus une limitation connue reproduite
(origines temporelles des commerces). Validation Python : 42/42.

- `business_ledger.gd` v2 : apports/retraits de capital d'exploitation,
  journal et séparation des contributions nettes/bénéfices, migration v1.
  La réserve `business_financing.gd` reste distincte ; pas de transfert
  réserve/caisse automatique ni charge salariale dans le registre commercial.
- `employment_resident_adapter.gd` : 600 habitants, 298 contrats synthétiques
  de test, 190 mineurs refusés, 102492 minutes prévues ; exclusion explicite
  des anciens revenus et création de créance opt-in au jour clôturé.
  Les présences sont planifiées et non observées, aucune paie confirmée.
- `a-reconcilier/validation_secteurs/` : validation stricte du catalogue
  documentaire (6 arrondissements, 38 noms, 19 sources déclarées, 9 corridors
  candidats, 3 demandes ouvertes, 1 lieu fictif). Pas de géométrie ni de
  routage attesté ni de vérification distante. Voir le README dédié.
- `export_economic_demo.gd`, `economic-demo.json` et scripts de rendu :
  photographie de diagnostic du point de reprise précédent (393 contrôles),
  exécutée sous Godot sur 600 habitants, sept jours virtuels. Visualisations
  des données calculées, pas des captures de la scène ni de l'interface du jeu.
  Prix et habitants fictifs, prix à confirmer sur le terrain.

Tout le travail est isolé de la PR #4. Après fusion autorisée : intégrer
sur la base à jour avec registre F2 pour chaque réglage, tester sur GPU et
web, valider les données spatiales et les prix, et résoudre la paie en caisse
commerciale sans double rémunération. Aucun changement GitHub de notre part.

## Jalon : paie commerciale, réserve et horloge économique commune

Régression complète sous Godot 4.8 : **625 contrôles réussis, zéro échec** sur 18 suites.
Validation documentaire Douala : **42/42 Python**. Le cas d'origine temporelle
commerciale précédemment signalé est corrigé : ouverture au jour mondial choisi,
clôture et reprise depuis un snapshot v3 (v1/v2 compatibles).

- business_ledger.gd : charges salariales séparées des frais et du capital, à
  partir d'un jour travaillé clôturé ; origine de création persistée.
- business_payroll.gd : appariement du contrat, de la caisse et du portefeuille
  salarié, règlement atomique, rejet des doubles paiements et montants incohérents.
  47 tests nouveaux. La créance subsiste si fonds insuffisants.
- business_financing.gd / reserve_transfer.gd : réserve mobilisable directement
  en caisse, retour limité au capital libéré ; appariement de leurs journaux,
  pas de portefeuille intermédiaire ni de bénéfice artificiel. 35 tests nouveaux.
- test_ledger_payroll_origin.gd : 50 contrôles sur le grand livre et son origine.
- economic_bundle.gd : propage le jour initial et clôture une journée simultanément
  pour les habitants et commerces ; rejette une horloge divergente et les
  sauvegardes dissociant les mouvements de paie/reserve des registres absents.
  20 tests nouveaux et 2 cas d'audit corrigés (ancienne limite levée).
  Les callbacks de devis et d'activité doivent être sans effets externes.
  Les références de commerces et habitants sont remplacées au succès d'une clôture.
- Le format global v1 n'inclut toujours pas les contrats/portefeuilles salariés
  ni les réserves : leur sauvegarde cohérente s'effectue séparément en test.
  Prochain jalon : agrégat persistant étendu avec registre fiable des employés,
  contrats et réserves, puis raccord avec la vraie scène et registre F2.
- Les prix sont fictifs ; aucun système ajouté n'est encore raccordé à la scène 3D.

Reproduire les 18 suites depuis ce dossier :
  GODOT=/usr/local/bin/godot bash verifier-economie.sh

PR #4 : commit 20965ff0143802c4c975da299ad3535d24826d41, indépendant :
53 contrôles Python + 17 JS + 507 Godot réussis, GO technique sans fusion.
La branche indépendante chatgpt/economie est réservée au chantier économique,
sans modification de developpement/regles-missions ni de la branche Claude.

## Base commune mise à jour

La PR #4 a été fusionnée par Merveil dans `developpement/regles-missions`
(commit `6b976100be98305a6c928053c85d05d71180835b`). La branche
`chatgpt/economie` récupère cette base tout en conservant le prototype
autonome dans son propre dossier. Aucun raccord à la scène ni fusion d'une
autre PR n'est effectué par cette opération.

## Durcissement de la sauvegarde agrégée

Le même invariant temporel (dernier jour clos des habitants et de chaque
commerce) et le rapprochement des achats sont désormais appliqués lors de la
clôture, y compris au rejeu du jour, de la restauration et de l'écriture. La
validation sémantique contrôle aussi l'ancien primaire avant de le copier en
secours. Une ancienne enveloppe valide mais contenant des horloges divergentes
ne peut donc plus remplacer la dernière copie cohérente.

Après un chargement depuis le secours, appeler explicitement
`bundle.recover_slot(store, slot, population, resident_config, shop_configs)`
pour réparer le primaire par le même validateur, puis poursuivre la partie.
Aucun changement de version de format : les instantanés v1 cohérents restent
lisibles. Le registre de population et de commerces doit toujours correspondre à
la partie sauvegardée ; les migrations de registre et l'agrégation persistante
des contrats/réserves restent à réaliser.

`test_bundle_integrity.gd` reproduit le défaut de la version précédente
(7 échecs sur 14 contrôles) et vérifie le refus atomique, le secours, la
récupération explicite et la sauvegarde suivante (18 contrôles après correction).

### Achat avec sauvegarde immédiate

Pour un emplacement économique dédié, initialisé par save et utilisé par
un seul écrivain, appeler purchase_saved(store, save_slot, slot, shop_id,
event_id, article, qty, quote, account). Le premier numéro désigne le fichier,
le second le protagoniste. Réutiliser le même identifiant lors d'une reprise.
La session courante doit correspondre au disque. En cas de divergence, comparer
les états avant de choisir lequel conserver. Un secours exige recover_slot
puis un rechargement. Après succès, reprendre les références depuis l'agrégat.

Le chargement et la validation sont synchrones. Cette méthode convient aux
points de transaction du prototype. Elle ne verrouille pas le fichier entre
processus et ne couvre ni l'inventaire 3D ni la position. Mesurer son coût
avant raccordement à la scène principale. test_purchase_saved.gd simule
notamment le refus d'écriture du primaire après rotation de la sauvegarde.

### Mesure du coût d'un achat durable

Exécuter `godot --headless --path . --script bench_checkout.gd` depuis ce
dossier. Pour chaque historique de 0, 100, 1 000 et 4 000 paiements, le script
chronomètre sept achats successifs, puis contrôle la relecture sur disque,
les espèces et le stock. La préparation du journal et la relecture finale
sont hors chronométrage. Les montants ne sont que des valeurs de test.
Les médianes et maxima dépendent de la machine, du disque et de la charge.
Aucun seuil universel de performance n'est imposé. Ce cas ne simule qu'un
habitant et un commerce, sans rendu, avec un seul écrivain. Pour de longs
journaux, ne pas utiliser ce chemin synchrone dans la boucle de rendu.

### Miroir de la dernière génération dans Godot (T-ECO, génération 2)

`WorldSave.save_protected(slot, payload, validator)` conserve le primaire et,
si possible, une copie `.mirror` exactement identique. La copie `.bak`
reste la génération précédente. Une sauvegarde ordinaire invalide tout
miroir périmé avant d'engager le nouveau primaire.

- `false` : le nouveau primaire n'a pas été engagé.
- `true`, `last_degraded == false` : réussite (avec miroir pour une
  écriture protégée).
- `true`, `last_degraded == true` : primaire engagé, miroir indisponible.
  Afficher le message de `last_error`, **ne pas répéter l'achat**.
  Contrairement au contrat Python `save_protected`, le booléen Godot indique
  toujours l'engagement du primaire, et non le succès du miroir.

Au chargement, l'ordre de préférence est primaire, miroir, puis secours.
`last_recovery_source` indique la source (`primary`, `mirror`, `backup`).
`last_recovered` impose une restauration explicite avec le même validateur
métier avant de reprendre les achats. Aucun fichier n'est modifié en lecture.
Un primaire valide n'est jamais remplacé par la restauration.

`bundle.purchase_saved(..., account, true)` active cette protection pour
l'achat. La mémoire adopte la transaction même si le miroir échoue. Le statut
du service est à consulter immédiatement ; les opérations suivantes le
réinitialisent. Un rejeu identique ne réécrit pas le disque et ne garantit
pas la réparation d'un miroir manquant. Le prix, le stock et le portefeuille
restent cohérents. Le mode ordinaire reste le défaut pour les anciens appels.

Tests locaux Godot 4.8 headless : 22 suites, 717 contrôles réussis, zéro échec,
dont 35 nouveaux sur les reprises, l'écriture interrompue, la dégradation,
les trois emplacements et l'achat idempotent. Aucun test de rendu ou raccord
à la scène principale n'a été exécuté ; le prototype demeure autonome.
Le service reste mono-écrivain ; le miroir ne remplace ni une sauvegarde
externe ni une mesure de latence sur la machine du joueur.
