# Habitants : intégration du module

Module GDScript dans `prototypes/ville_3d/residents/`, relié à la scène d'Akwa. Il répond à VV-04, VV-05, VV-06, VV-09, VV-11 et VV-14. Ce guide s'adresse à la personne ou à l'assistant qui poursuit l'intégration.

**État réel.** La logique est testée dans Godot 4.8 sans affichage. Les corps visibles sont encore ceux de `player.gd`, avec des poses provisoires. Les vraies animations, la sauvegarde depuis la scène, l'interface des démarches et les patrouilles ne sont pas livrées.

## Fichiers

| Fichier | Rôle | Dépend du rendu |
|---|---|---|
| `population.gd` | Crée foyers, métiers, caractères et liens à partir d'une graine | non |
| `resident_sim.gd` | Donne l'activité et le lieu de chacun, les relations, les souvenirs, les réactions | non |
| `consequences.gd` | Gère l'attention publique de 0 à 5, les alertes et les démarches | non |
| `street_cast.gd` | Affiche au plus 14 habitants présents dans la rue proche | oui |
| `data/routines.json` | Quartiers, lieux, métiers, horaires, loisirs, temps de trajet | données |
| `data/activities.json` | Une fiche par activité : animation, pose, disponibilité, effet de la pluie et des coupures | données |
| `data/social.json` | Prénoms, répliques, incidents, réactions | données |
| `test_residents.gd` | 64 contrôles, inclus dans `scripts/verifier-ville.sh` | test |

## Principe : calculer au lieu de déplacer

Un habitant loin du joueur n'a pas de corps ni de position mise à jour. `state_at(id, minute)` calcule ce qu'il fait à cette minute. La fonction ne modifie rien, donc une mission peut demander « où sera Mireille demain à 17 h ? ».

```gdscript
var sim := preload("res://residents/resident_sim.gd").new()
sim.setup(600)                      # nombre d'habitants, graine facultative
sim.advance(world.game_minute())    # seul appel qui fait évoluer la ville
var state := sim.state_at(12, world.game_minute())
# activite, nom, animation, pose, dehors, dispo, lieu, de, mode,
# avancement (0 à 1 en trajet), avec, prevu, raison ("pluie", "coupure"), fin
```

La minute 0 est un lundi à minuit. Un lieu s'écrit `quartier/type/numéro`, par exemple `akwa/etal/3`.

Mesure locale sans affichage, sur la machine de test : environ 20 µs par habitant interrogé et 56 ms pour planifier le jour de 3 000 habitants. Avec 600 habitants et 12 réévaluations par image, le balayage coûte environ 0,25 ms. Le calcul quotidien doit passer dans un `WorkerThreadPool` au-delà de quelques centaines d'habitants, car il provoquerait une saccade à minuit.

## Relier les autres systèmes

| Système | Appel |
|---|---|
| Météo | `sim.set_rain(0.0 à 1.0)`. Au-dessus de 0,35, les étals se couvrent et les motos attendent. **La scène n'a pas encore de météo : à brancher.** |
| Électricité | `sim.set_power("akwa", false)`. Déjà relié aux conditions du secteur commerces. |
| Dialogue | `sim.approach(id, minute, protagoniste)` renvoie `issue`, `ton`, `replique`. Les issues sont celles de `pedestrians.gd`. |
| Incident | `residents.incident("vol", position, true, id_victime)` choisit les témoins, leurs réactions et les alertes. |
| Bonne action | Même appel avec `coup_de_main`, `objet_rendu` ou `secours`. |
| Réputation | `sim.reputation("akwa", jour, protagoniste)`, de -100 à 100. |
| Interface | `consequences.level`, `.info()`, puis `.quote(méthode, argent, réputation)` avant d'afficher un choix. |
| Démarche | `.resolve(...)` change le niveau. **L'appelant débite `cout_fcfa` et avance l'horloge de `duree_min`.** |
| Changement de protagoniste | `residents.play_as(index, consequences_by[index])`, déjà appelé par `switch_person()`. |
| Police et taxis | `consequences.info()` donne `patrouilles`, `controles`, `taxis`, `commerces`. |
| Sauvegarde | `snapshot()` et `restore()` sur `sim` et sur chacun des trois `world.consequences_by`. Un état invalide est refusé sans rien modifier. |

## Conséquences, de 0 à 5

Rien ne monte sans témoin. Un appel met quelques minutes de jeu à partir, ce qui laisse le temps de s'excuser, de réparer ou d'aider.

| Niveau | Nom | Retour au calme | Démarches possibles |
|---|---|---|---|
| 0 | Normal | | |
| 1 | Remarqué | seul, après 45 min de jeu | excuses, dédommagement |
| 2 | Signalé | seul, après 3 h | dédommagement, médiation, se présenter |
| 3 | Recherché dans le quartier | seul, après 24 h | médiation, se présenter |
| 4 | Recherché en ville | jamais seul | se présenter, retour à 1 |
| 5 | Recherche générale | jamais seul | se présenter, retour à 2 |

