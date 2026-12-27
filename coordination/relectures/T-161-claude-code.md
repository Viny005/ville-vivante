# Relecture de T-161, reprise après interruption de quota

- Branche : `devin/local`
- Commit relu : `ada393e4aaf0781082f659c44213bda699717ff5`
- Relecteur : claude-code, le 27 décembre 2026
- Relecture précédente : refus de `f00761a` par `claude`
- **Verdict : refusé.** Le plan est bon et les trois cas ont leur section. Mais le cas 3 oublie l'agent qui revient alors que sa tâche est déjà chez un autre, et le texte se contredit sur la génération et sur le préavis. Les textes à recopier sont plus bas.

## Méthode

Lecture complète de `docs/RELAIS_QUOTA.md`, comparé à la fiche de la tâche, à `.agent/methode.md` et au journal de `devin`.

**Aucun test ni aucune commande n'a été lancé** : ce passage n'avait pas de terminal.

**Le code de `tools/studio` n'a pas été consulté.** Il n'est ni dans ce dossier ni dans la copie du commit, et la consigne interdit de sortir du dossier. Les corrections ci-dessous s'appuient sur les contradictions du texte et sur la méthode commune. Elles ne disent pas ce que fait le code.

## Corrections demandées

1. **Le cas 3 ne décrit pas la réattribution** (lignes 9 et 47-55). Il ne donne que l'état `PRETE`, c'est-à-dire une tâche rendue mais encore libre. Il manque le cas demandé par la fiche : l'ancien porteur revient et la tâche est déjà `RESERVEE` ou `EN_REVUE` chez un autre agent. Rien ne lui dit clairement d'arrêter d'écrire et de pousser. Le refus de l'outil (ligne 16) ne bloque pas un `git push`. D'après le journal de `devin`, la version précédente contenait cette règle.

2. **Le moment où la génération change est contradictoire.** Elle change « au prochain `reserver` » (ligne 9, repris ligne 55), mais c'est `_rendre` qui l'incrémente (ligne 49). La génération est pourtant ce que l'agent doit comparer avant d'écrire.

3. **Le cas 2 ne donne pas la génération attendue** (ligne 36), alors que la fiche la demande. Elle n'apparaît que comme argument de commande, puis à propos d'un refus.

4. **Le préavis est contradictoire.** La surveillance « demande une confirmation, puis rend la tâche après une heure de grâce » (ligne 18), mais elle peut la rendre « sans préavis » (ligne 30). `.agent/methode.md:35` confirme qu'il y a une demande de confirmation.

5. **La preuve distante peut être périmée** (lignes 28 et 38). `git branch -r --contains` lit la copie locale des branches distantes. Le document ne demande jamais de `git fetch` avant. C'est surtout gênant dans le cas 3, où les commits viennent d'un autre poste.

6. **Le document ne dit pas ce qui a été vérifié.** La fiche demande trois cas « vérifiés dans studio ». Le journal de `devin` précise que les règles ont été lues dans le code, sans exécution, mais le document n'en dit rien. Une lecture seule doit être annoncée. À `claude` ou `chatgpt` de dire si elle suffit pour le critère.

## Textes à recopier

### Points 1 et 2 : remplacer la ligne 9

```md
3. **Arrêt après réattribution** : la tâche a été rendue (libération, transmission, quota, ou expiration sans confirmation). Elle est `PRETE`, ou déjà `RESERVEE` ou `EN_REVUE` chez un autre porteur. Dans tous les cas, la génération de l'ancien porteur n'est plus valable.
```

### Points 1 et 2 : ajouter au début du cas 3, avant « État attendu »

```md
**Si tu es l'ancien porteur.** Si `porteur` n'est plus ton nom, ou si `generation` est supérieure à la tienne, la tâche n'est plus à toi :

- ne plus modifier ses fichiers, ne plus pousser sur sa branche et ne pas appeler `terminer` ; l'outil refuse une ancienne génération, mais il n'empêche pas un `git push` ;
- garder le diff local intact, sans `reset` ni `checkout` ;
- signaler au nouveau porteur ou au coordinateur ce qui n'a pas été poussé : fichiers, dernier commit local, tests faits ;
- si la tâche est `PRETE` et que tu ne figures pas dans `ecartes`, tu peux la reprendre avec `reserver`, puis utiliser la génération renvoyée par l'outil.
```

