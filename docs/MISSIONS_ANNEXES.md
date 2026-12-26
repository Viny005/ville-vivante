# Six missions annexes originales

Ces fiches sont des propositions de contenu documentaire, pas des missions déjà implémentées ni des faits sur Douala. Tous les lieux nommés ci-dessous sont fictifs. Les personnages sont composites. Les montants sont des propositions de jeu à valider par ChatGPT dans la planification VV-08 et VV-09 ; ils ne décrivent aucune transaction réelle.

Chaque fiche reprend les conventions de `MISSION_REFERENCE.md` : état accepté/suspendu/repris, étapes explicites, choix distincts, nœud de reprise, succès terminal unique et récompense attribuée une seule fois.

## MA-01 — Le carnet de l'atelier

**Zone de jeu** : New Bell, Marché Central, « galerie des Trois Couleurs » fictive.

**Déclencheur** : entre 08:00 et 11:30 fictives, une fabricante nommée Flora attend devant son atelier. Elle demande au joueur de retrouver un carnet de commandes tombé pendant le passage du camion de livraison.

**Refus possible** : le joueur peut répondre « Je ne peux pas maintenant » sans pénalité ni répétition automatique immédiate. Flora garde la proposition dans son journal pendant la même journée virtuelle ; elle peut la reprendre à sa prochaine présence.

**Suspension/reprise** : toutes les étapes peuvent être interrompues. Les indices déjà trouvés restent mémorisés.

**Étapes**

1. `start` — écouter la demande et choisir une piste.
   - Dialogue : « J'ai perdu l'inventaire juste avant l'ouverture. Deux commerçants ont vu passer le carton, pas le carnet. »
   - Choix A : « Je refais ton chemin depuis la galerie. »
   - Choix B : « Je demande aux vendeuses qui ont aidé le livreur. »
2. Piste trajet : repérer trois indices publics dans la galerie, puis retourner à l'atelier.
3. Piste commerçants : comparer les versions de deux personnes sans chercher à les piéger.
4. `retry` — si les horaires ou la disponibilité empêchent une personne de répondre, revenir plus tard sans perdre les indices.
5. `end` — remettre le carnet à Flora ou convenir d'une place sûre pour le déposer.

**Dialogue de succès** : « On ferme l'atelier avec toutes les pièces comptées. Merci d'avoir pris le temps. »

**Conséquences** : ouverture d'un petit service de dépôt fictif dans la galerie ; meilleure réputation auprès des artisans locaux. Aucun objet ou récompense n'est dupliqué.

**Récompense proposée** : 1 200 FCFA à valider par ChatGPT (VV-08).

**Critères de test**

- Accepter, suspendre, quitter, reprendre et terminer dans l'une ou l'autre piste.
- Refuser sans modifier le portefeuille ni les relations.
- Prouver que les étapes peuvent attendre jusqu'au créneau suivant de Flora.
- Prouver qu'une seconde récompense est rejetée.

## MA-02 — L'eau avant la coupure

**Zone de jeu** : Deïdo, « résidence du Manguier Bleu » fictive.

**Déclencheur** : après 16:30 fictives, une voisine nommée Awa demande de récupérer une réserve d'eau pour trois foyers avant une coupure planifiée du quartier. La mission n'est proposée que si les deux pompes fictives sont marquées disponibles.

**Refus possible** : « Je peux aider ailleurs » clôt provisoirement la demande sans imposer de dette sociale ni lancer un minuteur punitif.

**Suspension/reprise** : les conteneurs déjà livrés restent dans l'inventaire et ne sont pas à rapporter.

**Étapes**

1. `start` — choisir entre organiser les voisins ou préparer les contenants.
   - Choix A : « Je partage les tâches rue par rue. »
   - Choix B : « Je vérifie d'abord les contenants disponibles. »
2. Étape collecte : remplir un nombre limité de contenants à la pompe publique accessible.
3. Étape distribution : porter les réserves aux trois foyers inscrits sur la liste d'Awa.
4. `retry` — si une pompe est indisponible, informer le joueur et reprendre après réouverture.
5. `end` — confirmer les trois livraisons et noter la coupure terminée.

**Dialogues**

- Awa : « Personne n'est obligé d'aider. Mais si tu commences, annonce-le clairement à ceux qui attendent. »
- Voisine lors d'un refus : « On trouvera une autre solution. Le premier créneau reste noté pour toi. »
- Fin : « Tu as laissé les maisons prêtes pour ce soir. »

