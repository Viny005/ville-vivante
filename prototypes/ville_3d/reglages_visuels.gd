extends RefCounted
## Schéma des réglages « Personnages et véhicules » de l'atelier F2.
## Séparé de game_config.gd pour rester simple à fusionner.
const PROTAGONISTES := ["maya","idriss","nadia"]
const ADULTES := {"maya":"Maya","idriss":"Idriss","nadia":"Nadia","barthelemy_taximan":"Barthélemy",
    "ngo_vendeuse":"Mama Ngo","rodrigue_bendskineur":"Rodrigue","tchoumi_affaires":"M. Tchoumi",
    "eboa_notable":"Papa Eboa","passante_estelle":"Estelle","passante_sandrine":"Sandrine",
    "passante_claudine":"Claudine","passante_nadine":"Nadine","passant_joel":"Joël","passant_armand":"Armand"}
const VEHICULES := {"taxi":"Taxi jaune","berline":"Berline"}

static func defaults() -> Dictionary:
    return {"people":true,"vehicles":true,"drivers":true,"distance":40.0,
        "max_speed":8.5,"damage_factor":1.0,"glass_threshold":.55,
        "protagonists":PROTAGONISTES.duplicate(),
        "cars":[
            {"plate":"VV 0001","model":"taxi","color":"d6b43b"},
            {"plate":"VV 0002","model":"berline","color":"84969d"},
            {"plate":"VV 0003","model":"berline","color":"dedbd0"},
            {"plate":"VV 0004","model":"berline","color":"375d68"},
            {"plate":"VV 0005","model":"taxi","color":"d6b43b"},
            {"plate":"VV 0006","model":"berline","color":"575f63"}]}

static func _nombre(valeur: Variant, bas: float, haut: float) -> bool:
    return (valeur is float or valeur is int) and is_finite(float(valeur)) and float(valeur)>=bas and float(valeur)<=haut

static func validate(reglages: Variant) -> String:
    if not (reglages is Dictionary):
        return "Réglages visuels invalides."
    for option in ["people","vehicles","drivers"]:
        if not (reglages.get(option) is bool):
            return "Option de modèle détaillé invalide."
    if not _nombre(reglages.get("distance"),0,150) or not _nombre(reglages.get("max_speed"),2,20) \
            or not _nombre(reglages.get("damage_factor"),0,3) or not _nombre(reglages.get("glass_threshold"),.1,1):
        return "Distance d'affichage, vitesse ou fragilité des véhicules hors limites."
    var modeles: Variant = reglages.get("protagonists")
    if not (modeles is Array) or modeles.size()!=PROTAGONISTES.size():
        return "Trois modèles de protagonistes sont requis."
    for modele in modeles:
        if not (modele is String) or not ADULTES.has(modele):
            return "Modèle de protagoniste inconnu."
    var voitures: Variant = reglages.get("cars")
    if not (voitures is Array) or voitures.size()!=6:
        return "Six véhicules sont requis."
    for voiture in voitures:
        if not (voiture is Dictionary) or not VEHICULES.has(voiture.get("model")):
            return "Modèle de véhicule inconnu."
        if not (voiture.get("color") is String) or not Color.html_is_valid(voiture.color):
            return "Couleur de véhicule invalide."
        if not _plaque_valide(voiture.get("plate")):
            return "Une plaque contient 1 à 10 lettres sans accent, chiffres ou espaces."
    return ""

static func _plaque_valide(texte: Variant) -> bool:
    if not (texte is String) or texte.strip_edges().is_empty() or texte.length()>10:
        return false
    for lettre in texte.to_upper():
        if lettre not in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ ":
            return false
    return true

## Ne recopier que les champs du schéma, déjà validés.
static func normalize(reglages: Dictionary) -> Dictionary:
    var propre := defaults()
    for option in ["people","vehicles","drivers"]:
        propre[option] = reglages[option]
    for champ in ["distance","max_speed","damage_factor","glass_threshold"]:
        propre[champ] = float(reglages[champ])
    propre.protagonists = reglages.protagonists.duplicate()
    for i in propre.cars.size():
        var voiture: Dictionary = reglages.cars[i]
        propre.cars[i] = {"plate":voiture.plate.strip_edges().to_upper(),"model":voiture.model,"color":Color(voiture.color).to_html(false)}
    return propre
