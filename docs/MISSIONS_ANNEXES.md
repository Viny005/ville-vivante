# Six missions annexes originales

Les quartiers sont réels ; les lieux entre guillemets sont fictifs.

## MA-01 — La machine partagée

**Zone de jeu** : New Bell, « galerie des Trois Couleurs » fictive.

**Déclencheur** : entre 08:00 et 11:30 fictives, Flora et Rosine, deux couturières, ont besoin de la même machine à coudre le même jour. Flora demande au joueur de les aider à s'organiser.

**Refus possible** : le joueur peut répondre « Je ne peux pas maintenant » sans pénalité. Flora repropose la mission le lendemain matin.

**Suspension/reprise** : l'accord déjà trouvé est conservé. Le joueur reprend à l'étape en cours.

**Étapes**

1. `start` — écouter les deux couturières et choisir une solution.
   - Choix A : « On partage les heures. » → `a` : noter les délais de chacune et établir un horaire équitable.
   - Choix B : « Et si vous regroupiez vos commandes ? » → `b` : trier les commandes et répartir la coupe, la couture et les finitions.
2. `essai` — suivre la première heure de travail et ajuster l'accord avec les deux couturières.
3. `retry` — si l'une d'elles est absente ou si l'atelier est fermé, revenir à la prochaine ouverture.
4. `end` — les deux couturières confirment l'accord.

**Graphe** : `start → a, b` ; `a → essai` ; `b → essai` ; `essai → end, retry` ; `retry → essai`.

**Dialogues**

- Accueil — Flora : « Une seule machine, deux commandes pour ce soir. On tourne en rond depuis ce matin. »
- Refus — Flora : « Pas de souci. Passe demain matin si tu as un moment. »
- Fin — Rosine : « Chacune sait ce qu'elle a à faire. On peut enfin coudre. »

**Conséquences** : la piste A affiche un horaire partagé dans l'atelier ; la piste B ouvre un comptoir commun aux deux couturières. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 1 200 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : les deux pistes se terminent, le refus ne change ni l'argent ni les relations, la reprise garde l'accord trouvé et une seconde récompense est rejetée.

## MA-02 — La réserve avant la coupure

**Zone de jeu** : Akwa, « cour des Manguiers » fictive.

**Déclencheur** : entre 15:00 et 17:00 fictives, la gardienne Aminata annonce une coupure d'eau annoncée au soir. Elle demande au joueur d'aider quatre ménages à remplir leurs contenants avant la coupure.

**Refus possible** : le joueur peut répondre « Pas maintenant » sans pénalité. Aminata repropose la mission à la prochaine heure de remplissage annoncée.

**Suspension/reprise** : les ménages déjà servis et les livraisons déjà faites restent acquis. Le joueur reprend à l'étape en cours.

**Étapes**

1. `start` — écouter Aminata et choisir une méthode.
   - Choix A : « Je remplis les cuves une par une. » → `a` : remplir les contenants disponibles dans la cour.
   - Choix B : « On établit un ordre de passage utile. » → `b` : établir un ordre entre les ménages pressés et ceux qui disposent d'une réserve.
2. `collecte` — vérifier les seaux, les bidons et les tonneaux, puis poursuivre les livraisons.
3. `distribution` — porter l'eau aux ménages selon la méthode choisie.
4. `retry` — si l'heure de la coupure est atteinte avant la fin, la mission est reportée à la prochaine coupure annoncée ; les livraisons déjà faites restent acquises. Si les contenants sont incomplets, revenir à la collecte.
5. `end` — Aminata confirme que chaque ménage a une réserve utile.

**Graphe** : `start → a, b` ; `a → collecte` ; `b → collecte` ; `collecte → distribution, retry` ; `distribution → end, retry` ; `retry → collecte`.

**Dialogues**

- Accueil — Aminata : « L'eau va s'arrêter après dix-huit heures. Les derniers bidons vont partir vite. »
- Refus — Aminata : « D'accord. Si tu passes plus tôt, nous essaierons ensemble. »
- Fin — Aminata : « Personne ne dormira avec une bassine vide. Merci d'avoir organisé. »

**Conséquences** : la piste A remplit davantage les grands contenants visibles dans la cour ; la piste B crée un ordre de passage qui reste affiché jusqu'à la prochaine coupure. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 800 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : les deux pistes se terminent avant la coupure, le refus ne change ni l'argent ni les relations, les livraisons faites sont conservées après reprise et une seconde récompense est rejetée.

## MA-03 — Le hall sans panneau

**Zone de jeu** : Bonanjo, « tour des Miroirs » fictive.

**Déclencheur** : entre 07:30 et 09:30 fictives, si le bâtiment est ouvert, Prosper, l'agent d'accueil, demande de l'aide : les panneaux du hall sont en réfection et les visiteurs se perdent.

