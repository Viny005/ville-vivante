extends RefCounted
## Prix, négociation et répliques de vente, en FCFA entiers.
## "source" : relevé publié et récent. "partiel" : relevé ancien, fait dans une
## autre ville, ou qui ne couvre qu'une partie de la valeur. "estimation" :
## réglage de jeu, sans relevé. Pour une réplique, "atteste" dit que la tournure
## principale est décrite dans une source ; "ecrit" qu'elle est écrite pour le jeu.
## Le détail et les liens sont dans docs/TARIFS_ET_NEGOCIATION.md.
const CLE := "tarifs"
const TITRE := "Prix et négociation"

static func defaults() -> Dictionary:
    return {
        "niveau_general":1.0, "nuit_debut":1320, "nuit_fin":300, "penurie":false, "penurie_facteur":2.0,
        "pluie_moto":.4, "pluie_taxi":.2, "pointe":.15, "quartier_aise":.15, "quartier_populaire":0.0,
        "marge_min":.10, "marge_max":.35, "remise_ami":.10, "surprix_mefiance":.15, "fin_de_journee":.15,
        "remise_max":.12, "politesse":.03,
        "transports":[
            {"id":"taxi_ramassage", "nom":"Taxi partagé (ramassage)", "base":350, "court":250, "court_km":2.5, "inclus_km":8.0, "par_km":50, "nuit":50, "plafond":0, "negociable":true, "statut":"partiel"},
            {"id":"taxi_depot", "nom":"Taxi seul (dépôt)", "base":1000, "court":0, "court_km":0.0, "inclus_km":1.0, "par_km":250, "nuit":500, "plafond":3000, "negociable":true, "statut":"partiel"},
            {"id":"moto", "nom":"Moto-taxi", "base":100, "court":0, "court_km":0.0, "inclus_km":1.0, "par_km":50, "nuit":50, "plafond":0, "negociable":true, "statut":"partiel"},
            {"id":"bus", "nom":"Bus urbain", "base":375, "court":0, "court_km":0.0, "inclus_km":100.0, "par_km":0, "nuit":0, "plafond":0, "negociable":false, "statut":"source"}
        ],
        "articles":[
            _item("beignet", "Beignet", "la pièce", 25, 50, false, "partiel"),
            _item("plat_rue", "Plat au tourne-dos", "l'assiette", 300, 500, false, "partiel"),
            _item("plat_restaurant", "Plat au restaurant local", "l'assiette", 1000, 3000, false, "source"),
            _item("poisson_braise", "Poisson braisé", "le plat", 2000, 5000, true, "source"),
            _item("biere_50", "Bière 50 cl au bar", "la bouteille", 600, 700, false, "partiel"),
            _item("biere_65", "Bière 65 cl au bar", "la bouteille", 700, 900, false, "partiel"),
            _item("tomate", "Tomates", "le kilo", 500, 800, true, "source"),
            _item("plantain", "Plantain", "le régime", 3000, 6000, true, "partiel"),
            _item("maquereau", "Maquereau", "le kilo", 2000, 2300, true, "source"),
            _item("riz", "Riz", "le kilo", 700, 800, false, "source"),
            _item("poulet", "Poulet", "le kilo", 2500, 3200, true, "source"),
            _item("huile", "Huile", "le litre", 1200, 1500, false, "source"),
            _item("oeuf", "Œuf", "la pièce", 100, 125, false, "partiel"),
            _item("tresses", "Tresses sans mèches", "la coiffure", 1500, 5000, true, "source"),
            _item("coupe_homme", "Coupe homme", "la coupe", 500, 2000, true, "source"),
            _item("crevaison", "Crevaison de moto", "la réparation", 300, 500, true, "partiel"),
            _item("couture", "Retouche", "la pièce", 200, 2000, true, "partiel")
        ],
        "adresses":[
            _line("client_ami", "asso"), _line("client_jeune", "mon frère"), _line("cliente_jeune", "ma sœur"), _line("client_aise", "patron")
        ],
        "repliques":[
            _reply("annonce", "{adresse}, {article}, c'est {prix}."),
            _reply("contre", "Ce n'est pas le prix, {adresse}. Tu veux me tuer ? Donne {prix}.", "atteste"),
            _reply("contre_2", "Ajoute un peu, {adresse}. {prix}, et on n'en parle plus.", "atteste"),
            _reply("dernier", "Dernier prix : {prix}. En dessous, je perds.", "atteste"),
            _reply("accepte", "D'accord, prends. {prix}. C'est parce que c'est toi."),
            _reply("vexe", "Toi aussi ! À ce prix-là, même le transport, ça ne paie pas.", "atteste"),
            _reply("depart", "Bon, va d'abord voir ailleurs. Tu vas revenir."),
            _reply("rappel", "Eh, {adresse} ! Reviens. Il faut parler. {prix}, on s'arrange.", "atteste"),
            _reply("fixe", "Ici, c'est prix fixe, {adresse}. {prix}."),
            _reply("refus_vente", "Je ne vends plus. Laisse mon étal tranquille."),
            _reply("moto", "On va où ? {article}, c'est {prix}."),
            _reply("moto_pluie", "Avec la pluie-là ? {article}, paie {prix}. Je t'amène ou tu laisses.", "atteste"),
            _reply("taxi_oui", "Coup de klaxon : le chauffeur accepte.", "atteste"),
            _reply("taxi_prix", "Le chauffeur secoue la tête : pas à ce prix."),
            _reply("taxi_route", "Le taxi accélère et repart : ce n'est pas sa route.", "atteste"),
            _reply("taxi_recherche", "Le chauffeur te reconnaît et accélère.")
        ]
    }

