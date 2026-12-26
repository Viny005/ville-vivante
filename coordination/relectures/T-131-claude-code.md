# Relecture de T-131, six missions annexes

- Branche : `copilot/missions-annexes`
- Commit relu : `c6fffc5091b5ea6184f9dcacfd4f792b8bc1642c`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Trois corrections bloquantes, quatre corrections courtes. La structure est bonne, il n'y a pas à tout réécrire.

## Méthode

Lecture complète de `docs/MISSIONS_ANNEXES.md`, comparé à `docs/MISSION_REFERENCE.md`, `content/mission_proposals.json`, `tools/mission_validator.py`, `tools/mission_runtime.py` et `tools/daily_life.py`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal. La livraison ne contient pas non plus de JSON à passer au validateur.

Le commentaire du refus précédent (`6574cd3`) n'était pas dans l'extrait GitHub fourni. D'après le résumé du journal de Copilot, ses points sont traités dans le texte : nœuds `a` et `b`, trois dialogues par fiche, pompe unique, local nommé dans MA-05, terminal `end` de genre `success`. Les constats ci-dessous peuvent donc être nouveaux pour l'auteur.

## Bloquant

### 1. Deux missions reprennent des missions existantes

| Fiche | Mission de `content/mission_proposals.json` | Points communs |
|---|---|---|
| MA-01, New Bell : retrouver un carnet | `objet_egare`, New Bell : « Retrouver un objet égaré » | Mêmes deux choix : refaire le trajet avec des indices, ou interroger les commerçants |
| MA-03, Bonanjo : accompagner un candidat à un entretien | `entretien_proche`, Bonanjo : « Accompagner un proche à un entretien » | Mêmes thèmes : préparation du candidat, repérage du trajet ; récompense 0 dans les deux cas |

Le titre annonce six missions originales, et VV-08 demande des missions **distinctes**.

**Correction** : remplacer ces deux sujets. Autre solution : déclarer que les fiches développent `objet_egare` et `entretien_proche`, reprendre ces identifiants, puis écrire deux autres missions pour en garder six nouvelles.

### 2. Quatre dialogues de refus ne répondent pas à un refus

| Ligne | Réplique | Problème |
|---:|---|---|
| 99 (MA-03) | « J'ai envie d'y aller, mais je n'ai pas envie de le faire précipitamment. » | Le candidat parle de son propre entretien |
| 131 (MA-04) | « Je viens écouter, pas forcément lire. » | Un participant décrit sa venue |
| 163 (MA-05) | « J'ai vu une partie du câble près du local, mais pas son bout. » | C'est un indice, donné à un joueur qui vient de refuser |
| 195 (MA-06) | « Je ne vais pas lire une feuille trempée en plein passage. » | Un agent commente l'état des feuilles |

Le refus et les dialogues sont dans le critère de fin.

**Correction** : faire répondre la personne qui demande le service, en accord avec le paragraphe « Refus possible ». Exemple pour MA-06, Jo : « Va, ne te mets pas en retard. On en reparle à ma prochaine garde. »

### 3. Des missions sont impossibles ou incomplètes telles qu'écrites

- **MA-01, le carnet n'est jamais retrouvé.** La piste A « confirme l'itinéraire du carton », la piste B « identifie l'une des vendeuses », puis `end` remet le carnet. Ajouter, pour chaque piste, où et comment le joueur le trouve.
- **MA-05, le report tombe un jour interdit.** Après un refus, Lina reporte « au lendemain » (ligne 146), donc au dimanche. Le déclencheur et le test limitent la mission au samedi (lignes 144 et 170). Écrire « au samedi suivant » ou ouvrir le dimanche.
- **MA-02, rien n'est prévu si l'heure de coupure passe.** `end` exige trois livraisons avant la coupure (ligne 62), mais le joueur peut suspendre la mission, et `retry` attend la réouverture de la pompe. Une reprise tardive n'a donc plus de fin possible. Prévoir par exemple un report à la prochaine coupure, livraisons conservées.

## Corrections courtes

4. **MA-03, Samuel est déjà pris.** `daily_life.py` place `sam` au portail tous les jours de 7 h à 19 h, et `MISSION_REFERENCE.md` l'appelle Samuel. Il ne peut pas être à Bonanjo entre 7 h 30 et 9 h 30. Choisir un autre prénom.
5. **MA-06, choix A** (ligne 185) : le joueur dit « Je **recompte** les consignes », alors que l'action est de les **recopier**.
6. **Graphes incomplets.** Les étapes entre `a`/`b` et `end` (retour, collecte, distribution, rencontre, etc.) n'ont ni identifiant ni sorties. La cible de `retry` n'est pas donnée non plus. Dans les missions existantes, `retry` revient à `start`, et le moteur de référence ne mémorise que le nœud courant : les indices ou les livraisons « conservés » ne le seraient donc pas. Ajouter pour chaque fiche une ligne du type `start → a | b ; a → retour ; …`, et noter que la mémoire des objets et indices reste à développer.
7. **Lieux fictifs** (ligne 3) : « Tous les lieux nommés ci-dessous sont fictifs » est inexact. New Bell, le Marché Central, Deïdo, Bonanjo, Akwa, Bonapriso et Bonabéri sont réels. Écrire que les quartiers sont réels et que les lieux entre guillemets sont fictifs.

## Remarques non bloquantes

- **MA-01** : Flora demande un « carnet de commandes », puis parle de « l'inventaire ». Garder un seul mot.
- **MA-02** : la piste A remplit déjà les contenants, puis l'étape commune « collecte » les remplit de nouveau.
- **MA-03** : un escalier ne remplace pas un ascenseur pour tout le monde. Préciser ce que veut dire « escalier accessible ».
- **MA-05** : la mention de « logements privés » surprend dans une école.
- **`status`** : les missions existantes utilisent `proposal`, le tableau écrit `proposition`. Le validateur accepte les deux ; mieux vaut un seul mot.

## Points vérifiés à la lecture

- Les six fiches ont un déclencheur, deux choix, un refus, une reprise, trois dialogues, des conséquences et des critères de test.
- Les cinq montants non nuls sont marqués « à valider par ChatGPT (VV-08) » et correspondent au tableau. MA-03 est à 0 dans les deux.
- Les identifiants `ma_01` à `ma_06` respectent la règle du validateur et n'existent pas dans `mission_proposals.json`.
- Aucun fichier du moteur, de l'économie ou des sauvegardes n'est modifié.

## Pour accepter

1. Corriger les points 1 à 3.
2. Corriger les points 4 à 7, chacun en quelques lignes.
3. Relire chaque réplique de refus juste après la phrase « Je ne peux pas maintenant » : elle doit y répondre.
