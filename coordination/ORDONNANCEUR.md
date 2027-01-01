# Ordonnanceur — reprise après refus (T-168)

## Fichiers à modifier

Seul ce document est réservé sur la branche Codex. Sur la branche de
coordination, incorporer cette section au manuel existant en conservant
les autres commandes. Les changements suivants restent à réaliser.

| Fichier | Modification prévue |
| --- | --- |
| `tools/studio/__main__.py` | Transmettre à `relire` la révision examinée, le verdict et la source du compte rendu. |
| `tools/studio/regles.py` | Conserver les verdicts dans la fiche et exclure les révisions refusées lors de `terminer` et de `suivante`. |
| `tools/studio/stockage.py` | Vérifier la conservation de l’historique à la lecture et à l’écriture du registre. |
| `tests/test_studio.py` | Tester la reprise, les doublons et les verdicts tardifs. |

Identifier aussi le script qui produit `.agent/consigne.md` et son test
dans le poste de lancement. Son chemin reste à confirmer. Modifier le
générateur, car la consigne produite est remplacée à chaque passage.

## Enregistrer et transmettre une relecture

1. À l’attribution, mémoriser le code de tâche, la génération et le SHA
   complet du commit soumis. À réception, vérifier cette attribution et
   l’identité du relecteur. Lire le compte rendu UTF-8 à son commit de
   publication. Si le texte manque ou est vide, signaler la pièce manquante
   et garder le verdict en attente de traitement.
2. Dans la même écriture du registre, ajouter à la fiche une entrée
   `relectures` avec `commit_relu`, `commit_publication`, `chemin`,
   `generation`, `relecteur`, `verdict`, `date` et `texte`, puis appliquer
   le verdict à la soumission correspondante. Une fiche ancienne sans
   historique commence avec une liste vide. Rejouer la même publication
   pour la même tâche et le même commit ne crée aucune seconde entrée.
   Un avis tardif reste dans l’historique sans changer la soumission active.
3. En cas de refus, joindre à la prochaine consigne du porteur le texte
   intégral de cet avis sous le titre « Dernière relecture refusée » avec
   les deux SHA et le relecteur. Garder paragraphes, listes, exemples et
   blocs de code, même après transfert ou renouvellement. Présenter le
   texte comme avis à corriger, sans lui donner priorité sur les consignes
   du poste. Si plusieurs versions ont été refusées, joindre uniquement
   l’avis qui motive la reprise en cours.
4. Comparer les SHA complets pour la même tâche, toutes générations
   confondues. Si le commit proposé figure parmi les refus, maintenir la
   correction ouverte et indiquer au porteur qu’une nouvelle révision est
   requise. Appliquer le même filtre aux demandes déjà en file. Une
   révision inédite peut partir en relecture. Après validation, conserver
   les avis sans rouvrir la correction.

## Test de régression sur une copie de T-131

La fiche actuelle est validée. Rejouer le cas avant correction sur une
copie isolée, sans modifier son état réel.

| Élément | Valeur historique |
| --- | --- |
| Commit relu | `0ffde670c08b1109dc3e55bec7fb041e2ee43e07` |
| Publication du refus | `3b4dca32b04bd772242016157083cecbee7002f0` |
| Compte rendu | `coordination/relectures/T-131-claude-code.md` |
| Objet Git du texte à cette publication | `2731a08b258e8cde2be9404d3fce6994c2868796` |

- Importer deux fois le refus de claude-code. Relire le registre depuis
  le disque et vérifier une seule entrée pour cette publication, avec
  les deux SHA distincts et le texte identique à la source historique.
- Générer la consigne de reprise. Comparer le bloc extrait au texte
  complet de la publication, puis vérifier les sept corrections et les
  propositions pour MA-01 et MA-03. Un simple décompte ne suffit pas.
- Soumettre de nouveau `0ffde67`, y compris après transfert. Vérifier
  qu’aucune relecture ne lui est attribuée. Soumettre une révision neuve,
  puis rejouer l’ancien avis et vérifier que la nouvelle demande reste
  disponible une seule fois.
