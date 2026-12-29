extends Node3D
## Les deux modèles partagent le repère du véhicule. Seul le modèle actif roule.
const Vehicule = preload("res://vehicule_realiste.gd")
var proche := Vehicule.new()
var loin := Vehicule.new()
var actif := proche


func installer(peinture: Color, plaque: String, pilote: String) -> bool:
    add_child(proche)
    add_child(loin)
    loin.hide()
    loin.process_mode = PROCESS_MODE_DISABLED
    if not proche.installer("car", peinture, plaque) or not loin.installer("car_loin", peinture, plaque):
        return false
    return proche.asseoir(pilote) and loin.asseoir(pilote)


func afficher_loin(eloigne: bool) -> void:
    var suivant := loin if eloigne else proche
    if actif == suivant:
        return
    suivant.reprendre_etat(actif)
    actif.hide()
    actif.process_mode = PROCESS_MODE_DISABLED
    actif = suivant
    actif.process_mode = PROCESS_MODE_INHERIT
    actif.show()
