extends RefCounted
## Réglages des trois systèmes : réputation, population, police.
## JSON pur, affiché et validé par l'atelier F2. Règles fictives de jeu.
const CLE := "consequences"
const TITRE := "Réputation, population et police"

static func defaults() -> Dictionary:
    return {
        "oubli_jours":10, "mediation_reputation":10, "calme_bonne_reputation":.7,
        "alerte_delai":6, "alerte_sursis":12, "foule_seuil":3, "foule_delai":15,
        "reparation_souvenir":6,
        "police":[
            _police("police_0", "Aucune recherche", "Personne ne te cherche.", 0, 0, false, true),
            _police("police_1", "Vigilance", "Un agent te suit du regard.", 45, 0, false, true),
            _police("police_2", "Signalé", "Une patrouille pose des questions sur toi.", 180, 1, false, true),
            _police("police_3", "Recherché dans le quartier", "On montre ta description aux carrefours du quartier.", 1440, 2, false, true),
            _police("police_4", "Recherché en ville", "Contrôles aux grands carrefours, les taxis refusent la course.", 4320, 3, true, false),
            _police("police_5", "Recherche générale", "Ta photo circule dans toute la ville.", 10080, 5, true, false)
        ],
        "population":[
            _mood("population_0", "Indifférente", "Chacun vaque à ses occupations.", 0, 0.0, true),
            _mood("population_1", "Attentive", "On te regarde, on commente à voix basse.", 20, 0.0, true),
            _mood("population_2", "Méfiante", "Les saluts deviennent froids, on range la marchandise.", 60, .05, true),
            _mood("population_3", "Tendue", "Un attroupement se forme, quelqu'un sort son téléphone.", 120, .10, true),
            _mood("population_4", "Hostile", "Des rideaux se baissent à ton passage.", 360, .15, false),
            _mood("population_5", "Quartier fermé", "Plus personne ne veut te parler ici.", 1440, .15, false)
        ],
        "demarches":[
            _way("excuses_1", "excuses", 1, 0, 2, 0),
            _way("dedommagement_1", "dedommagement", 1, 2000, 10, 0),
            _way("dedommagement_2", "dedommagement", 2, 10000, 20, 0),
            _way("mediation_2", "mediation", 2, 0, 240, 0),
            _way("mediation_3", "mediation", 3, 0, 240, 1),
            _way("se_presenter_2", "se_presenter", 2, 5000, 120, 0),
            _way("se_presenter_3", "se_presenter", 3, 25000, 360, 0),
            _way("se_presenter_4", "se_presenter", 4, 75000, 1440, 1),
            _way("se_presenter_5", "se_presenter", 5, 150000, 4320, 2)
        ],
        "incidents":[
            _incident("bousculade", "Bousculade", 1, 1, -4),
            _incident("dispute", "Dispute bruyante", 1, 2, -6),
            _incident("degradation", "Dégradation", 2, 2, -12),
            _incident("vol", "Vol", 2, 4, -18),
            _incident("accident_fuite", "Accident avec fuite", 3, 4, -28),
            _incident("agression", "Agression", 3, 4, -30),
            _incident("menace_armee", "Menace armée", 4, 3, -40),
            _incident("fuite_controle", "Fuite devant un contrôle", 2, 1, -3),
            _incident("accident", "Accident", 0, 0, 0),
            _incident("malaise", "Malaise", 0, 0, 0),
            _incident("conversation", "Conversation", 0, 0, 2),
            _incident("moment_partage", "Moment partagé", 0, 0, 5),
            _incident("coup_de_main", "Coup de main", 0, 0, 8),
            _incident("objet_rendu", "Objet rendu", 0, 0, 14),
            _incident("secours", "Secours porté", 0, 0, 22),
            _incident("reparation", "Réparation", 0, 0, 6)
        ]
    }

static func _police(id: String, title: String, street: String, calm: int, patrols: int, checks: bool, taxis: bool) -> Dictionary:
    return {"id":id, "nom":title, "rue":street, "calme_min":calm, "patrouilles":patrols, "controles":checks, "taxis":taxis}

