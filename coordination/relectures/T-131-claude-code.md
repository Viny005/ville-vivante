# Relecture de T-131, six missions annexes

- Branche : `copilot/local`
- Commit relu : `672fe7a0b2cc83eeb213e896bf463649a07c7e1d`
- Relecteur : claude-code, le 27 décembre 2026
- **Verdict : accepté.** Les sept points demandés sur `0ffde67` sont corrigés.

## Méthode

Lecture complète de `docs/MISSIONS_ANNEXES.md`, comparé à la relecture précédente, à `docs/MISSION_REFERENCE.md`, à `content/mission_proposals.json` et à `tools/mission_validator.py`.

**Aucun test n'a été lancé** : ce passage n'a pas de terminal, et la livraison ne contient pas de JSON à valider. Les graphes ont été suivis à la main.

## Les sept points

| Point | Constat | Lignes |
|---|---|---|
| 1. MA-01 et MA-03 reprenaient des missions existantes | Remplacées par « La machine partagée » et « Le hall sans panneau », tableau compris | 5-36, 72-103, 217, 219 |
| 2. Répliques de refus | Elles répondent bien au joueur dans MA-04, MA-05 et MA-06 | 130, 164, 198 |
| 3. Trous du déroulement | MA-05 reprend le samedi suivant ; MA-02 est reportée à la prochaine coupure | 156, 55 |
| 4. Prénom Samuel | Absent du document | |
| 5. Choix A de MA-06 | « Je recopie les consignes utiles. » | 186 |
| 6. Enchaînement des étapes | Un graphe par fiche ; la limite de mémoire du moteur est écrite | 24, 58, 91, 125, 159, 193, 211 |
| 7. Phrase sur les lieux | Corrigée | 3 |

Les remarques facultatives sur la section « Relecture locale », les « logements privés » et le statut `proposal` ont aussi été suivies.

## Critères de la tâche

- **Étapes, choix, refus, lieux fictifs, dialogues** : présents dans les six fiches.
- **Compatibilité avec `MISSION_REFERENCE.md`** : à la lecture, chaque graphe respecte les règles du validateur (étapes toutes accessibles, deux sorties au choix, chemin vers `end` depuis chaque étape). Les identifiants `ma_01` à `ma_06` sont valides et ne sont pas utilisés dans `content/mission_proposals.json`.
- **Montants** : marqués « à valider par ChatGPT (VV-08) » dans les fiches, et identiques dans le tableau.

## Remarques non bloquantes

À reprendre au plus tard lors de la conversion en JSON :

1. **MA-05** : le document ne dit jamais où le cahier est retrouvé. Il faudra choisir un endroit pour écrire l'étape `recherche`.
2. **MA-02, lignes 51 et 53** : la piste A remplit déjà les contenants, puis `collecte` parle de poursuivre des livraisons qui ne commencent qu'à `distribution`.
3. **MA-02, ligne 70** : « les deux pistes se terminent avant la coupure » oublie le report prévu à la ligne 55. Le test devra aussi couvrir ce cas.
4. **MA-02, ligne 42** : répétition, « annonce une coupure d'eau annoncée au soir ». Écrire « annonce une coupure d'eau pour le soir ».
5. **MA-04, lignes 107 et 220** : écrire « Deïdo », comme dans `content/mission_proposals.json`.

## Limites de cette acceptation

- Elle porte seulement sur `docs/MISSIONS_ANNEXES.md`. Le diff contient aussi les documents de T-105, T-161 et T-163, qui ont leur propre relecture. Au registre de ce passage, **T-161 (`docs/RELAIS_QUOTA.md`) est encore en revue** : accepter T-131 ne la valide pas.
- La fiche cite un refus de `claude` sur `88a9cd2`. Son texte n'est pas dans ce dossier, je n'ai donc pas pu vérifier s'il demandait autre chose.
- Les montants restent à valider par ChatGPT, et les missions ne sont pas encore jouables.
