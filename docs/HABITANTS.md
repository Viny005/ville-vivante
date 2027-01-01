# Habitants : intégration du module

Module GDScript dans `prototypes/ville_3d/residents/`, relié à la scène d'Akwa. Il répond à VV-04, VV-05, VV-06, VV-09, VV-11 et VV-14. Ce guide s'adresse à la personne ou à l'assistant qui poursuit l'intégration.

**État réel.** La logique est testée dans Godot 4.8 sans affichage. Les corps visibles sont ceux de `player.gd`, habillés des modèles détaillés. Seules les poses « téléphone » et « discuter » ont leur animation. Les autres animations et la sauvegarde depuis la scène ne sont pas livrées. Les agents de patrouille portent la tenue fictive de la « Garde urbaine » (`docs/PERSONNAGES_ET_VEHICULES.md`).

## Fichiers

| Fichier | Rôle | Dépend du rendu |
|---|---|---|
| `population.gd` | Crée foyers, métiers, caractères et liens à partir d'une graine | non |
| `resident_sim.gd` | Donne l'activité et le lieu de chacun, les relations, les souvenirs, les réactions | non |
| `standing.gd` | Situation d'un protagoniste : relie réputation, population et police | non |
| `street_mood.gd` | Réaction de la population de 0 à 5, par quartier | non |
| `consequences.gd` | Recherches policières de 0 à 5, alertes | non |
| `pricing.gd` | Prix et négociation, voir `TARIFS_ET_NEGOCIATION.md` | non |
| `patrol.gd` | Patrouilles à pied, vue, contrôle, poursuite | oui |
| `street_props.gd` | Parapluies, étals et bâches | oui |
| `../reglages/*.gd` | Valeurs par défaut et description des réglages pour l'atelier | données |
| `street_cast.gd` | Affiche au plus 14 habitants présents dans la rue proche | oui |
| `data/routines.json` | Quartiers, lieux, métiers, horaires, loisirs, coordonnées et vitesses | données |
| `data/activities.json` | Une fiche par activité : animation, pose, disponibilité, effet de la pluie et des coupures | données |
| `data/social.json` | Prénoms, répliques, incidents, réactions | données |
| `test_residents.gd` | 72 contrôles, inclus dans `scripts/verifier-ville.sh` | test |
| `test_rue.gd` | 43 contrôles sur la pluie, les patrouilles, les loisirs et les relations | test |
| `test_tarifs.gd` | 27 contrôles sur les prix, la négociation et les réglages | test |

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
| Météo | `sim.set_rain(0.0 à 1.0)`. Chacun réagit à sa limite, entre 0,30 et 0,55 : étals couverts, motos à l'abri. Déjà relié à `weather_state.rain`. |
| Électricité | `sim.set_power("akwa", false)`. Déjà relié aux conditions du secteur commerces. |
| Dialogue | `sim.approach(id, minute, protagoniste)` renvoie `issue`, `ton`, `replique`. Les issues sont celles de `pedestrians.gd`. |
| Incident | `residents.incident("vol", position, true, id_victime)` choisit les témoins, leurs réactions et les alertes. |
| Bonne action | Même appel avec `coup_de_main`, `objet_rendu` ou `secours`. |
| Réputation | `sim.reputation("akwa", jour, protagoniste)`, de -100 à 100. |
| Interface | `standing.etat(quartier, minute)` renvoie `reputation`, `population` et `police`, avec motif, façon d'en sortir et temps restant. |
| Démarche | `standing.quote(méthode, argent, quartier, minute)` avant d'afficher un choix, puis `resolve(...)`. **L'appelant débite `cout_fcfa` et avance l'horloge de `duree_min`.** |
| Changement de protagoniste | `residents.play_as(index, standings[index])`, déjà appelé par `switch_person()`. |
| Police, taxis, commerces | `standing.effects(quartier)` donne `patrouilles`, `controles`, `taxis`, `commerces`, `hausse_prix`. |
| Sauvegarde | `snapshot()` et `restore()` sur `sim` et sur chacun des trois `world.standings`. Un état invalide est refusé sans rien modifier. |

## Réputation, population, police

| Système | Ce qu'il mesure | Portée | Durée |
|---|---|---|---|
| Réputation, de -100 à 100 | Ce que des habitants précis ont vu ou entendu dire | par quartier | lente : un souvenir perd la moitié de sa force en 10 jours |
| Population, de 0 à 5 | Ce que la rue ressent maintenant | par quartier | courte : 20 min à 24 h de jeu par niveau |
| Police, de 0 à 5 | Ce qui a été signalé | toute la ville | 45 min à 7 jours de jeu par niveau |

**Interactions.** Une rue très agitée finit par appeler la police. Un quartier où la réputation atteint 10 laisse un sursis avant d'appeler, permet la médiation et raccourcit d'environ un tiers le retour au calme. Une recherche de niveau 3 ou plus rend tous les quartiers visités méfiants. Une réputation de -40 ou moins maintient la population au niveau 1. Une bonne action apaise la rue et améliore la réputation, sans effacer un dossier de police. Une démarche acceptée améliore les trois.

| Police | Nom | Calme avant de descendre d'un niveau | Démarches possibles |
|---|---|---|---|
| 1 | Vigilance | 45 min | excuses, dédommagement |
| 2 | Signalé | 3 h | dédommagement, médiation, se présenter |
| 3 | Recherché dans le quartier | 24 h | médiation, se présenter |
| 4 | Recherché en ville | 3 jours | se présenter, retour à 1 |
| 5 | Recherche générale | 7 jours | se présenter, retour à 2 |

