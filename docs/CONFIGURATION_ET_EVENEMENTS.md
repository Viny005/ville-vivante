# Ville Vivante — rencontres spontanées et atelier de configuration

25 décembre 2026 · VV-04, VV-05, VV-06, VV-08, VV-09, VV-11, VV-12, VV-14.

## Règle de conception confirmée par le propriétaire

Les noms des protagonistes sont provisoires jusqu'à réception des noms fournis par le propriétaire. Aucun nom réel n'est requis. Les affectations des rôles et les modèles sont indépendants du nom visible.

**Principe transversal pour les projets :** rendre les données et réglages fonctionnels modifiables depuis une interface dédiée, sans édition du code source ni reconfiguration manuelle de la base. Pour Ville Vivante, distinguer la partie en cours, les préférences et la configuration du monde. Employer des identifiants stables, des valeurs par défaut, des validations, des migrations de format, un aperçu avant application et une sauvegarde réversible. L'édition ne doit jamais exécuter de code arbitraire, exposer des secrets ou désactiver les contrôles de sécurité. Les changements structurels du moteur demandent toujours du développement et des tests ; la règle implique un éditeur progressivement étendu, pas l'affirmation que le moteur entier est déjà éditable.

## Ce qui existe dans le prototype

- **F2** ouvre l'atelier depuis le jeu ; **Échap** ou « Fermer sans appliquer » le ferme. L'horloge et les mouvements sont suspendus pendant cette édition volontaire, pas lors d'une rencontre spontanée.
- On peut modifier les 3 noms provisoires Maya, Idriss et Nadia, selon des slots stables ; une modification ne reconstruit pas un personnage, ne change pas sa mission ni sa position. Le modèle morphologique provisoire reste indépendant du nom affiché.
- Durée réelle d'une journée, intervalle des tirages, repos global et repos par passant sont réglables.
- Pour chaque rencontre existante : activer/désactiver, lieu, horaires, jours, délais, probabilité, unicité, contexte de luminosité nocturne, ouverture du secteur, texte d'interpellation et réponses. Les identifiants restent inchangés. Les heures de début et fin sont saisies en HH:MM, les jours de 0 (lundi fictif) à 6 (dimanche), les durées en minutes virtuelles. Une plage dont le début est égal à la fin couvre toute la journée.
- « Enregistrer » valide l'ensemble, écrit un profil local distinct des sauvegardes de progression, puis applique la nouvelle configuration. Le fichier `user://ville_vivante_config.json` est relu au démarrage ; profil incorrect => conserver les réglages valides/defaults et afficher l'erreur dans l'atelier. Le fichier temporaire est remplacé seulement après écriture complète, avec un seul processus écrivain. « Rétablir les réglages par défaut » prépare un brouillon ; il faut encore enregistrer.
- La modification de la durée d'une journée conserve la minute absolue. Les paramètres modifiés s'appliquent aux futurs tirages ; aucune récompense n'est créée et les rencontres uniques gardent leur historique pendant la session.

## Rencontres déjà disponibles

Le système utilise les marcheurs réellement présents sur la rue expérimentale ; aucun PNJ n'est téléporté ou créé en face du joueur. Un passant disponible interpelle le protagoniste à proximité, se tourne vers lui et s'arrête temporairement. **H** répond, **N** décline ; s'éloigner, changer de protagoniste ou laisser expirer la fenêtre revient à ignorer. La campagne et la locomotion restent libres.

| Identifiant | Contexte par défaut | Fréquence minimale |
|---|---|---|
| bureau_direction | Bureaux, de 07:00 à 18:40 | 1 jour virtuel |
| service_jour | Commerces ouverts, de 08:00 à 18:00 | 1 jour |
| salut_soir | Habitat, de 17:00 à 23:00 | 2 jours |
| retour_nuit | Commerces, de 20:00 à 02:00 | 1 jour |
| rue_sombre | Habitat sombre, de 20:00 à 05:30 | 3 jours |
| livraison_weekend | Commerces, samedi/dimanche, de 08:00 à 12:00 | 7 jours |
| dernier_jour | Habitat, de 09:00 à 18:00 | Une fois, même si ignorée |

