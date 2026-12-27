extends RefCounted
## Matières détaillées des personnages. Affichage seulement, sans effet sur les règles.
const CLE := "apparence"
const GardeRobe = preload("res://apparence/garde_robe.gd")
const Visuels = preload("res://reglages_visuels.gd")
const TITRE := "Peau, yeux et tissus"

static func defaults() -> Dictionary:
    return {"actif":true,"grain_peau":1.0,"brillance_peau":1.0,"eclat_yeux":1.0,"eclat_cheveux":1.0,"grain_tissu":1.0,"distance_details":8.0,"variete":1.0,"moiteur":1.0,"balancement":1.0,"distance_figure":10.0,"visages_ombre":1.0,"gestes_varies":1.0,"duree_gestes":9.0,
        "tenues_voisines":true,"habits_travail":true,"habits_pluie":true,"part_dimanche":.6,"tenues":GardeRobe.defaults()}

static func schema() -> Array:
    return [{"id":"actif","titre":"Matières détaillées","type":"bool","aide":"À couper sur une machine modeste"},
        _n("grain_peau","Pores et nuances de la peau"),_n("brillance_peau","Brillance de la peau"),
        _n("visages_ombre","Clarté des visages à l'ombre"),
        _n("moiteur","Sueur et peau mouillée"),
        _n("eclat_yeux","Reflets des yeux"),_n("eclat_cheveux","Reflets des cheveux"),_n("grain_tissu","Fils des tissus"),
        _n("balancement","Balancement des tresses (0 : immobiles)"),
        {"id":"distance_details","titre":"Barbes complètes, cils et dents visibles jusqu'à (mètres)","type":"nombre","min":2.0,"max":40.0,"pas":1.0,"entier":false},
        {"id":"distance_figure","titre":"Personnages allégés au-delà de (mètres) ; plus petit, le jeu est plus fluide","type":"nombre","min":4.0,"max":150.0,"pas":1.0,"entier":false},
        {"id":"variete","titre":"Différences entre habitants (taille, carnation, couleurs)","type":"nombre","min":0.0,"max":1.0,"pas":.1,"entier":false},
        {"id":"gestes_varies","titre":"Variété des gestes et des attentes (0 : toujours les mêmes)","type":"nombre","min":0.0,"max":1.0,"pas":.1,"entier":false},
        {"id":"duree_gestes","titre":"Durée moyenne d'un geste (secondes)","type":"nombre","min":3.0,"max":40.0,"pas":1.0,"entier":false},
        {"id":"tenues_voisines","titre":"Éviter deux tenues pareilles dans la rue","type":"bool"},
        {"id":"habits_travail","titre":"Gilets, casques et bottes de chantier, blousons de moto-taxi","type":"bool"},
        {"id":"habits_pluie","titre":"Imperméables quand il pleut","type":"bool"},
        {"id":"part_dimanche","titre":"Part des adultes en tenue du dimanche","type":"nombre","min":0.0,"max":1.0,"pas":.1,"entier":false,"aide":"S'applique aux personnes qui arrivent dans la rue"},
        {"id":"tenues","titre":"Tenues par métier","type":"liste","nom":"nom","ajout":false,"min_lignes":0,"max_lignes":40,"champs":[
            {"id":"nom","titre":"Métier","type":"texte","max":40,"defaut":"Métier"},
            _t("femme_1","Première tenue de femme","passante_estelle"),_t("femme_2","Deuxième tenue de femme","passante_nadine"),
            _t("homme_1","Première tenue d'homme","passant_joel"),_t("homme_2","Deuxième tenue d'homme","barthelemy_taximan")]}]

static func _n(id: String, titre: String) -> Dictionary:
    return {"id":id,"titre":titre,"type":"nombre","min":0.0,"max":2.0,"pas":.1,"entier":false}

static func _t(id: String, titre: String, defaut: String) -> Dictionary:
    return {"id":id,"titre":titre,"type":"choix","choix":Visuels.ADULTES,"defaut":defaut}
