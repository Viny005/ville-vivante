extends RefCounted
## Ambiance sonore : volumes par famille, horaires et fréquence des bruits de rue.
const CLE := "sons"
const TITRE := "Sons et ambiance"

static func defaults() -> Dictionary:
    return {"actif":true,"general":.8,"circulation":.8,"rue":.75,"meteo":.8,"nature":.7,"pas":.55,
        "klaxons":5.0,"motos":4.0,"tonnerre":3.0,"portee":55,"groupe":true,
        "nuit_debut":1110,"nuit_fin":350,"attenuer_menus":true}

static func schema() -> Array:
    return [
        {"id":"actif","titre":"Son du jeu","type":"bool"},
        {"id":"general","titre":"Volume général","type":"pourcent"},
        {"id":"circulation","titre":"Volume des véhicules et klaxons","type":"pourcent"},
        {"id":"rue","titre":"Volume des voix, du marché et des groupes électrogènes","type":"pourcent"},
        {"id":"meteo","titre":"Volume de la pluie et du tonnerre","type":"pourcent"},
        {"id":"nature","titre":"Volume des insectes, grenouilles et oiseaux","type":"pourcent"},
        {"id":"pas","titre":"Volume des pas du personnage","type":"pourcent"},
        {"id":"klaxons","titre":"Klaxons par minute à l'heure de pointe","type":"nombre","min":0.0,"max":40.0,"pas":.5,"entier":false,"aide":"Moins nombreux en temps calme et la nuit"},
        {"id":"motos","titre":"Motos-taxis par minute dans les rues voisines","type":"nombre","min":0.0,"max":30.0,"pas":.5,"entier":false},
        {"id":"tonnerre","titre":"Coups de tonnerre par minute d'orage","type":"nombre","min":0.0,"max":12.0,"pas":.5,"entier":false},
        {"id":"portee","titre":"Distance à laquelle on entend un véhicule (m)","type":"nombre","min":15,"max":120,"pas":5},
        {"id":"groupe","titre":"Groupe électrogène pendant les coupures","type":"bool"},
        {"id":"nuit_debut","titre":"Début des bruits de la nuit","type":"heure"},
        {"id":"nuit_fin","titre":"Fin des bruits de la nuit","type":"heure"},
        {"id":"attenuer_menus","titre":"Baisser le son dans l'atelier et les menus","type":"bool"}
    ]
