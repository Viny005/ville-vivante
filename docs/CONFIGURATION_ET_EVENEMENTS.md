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

**Pas encore modifiable** : l'ordre des étapes d'une mission, la création d'une mission ou d'un passant, le catalogue des rencontres (leur nombre), les trajets, la forme des véhicules, les corps et les animations. Les choix du menu Réglages (accessibilité) ne sont pas encore enregistrés entre deux parties.
