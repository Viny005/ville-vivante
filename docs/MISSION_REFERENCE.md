# Référence exécutable des règles de mission

Contrat provisoire indépendant du moteur et sans dépendance tierce. Ce n'est pas le jeu 3D ni une validation des choix D-01 à D-05.

## Exécution

Depuis la racine du dépôt avec Python 3.10+ :

```sh
python -m tools.mission_validator content/mission_proposals.json
python -m unittest discover -s tests -v
```

- Quatre graphes secondaires originaux proposés, non définitifs.
- Prérequis facultatifs : liste d'IDs de missions à terminer avant acceptation. Les graphes de dépendance cycliques et les références absentes sont refusés.
- Transition pure : accepter, avancer, suspendre, reprendre ; chemins de reprise dans le graphe. Les états terminaux ne peuvent pas être récompensés une seconde fois dans une progression séquentielle.
- Sauvegarde JSON version 1 : trois slots, portefeuille, missions, validation au chargement, fichier précédent de secours ; renvoi d'un indicateur si le secours a été utilisé.
- Limites : écrivain unique, pas de protection anti-triche ni de garantie contre la coupure électrique, pas de données monde/temps/position dans les sauvegardes. Aucun test de rendu ou export moteur.

Les exemples de missions conservent leur statut de propositions. La prise en charge des prérequis est démontrée par les tests et n'impose pas de dépendance narrative définitive.
