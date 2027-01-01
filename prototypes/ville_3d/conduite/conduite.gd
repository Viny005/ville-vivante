extends Node3D
## Contrôleur de conduite jouable (VV-03), isolé dans prototypes/ville_3d/conduite/.
## Gère l'entrée/sortie (clavier et manette), la conduite, le freinage, la reprise
## après blocage, la caméra dédiée et les réglages F2.
signal entree_voiture(conducteur: CharacterBody3D, voiture: CharacterBody3D)
signal sortie_voiture(conducteur: CharacterBody3D, voiture: CharacterBody3D)
signal voiture_debloquee(voiture: CharacterBody3D, raison: String)
signal retour_message(texte: String)

const Reglages = preload("res://conduite/reglages.gd")
const Regles = preload("res://conduite/regles.gd")
const Voiture = preload("res://conduite/voiture.gd")

const POSITION_DEPART_DEFAUT := Vector3(3.15, 0.035, 6.0)
const CAP_DEPART_DEFAUT := 0.0

var reglages: Dictionary = Reglages.defaults()
var voitures: Array[CharacterBody3D] = []
var _voiture_active: CharacterBody3D
var _conducteur_actif: CharacterBody3D
var _conducteur_colliders: Array[CollisionShape3D] = []
var _camera_decalage_cap := 0.0
var _camera_tangage := -0.14
var _message := ""
var _message_temps := 0.0
var _detail_actif := true
var _dernier_frein_main := false

func installer_commandes() -> void:
    Regles.installer_commandes(float(reglages.get("zone_morte_manette", 0.15)))

func creer_voiture_quartier(
    position_depart: Vector3 = POSITION_DEPART_DEFAUT,
    cap_y: float = CAP_DEPART_DEFAUT,
    detaille: bool = true
) -> CharacterBody3D:
    _detail_actif = detaille
    var car := Voiture.new()
    var plaque := String(reglages.get("plaque", "VV 0100"))
    var couleur := Color(String(reglages.get("couleur", "#2f6c78")))
    var est_taxi := bool(reglages.get("taxi", false))
    car.configurer(plaque, couleur, est_taxi, true)
    car.appliquer_reglages(reglages)
    add_child(car)
    car.position = position_depart
    car.rotation.y = cap_y
    car.memoriser_point_sur()
    car.habiller("taxi" if est_taxi else "berline", couleur, plaque, detaille)
    car.visible = bool(reglages.get("autoriser_voiture_stationnee", true))
    if car.collider != null:
        car.collider.disabled = not car.visible
    voitures.append(car)
    return car

func ajouter_voiture(car: CharacterBody3D) -> void:
    if car not in voitures:
        car.appliquer_reglages(reglages)
        voitures.append(car)

func est_en_conduite() -> bool:
    return is_instance_valid(_voiture_active) and is_instance_valid(_conducteur_actif)

func voiture_active() -> CharacterBody3D:
    return _voiture_active

func conducteur_actif() -> CharacterBody3D:
    return _conducteur_actif

func regler(donnees: Dictionary, detaille: bool = _detail_actif) -> void:
    reglages = donnees.duplicate(true)
    _detail_actif = detaille
    installer_commandes()
    var plaque := String(reglages.get("plaque", "VV 0100"))
    var couleur := Color(String(reglages.get("couleur", "#2f6c78")))
    var est_taxi := bool(reglages.get("taxi", false))
    var active_rue := bool(reglages.get("autoriser_voiture_stationnee", true))
    for i in voitures.size():
        var car := voitures[i]
        if not is_instance_valid(car):
            continue
        car.appliquer_reglages(reglages)
        if i == 0:
            car.habiller("taxi" if est_taxi else "berline", couleur, plaque, detaille)
            if not active_rue and car == _voiture_active:
                sortir(true)
            car.visible = active_rue
            if car.collider != null:
                car.collider.disabled = not active_rue

func voiture_proche(position_joueur: Vector3) -> CharacterBody3D:
    var limite := float(reglages.get("distance_entree", 3.2))
    var meilleure: CharacterBody3D = null
    var dist_min := limite + 0.001
    for car in voitures:
        if not is_instance_valid(car) or not car.visible or not car.autorisee or car.occupee:
            continue
        var d := Vector2(car.global_position.x - position_joueur.x, car.global_position.z - position_joueur.z).length()
        if absf(car.global_position.y - position_joueur.y) <= 2.2 and d < dist_min:
            dist_min = d
            meilleure = car
    return meilleure

func _signaler(texte: String, duree: float = 3.0) -> void:
    _message = texte
    _message_temps = duree
    if not texte.is_empty():
        retour_message.emit(texte)

