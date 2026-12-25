extends RefCounted
## F2 : soldes fictifs initiaux exclusivement pour une nouvelle partie.
## Aucun changement de configuration ne crédite/débite une partie existante.
const CLE := "economie"
const TITRE := "Économie — nouvelle partie"
const SLOTS := ["slot_0","slot_1","slot_2"]
const MAX_START := 1000000000
const COMPTES := {"especes":"Espèces","banque":"Banque fictive","mobile":"Mobile Money fictif"}

static func defaults() -> Dictionary:
    var values := {}
    for id in SLOTS:
        for compte in COMPTES:
            values[id+"_"+compte] = 0
    return values

## Champs plats explicitement titrés : pas de lignes indistinguables dans F2.
static func schema() -> Array:
    var champs := []
    for i in SLOTS.size():
        for compte in COMPTES:
            champs.append({"id":SLOTS[i]+"_"+compte,"titre":"Protagoniste %d — %s (FCFA)" % [i+1,COMPTES[compte]],"type":"nombre","min":0,"max":MAX_START,"defaut":0,"aide":"Nouvelle partie uniquement ; aucun effet sur le solde d'une partie démarrée."})
    return champs
