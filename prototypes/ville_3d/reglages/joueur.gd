extends RefCounted
## Déplacement et caméra du personnage joué.
const CLE := "joueur"
const TITRE := "Déplacement et caméra"

static func defaults() -> Dictionary:
    return {"marche":3.2,"course":5.6,"camera_distance":4.0,"camera_hauteur":.68,"camera_epaule":.32,"champ":70,"souris":100,"inverser":false}

static func schema() -> Array:
    return [
        {"id":"marche","titre":"Vitesse de marche (m/s)","type":"nombre","min":1.0,"max":5.0,"pas":.1,"entier":false},
        {"id":"course","titre":"Vitesse de course (m/s)","type":"nombre","min":2.0,"max":9.0,"pas":.1,"entier":false},
        {"id":"camera_distance","titre":"Distance de la caméra (m)","type":"nombre","min":1.5,"max":8.0,"pas":.1,"entier":false},
        {"id":"camera_hauteur","titre":"Hauteur au-dessus de l'épaule (m)","type":"nombre","min":0.0,"max":2.0,"pas":.02,"entier":false},
        {"id":"camera_epaule","titre":"Décalage vers la droite (m)","type":"nombre","min":-1.0,"max":1.0,"pas":.02,"entier":false},
        {"id":"champ","titre":"Champ de vision (degrés)","type":"nombre","min":50,"max":100,"pas":1},
        {"id":"souris","titre":"Sensibilité de la souris (%)","type":"nombre","min":20,"max":300,"pas":5},
        {"id":"inverser","titre":"Inverser l'axe vertical","type":"bool"}
    ]

static func coherence(v: Dictionary) -> String:
    if float(v.get("course",5.6))<float(v.get("marche",3.2)):
        return "La course doit être au moins aussi rapide que la marche."
    return ""
