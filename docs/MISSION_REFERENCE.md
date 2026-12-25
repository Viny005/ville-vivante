# Règles des missions et vie quotidienne

Ces modules Python servent de référence exécutable pour VV-04, VV-05, VV-08, VV-09, VV-11 et VV-14. Les quatre missions, les lieux, les horaires et les prix sont des propositions fictives. Les choix du moteur et du scénario restent ouverts.

## Vérification

Depuis la racine du dépôt avec Python 3.10 ou plus récent, sans paquet supplémentaire.

```sh
python -m tools.mission_validator content/mission_proposals.json
python -m unittest discover -s tests -v
```

[Schéma du parcours initial et des 33 tests du socle](visuels/missions-initiales.png)

## Progression

`MissionRuntime.apply` renvoie une copie de l’état. Le joueur peut accepter, avancer, suspendre ou reprendre. Les prérequis forment un graphe sans cycle. Un nœud de succès attribue une fois sa récompense. Les tentatives ultérieures sont rejetées dans cette progression.

Une étape peut porter `"requires_person": "sam"`. Le joueur doit alors se trouver au portail pendant le service de Samuel pour **quitter** cette étape. Il peut revenir le lendemain sans perdre sa progression. Les personnes définies dans `tools/daily_life.py` ont un emploi du temps quotidien. L’ouverture inclut la minute de début et exclut la minute de fin.

```python
import json
from pathlib import Path
from tools.daily_life import interact, available
from tools.mission_runtime import MissionRuntime, new_state

runtime = MissionRuntime(json.loads(Path("content/mission_proposals.json").read_text(encoding="utf-8")))
state = interact(runtime, new_state(300), "move", "boutique")
state = interact(runtime, state, "buy", "carnet")
state = interact(runtime, state, "wait", 180)
assert state["wallet"] == 0 and available(state["world"], "bea")
```

L’heure est un nombre entier de minutes écoulées depuis minuit du premier jour. Une attente dure entre une minute et une journée. Un achat modifie ensemble le solde et l’inventaire. Les prix proviennent du catalogue.

## Sauvegardes

Trois emplacements locaux. Le format 2 conserve portefeuille, missions, minute, lieu et inventaire. Le format 1 est lu sans réécriture et reprend à 9 h dans la rue, inventaire vide. La première sauvegarde suivante garde le fichier original en secours. Une sauvegarde de format inconnu ou invalide est refusée. Si la lecture de secours est utilisée, conserver le fichier corrompu à part avant un nouvel enregistrement.

Le système suppose un seul écrivain. Il ne garantit pas la récupération après toute coupure électrique. La géométrie, les mouvements continus et le comportement physique des personnages ne sont pas simulés ici.
