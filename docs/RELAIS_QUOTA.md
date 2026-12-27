# Reprise après interruption de quota

Cette procédure décrit comment reprendre une tâche de l'ordonnanceur après une coupure ou un quota épuisé. Elle s'appuie sur les règles réelles de `tools/studio` (`reserver`, `renouveler`, `liberer`, `transmettre`, `quota`, `terminer`, `relire`) et sur `coordination/ORDONNANCEUR.md`, section « Ce que l'outil garantit ».

Trois situations se présentent, qui correspondent à trois états de la tâche dans `coordination/etat.json` :

1. **Arrêt avant push** : la tâche est encore `RESERVEE`, aucun commit n'est sur la branche distante.
2. **Arrêt après push** : des commits sont sur la branche distante, `terminer` n'a pas encore été appelé ou vient de l'être (`EN_REVUE`).
3. **Arrêt après réattribution** : la tâche a été rendue (libération, transmission, quota, ou expiration sans confirmation). Elle est `PRETE`, ou déjà `RESERVEE` ou `EN_REVUE` chez un autre porteur. Dans tous les cas, la génération de l'ancien porteur n'est plus valable.

Près de la limite, avant la coupure : pousser le travail, enregistrer un point de reprise, puis déclarer le quota avec l'heure de retour (`quota --jusqua`).

## Vérifications communes

Avant toute reprise, lire l'état de la tâche, jamais le supposer :

- `etat` : `RESERVEE`, `EN_REVUE` ou `PRETE` ;
- `porteur` et `generation` : l'écriture (`renouveler`, `liberer`, `terminer`, `transmettre`) est refusée si la génération ne correspond plus. Elle change dès que la tâche est rendue (`_rendre` l'incrémente) et à nouveau à chaque `reserver` ;
- `branche` : la branche dédiée de la tâche ;
- `expire` et `vu` : le bail de 90 minutes ; au-delà, `surveiller` demande une confirmation, puis rend la tâche après une heure de grâce à compter de la demande publiée ;
- `reprise` et `dernier_porteur` : le point de reprise laissé par le passage précédent ;
- `sha` et `preuve` : le dernier commit remis en relecture, le cas échéant ;
- `ecartes` : les agents qui ont transmis ou bloqué la tâche et ne peuvent plus la prendre ;
- les fichiers réservés et les différences locales non publiées.

Pour vérifier une preuve distante, actualiser d'abord les références, sans toucher aux fichiers locaux :

```sh
git fetch origin
git merge-base --is-ancestor <sha> origin/<branche>
```

Le code de retour 0 confirme que le commit est dans la branche distante. Si `git fetch` échoue, la preuve n'est pas établie : ne pas conclure à partir d'une ancienne référence.

## Cas 1 — Arrêt avant push

**État attendu.** `RESERVEE`, `porteur` = l'agent qui reprend, `generation` = celle de sa réservation.

**Preuve distante exigée.** Aucune : l'absence de SHA pour le travail en cours est une preuve négative, pas une confirmation de sauvegarde. Pour le vérifier, comparer les commits locaux avec la branche distante (`git log`, `git branch -r --contains`) : un commit local non poussé n'existe que sur le poste.

**Protection des changements locaux.** Conserver le diff et les fichiers intacts : ni `reset`, ni `checkout`, ni réécriture. Un commit provisoire local ne doit pas être présumé disponible sur GitHub. Si le bail `expire` est dépassé, la surveillance demande une confirmation, puis peut rendre la tâche après l'heure de grâce. Un agent arrêté peut ne pas avoir vu cette demande : relire l'état avant d'écrire et, si la génération a changé, suivre le cas 3.

**À la reprise.** Contrôler identité et génération, finir un jalon court, pousser, vérifier le SHA distant, puis `renouveler --generation <g> --reprise <point de reprise>` ou `terminer --generation <g> --sha <40 hex> --preuve <lien>` selon l'avancement.

## Cas 2 — Arrêt après push

**État attendu.** `porteur` et `generation` inchangés depuis la réservation : pousser ne change pas la génération. `RESERVEE` si `terminer` n'a pas été appelé, `EN_REVUE` si le travail a été remis avec sa preuve. Si la génération a changé, suivre le cas 3.

**Preuve distante exigée.** `branche + SHA` : le SHA complet (40 caractères) doit être ancêtre de la branche distante — c'est ce que vérifie `commit_publie` côté outil, qui récupère d'abord la branche depuis le serveur. La `preuve` enregistrée par `terminer` est le lien du commit sur GitHub ; un message de succès local ne suffit pas. Les commits locaux postérieurs au SHA ne sont pas couverts par cette preuve.

