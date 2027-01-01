extends RefCounted
## Horaires, affluence, coupures et état des routes par secteur. Valeurs de jeu, pas des
## statistiques de Douala.
const CLE := "secteurs"
const Routes = preload("res://reglages/routes.gd")
const TITRE := "Horaires, affluence, coupures et routes"
const NOMS := {"bureaux":"Bureaux","commerces":"Commerces","cour":"Habitat"}

static func defaults() -> Dictionary:
    return {"pointe_matin_debut":420,"pointe_matin_fin":540,"pointe_soir_debut":990,"pointe_soir_fin":1140,"nuit":.3,
        "secteurs":[
        {"id":"bureaux","nom":"Bureaux","ouverture":420,"fermeture":1140,"calme":.30,"pointe":.92},
        {"id":"commerces","nom":"Commerces","ouverture":480,"fermeture":1200,"calme":.52,"pointe":.82},
        {"id":"cour","nom":"Habitat","ouverture":360,"fermeture":1260,"calme":.22,"pointe":.62}],
        "coupures":[
        {"id":"delestage_midi","titre":"Délestage de midi","secteur":"commerces","genre":"power","jour":0,"debut":720,"duree":35,"chaque_semaine":false},
        {"id":"eau_habitat","titre":"Coupure d'eau","secteur":"cour","genre":"water","jour":0,"debut":780,"duree":90,"chaque_semaine":false}],
        "routes":Routes.defaults()}

static func schema() -> Array:
    return [
        {"id":"pointe_matin_debut","titre":"Pointe du matin, début","type":"heure"},
        {"id":"pointe_matin_fin","titre":"Pointe du matin, fin","type":"heure"},
        {"id":"pointe_soir_debut","titre":"Pointe du soir, début","type":"heure"},
        {"id":"pointe_soir_fin","titre":"Pointe du soir, fin","type":"heure"},
        {"id":"nuit","titre":"Affluence restante la nuit","type":"pourcent","aide":"De 22:00 à 06:00"},
        {"id":"secteurs","titre":"Secteurs","type":"liste","nom":"nom","champs":[
            {"id":"nom","titre":"Nom affiché","type":"texte","max":40},
            {"id":"ouverture","titre":"Ouverture","type":"heure"},
            {"id":"fermeture","titre":"Fermeture","type":"heure"},
            {"id":"calme","titre":"Affluence en temps calme","type":"pourcent"},
            {"id":"pointe","titre":"Affluence à l'heure de pointe","type":"pourcent"}]},
        {"id":"coupures","titre":"Coupures et travaux programmés","type":"liste","nom":"titre","ajout":true,"max_lignes":30,"champs":[
            {"id":"titre","titre":"Nom","type":"texte","max":60,"defaut":"Nouvelle coupure"},
            {"id":"secteur","titre":"Secteur","type":"choix","choix":NOMS},
            {"id":"genre","titre":"Nature","type":"choix","choix":{"power":"Électricité","water":"Eau","road":"Route gênée"}},
            {"id":"jour","titre":"Jour depuis le début","type":"nombre","min":0,"max":365,"pas":1,"aide":"0 = premier lundi"},
            {"id":"debut","titre":"Heure","type":"heure","defaut":720},
            {"id":"duree","titre":"Durée (minutes du jeu)","type":"nombre","min":1,"max":2880,"pas":5,"defaut":60},
            {"id":"chaque_semaine","titre":"Revient chaque semaine","type":"bool"}]},
        {"id":"routes","titre":Routes.TITRE,"type":"liste","nom":"nom","champs":Routes.champs()}
    ]

static func coherence(v: Dictionary) -> String:
    for s in v.get("secteurs",[]):
        if s.has("ouverture") and s.has("fermeture") and int(s.ouverture)>=int(s.fermeture):
            return "%s : l'ouverture doit précéder la fermeture." % str(s.get("nom",s.id))
    return ""
