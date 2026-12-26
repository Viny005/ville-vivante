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
   - Choix A : « Je refais ton chemin depuis la galerie. » → nœud propre `a`, piste trajet : repérer trois indices publics dans la galerie, puis retourner à l'atelier. Cette piste confirme l'itinéraire du carton.
   - Choix B : « Je demande aux vendeuses qui ont aidé le livreur. » → nœud propre `b`, piste commerçants : comparer les versions de deux personnes sans chercher à les piéger. Cette piste identifie l'une des vendeuses.
2. Piste `a` ou piste `b` : mener la piste choisie jusqu'à ses indices propres.
3. Retour : les indices propres à la piste choisie sont conservés jusqu'au dépôt.
4. `retry` — si les horaires ou la disponibilité empêchent une personne de répondre, revenir plus tard sans perdre les indices.
5. `end` — remettre le carnet à Flora ou convenir d'une place sûre pour le déposer.

**Dialogues**

- Accueil : Flora dit « J'ai perdu l'inventaire juste avant l'ouverture. Deux commerçants ont vu passer le carton, pas le carnet. »
- Refus : Flora répond « Pas de souci. Reviens si tu as une fenêtre avant la fermeture. Je garde ta place dans mon carnet. »
- Fin : « On ferme l'atelier avec toutes les pièces comptées. Merci d'avoir pris le temps. »

**Conséquences** : la piste A ouvre un petit service de dépôt fictif dans la galerie ; la piste B ouvre un point d'aide auprès des vendeuses locales. Les deux pistes améliorent la réputation des artisans, mais aucune des conséquences n'est appliquée une seconde fois.

**Récompense proposée** : 1 200 FCFA à valider par ChatGPT (VV-08).

**Critères de test**

- Accepter, suspendre, quitter, reprendre et terminer dans l'une ou l'autre piste.
- Refuser sans modifier le portefeuille ni les relations.
- Prouver que les étapes peuvent attendre jusqu'au créneau suivant de Flora.
- Prouver qu'une seconde récompense est rejetée.

## MA-02 — L'eau avant la coupure

**Zone de jeu** : Deïdo, « résidence du Manguier Bleu » fictive.

**Déclencheur** : après 16:30 fictives, une voisine nommée Awa demande de récupérer une réserve d'eau pour trois foyers avant une coupure planifiée du quartier. La mission n'est proposée que si une pompe fictive est marquée disponible.

**Refus possible** : « Je peux aider ailleurs » clôt provisoirement la demande sans imposer de dette sociale ni lancer un minuteur punitif.

**Suspension/reprise** : les contenants déjà livrés sont retirés de l'inventaire ; les contenants encore en attente restent à l'endroit où ils avaient été préparés.

**Étapes**

1. `start` — choisir entre organiser les voisins ou préparer les contenants.
   - Choix A : « Je partage les tâches rue par rue. » → nœud propre `a`, collecte organisée : nommer un voisin pour chaque foyer et remplir les contenants au rythme des équipes.
   - Choix B : « Je vérifie d'abord les contenants disponibles. » → nœud propre `b`, préparation sanitaire : contrôler les contenants, nettoyer ceux qui sont réutilisables et réserver leur quantité exacte.
2. Étape collecte : remplir un nombre limité de contenants à la seule pompe publique accessible avant la coupure.
3. Étape distribution : porter les réserves aux trois foyers inscrits sur la liste d'Awa ; chaque livraison retire les contenants correspondants de l'inventaire.
4. `retry` — si une pompe est indisponible, informer le joueur et reprendre après réouverture.
5. `end` — confirmer les trois livraisons avant l'heure de coupure.

**Dialogues**

- Accueil — Awa : « Personne n'est obligé d'aider. Mais si tu commences, annonce-le clairement à ceux qui attendent. »
- Refus — Voisine : « On trouvera une autre solution. Le premier créneau reste noté pour toi. »
- Fin : « Tu as laissé les maisons prêtes pour ce soir. »

**Conséquences** : la piste A fait apparaître un canal d'entraide rue par rue pour les prochaines coupures ; la piste B améliore le suivi des contenants réutilisables. Chaque conséquence peut être appliquée une fois.

**Récompense proposée** : 900 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : disponibilité de la pompe avant la coupure, refus sans blocage, reprise après indisponibilité, livraison atomique et récompense unique.

## MA-03 — Le rendez-vous d'ascenseur

**Zone de jeu** : Bonanjo, « tour des Miroirs » fictive.

**Déclencheur** : entre 07:30 et 09:30 fictives, Samuel demande au joueur d'indiquer à un candidat le chemin du cabinet situé au quatrième étage. La mission devient disponible si le bâtiment est ouvert.