Par défaut : un tirage au maximum toutes les 15 minutes virtuelles, 120 minutes de repos global et 720 minutes entre les interpellations d'un même passant ; une offre expire après 5 minutes virtuelles (12,5 secondes réelles au rythme initial). Un contexte favorable donne une **possibilité**, jamais une promesse d'apparition. Aucun rattrapage des tirages manqués. Les fréquences et dialogues sont des choix fictifs, pas des statistiques de Douala.

Le premier éclairage jour/nuit atténue le soleil et le ciel. Les lampadaires existants s'allument la nuit et s'éteignent lors d'une coupure dans leur secteur. Un seuil de distance au lampadaire actif détermine la zone sombre du jeu ; ce n'est pas une simulation photométrique.

## Prochaines extensions

Les dialogues sont des interactions brèves, pas encore des missions multi-étapes ni des commandes de services. Prévoir des événements avec conséquences, personnages sources identifiés de façon stable, invitations différées par téléphone, métiers et services effectivement disponibles, marché, sport, pluie, embouteillage, incident, musique et loisirs du soir, événements uniques scénarisés et calendrier génératif. Étendre l'éditeur aux ajouts/suppressions de définitions, secteurs, positions, horaires, PNJ, missions, économie, commerces, objets, paramètres de véhicules, météo, son et accessibilité. Préparer des permissions et des sauvegardes séparées pour modification de scénarios, tout en laissant les secrets et la sécurité hors de l'éditeur. Le journal de veille privé du 25 décembre (DLA-007, 010–012 : invitations, sport, événements et affluence) fournit des pistes futures, et non des scènes protégées à répliquer.

La méthode d'instantané de l'historique testé des rencontres permet de conserver l'unicité après restauration JSON ; elle n'est pas encore branchée à la sauvegarde complète de la partie. Les identifiants de passants du petit prototype utilisent encore leurs noms internes actuels ; la ville élargie utilisera des IDs stables. Aucun service réel, tarif, lieu non vérifié ou modèle photoréaliste n'est revendiqué ; aucune capture de l'atelier ou qualité FPS sur machine réelle n'a encore été validée.

## Vérification locale