func _mobilite_personnage(personnage: CharacterBody3D) -> float:
    if personnage == null:
        return 0.0
    if "condition" in personnage and personnage.condition != null and personnage.condition.has_method("mobility"):
        return float(personnage.condition.mobility())
    return 1.0

func _modele_personnage(personnage: CharacterBody3D) -> String:
    if personnage != null and "modele" in personnage:
        return String(personnage.modele)
    return ""

func entrer(conducteur: CharacterBody3D, voiture_cible: CharacterBody3D = null) -> Dictionary:
    if est_en_conduite():
        return {"ok": false, "raison": "Déjà au volant d'une voiture."}
    if not is_instance_valid(conducteur):
        return {"ok": false, "raison": "Aucun personnage actif."}
    var car := voiture_cible if is_instance_valid(voiture_cible) else voiture_proche(conducteur.global_position)
    if not is_instance_valid(car) or not car.visible:
        _signaler("Aucune voiture autorisée à proximité.")
        return {"ok": false, "raison": "Aucune voiture autorisée à proximité."}
    var dist := Vector2(car.global_position.x - conducteur.global_position.x, car.global_position.z - conducteur.global_position.z).length()
    var verif := Regles.peut_entrer(dist, car.autorisee, car.vitesse, _mobilite_personnage(conducteur), car.occupee, reglages)
    if not verif.ok:
        _signaler(String(verif.raison))
        return verif

    _voiture_active = car
    _conducteur_actif = conducteur
    car.occupee = true
    _conducteur_colliders.clear()
    for enfant in conducteur.find_children("*", "CollisionShape3D", true, false):
        if enfant is CollisionShape3D and not enfant.disabled:
            enfant.disabled = true
            _conducteur_colliders.append(enfant)
    conducteur.visible = false
    if "active" in conducteur:
        conducteur.active = false
    conducteur.velocity = Vector3.ZERO
    conducteur.global_position = car.global_position
    car.installer_conducteur(_modele_personnage(conducteur))
    car.animer_portiere()
    _camera_decalage_cap = 0.0
    _camera_tangage = -0.14
    _signaler("Au volant (%s)." % car.plate_id, 2.5)
    entree_voiture.emit(conducteur, car)
    return {"ok": true, "voiture": car, "raison": ""}

func sortir(forcer: bool = false) -> Dictionary:
    if not est_en_conduite():
        return {"ok": false, "raison": "Aucun véhicule conduit."}
    if not forcer:
        var verif := Regles.peut_sortir(_voiture_active.vitesse, reglages)
        if not verif.ok:
            _signaler(String(verif.raison))
            return verif

    var car := _voiture_active
    var conducteur := _conducteur_actif
    var excl: Array[RID] = [conducteur.get_rid()]
    var sortie: Dictionary = car.trouver_sortie(excl)
    var pos_sortie: Vector3 = sortie.position

    car.retirer_conducteur()
    car.animer_portiere()
    car.occupee = false
    car.vitesse = 0.0
    car.velocity = Vector3.ZERO

    conducteur.global_position = pos_sortie
    conducteur.velocity = Vector3.ZERO
    if "direction" in conducteur:
        conducteur.direction = wrapf(car.rotation.y + PI, -PI, PI)
    conducteur.visible = true
    if "active" in conducteur:
        conducteur.active = true
    for col in _conducteur_colliders:
        if is_instance_valid(col):
            col.disabled = false
    _conducteur_colliders.clear()
    conducteur.reset_physics_interpolation()

    _voiture_active = null
    _conducteur_actif = null
    _signaler("Sorti de la voiture.", 2.0)
    sortie_voiture.emit(conducteur, car)
    return {"ok": true, "position": pos_sortie, "cote": int(sortie.cote), "raison": ""}

func debloquer_active(forcer: bool = false) -> Dictionary:
    if not est_en_conduite():
        return {"ok": false, "raison": "Aucune voiture en cours de conduite."}
    var excl: Array[RID] = [_conducteur_actif.get_rid()]
    var res: Dictionary = _voiture_active.debloquer(forcer, excl)
    _signaler(String(res.get("raison", "")), 2.5)
    if res.ok:
        _conducteur_actif.global_position = _voiture_active.global_position
        voiture_debloquee.emit(_voiture_active, String(res.raison))
    return res