**Refus possible** : le joueur peut décliner. La candidature reste fictive et ne reçoit pas de jugement permanent.

**Suspension/reprise** : le joueur peut accompagner le candidat, se séparer pour une course rapide, puis retrouver le rendez-vous dans la plage horaire suivante.

**Étapes**

1. `start` — choisir entre préparer les documents ou vérifier le trajet.
   - Choix A : « On rassemble les copies utiles ici. » → nœud propre `a`, préparation des copies : vérifier les documents du candidat sans rédiger ses réponses.
   - Choix B : « Je vérifie les sorties et l'escalier de secours. » → nœud propre `b`, contrôle du trajet : confirmer la sortie, l'étage et une alternative accessible.
2. Rencontre : accueillir le candidat devant le hall du bâtiment.
3. Route : accompagner à pied jusqu'au bon étage ou indiquer clairement le chemin.
4. `retry` — si l'ascenseur est en maintenance, emprunter l'escalier accessible ou replanifier.
5. `end` — confirmer l'arrivée sans intervenir dans les réponses à l'entretien.

**Dialogues**

- Accueil — Samuel : « Tu peux aider à préparer, pas à répondre à sa place. »
- Refus — Candidat : « J'ai envie d'y aller, mais je n'ai pas envie de le faire précipitamment. »
- Fin : « La personne est arrivée. Tout le reste lui appartient. »

**Conséquences** : la piste A améliore la relation amicale grâce à une aide documentaire une fois ; la piste B ouvre un dialogue ultérieur sur les horaires accessibles et l'ascenseur.

**Récompense proposée** : aucune récompense financière immédiate à valider par ChatGPT (VV-08). La reconnaissance relationnelle ne doit pas être une seconde monnaie cachée.

**Critères de test** : refus, maintenance, hors plage horaire, reprise et aucune récompense financière cachée.

## MA-04 — Les sièges de la cour

**Zone de jeu** : Akwa, « cour des Fougères » fictive.

**Déclencheur** : le vendredi fictif de 17:00 à 20:00, Émile demande à installer des sièges pour un cercle de lecture improvisé.

**Refus possible** : l'offre peut être refusée pour le jour. Elle reste disponible après le prochain événement hebdomadaire.

**Suspension/reprise** : les sièges déjà disposés restent en place ; une reprise ne demande pas de recommencer l'inventaire.

**Étapes**

1. `start` — choisir l'organisation.
   - Choix A : « On place les sièges pour faciliter les conversations. » → nœud propre `a`, disposition en cercle : créer un espace central lisible pour les échanges.
   - Choix B : « On garde les allées libres et les places près du mur. » → nœud propre `b`, disposition périphérique : préserver les passages et les places faciles à quitter.
2. Préparation : vérifier les sièges, déplacer les obstacles légers et disposer les panneaux.
3. Accueil : inviter les participants sans forcer leur présence.
4. `retry` — annuler temporairement si la cour est fermée, puis reprendre à l'ouverture.
5. `end` — lancer la séance et la clôturer proprement.

**Dialogues**

- Accueil — Émile : « La lecture dure une heure, pas toute la soirée. »
- Refus — Participant : « Je viens écouter, pas forcément lire. »
- Fin : « Nous avons gardé la cour accueillante sans l'occuper trop longtemps. »

**Conséquences** : la piste A rend la cour disponible pour des cercles de conversation ; la piste B permet une activité calme réservée aux participants souhaitant simplement écouter.

**Récompense proposée** : 600 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : vendredi uniquement, accueil optionnel, retour après fermeture, récompense une fois et aucun objet perdu sur suspension.

## MA-05 — Le câble retrouvé

**Zone de jeu** : Bonapriso, « école du Petit Bassin » fictive.

**Déclencheur** : samedi fictif de 08:30 à 12:00, la gardienne Lina signale qu'une rallonge destinée à une petite démonstration extérieure est introuvable.

**Refus possible** : Lina accepte un refus et propose de reporter la recherche au lendemain. Aucun accès à l'école n'est forcé.

**Suspension/reprise** : le parcours déjà vérifié reste connu. Le joueur reprend aux zones non contrôlées.

**Étapes**

1. `start` — choisir une méthode de recherche.
   - Choix A : « Je vérifie les salles déjà utilisées. » → nœud propre `a`, recherche des salles : contrôler seulement les salles de démonstration déjà utilisées.
   - Choix B : « Je suis la chaîne de livraison jusqu'au local de rangement de l'école du Petit Bassin. » → nœud propre `b`, traçabilité : vérifier le chemin depuis l'entrée jusqu'au local nommé, sans visiter les logements privés.
