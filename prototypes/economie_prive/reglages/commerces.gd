extends RefCounted
## Montants fictifs de simulation ; les prix de vente viennent du service tarifs.
const CLE := "commerces"
const TITRE := "Commerces — stocks et rentabilité"
const DEFAULTS := {"capital_depart":50000,"stock_cible":30,"stock_max":100,"seuil_reappro":8,"creneau_reappro":480,"part_cout_gros":0.55,"frais_jour":500}

static func defaults() -> Dictionary:
    return DEFAULTS.duplicate()

static func _n(id: String,titre: String,min_value: int,max_value: int) -> Dictionary:
    return {"id":id,"titre":titre,"type":"nombre","min":min_value,"max":max_value,"defaut":DEFAULTS[id],"aide":"Réglage fictif du prototype."}

static func schema() -> Array:
    return [
        _n("capital_depart","Capital initial (FCFA, nouvelle entreprise)",0,1000000000),
        _n("stock_cible","Quantité cible par article",1,100000),
        _n("stock_max","Quantité maximale par article",1,100000),
        _n("seuil_reappro","Seuil de réapprovisionnement par article",0,100000),
        {"id":"creneau_reappro","titre":"Heure de réapprovisionnement envisagée","type":"heure","defaut":DEFAULTS.creneau_reappro},
        {"id":"part_cout_gros","titre":"Coût de gros simulé en proportion du tarif de détail","type":"pourcent","defaut":DEFAULTS.part_cout_gros},
        _n("frais_jour","Frais de fonctionnement quotidiens (FCFA)",0,1000000000)]

static func coherence(normalized: Dictionary) -> String:
    if normalized.seuil_reappro>=normalized.stock_cible or normalized.stock_cible>normalized.stock_max:
        return "Le seuil doit être inférieur au stock cible, lui-même inférieur ou égal au maximum."
    return ""