**Refus possible** : le joueur peut décliner sans conséquence. Prosper repropose la mission au prochain matin d'ouverture.

**Suspension/reprise** : le plan ou l'organisation déjà préparés sont conservés. Le joueur reprend à l'étape en cours.

**Étapes**

1. `start` — observer le hall avec Prosper et choisir une solution.
   - Choix A : « Je dessine un plan du hall. » → `a` : relever l'accueil, l'escalier, l'ascenseur et les sorties, puis afficher un plan lisible.
   - Choix B : « On organise un accueil aux heures chargées. » → `b` : repérer les moments d'affluence et placer deux points d'orientation.
2. `verification` — demander à trois visiteurs volontaires s'ils trouvent leur chemin, puis corriger si besoin.
3. `retry` — si le bâtiment ferme ou si le hall est vide, revenir au prochain matin d'ouverture.
4. `end` — Prosper confirme que les visiteurs s'orientent seuls.

**Graphe** : `start → a, b` ; `a → verification` ; `b → verification` ; `verification → end, retry` ; `retry → verification`.

**Dialogues**

- Accueil — Prosper : « Depuis ce matin, tout le monde me demande l'escalier. Il est juste derrière moi. »
- Refus — Prosper : « Je comprends. Si tu repasses un matin, je serai à l'accueil. »
- Fin — Prosper : « Dix minutes sans une seule question. Merci, vraiment. »

**Conséquences** : la piste A laisse le plan affiché dans le hall ; la piste B ajoute un point d'accueil le matin. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 0 FCFA, à valider par ChatGPT (VV-08). La reconnaissance de Prosper ne sert pas de monnaie cachée.

**Critères de test** : les deux pistes se terminent, le refus est sans effet, la reprise fonctionne après une fermeture et aucun argent n'est versé.

## MA-04 — Les bancs du vendredi

**Zone de jeu** : Deido, « jardin des Arcades » fictif.

**Déclencheur** : chaque vendredi entre 16:00 et 18:30 fictives, Émile prépare une rencontre de voisins pour réparer trois bancs publics abîmés.

**Refus possible** : le joueur peut répondre « Je ne suis pas disponible » sans pénalité. Émile : « Pas de problème. On se retrouve ici vendredi prochain, si tu veux. »

**Suspension/reprise** : les outils vérifiés, les bancs réparés et les personnes prévenues restent conservés.

**Étapes**

1. `start` — Émile présente les bancs instables et propose une organisation.
   - Choix A : « Je trie les outils et les planches. » → `a` : préparer les pièces par banc.
   - Choix B : « Je note les voisins disponibles. » → `b` : attribuer trois équipes simples.
2. `preparation` — préparer les outils ou répartir les volontaires avant l'arrivée de la pluie.
3. `accueil` — accueillir les volontaires, expliquer les consignes et réparer les bancs accessibles.
4. `retry` — si la pluie commence ou si les volontaires n'arrivent pas, protéger le matériel et reprendre la préparation au prochain vendredi.
5. `end` — Émile vérifie les assises et remercie le groupe.

**Graphe** : `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → accueil, retry` ; `accueil → end, retry` ; `retry → preparation`.

**Dialogues**

- Accueil — Émile : « Trois bancs, du monde qui passe toute la journée. On les rend solides, pas seulement propres. »
- Refus — Émile : « Pas de problème. On se retrouve ici vendredi prochain, si tu veux. »
- Fin — Émile : « Les vieilles dames reprennent leur place préférée. Le quartier garde ce qu'on répare ensemble. »

**Conséquences** : la piste A laisse les planches restantes rangées dans le local du jardin ; la piste B améliore la présence des voisins lors du prochain vendredi. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 1 500 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : les deux pistes se terminent, le refus ne change ni l'argent ni les relations, la reprise conserve les outils ou les équipes préparés et une seconde récompense est rejetée.

## MA-05 — Le cahier introuvable

**Zone de jeu** : New Bell, « école des Acacias » fictive.

**Déclencheur** : le samedi entre 09:00 et 12:00 fictives, Lina annonce que le cahier de présence du groupe d'alphabétisation a disparu. La salle doit être remise en ordre avant la reprise suivante.

**Refus possible** : le joueur peut répondre « Je ne peux pas aider aujourd'hui » sans pénalité. Lina : « Je comprends. Je garde la recherche pour samedi prochain. »

**Suspension/reprise** : les zones vérifiées, les objets identifiés et les personnes interrogées restent consignés. Le joueur reprend à l'étape en cours.

**Étapes**

1. `start` — écouter Lina et choisir une piste.
   - Choix A : « Je cherche dans les salles utilisées. » → `a` : vérifier les pupitres, les armoires et les tables de collecte.
   - Choix B : « Je demande aux personnes qui sont venues. » → `b` : retrouver les dernières personnes présentes et leurs gestes.
