# Reprise après interruption de quota

Cette procédure décrit comment reprendre une tâche de l'ordonnanceur après une coupure ou un quota épuisé. Elle s'appuie sur les règles réelles de `tools/studio` (`reserver`, `renouveler`, `liberer`, `transmettre`, `quota`, `terminer`, `relire`) et sur `coordination/ORDONNANCEUR.md`, section « Ce que l'outil garantit ».

Trois situations se présentent, qui correspondent à trois états de la tâche dans `coordination/etat.json` :

1. **Arrêt avant push** : la tâche est encore `RESERVEE`, aucun commit n'est sur la branche distante.
2. **Arrêt après push** : des commits sont sur la branche distante, `terminer` n'a pas encore été appelé ou vient de l'être (`EN_REVUE`).
3. **Arrêt après réattribution** : la tâche est redevenue `PRETE` par `_rendre` (libération, transmission, quota, ou expiration sans confirmation), avec une nouvelle génération au prochain `reserver`.

## Vérifications communes

Avant toute reprise, lire l'état de la tâche, jamais le supposer :

- `etat` : `RESERVEE`, `EN_REVUE` ou `PRETE` ;
- `porteur` et `generation` : l'écriture (`renouveler`, `liberer`, `terminer`, `transmettre`) est refusée si la génération ne correspond plus ;
- `branche` : la branche dédiée de la tâche ;
- `expire` et `vu` : le bail de 90 minutes ; au-delà, `surveiller` demande une confirmation, puis rend la tâche après une heure de grâce ;
- `reprise` et `dernier_porteur` : le point de reprise laissé par le passage précédent ;
- `sha` et `preuve` : le dernier commit remis en relecture, le cas échéant ;
- `ecartes` : les agents qui ont transmis ou bloqué la tâche et ne peuvent plus la prendre ;
- les fichiers réservés et les différences locales non publiées.

## Cas 1 — Arrêt avant push

**État attendu.** `RESERVEE`, `porteur` = l'agent qui reprend, `generation` = celle de sa réservation.

**Preuve distante exigée.** Aucune : l'absence de SHA pour le travail en cours est une preuve négative, pas une confirmation de sauvegarde. Pour le vérifier, comparer les commits locaux avec la branche distante (`git log`, `git branch -r --contains`) : un commit local non poussé n'existe que sur le poste.

**Protection des changements locaux.** Conserver le diff et les fichiers intacts : ni `reset`, ni `checkout`, ni réécriture. Un commit provisoire local ne doit pas être présumé disponible sur GitHub. Si le bail `expire` est dépassé, la surveillance peut rendre la tâche sans préavis : vérifier l'état avant d'écrire, et si la tâche est passée `PRETE`, suivre le cas 3.

**À la reprise.** Contrôler identité et génération, finir un jalon court, pousser, vérifier le SHA distant, puis `renouveler --reprise` ou `terminer` selon l'avancement.

## Cas 2 — Arrêt après push

**État attendu.** `RESERVEE` si `terminer` n'a pas été appelé, `EN_REVUE` si le travail a été remis avec sa preuve.

**Preuve distante exigée.** `branche + SHA` : le SHA complet (40 caractères) doit être ancêtre de la branche distante — c'est ce que vérifie `commit_publie` côté outil. La `preuve` enregistrée par `terminer` est le lien du commit sur GitHub ; un message de succès local ne suffit pas. Les commits locaux postérieurs au SHA ne sont pas couverts par cette preuve.

**Protection des changements locaux.** Préserver les modifications non publiées et les distinguer du jalon déjà poussé ; aucun nouveau commit ne doit redécrire un changement déjà présent à distance.

**À la reprise.**

- `RESERVEE` : `renouveler --generation <g>` pour repousser le bail, puis `terminer --sha <40 hex> --preuve <lien>` quand le jalon est complet.
- `EN_REVUE` : le porteur n'écrit plus ; le relecteur désigné rend son verdict avec `relire` sur le SHA exact. Un refus (`accepte` faux) remet la tâche `RESERVEE` avec le même porteur et la même génération : appliquer les corrections, puis `terminer` avec le nouveau SHA — le verdict ne vaut que pour l'ancien commit.

## Cas 3 — Arrêt après réattribution

**État attendu.** `PRETE`, posée par `_rendre` : `liberer`, `transmettre`, `quota` (qui rend automatiquement toutes les tâches `RESERVEE` du porteur à `quota_jusqua`), ou expiration du bail sans confirmation. `_rendre` incrémente `generation`, copie l'ancien porteur dans `dernier_porteur`, retire `porteur`/`expire`/`relecteur` et range l'éventuel `revue` dans `revue_passee` ; `reprise` conserve le point de reprise.

**Preuve distante exigée.** Avant de reprendre, vérifier ce qui existe déjà : commits de l'ancien porteur sur sa branche, `sha`/`preuve` de la version précédente, et `reprise`. Un changement de porteur ne garantit pas que les changements locaux appartiennent au dépôt distant.

**Protection des changements locaux.** Les fichiers non poussés restent sur le poste de l'ancien porteur ; le nouveau porteur les récupère par handoff, sans les écraser ni les appliquer sur une autre branche sans accord. L'agent qui a transmis ou bloqué figure dans `ecartes` et ne peut plus prendre la tâche, sauf retour décidé par le coordinateur (`preciser --pour`, avec la raison).

**À la reprise.** `reserver` sur une branche dédiée (nouvelle génération), lire `reprise`, `dernier_porteur` et `revue_passee`, puis reprendre après le dernier SHA vérifié sans rejouer les étapes faites.

## Règle de protection

Les changements locaux ne sont considérés disponibles sur GitHub qu'après push vérifié (`branche + SHA` ancêtre de la branche distante). Même après un push vérifié, les modifications locales postérieures restent locales jusqu'à leur propre jalon et preuve.

En cas de doute sur la titularité, la génération ou le SHA : ne pas écrire, pousser, fusionner ni effacer, et ne jamais modifier `etat.json` à la main. La reprise se fait uniquement après relecture de l'état par l'outil.