**Conséquences** : les voisins peuvent proposer des échanges futurs sans stock illimité ; le niveau de relation de la résidence peut augmenter une fois.

**Récompense proposée** : 900 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : disponibilité des pompes, refus sans blocage, reprise après coupure, livraison atomique et récompense unique.

## MA-03 — Le rendez-vous d'ascenseur

**Zone de jeu** : Bonanjo, « tour des Miroirs » fictive.

**Déclencheur** : entre 07:30 et 09:30 fictives, Samuel demande au joueur d'indiquer à un candidat le chemin du cabinet situé au quatrième étage. La mission devient disponible si le bâtiment est ouvert.

**Refus possible** : le joueur peut décliner. La candidature reste fictive et ne reçoit pas de jugement permanent.

**Suspension/reprise** : le joueur peut accompagner le candidat, se séparer pour une course rapide, puis retrouver le rendez-vous dans la plage horaire suivante.

**Étapes**

1. `start` — choisir entre préparer les documents ou vérifier le trajet.
   - Choix A : « On rassemble les copies utiles ici. »
   - Choix B : « Je vérifie les sorties et l'escalier de secours. »
2. Rencontre : accueillir le candidat devant le hall du bâtiment.
3. Route : accompagner à pied jusqu'au bon étage ou indiquer clairement le chemin.
4. `retry` — si l'ascenseur est en maintenance, emprunter l'escalier accessible ou replanifier.
5. `end` — confirmer l'arrivée sans intervenir dans les réponses à l'entretien.

**Dialogues**

- Samuel : « Tu peux aider à préparer, pas à répondre à sa place. »
- Candidat : « J'ai envie d'y aller, mais je n'ai pas envie de le faire précipitamment. »
- Fin : « La personne est arrivée. Tout le reste lui appartient. »

**Conséquences** : relation amicale améliorée une fois ; disponibilité d'un dialogue ultérieur sur les horaires d'embauche.

**Récompense proposée** : aucune récompense financière immédiate à valider par ChatGPT (VV-08). La reconnaissance relationnelle ne doit pas être une seconde monnaie cachée.

**Critères de test** : refus, maintenance, hors plage horaire, reprise et aucune récompense financière cachée.

## MA-04 — Les sièges de la cour

**Zone de jeu** : Akwa, « cour des Fougères » fictive.

**Déclencheur** : le vendredi fictif de 17:00 à 20:00, Émile demande à installer des sièges pour un cercle de lecture improvisé.

**Refus possible** : l'offre peut être refusée pour le jour. Elle reste disponible après le prochain événement hebdomadaire.

**Suspension/reprise** : les sièges déjà disposés restent en place ; une reprise ne demande pas de recommencer l'inventaire.

**Étapes**

1. `start` — choisir l'organisation.
   - Choix A : « On place les sièges pour faciliter les conversations. »
   - Choix B : « On garde les allées libres et les places près du mur. »
2. Préparation : vérifier les sièges, déplacer les obstacles légers et disposer les panneaux.
3. Accueil : inviter les participants sans forcer leur présence.
4. `retry` — annuler temporairement si la cour est fermée, puis reprendre à l'ouverture.
5. `end` — lancer la séance et la clôturer proprement.

**Dialogues**

- Émile : « La lecture dure une heure, pas toute la soirée. »
- Participant : « Je viens écouter, pas forcément lire. »
- Fin : « Nous avons gardé la cour accueillante sans l'occuper trop longtemps. »

**Conséquences** : la cour reste disponible comme lieu social ; une nouvelle activité récurrente peut être proposée la semaine suivante.

**Récompense proposée** : 600 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : vendredi uniquement, accueil optionnel, retour après fermeture, récompense une fois et aucun objet perdu sur suspension.

## MA-05 — Le câble retrouvé

**Zone de jeu** : Bonapriso, « école du Petit Bassin » fictive.

**Déclencheur** : samedi fictif de 08:30 à 12:00, la gardienne Lina signale qu'une rallonge destinée à une petite démonstration extérieure est introuvable.

**Refus possible** : Lina accepte un refus et propose de reporter la recherche au lendemain. Aucun accès à l'école n'est forcé.

**Suspension/reprise** : le parcours déjà vérifié reste connu. Le joueur reprend aux zones non contrôlées.

**Étapes**

1. `start` — choisir une méthode de recherche.
   - Choix A : « Je vérifie les salles déjà utilisées. »
   - Choix B : « Je suis le trajet de la livraison jusqu'au rang. »
