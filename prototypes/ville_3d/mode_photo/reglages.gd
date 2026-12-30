extends RefCounted

const CLE := "mode_photo"
const TITRE := "Mode photo"

static func defaults() -> Dictionary:
    return {"rayon":25.0, "vitesse":5.0, "rotation":90.0, "champ":65.0}

static func schema() -> Array:
    return [
        {"id":"rayon","titre":"Rayon de vol (m)","type":"nombre","min":1.0,"max":80.0,"pas":1.0,"entier":false},
        {"id":"vitesse","titre":"Vitesse (m/s)","type":"nombre","min":0.5,"max":20.0,"pas":0.5,"entier":false},
        {"id":"rotation","titre":"Rotation (°/s)","type":"nombre","min":15.0,"max":240.0,"pas":5.0,"entier":false},
        {"id":"champ","titre":"Champ de vision (°)","type":"nombre","min":25.0,"max":110.0,"pas":1.0,"entier":false}
    ]