func tick(
    delta: float,
    conducteur_courant: CharacterBody3D,
    humidite: float = 0.0,
    nuit: bool = false,
    commandes_injectees: Dictionary = {}
) -> Dictionary:
    var dt := maxf(0.0, delta)
    _message_temps = maxf(0.0, _message_temps - dt)
    if _message_temps == 0.0:
        _message = ""

    var zm := float(reglages.get("zone_morte_manette", 0.15))
    var commandes := Regles.lire_commandes(zm) if commandes_injectees.is_empty() else Regles.normaliser_commandes(commandes_injectees, zm)
    var action_effectuee := ""

    if bool(commandes.entrer_sortir):
        if est_en_conduite():
            var s := sortir()
            action_effectuee = "sortie" if s.ok else "sortie_refusee"
        else:
            var e := entrer(conducteur_courant)
            action_effectuee = "entree" if e.ok else "entree_refusee"

    if est_en_conduite() and bool(commandes.debloquer):
        var d := debloquer_active(false)
        if d.ok:
            action_effectuee = "deblocage_manuel"

    if est_en_conduite():
        _dernier_frein_main = bool(commandes.frein_main)
        _camera_decalage_cap = wrapf(_camera_decalage_cap - float(commandes.camera_x) * dt * 2.0, -PI, PI)
        _camera_tangage = clampf(_camera_tangage + float(commandes.camera_y) * dt * 1.4, -0.65, 0.25)
    else:
        _dernier_frein_main = false

    for car in voitures:
        if not is_instance_valid(car) or not car.visible:
            continue
        var cmd_car := commandes if car == _voiture_active else {"gaz": 0.0, "frein": 0.0, "direction": 0.0, "frein_main": true}
        var pas: Dictionary = car.piloter(cmd_car, dt, humidite, nuit)
        if car == _voiture_active:
            _conducteur_actif.global_position = car.global_position
            var blocage: Dictionary = pas.blocage
            if bool(blocage.get("declencher_auto", false)):
                var auto_res := debloquer_active(false)
                if auto_res.ok:
                    action_effectuee = "deblocage_auto"

    return {
        "en_conduite": est_en_conduite(),
        "action": action_effectuee,
        "hud": indicateurs_hud(),
    }

func mettre_a_jour_camera(camera: Camera3D, delta: float, commande_souris: Vector2 = Vector2.ZERO) -> bool:
    if camera == null or not est_en_conduite():
        return false
    _camera_decalage_cap = wrapf(_camera_decalage_cap - commande_souris.x * 0.003, -PI, PI)
    _camera_tangage = clampf(_camera_tangage - commande_souris.y * 0.0025, -0.65, 0.25)
    var calc := Regles.calculer_camera(
        _voiture_active.global_position,
        _voiture_active.rotation.y,
        _voiture_active.vitesse,
        _camera_decalage_cap,
        _camera_tangage,
        delta,
        reglages
    )
    _camera_decalage_cap = float(calc.decalage_cap)
    var cible: Vector3 = calc.cible
    var desiree: Vector3 = calc.position
    if is_inside_tree():
        var space := get_world_3d().direct_space_state
        if space != null:
            var q := PhysicsRayQueryParameters3D.create(cible, desiree, 1, [_voiture_active.get_rid(), _conducteur_actif.get_rid()])
            var hit := space.intersect_ray(q)
            if not hit.is_empty():
                desiree = hit.position + (cible - hit.position).normalized() * 0.30
    camera.global_position = desiree
    camera.look_at(cible, Vector3.UP)
    return true

func indice_hud(conducteur_courant: CharacterBody3D) -> String:
    if est_en_conduite():
        var blocage: Dictionary = _voiture_active.etat_blocage()
        if bool(blocage.get("bloquee", false)):
            return "Retour / Back  Débloquer la voiture   •   F / Y  Sortir"
        return "F / Y  Sortir   •   Espace / B  Frein à main   •   Retour / Back  Débloquer"
    if is_instance_valid(conducteur_courant):
        var proche := voiture_proche(conducteur_courant.global_position)
        if proche != null:
            return "F / Y  Monter dans la voiture (%s)" % proche.plate_id
    return ""

func indicateurs_hud() -> Dictionary:
    if not est_en_conduite():
        return {"en_conduite": false, "vitesse_kmh": 0, "rapport": "N", "freinage": false, "frein_main": false, "bloquee": false, "message": _message}
    var blocage: Dictionary = _voiture_active.etat_blocage()
    return {
        "en_conduite": true,
        "vitesse_kmh": roundi(absf(_voiture_active.vitesse) * 3.6),
        "rapport": _voiture_active.rapport,
        "freinage": _voiture_active.feux_stop,
        "frein_main": _dernier_frein_main,
        "bloquee": bool(blocage.get("bloquee", false)),
        "message": _message,
    }
