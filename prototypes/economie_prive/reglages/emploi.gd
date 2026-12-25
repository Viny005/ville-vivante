extends RefCounted
## Réglages fictifs d'une simulation, ni salaires observés ni droit du travail.
## Ces paramètres concernent les nouveaux contrats ; les contrats signés
## conservent leurs clauses et les rémunérations acquises.
const CLE := "emploi"
const TITRE := "Emploi — contrats et paie"
const DEFAULTS := {"embauche_active":true,"salaire_jour_defaut":3000,"salaire_jour_min":100,
    "salaire_jour_max":1000000000,"debut_poste":480,"duree_poste":480,
    "duree_poste_max":720,"jours_travail":[0,1,2,3,4,5]}

static func defaults() -> Dictionary:
    return DEFAULTS.duplicate(true)

static func _n(id: String,titre: String,mini: int,maxi: int) -> Dictionary:
    return {"id":id,"titre":titre,"type":"nombre","min":mini,"max":maxi,
        "defaut":DEFAULTS[id],"aide":"Réglage fictif pour les futurs contrats."}

static func schema() -> Array:
    return [
        {"id":"embauche_active","titre":"Autoriser de nouvelles embauches","type":"bool","defaut":true},
        _n("salaire_jour_defaut","Salaire journalier par défaut (FCFA)",1,1000000000),
        _n("salaire_jour_min","Salaire journalier minimal simulé (FCFA)",1,1000000000),
        _n("salaire_jour_max","Salaire journalier maximal simulé (FCFA)",1,1000000000),
        {"id":"debut_poste","titre":"Début du poste","type":"heure","defaut":DEFAULTS.debut_poste},
        _n("duree_poste","Durée habituelle du poste (minutes)",1,1440),
        _n("duree_poste_max","Durée maximale du poste (minutes)",1,1440),
        {"id":"jours_travail","titre":"Jours habituellement travaillés (0 = lundi)","type":"jours","defaut":DEFAULTS.jours_travail.duplicate()}]

static func coherence(normalized: Dictionary) -> String:
    if normalized.salaire_jour_min>normalized.salaire_jour_defaut or normalized.salaire_jour_defaut>normalized.salaire_jour_max:
        return "Le salaire par défaut doit être compris entre les bornes simulées."
    if normalized.duree_poste>normalized.duree_poste_max or normalized.debut_poste+normalized.duree_poste>1440:
        return "La durée du poste doit tenir dans la journée et dans la limite simulée."
    return ""
