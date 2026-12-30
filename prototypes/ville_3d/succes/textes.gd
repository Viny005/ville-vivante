extends RefCounted

const CLE := "succes"
const TITRE := "Succès et souvenirs"
const TITRES := {
    "appel": "Au bout du fil",
    "tour": "Reflets sur la rue",
    "portail": "La bonne adresse",
    "photo": "Dans le cadre",
    "tickets": "Noir sur blanc",
}

static func inscrire() -> void:
    var modules := preload("res://reglages/registre.gd").modules()
    for module in modules:
        if module.CLE == CLE:
            return
    modules.append(load("res://succes/textes.gd"))

static func defaults() -> Dictionary:
    var valeurs := {
        "titre": "Carnet de souvenirs",
        "appel": "J’ai décroché. Une cliente cherchait son chemin.",
        "tour": "Depuis l’autre trottoir, j’ai reconnu la tour vitrée.",
        "portail": "Au portail noir, j’ai retrouvé l’entrée de l’atelier.",
        "photo": "Une photo du portail circule maintenant dans la troupe.",
        "tickets": "À la boutique, j’ai fait corriger les tickets.",
    }
    for id in TITRES:
        valeurs["titre_" + id] = TITRES[id]
    return valeurs

static func schema() -> Array:
    var champs := [{"id":"titre", "titre":"Nom du carnet", "type":"texte", "max":48}]
    for id in TITRES:
        champs.append({"id":"titre_" + id, "titre":TITRES[id], "type":"texte", "max":48})
        champs.append({"id":id, "titre":"Souvenir · " + TITRES[id], "type":"texte", "max":160})
    return champs
