# Vie urbaine, activités et incidents

Orientation donnée par Merveil le 25 décembre. La conception doit se rapprocher des interactions ordinaires d'une ville réelle : observer les vidéos de Douala, extraire des situations, créer des systèmes 3D originaux et vérifiables. Les scènes sensibles, personnes et commerces du jeu sont fictifs. L'objectif est une seule livraison complète.

## Systèmes et critères d'acceptation

| Domaine | Comportement attendu | Test |
|---|---|---|
| Passants (VV-04/06) | Se promener, rejoindre un lieu, attendre, saluer, discuter, partir. Le joueur peut être invité, accepté, ignoré ou refusé selon la disponibilité, les relations et le contexte, sans préjugé lié à l'identité. Le refus reste possible et une discussion ne fige pas le monde. | Rejoindre/passer/partir ; tester les quatre réactions et une reprise ; comparer deux secteurs et heures. |
| Mobilité (VV-03/04) | Voitures, bus, deux-roues et taxis ; trajets, feux, priorité, embouteillages localisés, horaires, arrêts et itinéraires de rechange. Bagagistes et porteurs fictifs avec tâches et interactions. | Trafic fluide hors pointe, file qui se forme puis se résorbe, trajet payé selon annonce et interruption possible. |
| Services urbains (VV-05/09) | Réseau de lumière, eau et électricité par secteur. Interruptions occasionnelles, reprise, commerce avec alternative (groupe de secours, réserve, report). Aucun obstacle permanent à une mission essentielle. | Coupure locale, activité concernée changée, voisin non affecté, rétablissement, replanification. |
| Loisirs (VV-06/08/09) | Snacks, bars, cafés, restaurants, piscines, clubs sportifs, fitness, détente, événements, promenades. Horaires, prix fictifs, relations et choix libres. | Participer, quitter, proposer un rendez-vous, reprendre ; vérifier prix et disponibilité selon l'heure. |
| Vie nocturne et relations (VV-06/08/09) | Lieux fictifs de rencontre et divertissement pour adultes, relations consenties, invitations/liberté de refus, rencontres sans contenu explicite obligatoire. Aucun repérage de personnes privées, ni localisation de services sexuels réels. | Invitation acceptée/refusée, sortie volontaire, retour à la vie libre ; pas de pression ni de conséquence sur la progression principale. |
| Incidents et sécurité (VV-04/08/14) | Altercations verbales, objet perdu, vol fictif ou intimidation de façon non graphique et contextualisée. Le joueur choisit de partir, demander de l'aide, signaler ou assister. Police et autres services réagissent selon un état de jeu, sans stigmatiser un secteur réel. Armes éventuelles et points d'accès entièrement fictionnels, sans véritables circuits, modes d'acquisition ou instructions. | Alerte, choix non violent toujours disponible, réaction et fin de l'incident, retour au calme. |
| Secours et institutions (VV-04/06) | Hôpitaux, ambulances, pompiers, policiers et militaires dans rôles publics fictifs cohérents et respectueux ; simulation des déplacements et interventions. | Appel, arrivée plausible, accès dégagé, fin ; vérifier itinéraire alternatif. |
| Animaux (VV-04) | Animaux domestiques et oiseaux présents selon le lieu et l'heure ; évitement des personnes et véhicules, déplacement naturel, aucune interaction forcée. | Apparition stable, évitement, comportement différencié jour/nuit. |

## Propositions de missions secondaires originales

- **On se retrouve où ?** Un groupe invite le joueur à rejoindre un snack. Un proche hésite sur le lieu, un autre arrive plus tard. Le joueur peut participer, reporter ou poursuivre son trajet.
- **Un autre itinéraire.** Un taxi annonce un trajet et son prix. Un embouteillage fictif apparaît. Le joueur choisit d'attendre, de marcher ou d'utiliser un trajet alternatif.
- **Pas de courant.** Un petit atelier fictif ne peut plus servir ses clients pendant une interruption. Le joueur peut aider à replanifier, attendre le rétablissement ou orienter une cliente vers un autre lieu.
- **La réserve d'eau.** Un centre sportif reportera une activité à cause d'une coupure temporaire. Le joueur propose un autre créneau ou une autre activité.
- **Un samedi en mouvement.** Rendez-vous dans un lieu de fitness ou à une piscine fictifs. Les personnages qui y vont ont des disponibilités différentes. Le joueur choisit de s'entraîner, discuter ou partir.
- **Le téléphone égaré.** Aider un passant inquiet à retrouver ses affaires, choisir entre rechercher un objet perdu dans un lieu public ou signaler la situation. Aucune instruction de vol ni localisation de véritables incidents.
- **Un passage à libérer.** Une ambulance fictive doit traverser une rue encombrée. Les agents de circulation et conducteurs réagissent ; le joueur peut s'écarter et proposer son aide sans risque imposé.

## État de réalisation

Le prototype d'Akwa possède déjà dix passants fictifs, des marcheurs et deux groupes de conversation. Les réactions de proximité sont testées : salutation, invitation à rejoindre, refus ou absence de réponse. Le joueur conserve ses commandes. Les conditions urbaines ont un modèle exécutable de demande de trafic et d'événements locaux, avec services et alternatives. L'interface affiche les coupures de test à l'heure prévue. La circulation motorisée de l’îlot fonctionne désormais au niveau expérimental (six véhicules, file, arrêt piéton, ralentissement selon événement). Les trajets taxi, feux et intersections, les véritables activités jouables, les bâtiments et les missions secondaires ci-dessus restent à programmer. Les situations ne constituent pas une carte réelle d'incidents.

## Élargissement demandé : école, travail, culture et institutions

| Domaine | Possibilités à programmer et tester |
|---|---|
| Éducation | Campus et écoles fictifs, élèves sous représentation respectueuse et non identifiable, étudiants adultes, enseignants, cours et pauses, associations, bibliothèque, fournitures, projets collectifs, déplacements. Tester les horaires, le report d'un projet et le passage libre hors activité. |
| Travail et développement | Ateliers, bureaux, commerces, travaux et livraisons, personnels aux horaires variables, accès temporaires et détours. Tester l'évolution d'un chantier, la logistique et les alternatives. |
| Vie civique | Réunions de quartier fictives, démarches administratives, débats non partisans, annonces publiques et entraide. Aucune reproduction d'allégation contre une personne réelle. Tester un événement optionnel et son effet local. |
| Culture et famille | Expositions, événements, danse, sport associatif, repas, visites, célébrations et rythmes familiaux. Programmer les invitations reportables et l'évolution selon jour et heure. Les médias musicaux nécessitent une création originale autorisée ou une licence. |

Les nouvelles activités complètent la carte et les formes de vie libre, sans imposer une succession d'écrans de questions au joueur. Les écoles et services publics permettent aussi de varier les silhouettes, horaires, destinations, types de bâtiments et ambiance de rue.
