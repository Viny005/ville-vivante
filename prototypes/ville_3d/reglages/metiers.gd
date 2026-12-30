extends RefCounted
## Qui exerce chaque métier, et combien travaillent dans la rue d'Akwa.
## "partiel" : proche d'un relevé national de l'INS, qui compte les femmes à la
## tête d'une petite activité informelle, pas toutes les travailleuses.
## "estimation" : réglage de jeu. Aucun chiffre propre à Douala n'a été trouvé.
## Aucun métier n'est fermé : personne n'est à 0 ni à 100 %. Source partielle : INS, EESI 3, tableau 2.4.
const CLE := "metiers"
const TITRE := "Métiers des habitants"

static func defaults() -> Dictionary:
    return {"metiers":[
        _metier("vendeuse_beignets", "Vente de beignets-haricots", .86, .10, "partiel"),
        _metier("bayam_sellam", "Bayam-sellam", .80, 0.0),
        _metier("mototaxi", "Moto-taxi", .02, .35, "partiel"),
        _metier("taxi", "Taxi", .02, 0.0, "partiel"),
        _metier("callbox", "Call-box et argent mobile", .65, .15),
        _metier("coiffeuse", "Coiffure", .80, .10),
        _metier("mecanicien", "Mécanique", .02, 0.0, "partiel"),
        _metier("docker", "Manutention au port", .04, 0.0),
        _metier("cadre", "Cadre d'entreprise", .35, 0.0),
        _metier("fonctionnaire", "Administration", .40, 0.0),
        _metier("enseignant", "Enseignement", .50, 0.0),
        _metier("infirmiere", "Soins de nuit", .70, 0.0),
        _metier("vigile", "Gardiennage de nuit", .05, 0.0),
        _metier("couturier", "Couture", .81, .10, "partiel"),
        _metier("commercant", "Boutique", .57, .10, "partiel"),
        _metier("serveuse", "Service au bar", .80, 0.0),
        _metier("poisson_braise", "Poisson braisé", .86, .15, "partiel"),
        _metier("pecheur", "Pêche", .05, 0.0),
        _metier("macon", "Maçonnerie", .03, .75, "partiel"),
        _metier("etudiant", "Études", .48, 0.0),
        _metier("parent_foyer", "Parent au foyer", .75, 0.0)
    ]}

static func _metier(id: String, title: String, women: float, akwa: float, status: String = "estimation") -> Dictionary:
    return {"id":id, "nom":title, "femmes":women, "akwa":akwa, "statut":status}

static func schema() -> Array:
    return [{"id":"metiers", "titre":"Métiers (appliqués au prochain lancement du jeu)", "type":"liste", "nom":"nom", "champs":[
        {"id":"nom", "titre":"Nom", "type":"texte", "max":60},
        {"id":"femmes", "titre":"Part de femmes (0,5 = 50 %)", "type":"nombre", "entier":false, "min":0.001, "max":0.999, "pas":0.001},
        {"id":"akwa", "titre":"Part estimée placée à Akwa, en plus de ceux qui y travaillent déjà", "type":"pourcent"},
        {"id":"statut", "titre":"Origine de la part de femmes", "type":"choix", "choix":{"partiel":"Relevé national partiel (INS)", "estimation":"Estimation à vérifier"}}]}]
