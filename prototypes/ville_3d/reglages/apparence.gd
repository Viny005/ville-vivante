extends RefCounted
## Matières détaillées des personnages. Affichage seulement, sans effet sur les règles.
const CLE := "apparence"
const TITRE := "Peau, yeux et tissus"

static func defaults() -> Dictionary:
    return {"actif":true,"grain_peau":1.0,"brillance_peau":1.0,"eclat_yeux":1.0,"eclat_cheveux":1.0,"grain_tissu":1.0,"distance_details":8.0,"variete":1.0,"moiteur":1.0,"balancement":1.0,"distance_figure":10.0}

static func schema() -> Array:
    return [{"id":"actif","titre":"Matières détaillées","type":"bool","aide":"À couper sur une machine modeste"},
        _n("grain_peau","Pores et nuances de la peau"),_n("brillance_peau","Brillance de la peau"),
        _n("moiteur","Sueur et peau mouillée"),
        _n("eclat_yeux","Reflets des yeux"),_n("eclat_cheveux","Reflets des cheveux"),_n("grain_tissu","Fils des tissus"),
        _n("balancement","Balancement des tresses (0 : immobiles)"),
        {"id":"distance_details","titre":"Barbes complètes, cils et dents visibles jusqu'à (mètres)","type":"nombre","min":2.0,"max":40.0,"pas":1.0,"entier":false},
        {"id":"distance_figure","titre":"Personnages allégés au-delà de (mètres) ; plus petit, le jeu est plus fluide","type":"nombre","min":4.0,"max":150.0,"pas":1.0,"entier":false},
        {"id":"variete","titre":"Différences entre habitants (taille, carnation, couleurs)","type":"nombre","min":0.0,"max":1.0,"pas":.1,"entier":false}]

static func _n(id: String, titre: String) -> Dictionary:
    return {"id":id,"titre":titre,"type":"nombre","min":0.0,"max":2.0,"pas":.1,"entier":false}