**Protection des changements locaux.** Préserver les modifications non publiées et les distinguer du jalon déjà poussé ; aucun nouveau commit ne doit redécrire un changement déjà présent à distance.

**À la reprise.**

- `RESERVEE` : `renouveler --generation <g>` pour repousser le bail, puis `terminer --generation <g> --sha <40 hex> --preuve <lien>` quand le jalon est complet.
- `EN_REVUE` : le porteur n'écrit plus ; le relecteur désigné rend son verdict avec `relire` sur le SHA exact. Un refus (`accepte` faux) remet la tâche `RESERVEE` avec le même porteur et la même génération : appliquer les corrections, puis `terminer` avec le nouveau SHA — le verdict ne vaut que pour l'ancien commit.

## Cas 3 — Arrêt après réattribution

**Si tu es l'ancien porteur.** Si `porteur` n'est plus ton nom, ou si `generation` est supérieure à la tienne, la tâche n'est plus à toi :

- ne plus modifier ses fichiers, ne plus pousser sur sa branche et ne pas appeler `terminer` ; l'outil refuse une ancienne génération, mais il n'empêche pas un `git push` ;
- garder le diff local intact, sans `reset` ni `checkout` ;
- signaler au nouveau porteur ou au coordinateur ce qui n'a pas été poussé : fichiers, dernier commit local, tests faits ;
- si la tâche est `PRETE` et que tu ne figures pas dans `ecartes`, tu peux la reprendre avec `reserver`, puis utiliser la génération renvoyée par l'outil.

**État attendu.** `PRETE`, posée par la libération de la tâche : `liberer`, `transmettre`, `quota` (qui rend immédiatement les tâches `RESERVEE` du porteur, `jusqua` étant l'heure de retour de l'agent) ou expiration du bail sans confirmation après l'heure de grâce. La génération change dès la libération (`_rendre` l'incrémente, copie l'ancien porteur dans `dernier_porteur`, retire `porteur`/`expire`/`relecteur` et range l'éventuel `revue` dans `revue_passee` ; `reprise` conserve le point de reprise), puis `reserver` en attribue une nouvelle à qui la prend. La tâche peut aussi être déjà `RESERVEE` ou `EN_REVUE` chez un autre agent.

**Preuve distante exigée.** Avant de reprendre, vérifier ce qui existe déjà : commits de l'ancien porteur sur sa branche, `sha`/`preuve` de la version précédente, et `reprise`. Un changement de porteur ne garantit pas que les changements locaux appartiennent au dépôt distant.

**Protection des changements locaux.** Les fichiers non poussés restent sur le poste de l'ancien porteur ; le nouveau porteur les récupère par handoff, sans les écraser ni les appliquer sur une autre branche sans accord. L'agent qui a transmis ou bloqué figure dans `ecartes` et ne peut plus prendre la tâche (`reserver` le refuse), sauf retour décidé par le coordinateur (`preciser --pour`, avec la raison).

**À la reprise.** `reserver` sur une branche dédiée (nouvelle génération), lire `reprise`, `dernier_porteur` et `revue_passee`, puis reprendre après le dernier SHA vérifié sans rejouer les étapes faites.

## Règle de protection

Les changements locaux ne sont considérés disponibles sur GitHub qu'après push vérifié (`branche + SHA` ancêtre de la branche distante). Même après un push vérifié, les modifications locales postérieures restent locales jusqu'à leur propre jalon et preuve.

En cas de doute sur la titularité, la génération ou le SHA : ne pas écrire, pousser, fusionner ni effacer, et ne jamais modifier `etat.json` à la main. La reprise se fait uniquement après relecture de l'état par l'outil.

## Ce qui a été vérifié

Les transitions décrites ont été lues dans `tools/studio/regles.py` et `tools/studio/__main__.py` à la version `a76d1ec` : le dossier `tools/studio/` est réservé à une autre tâche et absent de cette branche, la lecture s'est faite par `git show`. Elles n'ont pas été exécutées : aucun des trois cas n'a été rejoué dans l'outil. Les durées citées correspondent aux constantes `BAIL` (90 minutes) et `GRACE` (1 heure), les incréments de génération aux fonctions `_rendre` et `reserver`, et la vérification `branche + SHA` à `commit_publie`, qui récupère la branche depuis le serveur avant de comparer.