`bash scripts/verifier-ville.sh`, Godot 4.8 headless : 47 tests Python, 17 JavaScript et 186 contrôles Godot, soit **250 contrôles réussis, aucun échec**. Parmi eux : 45 contrôles de rencontres/éclairage (conditions, jours, cooldowns, unicité, départ libre, interaction réelle, horloge visible et état JSON) et 23 de configuration (validation, noms Unicode, rechargement du fichier, remplacement, modification des réglages dans la scène et conservation du personnage, de la mission et de l'heure). Les tests n'écrivent pas dans le profil réel du joueur. Le rendu visuel interactif de l'atelier et les performances de nuit restent à vérifier.

Extension : les paramètres de la météo sont maintenant modifiables depuis l'atelier F2. Le profil de configuration a migré à la version 2 ; voir [la documentation météo](METEO_ET_ECLAIRAGE.md).

## Atelier étendu : modules de réglages (version 3)

L'atelier F2 construit maintenant ses pages à partir de fichiers de données, `prototypes/ville_3d/reglages/*.gd`. Ajouter un domaine ne demande plus de code d'affichage.

| Page | Ce qui se modifie | Effet |
|---|---|---|
| Déplacement et caméra | marche, course, distance et champ de la caméra, souris | immédiat |
| Passants et conversations | nom, réponse, tenue, teint, phrases entendues, allure | immédiat, sans recréer la personne |
| Mission « Je suis devant » | titre, contact, textes, lieux, distance, récompense | immédiat, avancement gardé |
| Horaires, affluence, coupures et routes | heures de pointe, ouverture, affluence, coupures à ajouter ou supprimer, hebdomadaires ou non, état de la chaussée et des caniveaux par secteur | immédiat |
| Véhicules et circulation | flotte de 1 à 10 véhicules, plaque, peinture, taxi, sens, vitesse, reprise, freinage, solidité | flotte refaite seulement si sa composition change |
| Prix et négociation | voir [TARIFS_ET_NEGOCIATION.md](TARIFS_ET_NEGOCIATION.md) | prochain prix demandé |
| Réputation, population et police | voir [HABITANTS.md](HABITANTS.md) | immédiat |
| Affichage en jeu | mini-carte, lieu affiché, alertes visibles | immédiat |
| Graphismes | voir [RENDU_REALISTE.md](RENDU_REALISTE.md) | immédiat |
| Rue et enseignes | bâtiments détaillés, usure des façades, texte des enseignes | immédiat, sauf bâtiments détaillés : au prochain lancement |
| Modèles détaillés | voir [PERSONNAGES_ET_VEHICULES.md](PERSONNAGES_ET_VEHICULES.md) | immédiat |

**Ajouter un domaine.** Créer `reglages/<domaine>.gd` avec `CLE`, `TITRE`, `defaults()` et `schema()`, puis inscrire son nom dans `DOMAINES` de `registre.gd`. Les types de champs sont décrits en tête de `schema.gd`. Une fonction facultative `coherence(valeurs)` vérifie, sur les valeurs déjà normalisées, ce qu'un champ seul ne dit pas, par exemple deux plaques identiques. Si aucune place n'est libre dans la rue, un véhicule de la nouvelle flotte attend hors de la rue puis entre à son extrémité. Le système lit ensuite `configuration.data.modules[CLE]` dans `world.apply_modules()`.

**Garanties testées** (`test_atelier.gd`). Un profil version 1 ou 2 est repris sans perte. Une valeur refusée ne change rien, ouvre la page fautive et nomme le réglage. Ouvrir l'atelier sans rien toucher ne modifie aucune valeur. Les identifiants restent stables. « Rétablir cette page » ne touche pas aux saisies des autres pages. `profils_anciens/` contient deux vrais profils version 2, utilisés par ces tests.

**Pas encore modifiable** : le nombre de rencontres spontanées, les réponses de « Je suis devant » (son ordre d'étapes est écrit dans `mission.gd`), la forme des véhicules, les corps et les animations, les touches du clavier.

## Créer des missions, des passants et des objets

| Page | Ce que l'on crée | Limite |
|---|---|---|
| Passants et conversations | personnes (nom, apparence, bassine, trottoir, trajet, réponse) et conversations à deux (attitude, lieu, phrases) | 24 personnes, 8 conversations |
| Missions créées | appel, conditions, étapes, réponses, objets reçus ou remis, récompense | 24 missions, 10 étapes, 3 réponses par étape |
| Sac et objets | objets portés ou posés dans la rue, poids, limites du sac | 40 objets, 11 par sac |
| Relations avec les gens | ce qui rapproche, seuils, oubli | |
| Manette | bouton de chaque action, zone neutre, caméra, vibrations | |

**Une mission**, dans l'ordre : l'appel sonne si le protagoniste est libre, au bon jour et à la bonne heure, une fois la mission indiquée dans « Seulement après » terminée. Chaque étape demande d'aller quelque part ou de parler à un passant, où qu'il soit dans la rue. Elle peut donner un objet ou en exiger un. Sans réponse à choisir, elle continue selon « Ensuite » ; avec des réponses, chacune dit où elle mène. Revenir à une étape précédente est permis, mais l'atelier refuse une étape d'où rien ne mène à la fin. Le supplément d'une réponse et les objets d'une étape ne comptent qu'une fois. Un appel reporté sonne à nouveau trois heures de jeu plus tard, ou se rappelle depuis le carnet. Un appel réservé à un protagoniste ou hors de ses heures ne peut pas être décroché.

**Champ `reference`** (nouveau dans `schema.gd`) : il désigne une ligne d'une autre liste par son identifiant. Renommer un passant ne casse donc aucune mission. Supprimer un passant ou un objet encore utilisé est refusé ; l'atelier ouvre l'étape concernée.

**Modifier une partie en cours.** Une mission commencée garde son avancement. Une étape supprimée est sautée. L'argent gagné reste acquis si la mission disparaît.

## Points de branchement

Rien ici n'écrit de sauvegarde et aucun portefeuille n'est créé.

| Besoin | Où se brancher |
|---|---|
| Portefeuille, transactions | signal `argent(protagoniste, montant, motif)` de `monde_interface.gd`, puis remplacer `poche()` |
| Achat d'un objet | `inventaire.recevoir(protagoniste, id)` après paiement ; `peut_prendre()` dit s'il reste de la place |
| Sauvegarde | `snapshot()` et `restore()` de `missions`, `inventaire` et `relations`. Passent par JSON, refusent un état illisible, ignorent ce qui n'existe plus dans l'atelier |

Appeler `restore()` après `apply_modules()`, puis choisir la mission du téléphone avec `missions.choisir()` et marquer les missions déjà terminées dans `_finies` : sinon leur récompense serait annoncée une seconde fois au portefeuille.
