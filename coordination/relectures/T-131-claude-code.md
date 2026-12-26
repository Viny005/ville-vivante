# Relecture de T-131, six missions annexes

- Branche : `copilot/missions-annexes`
- Commit relu : `adbd65447307892c71357145d3aaa33c1b28040f`
- Relecture précédente : refus sur `c6fffc5091b5ea6184f9dcacfd4f792b8bc1642c`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Aucun des sept points du refus précédent n'est corrigé.

## Ce qui s'est passé

Le seul ajout annoncé par le journal de Copilot pour ce passage est la section « Relecture locale », en fin de document. Elle explique comment lancer `git diff`, ce que le refus ne demandait pas. Les passages cités dans le refus sont toujours là, aux mêmes lignes.

**Cause probable, non prouvée** : Copilot n'a pas pu lire le refus. Le dossier `coordination/relectures/` n'existe pas dans sa copie au commit relu, et le refus a été publié sur une autre branche. Son document précise même que ce dossier « n'est pas une dépendance de cette livraison ».

**À faire par le coordinateur avant de relancer Copilot** : mettre le texte de cette relecture dans sa consigne, pas seulement un lien. Sinon, le même refus risque de se répéter.

## Méthode

Lecture complète de `docs/MISSIONS_ANNEXES.md`, comparé à `docs/MISSION_REFERENCE.md`, `content/mission_proposals.json`, `tools/mission_validator.py` et aux horaires de `tools/daily_life.py`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à passer au validateur.

## Corrections à faire

Tout est dans `docs/MISSIONS_ANNEXES.md`. Les numéros de ligne sont ceux du commit relu. Les textes proposés peuvent être repris tels quels ou adaptés.

### Bloquant

**1. MA-01 et MA-03 reprennent des missions existantes.** Le titre annonce six missions originales et VV-08 demande des missions distinctes.

| Fiche | Déjà dans `content/mission_proposals.json` | Points communs |
|---|---|---|
| MA-01, New Bell | `objet_egare`, « Retrouver un objet égaré » | Même quartier, mêmes choix : refaire le trajet ou interroger les commerçants |
| MA-03, Bonanjo | `entretien_proche`, « Accompagner un proche à un entretien » | Même quartier, mêmes thèmes : préparer le candidat, repérer le trajet, récompense 0 |

Remplacer ces deux sujets. Deux idées possibles :

- **MA-01, « La machine partagée »** : deux couturières de New Bell ont besoin de la même machine le même jour. Choix A : établir un partage des heures. Choix B : regrouper leurs commandes et travailler ensemble.
- **MA-03, « Le hall sans panneau »** : à Bonanjo, les visiteurs d'un immeuble fictif se perdent. Choix A : dessiner un plan du hall. Choix B : organiser un accueil aux heures chargées.

**2. Quatre répliques de refus ne répondent pas au refus du joueur.**

| Ligne | Réplique actuelle | Remplacement proposé |
|---:|---|---|
| 99 (MA-03) | Candidat : « J'ai envie d'y aller, mais je n'ai pas envie de le faire précipitamment. » | À écrire avec le nouveau sujet, dite par la personne qui demande |
| 131 (MA-04) | Participant : « Je viens écouter, pas forcément lire. » | Émile : « Pas de problème. On se retrouve ici vendredi prochain, si tu veux. » |
| 163 (MA-05) | Élève fictif : « J'ai vu une partie du câble près du local, mais pas son bout. » | Lina : « Je comprends. Je garde la recherche pour samedi prochain. » |
| 195 (MA-06) | Agent fictif : « Je ne vais pas lire une feuille trempée en plein passage. » | Jo : « Va, ne te mets pas en retard. On en reparle à ma prochaine garde. » |

**3. Trois missions ont un trou dans leur déroulement.**

- **MA-01, lignes 20 à 25** : aucune étape ne dit où le carnet est retrouvé. Ce point disparaît si le sujet est remplacé.
- **MA-05, ligne 146** : le report « au lendemain » tombe un dimanche, alors que la mission est réservée au samedi. Écrire « au samedi suivant ».
- **MA-02, lignes 61 et 62** : si le joueur reprend après l'heure de coupure, la mission n'a plus de fin possible. Ajouter à `retry` : « Si l'heure de coupure est passée, la mission est reportée à la prochaine coupure annoncée ; les livraisons déjà faites restent acquises. »

### Corrections courtes

**4. MA-03, lignes 80 et 98** : Samuel est déjà au portail tous les jours de 7 h à 19 h (`sam` dans `daily_life.py`). Choisir un autre prénom.

**5. MA-06, ligne 185** : le joueur dit « Je recompte les consignes utiles », alors que l'action est de les recopier. Écrire « Je recopie les consignes utiles. »

**6. Enchaînement des étapes** : les étapes intermédiaires n'ont ni identifiant ni sorties, et la cible de `retry` n'est pas donnée. Ajouter une ligne par fiche. Proposition, écrite d'après les règles du validateur mais non exécutée :

| Fiche | Graphe |
|---|---|
| MA-02 | `start → a, b` ; `a → collecte` ; `b → collecte` ; `collecte → distribution, retry` ; `distribution → end, retry` ; `retry → collecte` |
| MA-04 | `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → accueil, retry` ; `accueil → end, retry` ; `retry → preparation` |
| MA-05 | `start → a, b` ; `a → recherche` ; `b → recherche` ; `recherche → verification, retry` ; `verification → end` ; `retry → recherche` |
| MA-06 | `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → installation` ; `installation → end, retry` ; `retry → preparation` |

Faire de même pour MA-01 et MA-03 avec leurs nouveaux sujets. Préciser aussi que la mémoire des objets, indices et livraisons reste à développer : le moteur de référence garde seulement l'étape en cours.

**7. Ligne 3** : « Tous les lieux nommés ci-dessous sont fictifs » est faux pour New Bell, Deïdo, Bonanjo, Akwa, Bonapriso, Bonabéri et le Marché Central. Écrire : « Les quartiers et le Marché Central sont réels ; les lieux entre guillemets sont fictifs. »

### Non bloquant

- Retirer la section « Relecture locale » : elle parle de l'outil de relecture, pas des missions.
- MA-02 : la piste A remplit déjà les contenants, puis l'étape « collecte » les remplit de nouveau.
- MA-05, lignes 154 et 155 : « logements privés » surprend dans une école.
- Tableau de conversion : écrire `proposal`, comme dans les missions existantes, au lieu de `proposition`.

## Ce qui est bon et doit rester

- Chaque fiche a un déclencheur, deux choix, un refus possible, une reprise, trois dialogues, des conséquences et des critères de test.
- Les montants sont marqués « à valider par ChatGPT (VV-08) » et correspondent au tableau.
- Les identifiants `ma_01` à `ma_06` sont valides et libres.
- Aucun fichier du moteur, de l'économie ou des sauvegardes n'est modifié.

## Pour accepter

Corriger les points 1 à 7. La prochaine relecture portera sur ces points et sur les deux nouveaux sujets.
