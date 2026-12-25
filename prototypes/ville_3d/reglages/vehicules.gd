extends RefCounted
const Visuels = preload("res://reglages_visuels.gd")
## Circulation de la rue d'essai et caractéristiques de chaque véhicule.
const CLE := "vehicules"
const TITRE := "Véhicules et circulation"

static func _v(n: int, couleur: String, taxi: bool, sens: String) -> Dictionary:
    return {"id":"vehicule_%d" % n,"plaque":"VV %04d" % n,"couleur":couleur,"taxi":taxi,"sens":sens,"vitesse":30.6,"reprise":2.2,"freinage":5.0,"solidite":100}

static func defaults() -> Dictionary:
    return {"distance_securite":2.0,"facteur_pointe":.72,"facteur_travaux":.48,"flotte":[
        _v(1,"#d6b43b",true,"nord"),_v(2,"#84969d",false,"nord"),_v(3,"#dedbd0",false,"nord"),
        _v(4,"#375d68",false,"sud"),_v(5,"#d6b43b",true,"sud"),_v(6,"#575f63",false,"sud")]}

static func schema() -> Array:
    return [
        {"id":"distance_securite","titre":"Distance entre véhicules (m)","type":"nombre","min":1.0,"max":8.0,"pas":.1,"entier":false},
        {"id":"facteur_pointe","titre":"Vitesse restante à l'heure de pointe","type":"pourcent"},
        {"id":"facteur_travaux","titre":"Vitesse restante si la route est gênée","type":"pourcent"},
        {"id":"flotte","titre":"Véhicules en circulation","type":"liste","nom":"plaque","ajout":true,"min_lignes":1,"max_lignes":10,"champs":[
            {"id":"plaque","titre":"Plaque fictive","type":"texte","max":10,"defaut":"VV 0000","aide":"Lettres sans accent, chiffres et espaces"},
            {"id":"couleur","titre":"Peinture","type":"couleur","defaut":"#8a8f8c","aide":"Le taxi détaillé reste jaune"},
            {"id":"taxi","titre":"Taxi","type":"bool"},
            {"id":"sens","titre":"Sens de circulation","type":"choix","choix":{"nord":"Aller","sud":"Retour"}},
            {"id":"vitesse","titre":"Vitesse maximale (km/h)","type":"nombre","min":5.0,"max":60.0,"pas":.1,"entier":false,"defaut":30.6},
            {"id":"reprise","titre":"Accélération (m/s²)","type":"nombre","min":.5,"max":6.0,"pas":.1,"entier":false,"defaut":2.2},
            {"id":"freinage","titre":"Freinage (m/s²)","type":"nombre","min":2.0,"max":10.0,"pas":.1,"entier":false,"defaut":5.0},
            {"id":"solidite","titre":"Solidité de la carrosserie (%)","type":"nombre","min":25,"max":400,"pas":5,"defaut":100,"aide":"200 % : deux fois moins de dégâts"}]}
    ]

static func coherence(v: Dictionary) -> String:
    var plaques := {}
    var par_sens := {"nord":0,"sud":0}
    for l in v.get("flotte",[]):
        if not Visuels.plaque_valide(l.get("plaque")):
            return "Plaque %s : lettres sans accent, chiffres ou espaces." % l.get("plaque")
        if plaques.has(l.get("plaque")):
            return "Deux véhicules portent la plaque %s." % l.plaque
        plaques[l.get("plaque")] = true
        par_sens[l.get("sens","nord")] += 1
    if par_sens.nord>6 or par_sens.sud>6:
        return "Au plus 6 véhicules par sens dans la rue d'essai."
    return ""
