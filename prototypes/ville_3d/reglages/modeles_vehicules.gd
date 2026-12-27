extends RefCounted
## Caractère de chaque modèle de véhicule, en pourcentage des valeurs du véhicule
## dans « Véhicules et circulation ». 100 partout : le véhicule suit sa fiche telle quelle.
const CLE := "modeles_vehicules"
const TITRE := "Caractère des modèles"

static func _m(id: String, nom: String, vitesse := 100, reprise := 100, freinage := 100, tenue := 100, solidite := 100) -> Dictionary:
    return {"id":id,"nom":nom,"vitesse":vitesse,"reprise":reprise,"freinage":freinage,"tenue":tenue,"solidite":solidite}

## Les identifiants sont ceux de Gabarits.modele(). Les écarts sont des choix de jeu,
## pas des mesures de vrais véhicules.
static func defaults() -> Dictionary:
    return {"modeles":[
        _m("taxi","Taxi"),_m("berline","Berline"),
        _m("citadine","Petite voiture de ville",92,95,105,90,80),
        _m("monospace","Monospace familial",97,85,95,85,115),
        _m("tout_terrain","4x4"),_m("camion","Camion"),
        _m("moto_taxi_125","Moto-taxi"),_m("moto_route_125","Moto particulière",110,115,110,105,95),_m("velo","Vélo")],
        "motos_particulieres":25}

static func _pour_cent(id: String, titre: String, aide: String, mini := 25, maxi := 200) -> Dictionary:
    return {"id":id,"titre":titre+" (%)","type":"nombre","min":mini,"max":maxi,"pas":1,"defaut":100,"aide":aide}

static func schema() -> Array:
    return [{"id":"modeles","titre":"Modèles","type":"liste","nom":"nom","champs":[
        {"id":"nom","titre":"Nom affiché dans cette page","type":"texte","max":40},
        _pour_cent("vitesse","Vitesse","Part de la vitesse maximale du véhicule"),
        _pour_cent("reprise","Accélération","Part de l'accélération du véhicule"),
        _pour_cent("freinage","Freinage","Part du freinage du véhicule",50),
        _pour_cent("tenue","Stabilité","Plus bas : ralentit davantage sous la pluie et s'écarte plus lentement",50),
        _pour_cent("solidite","Solidité","Multiplie la solidité du véhicule ; 200 : deux fois moins de dégâts",25,400)]},
        {"id":"motos_particulieres","titre":"Motos particulières (%)","type":"nombre","min":0,"max":100,"pas":1,"defaut":25,
            "aide":"Part des motos de la flotte sans client ni parasol ; 25 : une moto sur quatre"}]

## Facteurs par modèle (1.0 = 100 %).
static func facteurs(donnees: Dictionary) -> Dictionary:
    var res := {}
    # D'abord les valeurs d'origine : un réglage enregistré avant l'arrivée d'un modèle reste utilisable.
    for l: Dictionary in defaults().modeles+donnees.modeles:
        res[l.id] = {"vitesse":l.vitesse/100.0,"reprise":l.reprise/100.0,"freinage":l.freinage/100.0,"tenue":l.tenue/100.0,"solidite":l.solidite/100.0}
    return res