2. Recherche : consulter les espaces publics autorisés, sans fouiller les logements privés.
3. Vérification : tester la rallonge avec une procédure simple et la remettre à Lina si elle est sûre.
4. `retry` — si la zone n'est pas accessible, attendre l'ouverture suivante.
5. `end` — enregistrer sa remise ou choisir de la déposer dans le local prévu.

**Dialogues**

- Lina : « Cherche où le matériel était utile, pas partout. »
- Élève fictif : « J'ai vu une partie du câble près du local, mais pas son bout. »
- Fin : « Maintenant, on peut démontrer les gestes sans improviser. »

**Conséquences** : accès ultérieur aux heures calmes de l'école ; Lina peut indiquer les activités ouvertes au public.

**Récompense proposée** : 1 000 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : limite au samedi, refus, zones privées exclues, reprise, récompense unique et objet non consommé à tort.

## MA-06 — La guérite du carrefour

**Zone de jeu** : Bonabéri, « carrefour du Parc Tranquille » fictif.

**Déclencheur** : lors d'une pluie légère fictive entre 15:00 et 18:00, le gardien Jo annonce que les consignes de sécurité doivent être replacées dans une guérite avant la fin du poste.

**Refus possible** : le joueur peut dire qu'il doit partir. Jo suspend la demande jusqu'à sa prochaine garde, sans imposer de détour.

**Suspension/reprise** : les consignes déjà retrouvées restent triées. La mission reprend sans devoir les retrouver.

**Étapes**

1. `start` — choisir entre recopier les consignes disponibles ou retrouver les exemplaires anciens.
   - Choix A : « Je recompte les consignes utiles. »
   - Choix B : « Je cherche les anciennes affiches dans le local. »
2. Préparation : ordonner les consignes de circulation piétonne et les listes d'urgence fictives.
3. Installation : placer les feuilles à hauteur lisible sous une protection contre la pluie.
4. `retry` — si une feuille est mouillée ou illisible, la reconstituer uniquement à partir des notes internes du poste.
5. `end` — confirmer avec Jo que les consignes sont lisibles et à jour.

**Dialogues**

- Jo : « Ces consignes servent à guider calmement, pas à donner des ordres. »
- Agent fictif : « Je ne vais pas lire une feuille trempée en plein passage. »
- Fin : « Les prochains passages auront une information claire, même sous la pluie. »

**Conséquences** : amélioration mineure de l'information lors des prochains événements de pluie ; aucune conséquence pénale.

**Récompense proposée** : 750 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : déclenchement météo et horaire, refus, reprise après feuille illisible, dialogue accessible et paiement une seule fois.

## Format commun de compatibilité

Les six missions peuvent être représentées dans le format JSON documenté par `MISSION_REFERENCE.md` :

- `id` en minuscules avec tirets bas ;
- `zone`, `title`, `status`, `start`, `reward_fcfa` et `nodes` ;
- nœuds `choice`, `step`, `retry` et `success` ;
- aucune boucle sans chemin vers `success` ;
- `prerequisites` uniquement pour les dépendances futures explicites ;
- récompense entière, positive ou nulle, attribuée une seule fois.

Cette livraison ne crée pas de fichier de données moteur. Les montants restent des propositions à valider par ChatGPT. La validation finale doit tester les graphes, les étapes accessibles, les reprises, les refus, les récompenses uniques et les prérequis acycliques.

### Résumé de conversion

| `id` | `zone` | `title` | `status` | `start` | `reward_fcfa` |
|---|---|---|---|---|---|
| `ma_01` | New Bell / galerie des Trois Couleurs (fictive) | Le carnet de l'atelier | proposition | `start` | 1200 |
| `ma_02` | Deïdo / résidence du Manguier Bleu (fictive) | L'eau avant la coupure | proposition | `start` | 900 |
| `ma_03` | Bonanjo / tour des Miroirs (fictive) | Le rendez-vous d'ascenseur | proposition | `start` | 0 |
| `ma_04` | Akwa / cour des Fougères (fictive) | Les sièges de la cour | proposition | `start` | 600 |
| `ma_05` | Bonapriso / école du Petit Bassin (fictive) | Le câble retrouvé | proposition | `start` | 1000 |
| `ma_06` | Bonabéri / carrefour du Parc Tranquille (fictif) | La guérite du carrefour | proposition | `start` | 750 |

Pour chaque fiche, le graphe doit contenir un nœud de départ `start`, au moins un nœud `choice` avec deux sorties distinctes, un nœud `retry` relié à la reprise, et un seul nœud terminal `success`. Une sortie vers `success` termine la mission et déclenche exactement une attribution de `reward_fcfa`.
