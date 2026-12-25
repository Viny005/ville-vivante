extends RefCounted
## Montants fictifs de simulation, non relevés ni salaires réels de Douala.
## Les plafonds d'achat ne sont PAS des tarifs : le service pricing.gd fournit
## toujours le prix et le vendeur réels à l'adaptateur lors de l'intégration.
const CLE := "economie_habitants"
const TITRE := "Économie autonome des habitants"
const DEFAULTS := {
    "actif":true,"solde_niveau_1":12000,"solde_niveau_2":30000,"solde_niveau_3":80000,
    "revenu_niveau_1":3000,"revenu_niveau_2":5500,"revenu_niveau_3":9000,
    "revenu_independant":0,"pension_jour":1500,"aide_etudiant_jour":0,
    "plafond_repas":2500,"plafond_transport":1800,"part_depense":0.5
}

static func defaults() -> Dictionary:
    return DEFAULTS.duplicate()

static func _n(id: String, titre: String) -> Dictionary:
    return {"id":id,"titre":titre+" (FCFA)","type":"nombre","min":0,"max":1000000000,"defaut":DEFAULTS[id],"aide":"Réglage fictif de simulation, pas une donnée réelle vérifiée."}

static func schema() -> Array:
    var fields := [{"id":"actif","titre":"Activer la simulation financière autonome","type":"bool","defaut":true}]
    for n in range(1,4):
        fields.append(_n("solde_niveau_%d"%n,"Solde initial niveau %d (nouvelle partie)"%n))
        fields.append(_n("revenu_niveau_%d"%n,"Revenu d'une journée travaillée niveau %d"%n))
    fields.append(_n("revenu_independant","Recettes externes d'un indépendant par jour travaillé"))
    fields.append(_n("pension_jour","Pension quotidienne simulée"))
    fields.append(_n("aide_etudiant_jour","Aide quotidienne simulée à un étudiant adulte"))
    fields.append(_n("plafond_repas","Budget maximal de repas par jour"))
    fields.append(_n("plafond_transport","Budget maximal de transport par jour"))
    fields.append({"id":"part_depense","titre":"Part maximale du solde disponible consacrée aux achats","type":"pourcent","defaut":DEFAULTS.part_depense})
    return fields
