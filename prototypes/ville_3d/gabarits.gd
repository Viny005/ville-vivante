extends RefCounted
## Dimensions et particularités de chaque genre de véhicule. La circulation,
## les collisions et l'affichage lisent tous cette table.
## place : origine du conducteur, dans le repère du véhicule (avant +Z).
## plafond : hauteur intérieure ; un grand conducteur s'enfonce dans son siège.
## bord : décalage vers le trottoir, pour rouler au bord de la chaussée.
const DEFAUT := "voiture"
const TOUS := {
    "voiture":{"titre":"Voiture ou taxi","long":2.18,"large":.92,"haut":1.42,"rayon":.312,"plafond":1.41,"bord":0.0,
        "place":Vector3(.35,.265,-.10),"pose":&"Conduite_voiture"},
    "citadine":{"titre":"Petite voiture de ville","long":1.81,"large":.84,"haut":1.40,"rayon":.288,"plafond":1.47,"bord":0.0,
        "place":Vector3(.338,.255,-.13),"pose":&"Conduite_voiture"},
    "monospace":{"titre":"Monospace familial","long":2.15,"large":.90,"haut":1.64,"rayon":.312,"plafond":1.56,"bord":0.0,
        "place":Vector3(.355,.267,-.108),"pose":&"Conduite_voiture"},
    "tout_terrain":{"titre":"4x4","long":2.34,"large":.98,"haut":1.72,"rayon":.378,"plafond":1.61,"bord":0.0,
        "place":Vector3(.376,.37,-.107),"pose":&"Conduite_voiture"},
    "camion":{"titre":"Camion","long":3.12,"large":1.06,"haut":2.30,"rayon":.415,"plafond":2.20,"bord":0.0,
        "place":Vector3(.45,.76,2.03),"pose":&"Conduite_voiture"},
    "moto_taxi":{"titre":"Moto-taxi","long":1.02,"large":.42,"haut":1.55,"rayon":.30,"bord":0.0,
        "place":Vector3(0,0,-.28),"pose":&"Conduite_moto"},
    "velo":{"titre":"Vélo","long":.90,"large":.35,"haut":1.55,"rayon":.338,"bord":1.70,
        "place":Vector3(0,0,-.27),"pose":&"Conduite_velo"}}
## Motos montrées dans la rue, toutes du genre « moto_taxi » : rangées dans modeles/motos.
const MOTO_TAXI := "moto_taxi_125"
const MOTO_PARTICULIERE := "moto_route_125"   ## moto privée : jamais de client derrière
const MOTOS := [MOTO_TAXI,MOTO_PARTICULIERE]
## Distance parcourue en un tour de pédalier.
const DEVELOPPEMENT_VELO := 5.5

static func de(genre: String) -> Dictionary:
    return TOUS.get(genre,TOUS[DEFAUT])

static func titres() -> Dictionary:
    var resultat := {}
    for genre: String in TOUS:
        resultat[genre] = TOUS[genre].titre
    return resultat

## Modèle détaillé à afficher : une voiture est un taxi ou une berline, une moto est d'abord une moto-taxi.
static func modele(genre: String, taxi: bool) -> String:
    if genre==DEFAUT or not TOUS.has(genre):
        return "taxi" if taxi else "berline"
    if genre=="moto_taxi":
        return MOTO_TAXI
    return genre

static func genre_du_modele(nom: String) -> String:
    return "moto_taxi" if nom in MOTOS else nom if TOUS.has(nom) else DEFAUT

## Une part (0 à 1) des motos est particulière, répartie dans l'ordre de la flotte.
static func modele_moto(rang: int, part: float) -> String:
    return MOTO_PARTICULIERE if floorf((rang+1)*part+.0001)>floorf(rang*part+.0001) else MOTO_TAXI

static func deux_roues(genre: String) -> bool:
    return genre=="moto_taxi" or genre=="velo"
