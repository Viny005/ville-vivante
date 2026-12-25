extends RefCounted
## Réglages fictifs F2 de la réserve de capital d'une entreprise.
## Aucun crédit, levier, rendement garanti ni flux financier réel.
const CLE := "financement"
const TITRE := "Financement des entreprises — réserve de capital"
const DEFAULTS := {"plafond_reserve":1000000000,"plafond_operation":1000000000,"retraits_autorises":true}

static func defaults() -> Dictionary:
    return DEFAULTS.duplicate()

static func schema() -> Array:
    return [
        {"id":"plafond_reserve","titre":"Plafond de réserve (FCFA)","type":"nombre","min":0,"max":1000000000,"defaut":DEFAULTS.plafond_reserve,"aide":"Limite de nouveaux apports. Ne modifie pas un solde existant."},
        {"id":"plafond_operation","titre":"Montant maximal par mouvement (FCFA)","type":"nombre","min":0,"max":1000000000,"defaut":DEFAULTS.plafond_operation,"aide":"Règle fictive pour les nouveaux apports/retraits uniquement."},
        {"id":"retraits_autorises","titre":"Autoriser les retraits de capital","type":"bool","defaut":DEFAULTS.retraits_autorises,"aide":"Un retrait est toujours limité au capital disponible."}
    ]
