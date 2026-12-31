extends RefCounted
## Comment on fait connaissance. Une relation avance par ce que l'on fait
## ensemble, pas par des points montrés au joueur : l'écran Gens la dit en mots.
const CLE := "relations"
const TITRE := "Relations avec les gens"

static func defaults() -> Dictionary:
    return {"salut":1.0,"discussion":2.0,"cadeau":4.0,"service":6.0,"oubli_jours":30,
        "seuil_salue":1.0,"seuil_parle":5.0,"seuil_confie":14.0,"mefiance":-15.0,"affiches":12}

static func schema() -> Array:
    return [
        {"id":"salut","titre":"Un salut par jour compte pour","type":"nombre","min":0.0,"max":50.0,"pas":.5,"entier":false},
        {"id":"discussion","titre":"Une discussion par jour compte pour","type":"nombre","min":0.0,"max":50.0,"pas":.5,"entier":false},
        {"id":"cadeau","titre":"Un objet offert compte pour","type":"nombre","min":0.0,"max":50.0,"pas":.5,"entier":false},
        {"id":"service","titre":"Un service rendu en mission compte pour","type":"nombre","min":0.0,"max":50.0,"pas":.5,"entier":false},
        {"id":"oubli_jours","titre":"Sans nouvelles, la relation perd la moitié en (jours)","type":"nombre","min":1,"max":3650},
        {"id":"seuil_salue","titre":"« On se salue » à partir de","type":"nombre","min":0.1,"max":1000.0,"pas":.5,"entier":false},
        {"id":"seuil_parle","titre":"« On se parle » à partir de","type":"nombre","min":0.1,"max":1000.0,"pas":.5,"entier":false},
        {"id":"seuil_confie","titre":"« On se confie » à partir de","type":"nombre","min":0.1,"max":1000.0,"pas":.5,"entier":false},
        {"id":"mefiance","titre":"Un habitant se méfie si son avis passe sous","type":"nombre","min":-100.0,"max":0.0,"pas":1,"entier":false},
        {"id":"affiches","titre":"Personnes montrées sur l'écran Gens, au plus","type":"nombre","min":1,"max":20}
    ]

static func coherence(v: Dictionary) -> String:
    return "" if v.seuil_salue<v.seuil_parle and v.seuil_parle<v.seuil_confie else "Les trois seuils doivent aller en augmentant."