2. `recherche` — examiner les indices compatibles avec l'utilisation du samedi.
3. `verification` — comparer le cahier retrouvé avec la dernière page signée, puis demander confirmation à Lina.
4. `retry` — si Lina ferme l'école ou si la salle suivante est occupée, revenir au samedi suivant.
5. `end` — Lina range le cahier dans l'emplacement prévu.

**Graphe** : `start → a, b` ; `a → recherche` ; `b → recherche` ; `recherche → verification, retry` ; `verification → end` ; `retry → recherche`.

**Dialogues**

- Accueil — Lina : « Le cahier était sur la table après notre dernière séance. Il manque depuis samedi. »
- Refus — Lina : « Je comprends. Je garde la recherche pour samedi prochain. »
- Fin — Lina : « Même la dernière signature est là. Merci de ne pas avoir remué les affaires des autres. »

**Conséquences** : la piste A laisse un emplacement visible dans la salle ; la piste B réduit les démarches nécessaires pour retrouver un objet oublié lors des prochaines séances. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 600 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : les deux pistes se terminent, le refus ne change ni l'argent ni les relations, la reprise conserve les zones déjà vérifiées ou les témoignages acquis, et une seconde récompense est rejetée.

## MA-06 — Les consignes de la nuit

**Zone de jeu** : Akwa, « relais des Voyelles » fictif.

**Déclencheur** : entre 20:00 et 22:30 fictives, Jo termine sa garde et doit transmettre les consignes utiles au remplaçant de nuit.

**Refus possible** : le joueur peut répondre « Je suis pressé » sans pénalité. Jo : « Va, ne te mets pas en retard. On en reparle à ma prochaine garde. »

**Suspension/reprise** : les consignes vérifiées, les listes préparées et les zones déjà contrôlées restent conservées.

**Étapes**

1. `start` — écouter Jo et choisir la façon de préparer la relève.
   - Choix A : « Je recopie les consignes utiles. » → `a` : relever les portes, les appels actifs et les messages urgents.
   - Choix B : « Je prépare un petit tour du site. » → `b` : mémoriser les accès, les luminaires et les emplacements sensibles.
2. `preparation` — mettre les informations dans un ordre vérifiable.
3. `installation` — accompagner le remplaçant aux points nécessaires et transmettre les consignes.
4. `retry` — si le remplaçant n'est pas arrivé, conserver la préparation et reprendre à son arrivée.
5. `end` — Jo confirme que la relève comprend les consignes.

**Graphe** : `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → installation` ; `installation → end, retry` ; `retry → preparation`.

**Dialogues**

- Accueil — Jo : « Cette nuit, le courant peut céder ici. Si je pars sans consigne claire, le remplaçant ouvrira à l'aveugle. »
- Refus — Jo : « Va, ne te mets pas en retard. On en reparle à ma prochaine garde. »
- Fin — Jo : « Tout est dit, vérifié et rangé. Je peux partir sans regarder derrière moi. »

**Conséquences** : la piste A laisse une feuille de consignes lisible au poste ; la piste B marque les points à vérifier lors du premier tour de nuit. Une seule conséquence s'applique, une seule fois.

**Récompense proposée** : 1 000 FCFA à valider par ChatGPT (VV-08).

**Critères de test** : les deux pistes se terminent, le refus ne change ni l'argent ni les relations, la reprise conserve les consignes préparées, une seule conséquence s'applique et une seconde récompense est rejetée.

## Format commun de compatibilité

Chaque mission reste une proposition indépendante, avec un identifiant stable `ma_01` à `ma_06`, deux choix depuis `start`, une étape de reprise et un nœud de succès unique. Les missions peuvent être converties en données `proposal` compatibles avec `MISSION_REFERENCE.md` et le validateur de graphes.

Le moteur de référence garde l'étape en cours. La mémoire des accords, des objets et des livraisons reste à développer.

## Tableau de conversion

| `id` | Titre | Zone | `status` | Récompense |
|---|---|---|---|---|
| `ma_01` | La machine partagée | New Bell | `proposal` | 1 200 FCFA à valider |
| `ma_02` | La réserve avant la coupure | Akwa | `proposal` | 800 FCFA à valider |
| `ma_03` | Le hall sans panneau | Bonanjo | `proposal` | 0 FCFA à valider |
| `ma_04` | Les bancs du vendredi | Deido | `proposal` | 1 500 FCFA à valider |
| `ma_05` | Le cahier introuvable | New Bell | `proposal` | 600 FCFA à valider |
| `ma_06` | Les consignes de la nuit | Akwa | `proposal` | 1 000 FCFA à valider |
