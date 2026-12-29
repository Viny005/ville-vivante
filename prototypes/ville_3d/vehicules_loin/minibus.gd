extends Node3D
## Les deux modèles partagent le repère du véhicule. Seul le modèle actif roule.
const Vehicule = preload("res://vehicule_realiste.gd")
var proche := Vehicule.new()
var loin := Vehicule.new()
var actif := proche
var seuil_vitre: float:
    get:
        return actif.seuil_vitre
    set(valeur):
        actif.seuil_vitre = valeur
## Même hystérésis que FigureVehicule (7fac51b).
const SEUIL := 13.0
const MARGE := 1.0
## Enveloppe locale commune aux deux variantes, roues libres de braquer.
## Axe longitudinal +Z, origine au sol entre les deux pare-chocs.
const GABARIT := AABB(Vector3(-1.32, 0, -2.80), Vector3(2.64, 2.32, 5.60))


func installer(peinture: Color, plaque: String, pilote: String) -> bool:
    add_child(proche)
    add_child(loin)
    loin.hide()
    loin.process_mode = PROCESS_MODE_DISABLED
    if not proche.installer("car", peinture, plaque) or not loin.installer("car_loin", peinture, plaque):
        return false
    # traffic.configurer transmet une chaîne vide quand F2 masque les conducteurs.
    if not regler_conducteur(pilote):
        return false
    set_process(true)
    return true


func regler_conducteur(pilote: String) -> bool:
    var montre := not pilote.is_empty()
    for vue in [proche, loin]:
        if montre and vue.conducteur == null and not vue.asseoir(pilote):
            return false
        if vue.conducteur != null:
            vue.conducteur.visible = montre
            vue.conducteur.process_mode = PROCESS_MODE_INHERIT if montre else PROCESS_MODE_DISABLED
    return true


func _init() -> void:
    set_process(false)


func _process(_delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    var limite := SEUIL - MARGE if actif == loin else SEUIL
    afficher_loin(camera != null and global_position.distance_squared_to(camera.global_position) > limite * limite)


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


## Commandes de traffic_vehicle.gd et traffic.gd. La bascule copie cet état.
func rouler(distance: float) -> void:
    actif.rouler(distance)


func freiner(freinage: bool) -> void:
    actif.freiner(freinage)


func regler_nuit(nuit: bool) -> void:
    actif.regler_nuit(nuit)


func appliquer_degats(zone: StringName, niveau: float) -> void:
    actif.appliquer_degats(zone, niveau)