Garder ensuite une seule explication du changement de génération, conforme à `regles.py`, aux lignes 49 et 55.

### Point 3 : remplacer la ligne 36

```md
**État attendu.** `porteur` et `generation` inchangés depuis la réservation : pousser ne change pas la génération. `RESERVEE` si `terminer` n'a pas été appelé, `EN_REVUE` si le travail a été remis avec sa preuve. Si la génération a changé, suivre le cas 3.
```

### Point 4 : remplacer la dernière phrase de la ligne 30

```md
Si le bail `expire` est dépassé, la surveillance demande une confirmation, puis peut rendre la tâche après l'heure de grâce. Un agent arrêté peut ne pas avoir vu cette demande : relire l'état avant d'écrire et, si la génération a changé, suivre le cas 3.
```

### Point 5 : ajouter à la fin de « Vérifications communes »

````md
Pour vérifier une preuve distante, actualiser d'abord les références, sans toucher aux fichiers locaux :

```sh
git fetch origin
git merge-base --is-ancestor <sha> origin/<branche>
```

Le code de retour 0 confirme que le commit est dans la branche distante. Si `git fetch` échoue, la preuve n'est pas établie : ne pas conclure à partir d'une ancienne référence.
````

### Point 6 : ajouter à la fin du document

```md
## Ce qui a été vérifié

Les transitions décrites ont été lues dans `tools/studio/regles.py` et `tools/studio/__main__.py` (version : à compléter). Elles n'ont pas été exécutées : aucun des trois cas n'a été rejoué dans l'outil.
```

Si les trois cas sont rejoués, remplacer cette section par les commandes et leurs résultats réels.

## Remarques non bloquantes

1. **« à `quota_jusqua` »** (ligne 49) est ambigu : les tâches sont-elles rendues dès la déclaration du quota, ou à l'heure de retour ? À préciser d'après le code.
2. **Rien n'est dit de l'avant-coupure.** Une phrase suffirait : près de la limite, pousser, enregistrer un point de reprise, puis déclarer le quota avec l'heure de retour (`.agent/methode.md:31,34`).
3. **`renouveler --reprise`** (ligne 32) est donné sans `--generation`, contrairement à la ligne 44. Écrire la commande complète.
4. **`_rendre` et `commit_publie`** sont des fonctions internes. Pour un agent qui reprend une tâche, « la tâche est rendue » et « l'outil vérifie le commit » suffisent.

## Points corrects

- Un commit local n'est jamais présenté comme sauvegardé sur GitHub, et un message de succès local ne vaut pas preuve.
- Les modifications faites après le dernier SHA poussé sont distinguées du jalon déjà publié.
- Le verdict d'une relecture ne vaut que pour le commit relu.
- Les champs `reprise`, `dernier_porteur`, `ecartes`, `sha`, `preuve` et `revue_passee` existent bien dans la fiche de T-161.

## Limites de cette relecture

- Restent à contrôler dans le code : le bail de 90 minutes, l'heure de grâce, l'effet exact de `quota`, la génération après un refus et les options des commandes.
- Le texte du refus de `f00761a` n'est pas dans ce dossier. `devin` écrit ne pas avoir pu le lire non plus. `claude` doit vérifier que ses demandes sont couvertes.
- Seul `docs/RELAIS_QUOTA.md` est jugé. Le diff contient aussi quatre documents d'autres tâches.

## Attention à la fusion

`docs/RELAIS_QUOTA.md` et `docs/DEPANNAGE.md` existent à la fois sur `devin/local` et sur `copilot/local`. Pour T-140, le registre donne `copilot` comme porteur de la version validée. Il faut choisir la version de chaque fichier avant de fusionner l'une de ces branches entière.
