extends RefCounted
const Visuels = preload("res://reglages_visuels.gd")
const Gabarits = preload("res://gabarits.gd")
const PAR_SENS := 8
## Circulation de la rue d'essai et caractéristiques de chaque véhicule.
const CLE := "vehicules"
const TITRE := "Véhicules et circulation"

static func _v(n: int, couleur: String, taxi: bool, sens: String) -> Dictionary:
    return {"id":"vehicule_%d" % n,"plaque":"VV %04d" % n,"modele":Gabarits.DEFAUT,"couleur":couleur,"taxi":taxi,"sens":sens,"vitesse":30.6,"reprise":2.2,"freinage":5.0,"solidite":100}

## Autres genres : vitesse et solidité propres.
static func _autre(n: int, modele: String, couleur: String, sens: String, vitesse: float, reprise: float, solidite: int) -> Dictionary:
    var ligne := _v(n,couleur,false,sens)
    ligne.merge({"modele":modele,"vitesse":vitesse,"reprise":reprise,"solidite":solidite},true)
    return ligne

static func defaults() -> Dictionary:
    return {"distance_securite":2.0,"facteur_pointe":.72,"facteur_travaux":.48,"depannage":true,"pannes_jour":1.5,"pannes_max":1,"attente_secours":25,
        "duree_reparation":25,"part_remorquage":.5,"chutes_pluie":40.0,"seuil_chute":.35,"flotte":[
        _v(1,"#d6b43b",true,"nord"),_v(2,"#84969d",false,"nord"),_v(3,"#dedbd0",false,"nord"),
        _v(4,"#375d68",false,"sud"),_v(5,"#d6b43b",true,"sud"),_v(6,"#575f63",false,"sud"),
        _autre(7,"moto_taxi","#a3231f","nord",30.6,2.8,80),_autre(8,"tout_terrain","#2f3a36","nord",30.6,2.4,140),
        _autre(9,"camion","#e4e1d6","sud",25.2,1.3,220),_autre(10,"moto_taxi","#1f4f8f","sud",30.6,2.8,80),
        _autre(11,"velo","#2e6b4f","sud",14.4,1.0,60)]}

static func schema() -> Array:
    return [
        {"id":"distance_securite","titre":"Distance entre véhicules (m)","type":"nombre","min":1.0,"max":8.0,"pas":.1,"entier":false},
        {"id":"facteur_pointe","titre":"Vitesse restante à l'heure de pointe","type":"pourcent"},
        {"id":"facteur_travaux","titre":"Vitesse restante si la route est gênée","type":"pourcent"},
        {"id":"depannage","titre":"Pousser au bord puis dépanner un véhicule détruit","type":"bool","aide":"Sinon il reste immobile sur place"},
        {"id":"pannes_jour","titre":"Pannes par véhicule et par jour de jeu","type":"nombre","min":0.0,"max":50.0,"pas":.1,"entier":false},
        {"id":"pannes_max","titre":"Véhicules en panne en même temps","type":"nombre","min":0,"max":4,"pas":1},
        {"id":"attente_secours","titre":"Attente avant le dépannage (secondes)","type":"nombre","min":3,"max":300,"pas":1},
        {"id":"duree_reparation","titre":"Durée d'une réparation sur place (secondes)","type":"nombre","min":3,"max":300,"pas":1},
        {"id":"part_remorquage","titre":"Pannes finissant en remorquage","type":"pourcent","aide":"Il faut un 4x4 ou un camion dans le même sens"},
        {"id":"chutes_pluie","titre":"Chutes d'un deux-roues par jour de forte pluie","type":"nombre","min":0.0,"max":200.0,"pas":1.0,"entier":false},
        {"id":"seuil_chute","titre":"Force du choc qui fait tomber un deux-roues","type":"pourcent"},
        {"id":"flotte","titre":"Véhicules en circulation","type":"liste","nom":"plaque","ajout":true,"min_lignes":1,"max_lignes":16,"champs":[
            {"id":"plaque","titre":"Plaque fictive","type":"texte","max":10,"majuscules":true,"espaces_simples":true,"defaut":"VV 0000","aide":"Lettres sans accent, chiffres et espaces"},
            {"id":"modele","titre":"Genre de véhicule","type":"choix","choix":Gabarits.titres(),"defaut":Gabarits.DEFAUT},
            {"id":"couleur","titre":"Peinture","type":"couleur","defaut":"#8a8f8c","aide":"Le taxi détaillé reste jaune"},
            {"id":"taxi","titre":"Taxi","type":"bool","aide":"Seulement pour une voiture"},
            {"id":"sens","titre":"Sens de circulation","type":"choix","choix":{"nord":"Aller","sud":"Retour"}},
            {"id":"vitesse","titre":"Vitesse maximale (km/h)","type":"nombre","min":5.0,"max":60.0,"pas":.1,"entier":false,"defaut":30.6},
            {"id":"reprise","titre":"Accélération (m/s²)","type":"nombre","min":.5,"max":6.0,"pas":.1,"entier":false,"defaut":2.2},
            {"id":"freinage","titre":"Freinage (m/s²)","type":"nombre","min":2.0,"max":10.0,"pas":.1,"entier":false,"defaut":5.0},
            {"id":"solidite","titre":"Solidité de la carrosserie (%)","type":"nombre","min":25,"max":400,"pas":5,"defaut":100,"aide":"200 % : deux fois moins de dégâts"}]}
    ]

## Profils version 2 des essais du 25 décembre, où la flotte était dans
## « visuals ». Une fragilité nulle devient la solidité maximale, 400 %.
static func reprendre(visuels: Variant) -> Dictionary:
    var v := defaults()
    if not visuels is Dictionary:
        return v
    var vitesse: Variant = visuels.get("max_speed")
    var fragilite: Variant = visuels.get("damage_factor")
    var voitures: Variant = visuels.get("cars")
    for i in v.flotte.size():
        var fiche: Dictionary = v.flotte[i]
        if vitesse is float or vitesse is int:
            fiche.vitesse = clampf(snappedf(float(vitesse)*3.6,.1),5.0,60.0)
        if fragilite is float or fragilite is int:
            fiche.solidite = int(clampf(snappedf(100.0/maxf(float(fragilite),.01),5.0),25.0,400.0))
        if not voitures is Array or i>=voitures.size() or not voitures[i] is Dictionary:
            continue
        var ancienne: Dictionary = voitures[i]
        if Visuels.plaque_valide(ancienne.get("plate")):
            fiche.plaque = " ".join(ancienne.plate.to_upper().split(" ",false))
        if ancienne.get("color") is String and Color.html_is_valid(ancienne.color):
            fiche.couleur = "#"+Color(ancienne.color).to_html(false)
        if Visuels.VEHICULES.has(ancienne.get("model")):
            fiche.taxi = ancienne.model=="taxi"
    # L'ancien atelier acceptait deux plaques identiques : la seconde en reçoit une libre.
    var vues := {}
    var libre := 1
    for fiche in v.flotte:
        while vues.has(fiche.plaque):
            fiche.plaque = "VV %04d" % libre
            libre += 1
        vues[fiche.plaque] = true
    return v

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
    if par_sens.nord>PAR_SENS or par_sens.sud>PAR_SENS:
        return "Au plus %d véhicules par sens dans la rue d'essai." % PAR_SENS
    return ""