2. Recherche : consulter les espaces publics autorisés, sans fouiller les logements privés.
3. Vérification : tester la rallonge avec une procédure simple et la remettre à Lina si elle est sûre.
4. `retry` — si la zone n'est pas accessible, attendre l'ouverture suivante.
5. `end` — enregistrer sa remise ou choisir de la déposer dans le local prévu.

**Dialogues**

- Accueil — Lina : « Cherche où le matériel était utile, pas partout. »
- Refus — Élève fictif : « J'ai vu une partie du câble près du local, mais pas son bout. »
- Fin : « Maintenant, on peut démontrer les gestes sans improviser. »

**Conséquences** : la piste A donne accès ultérieur aux salles calmes de démonstration ; la piste B permet à Lina d'indiquer le local de rangement et ses activités publiques.

**Récompense proposée** : 1 000 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : limite au samedi, refus, zones privées exclues, reprise, récompense unique et objet non consommé à tort.

## MA-06 — La guérite du carrefour

**Zone de jeu** : Bonabéri, « carrefour du Parc Tranquille » fictif.

**Déclencheur** : lors d'une pluie légère fictive entre 15:00 et 18:00, le gardien Jo annonce que les consignes de sécurité doivent être replacées dans une guérite avant la fin du poste.

**Refus possible** : le joueur peut dire qu'il doit partir. Jo suspend la demande jusqu'à sa prochaine garde, sans imposer de détour.

**Suspension/reprise** : les consignes déjà retrouvées restent triées. La mission reprend sans devoir les retrouver.

**Étapes**

1. `start` — choisir entre recopier les consignes disponibles ou retrouver les exemplaires anciens.
   - Choix A : « Je recompte les consignes utiles. » → nœud propre `a`, rédaction : recopier uniquement les consignes disponibles sur les supports internes du poste.
   - Choix B : « Je cherche les anciennes affiches dans le local. » → nœud propre `b`, archivage : retrouver les anciennes affiches dans le local pour conserver leur mise en forme.
2. Préparation : ordonner les consignes de circulation piétonne et les listes d'urgence fictives.
3. Installation : placer les feuilles à hauteur lisible sous une protection contre la pluie.
4. `retry` — si une feuille est mouillée ou illisible, la reconstituer uniquement à partir des notes internes du poste.
5. `end` — confirmer avec Jo que les consignes sont lisibles et à jour.

**Dialogues**

- Accueil — Jo : « Ces consignes servent à guider calmement, pas à donner des ordres. »
- Refus — Agent fictif : « Je ne vais pas lire une feuille trempée en plein passage. »
- Fin : « Les prochains passages auront une information claire, même sous la pluie. »

**Conséquences** : la piste A améliore la lisibilité des consignes de sécurité aux prochains passages ; la piste B préserve les anciens modèles dans une archive interne consultable. Aucune conséquence pénale n'est appliquée.

**Récompense proposée** : 750 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : déclenchement météo et horaire, refus, reprise après feuille illisible, dialogue accessible et paiement une seule fois.

## Format commun de compatibilité

Les six missions peuvent être représentées dans le format JSON documenté par `MISSION_REFERENCE.md` :

- `id` en minuscules avec tirets bas ;
- `zone`, `title`, `status`, `start`, `reward_fcfa` et `nodes` ;
- nœuds `choice`, `step`, `retry` et terminal `end` de genre `success` ;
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

Pour chaque fiche, le graphe doit contenir un nœud de départ `start`, au moins un nœud `choice` avec deux sorties distinctes vers les nœuds propres `a` et `b`, un nœud `retry` relié à la reprise, et un seul nœud terminal nommé `end` de genre `success`. Une sortie vers `end` termine la mission et déclenche exactement une attribution de `reward_fcfa`.

### Relecture locale

Une relecture doit séparer les révisions Git des chemins du dépôt. Le séparateur `--` doit précéder
`docs/MISSIONS_ANNEXES.md` dans toutes les commandes ci-dessous.

```sh
git diff 0ffde670c08b1109dc3e55bec7fb041e2ee43e07 -- docs/MISSIONS_ANNEXES.md
```

Pour comparer la livraison refusée avec la révision de relecture publiée, utiliser :

```sh
git diff 0ffde670c08b1109dc3e55bec7fb041e2ee43e07 b71d9f55c56923258fabf14c913e6d2654aa0c7a -- docs/MISSIONS_ANNEXES.md
```

La première différence montre l'état du fichier à partir du SHA refusé ; la seconde limite
explicitement la comparaison à deux révisions connues et à ce seul chemin. Ne pas insérer de
chemin de coordination à la place d'une révision. Cette livraison se relit seule avec
`docs/MISSIONS_ANNEXES.md`.