Depuis le niveau 5, le seul fait d'éviter tout incident ramène à 0 en environ 11 jours de jeu, soit 11 heures réelles au réglage par défaut. Rien n'atteint la police sans appel, et l'appel met quelques minutes à partir. La gravité d'un fait fixe un plafond : une bousculade ne dépasse jamais le niveau 2. Sans argent, se présenter reste possible et prend deux fois plus de temps. Montants et durées sont fictifs.

## Pluie, patrouilles et relations dans la rue

**Pluie.** Chaque habitant a sa limite, entre 30 et 55 % de pluie. Ceux qui ont un parapluie (un sur quatre) continuent leur chemin. Les autres se pressent, ou rejoignent la façade et y attendent. Les vendeurs couvrent leur étal. La pluie doit baisser un peu avant que les gens ressortent, ce qui évite les allers-retours.

**Patrouilles** (`patrol.gd`). Le nombre d'agents vient de `standing.effects().patrouilles`, au plus 3 visibles.

| Situation | Effet |
|---|---|
| Pas de recherche, ou niveau 1 | Aucun agent dans la rue |
| Niveau 2 ou plus | Ronde de 18 min de jeu toutes les 40 min |
| Niveau 4 ou 5 | En plus, un contrôle fixe près du carrefour |
| Reconnu, vu 3 s dans l'angle de vue | Pendant une ronde et hors répit, le retour au calme est suspendu, jamais remis à zéro ; à partir du niveau 2, l'agent approche |
| Contrôle accepté, niveau 2 au plus | Descend d'un niveau |
| Contrôle accepté, niveau 3 ou plus | L'agent invite à se présenter au poste, puis laisse 60 min de répit |
| S'éloigner de plus de 8 m pendant un contrôle | Signalé comme « Fuite devant un contrôle », courte poursuite |

La nuit hors des lampadaires, la pluie, un mur ou le dos de l'agent empêchent d'être reconnu. Reconnu à chaque ronde, ou resté en vue du contrôle fixe, le joueur revient tout de même de 5 à 0. Aucun agent ne blesse le joueur. Ces règles sont fictives.

**Loisirs et relations.** Deux amis réunis se font face et parlent à tour de rôle. Deux proches qui se croisent s'arrêtent parfois. Le joueur entend l'échange à moins de 7 m. Couples, ruptures, amitiés et disputes deviennent des nouvelles (`sim.news(id, jour)`), qu'un habitant ami du joueur raconte (`sim.confidence(id, minute)`), avec ses rendez-vous du jour. Parler à quelqu'un laisse un léger bon souvenir, une fois par jour. Partager son loisir en laisse un plus fort. G salue toujours la personne la plus proche, passant, habitant ou agent, à moins de 2,2 m : celle que l'écran nomme.

`snapshot()` contient maintenant une clé facultative `nouvelles`. Un instantané antérieur, sans elle, reste accepté.

## Réglages sans code

`reglages/consequences.gd`, `tarifs.gd`, `patrouilles.gd` et `vie_rue.gd` exposent chacun `CLE`, `TITRE`, `defaults()` et `schema()`. L'atelier F2 peut construire ses champs à partir de `schema()` et enregistrer dans `configuration.data.modules[CLE]`. `world.configure_residents()` relit ces valeurs à chaque application. Les quatre pages existent dans F2.

## Une réputation par protagoniste

Maya, Idriss et Nadia (indices 0, 1, 2) ont chacun leurs souvenirs chez les habitants, leur réputation et leurs niveaux de population et de police. Une faute de l'un ne touche pas les autres. Les alertes et le retour au calme continuent pour ceux qu'on ne joue pas. Ce choix de coordination reste modifiable par le propriétaire. L'argument `protagoniste` vaut 0 s'il est omis : toujours le passer.

## Corps et animations

1. `street_cast.gd` choisit le modèle dans `modele_pour()` selon `corps`, `age`, `niveau`. Un mineur n'a jamais un modèle d'adulte : enfants et adolescents, filles et garçons, ont leurs propres modèles, à une taille réduite pour les plus jeunes.
2. Ajouter une animation : l'inscrire dans `GESTES` de `street_cast.gd`, qui relie une pose à une animation du modèle. `data/activities.json` et `data/social.json` donnent la liste des noms attendus.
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
| Pluie : 5 jours en janvier, 27 en juillet, 30 en août, 5 en décembre ; 3 605 mm par an | Fréquence de `set_rain` selon le mois | [Climats et voyages](https://www.climatsetvoyages.com/climat/cameroun/douala) |

Les distances partent du centre réel des quartiers (© contributeurs OpenStreetMap, ODbL, via Overture Maps), à vol d'oiseau multiplié par 1,3. Bonabéri passe par le pont. Les vitesses sont estimées. Les tarifs et leurs sources sont dans `TARIFS_ET_NEGOCIATION.md`.

## Suite conseillée

1. Remplacer trois animations (marche, vente, conversation) sur un modèle riggé, puis juger le rendu en jeu.
2. Brancher la sauvegarde de la scène.
3. Afficher les démarches dans le téléphone à partir de `etat()` et `quote()`.
4. Étendre `street_cast.gd` à un deuxième quartier, une fois la carte prête.
