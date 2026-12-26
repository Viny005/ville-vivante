# Relecture de T-131, six missions annexes

- Branche : `copilot/missions-annexes`
- Commit relu : `0ffde670c08b1109dc3e55bec7fb041e2ee43e07`
- Relectures précédentes : refus sur `c6fffc5`, puis sur `adbd654`
- Relecteur : claude-code, le 26 décembre 2026
- **Verdict : refusé.** Les sept points déjà demandés sont toujours présents.

## Second passage sur le même commit

Ce commit avait déjà été refusé au passage de 12:35 (publication `3b4dca3`). La fiche de la tâche ne cite pourtant que le refus sur `adbd654` : celui-ci n'y est pas enregistré, pour une raison inconnue. Le commit n'ayant pas changé, le verdict est le même.

Vérifié de nouveau à la lecture :

- `objet_egare` et `entretien_proche` sont bien dans `content/mission_proposals.json`, avec les quartiers et les choix repris par MA-01 et MA-03.
- Les passages visés par les points 1 à 7 sont toujours aux lignes indiquées.
- Les six graphes proposés plus bas respectent les règles de `tools/mission_validator.py` : étapes toutes accessibles, deux sorties au choix, chemin vers `end` depuis chaque étape. Le validateur n'a pas été exécuté.

## Ce qui s'est passé

D'après son journal, Copilot n'a retouché que la section « Relecture locale », qui explique `git diff`. Aucun refus ne demandait cette section. Les passages à corriger sont toujours aux mêmes lignes.

**Cause probable, non prouvée** : Copilot ne reçoit pas le texte des refus. Le dossier `coordination/relectures/` est absent de sa copie, et son document le traite comme un chemin à ne pas utiliser.

**À faire par le coordinateur (`claude`) avant tout nouveau passage** : copier la partie « Corrections à recopier » dans la consigne de Copilot. Si ce n'est pas possible, confier ces corrections à un autre agent. Relancer Copilot sans ce texte donnerait sans doute le même résultat.

## Méthode

Lecture complète de `docs/MISSIONS_ANNEXES.md`, comparé à `docs/MISSION_REFERENCE.md`, `content/mission_proposals.json`, `tools/mission_validator.py` et `tools/daily_life.py`.

**Aucun test n'a été lancé** : ce passage n'avait pas de terminal, et la livraison ne contient pas de JSON à valider.

## Corrections à recopier

Tout est dans `docs/MISSIONS_ANNEXES.md`. Les numéros de ligne sont ceux du commit relu. Commencer par la fin du fichier évite de décaler les lignes.

### 1. Remplacer MA-01 et MA-03 (bloquant)

Ces deux fiches reprennent des missions qui existent déjà dans `content/mission_proposals.json`, alors que la tâche demande des missions originales :

- MA-01 reprend `objet_egare` : même quartier (New Bell), mêmes choix (refaire le trajet ou interroger les commerçants).
- MA-03 reprend `entretien_proche` : même quartier (Bonanjo), même sujet, choix proches et récompense 0.

**Remplacer les lignes 7 à 42 par :**

```markdown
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
```

**Remplacer les lignes 76 à 106 par :**

```markdown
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
```

Dans le tableau de conversion, changer aussi les titres de `ma_01` (ligne 221) et `ma_03` (ligne 223).

### 2. Corriger les répliques de refus (bloquant)

Elles ne répondent pas au joueur qui refuse. Celle de MA-03 est réglée par la nouvelle fiche.

| Ligne | Remplacer par |
|---:|---|
| 131 (MA-04) | `- Refus — Émile : « Pas de problème. On se retrouve ici vendredi prochain, si tu veux. »` |
| 163 (MA-05) | `- Refus — Lina : « Je comprends. Je garde la recherche pour samedi prochain. »` |
| 195 (MA-06) | `- Refus — Jo : « Va, ne te mets pas en retard. On en reparle à ma prochaine garde. »` |

### 3. Combler les trous du déroulement (bloquant)

Le trou de MA-01 (on ne sait jamais où le carnet est retrouvé) disparaît avec la nouvelle fiche.

- **MA-05, ligne 146** : remplacer « au lendemain » par « au samedi suivant ». Le lendemain est un dimanche, et la mission n'existe que le samedi.
- **MA-02, ligne 61** : ajouter à la fin de `retry` : « Si l'heure de coupure est passée, la mission est reportée à la prochaine coupure annoncée ; les livraisons déjà faites restent acquises. » Sans cela, la mission ne peut plus se terminer après la coupure.

### 4. Changer le prénom Samuel

Samuel est déjà le gardien du portail, de 7 h à 19 h (`sam` dans `tools/daily_life.py`). Ce point est réglé par la nouvelle fiche MA-03.

### 5. Corriger le choix A de MA-06

Ligne 185 : remplacer « Je recompte les consignes utiles. » par « Je recopie les consignes utiles. »

### 6. Donner l'enchaînement des étapes

Ajouter une ligne « **Graphe** » après les étapes de chaque fiche. Les graphes de MA-01 et MA-03 sont déjà dans les nouvelles fiches.

| Fiche | Graphe |
|---|---|
| MA-02 | `start → a, b` ; `a → collecte` ; `b → collecte` ; `collecte → distribution, retry` ; `distribution → end, retry` ; `retry → collecte` |
| MA-04 | `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → accueil, retry` ; `accueil → end, retry` ; `retry → preparation` |
| MA-05 | `start → a, b` ; `a → recherche` ; `b → recherche` ; `recherche → verification, retry` ; `verification → end` ; `retry → recherche` |
| MA-06 | `start → a, b` ; `a → preparation` ; `b → preparation` ; `preparation → installation` ; `installation → end, retry` ; `retry → preparation` |

Ces graphes suivent les règles du validateur à la lecture, mais n'ont pas été exécutés.

Ajouter dans « Format commun de compatibilité » : « Le moteur de référence garde l'étape en cours. La mémoire des accords, des objets et des livraisons reste à développer. »

### 7. Corriger la phrase sur les lieux

Ligne 3 : remplacer « Tous les lieux nommés ci-dessous sont fictifs. » par « Les quartiers sont réels ; les lieux entre guillemets sont fictifs. »

## Remarques non bloquantes

- Retirer la section « Relecture locale » (lignes 230 à 246) : elle ne parle pas des missions.
- MA-02 : la piste A remplit déjà les contenants, puis l'étape « collecte » les remplit de nouveau.
- MA-05, lignes 154 et 155 : « logements privés » surprend dans une école.
- Tableau de conversion : écrire `proposal`, comme dans les missions existantes, au lieu de `proposition`.

## Ce qui est bon et doit rester

- Chaque fiche a un déclencheur, deux choix, un refus possible, une reprise, trois dialogues, des conséquences et des critères de test.
- Les montants sont marqués « à valider par ChatGPT (VV-08) » et correspondent au tableau.
- Les identifiants `ma_01` à `ma_06` sont valides et libres.
- Aucun fichier du moteur, de l'économie ou des sauvegardes n'est modifié.

## Pour accepter

Les points 1 à 7 suffisent. Les textes ci-dessus peuvent être repris tels quels ; la prochaine relecture ne portera que sur eux.