La gravité d'un fait fixe un plafond : une bousculade ne dépasse jamais le niveau 2. Sans argent, se présenter reste possible et prend deux fois plus de temps, donc le joueur n'est jamais bloqué. La médiation exige une réputation locale d'au moins 10. Montants et durées sont fictifs et se règlent en tête de `consequences.gd`.

## Une réputation par protagoniste

Maya, Idriss et Nadia (indices 0, 1, 2) ont chacun leurs souvenirs chez les habitants, leur réputation et leur niveau de 0 à 5. Une faute de l'un ne touche pas les autres. Les alertes et le retour au calme continuent pour ceux qu'on ne joue pas. Ce choix de coordination reste modifiable par le propriétaire. L'argument `protagoniste` vaut 0 s'il est omis : toujours le passer.

## Remplacer les corps provisoires

1. Dans `street_cast.gd`, `_embody()` instancie `player.gd`. Y charger la scène du modèle riggé selon `resident(id)` : `corps`, `age`, `metier`, `niveau`.
2. Dans `_drive()`, remplacer `_pose()` par une transition vers `state.animation`. `data/activities.json` et `data/social.json` donnent la liste exacte des noms attendus.
3. Garder `drive()`, `condition`, `figure` et `identity`, utilisés par la circulation et le HUD.
4. Remplacer `anchor()` par des `Marker3D` nommés d'après le lieu, puis `_step()` par un `NavigationAgent3D` quand la carte aura un maillage de navigation.

Animations à produire en premier, car elles couvrent la rue de jour : `walk_brisk`, `stand_talk_gesture`, `vendor_call_haggle`, `vendor_serve_food`, `lean_moto_idle`, `phone_transfer_loop`, `browse_haggle`, `sit_eat_hand`, `cover_goods_tarp`, `shelter_idle`.

## Ajouter un métier

Ajouter une entrée dans `metiers` : `poids` (fréquence), `niveau` (niveaux de vie possibles), `travail` (type de lieu), `ou` (`proche`, `domicile` ou une clé de `zones_travail`), puis `semaine`, `samedi`, `dimanche`. Chaque bloc commence à l'heure indiquée et dure jusqu'au suivant. Le dernier continue jusqu'au lendemain matin, ce qui permet les métiers de nuit. Lancer ensuite les tests, qui signalent toute activité ou tout lieu inconnu.

## Règles à préserver

- Les mineurs n'ont de liens simulés qu'avec leur famille. Ils s'éloignent des incidents, ne témoignent pas, ne sont jamais dans un bar. Les tests le vérifient.
- Aucun quartier, prénom, culte ni métier ne modifie le courage, l'honnêteté ou la probabilité d'incident.
- Une foule en colère ne devient jamais une scène de violence collective : les témoins protestent, appellent ou s'interposent.
- Les secours aident une personne à terre après un délai de jeu, sans seuil médical réel.

## Données et sources

Tout le contenu est original. Les données suivantes ont servi de repère et le reste est un réglage de jeu à calibrer avec des habitants.

| Repère | Usage | Source |
|---|---|---|
| Une cuisinière de rue se lève à 3 h et s'installe à l'aube ; beaucoup de plats à moins de 500 FCFA | Vendeuse de beignets | [Camer.be, 12/02/2025](https://www.camer.be/amp/actualites/societe/cameroun-reportage-ces-restaurants-dits-tourne-dos-qui-dictent-leur-loi-dans-la-ville-de-douala-cameroon.html) |
| Cours de 7 h 30 à 15 h 30 | Élèves et enseignants | [Cameroon Tribune, 25/08/2023](https://cameroon-tribune.cm/article.html/59738/fr.html/details_2) |
| Taxi partagé vers 350 FCFA le jour, 400 la nuit | Économie, non utilisé par ce module | [TakeTako, 31/01/2025](https://taketako.com/blog/tarifs-de-transport-urbain-a-yaounde-et-douala-ce-quil-faut-savoir/), blog d'entreprise, à confirmer |
| Pluie : 5 jours en janvier, 27 en juillet, 30 en août, 5 en décembre ; 3 605 mm par an | Fréquence de `set_rain` selon le mois | [Climats et voyages](https://www.climatsetvoyages.com/climat/cameroun/douala) |

Les temps de trajet entre couronnes de quartiers sont inventés. Ils ne décrivent pas les distances réelles.

## Suite conseillée

1. Remplacer trois animations (marche, vente, conversation) sur un modèle riggé, puis juger le rendu en jeu.
2. Brancher la météo et la sauvegarde de la scène.
3. Afficher les démarches dans le téléphone à partir de `quote()`.
4. Étendre `street_cast.gd` à un deuxième quartier, une fois la carte prête.
