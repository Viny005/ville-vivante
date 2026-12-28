# Corriger la PR 66 après le refus de Codex (T-190)

Écrit sans le code de la PR, d'après l'avis de Codex sur `1685630`. Les noms de champs et de fonctions sont à vérifier sur la branche. Rien n'a été exécuté.

## 1. Sylvie ne coud pas sans la rallonge

La règle est dans `exigences.gd`, son test dans `test_exigences.gd`.

1. Dans `chapitre/akwa.gd`, étape `sylvie` : ajouter `"exige": "rallonge"`, avec l'identifiant réel de l'objet. Garder `donne` tel quel.
2. Dans `mission_libre.gd`, vers les lignes 91 à 98 : remplacer le contrôle de `donne` par `Exigences.manquants(etape, sac)`, où `sac` est la liste des identifiants portés. Si le résultat n'est pas vide, afficher `Exigences.message(...)` et sortir **avant** tout effet : objets, heure, étape, récompense.
3. Dans la page F2 des missions : ajouter le champ `exige` et le texte affiché quand un objet manque. Appeler `Exigences.coherence(...)` à l'enregistrement.
4. Contrôler qu'une ancienne mission sans `exige` se charge comme avant.

`mission_libre.gd` et la page F2 appartiennent à T-015 (PR 15) : demander l'accord de son porteur ou ouvrir une tâche avant de les modifier.

Cas à ajouter à `test_chapitre.gd` :

| Action | Attendu |
|---|---|
| Emprunter la rallonge, la poser loin, parler à Sylvie | Étape, heure et sac inchangés, message affiché |
| Ramasser la rallonge, reparler à Sylvie | Costumes finis reçus, heure avancée une fois, rallonge encore dans le sac |
| Rendre la rallonge à Isaac | Livraison terminée, rallonge retirée une fois |

## 2. Négociation et acompte

**Bloqué : décision de ChatGPT.** Aucune valeur n'est proposée ici.

À fixer : les quatre récompenses (`MONTANTS`), `SUPPLEMENT_MA_PART`, le contenu de l'enveloppe de Béa et l'acompte demandé par Odile. Il faut aussi le nom de l'opération économique à appeler pour verser et pour débiter (T-ECO, T-189).

Cas à écrire ensuite, avec les vraies valeurs :

| Situation | Attendu |
|---|---|
| Choix « ma part » | Le solde monte de la récompense et du supplément |
| Autre choix | Le solde monte de la récompense seule |
| Acompte, solde suffisant | Débité une fois, puis la clé |
| Acompte, solde trop bas | Aucun débit, solde jamais négatif, recours au cahier proposé |
| Recours au cahier | Clé obtenue, dette inscrite au journal |
| Reprise après versement ou débit | Aucune seconde opération |

Retirer du test la récompense nulle imposée et l'enveloppe retirée à la main : ils ne prouvent rien sur le solde.

## 3. Parcours et redémarrage

Le test actuel déplace le personnage, change l'horloge et remet l'enveloppe dans le sac. Le parcours demandé :

1. Partir d'une nouvelle partie, avec les seules commandes du joueur, pour les trois missions.
2. Sauvegarder pendant « Deux costumes pour ce soir », fermer Godot, relancer dans un **nouveau processus**, finir la mission.
3. Sauvegarder après la remise de la clé, relancer de la même façon.
4. Comparer avant et après : étape, journal, solde, sac, heure, liens, et le retour du courant.

Les étapes 2 à 4 dépendent de la sauvegarde (T-ECO, T-189).

## Ordre conseillé

La partie 1 peut se faire tout de suite. Les parties 2 et 3 attendent ChatGPT. T-190 ne remplit son critère qu'avec les trois.