static func _mood(id: String, title: String, street: String, calm: int, markup: float, shops: bool) -> Dictionary:
    return {"id":id, "nom":title, "rue":street, "calme_min":calm, "hausse_prix":markup, "commerces":shops}

static func _way(id: String, method: String, level: int, cost: int, time: int, left: int) -> Dictionary:
    return {"id":id, "methode":method, "niveau":level, "cout_fcfa":cost, "duree_min":time, "reste":left}

static func _incident(id: String, title: String, gravity: int, stir: int, weight: int) -> Dictionary:
    return {"id":id, "nom":title, "gravite":gravity, "agitation":stir, "memoire":weight}

static func schema() -> Array:
    return [
        _n("oubli_jours", "Un souvenir perd la moitié de sa force en (jours)", 1, 120),
        _n("mediation_reputation", "Réputation requise pour une médiation", -100, 100),
        {"id":"calme_bonne_reputation", "titre":"Temps de calme restant avec une bonne réputation", "type":"pourcent"},
        _n("alerte_delai", "Délai avant l'appel d'un témoin (minutes de jeu)", 0, 240),
        _n("alerte_sursis", "Sursis si le quartier t'apprécie (minutes de jeu)", 0, 240),
        _n("foule_seuil", "Niveau de population qui déclenche un appel", 1, 5),
        _n("foule_delai", "Délai avant l'appel de la foule (minutes de jeu)", 0, 240),
        _n("reparation_souvenir", "Points regagnés après une démarche", 0, 50),
        {"id":"police", "titre":"Recherches policières, de 0 à 5", "type":"liste", "nom":"nom", "champs":[
            _t("nom", "Nom", 60), _t("rue", "Ce que le joueur voit", 200), _n("calme_min", "Calme avant de redescendre (minutes de jeu)", 0, 100000),
            _n("patrouilles", "Patrouilles", 0, 20), {"id":"controles", "titre":"Contrôles aux carrefours", "type":"bool"},
            {"id":"taxis", "titre":"Les taxis acceptent la course", "type":"bool"}]},
        {"id":"population", "titre":"Réactions de la population, de 0 à 5", "type":"liste", "nom":"nom", "champs":[
            _t("nom", "Nom", 60), _t("rue", "Ce que le joueur voit", 200), _n("calme_min", "Calme avant de redescendre (minutes de jeu)", 0, 100000),
            {"id":"hausse_prix", "titre":"Hausse des prix demandés", "type":"pourcent"}, {"id":"commerces", "titre":"Les commerces servent le joueur", "type":"bool"}]},
        {"id":"demarches", "titre":"Démarches pour revenir à la normale", "type":"liste", "nom":"id", "champs":[
            {"id":"methode", "titre":"Démarche", "type":"choix", "choix":{"excuses":"S'excuser", "dedommagement":"Dédommager", "mediation":"Médiation d'un aîné", "se_presenter":"Se présenter au poste"}},
            _n("niveau", "Niveau de recherche concerné", 1, 5), _n("cout_fcfa", "Coût (FCFA)", 0, 10000000),
            _n("duree_min", "Durée (minutes de jeu)", 0, 100000), _n("reste", "Niveau après la démarche", 0, 4)]},
        {"id":"incidents", "titre":"Incidents et bonnes actions", "type":"liste", "nom":"nom", "champs":[
            _t("nom", "Nom", 60), _n("gravite", "Gravité pour la police", 0, 4), _n("agitation", "Effet sur la population", 0, 5),
            _n("memoire", "Effet sur la réputation", -100, 100)]}
    ]

static func _n(id: String, title: String, low: float, high: float) -> Dictionary:
    return {"id":id, "titre":title, "type":"nombre", "min":low, "max":high, "pas":1, "entier":true}

static func _t(id: String, title: String, size: int) -> Dictionary:
    return {"id":id, "titre":title, "type":"texte", "max":size}