static func _item(id: String, title: String, unit: String, low: int, high: int, haggle: bool, status: String) -> Dictionary:
    return {"id":id, "nom":title, "unite":unit, "bas":low, "haut":high, "negociable":haggle, "statut":status}

static func _line(id: String, text: String) -> Dictionary:
    return {"id":id, "texte":text}

static func _reply(id: String, text: String, status: String = "ecrit") -> Dictionary:
    return {"id":id, "texte":text, "statut":status}

static func schema() -> Array:
    var status := {"id":"statut", "titre":"Origine du prix", "type":"choix", "choix":{"source":"Relevé publié", "partiel":"Relevé partiel, ancien ou d'une autre ville", "estimation":"Estimation à vérifier"}}
    var wording := {"id":"statut", "titre":"Origine de la tournure", "type":"choix", "choix":{"atteste":"Tournure attestée", "ecrit":"Écrite pour le jeu, à faire relire"}}
    return [
        _n("niveau_general", "Niveau général des prix (1 = aujourd'hui)", .1, 10, .05, false),
        {"id":"nuit_debut", "titre":"Début du tarif de nuit", "type":"heure"},
        {"id":"nuit_fin", "titre":"Fin du tarif de nuit", "type":"heure"},
        {"id":"penurie", "titre":"Pénurie de carburant en cours", "type":"bool"},
        _n("penurie_facteur", "Multiplicateur des transports en pénurie (relevé)", 1, 5, .1, false),
        _p("pluie_moto", "Hausse des motos sous forte pluie (relevé)"), _p("pluie_taxi", "Hausse des taxis sous forte pluie (estimation)"),
        _p("pointe", "Hausse aux heures de pointe (estimation)"), _p("quartier_aise", "Hausse dans un quartier aisé (estimation)"),
        _p("quartier_populaire", "Hausse dans un quartier populaire (estimation)"),
        _p("marge_min", "Marge de départ, vendeur accommodant (estimation)"), _p("marge_max", "Marge de départ, vendeur dur (estimation)"),
        _p("remise_ami", "Geste pour un client apprécié (estimation)"), _p("surprix_mefiance", "Surprix pour un client mal vu (estimation)"),
        _p("fin_de_journee", "Baisse en fin de marché (estimation)"), _p("remise_max", "Effort maximal sous le prix juste (estimation)"),
        _p("politesse", "Geste pour un client qui salue d'abord (estimation)"),
        {"id":"transports", "titre":"Transports", "type":"liste", "nom":"nom", "champs":[
            _t("nom", "Nom", 60), _n("base", "Prix de base (FCFA)", 0, 100000, 25), _n("court", "Prix d'un trajet court, 0 si aucun (FCFA)", 0, 100000, 25), _n("court_km", "Longueur d'un trajet court (km)", 0, 50, .5, false),
            _n("inclus_km", "Distance comprise (km)", 0, 100, .5, false),
            _n("par_km", "Prix par km en plus (FCFA)", 0, 5000, 5), _n("nuit", "Supplément de nuit (FCFA)", 0, 20000, 25),
            _n("plafond", "Plafond officiel de jour, 0 si aucun (FCFA)", 0, 100000, 50), {"id":"negociable", "titre":"Négociable", "type":"bool"}, status]},
        {"id":"articles", "titre":"Articles et services", "type":"liste", "nom":"nom", "champs":[
            _t("nom", "Nom", 60), _t("unite", "Unité", 40), _n("bas", "Prix bas (FCFA)", 0, 10000000, 25), _n("haut", "Prix haut (FCFA)", 0, 10000000, 25),
            {"id":"negociable", "titre":"Négociable", "type":"bool"}, status]},
        {"id":"adresses", "titre":"Façons de s'adresser au client", "type":"liste", "nom":"id", "champs":[_t("texte", "Terme", 40)]},
        {"id":"repliques", "titre":"Répliques de vente ({adresse}, {article}, {prix})", "type":"liste", "nom":"id", "champs":[_t("texte", "Réplique", 200), wording]}
    ]

static func _n(id: String, title: String, low: float, high: float, step: float = 1.0, whole: bool = true) -> Dictionary:
    return {"id":id, "titre":title, "type":"nombre", "min":low, "max":high, "pas":step, "entier":whole}

static func _p(id: String, title: String) -> Dictionary:
    return {"id":id, "titre":title, "type":"pourcent"}

static func _t(id: String, title: String, size: int) -> Dictionary:
    return {"id":id, "titre":title, "type":"texte", "max":size}
