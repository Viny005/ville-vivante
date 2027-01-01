extends CharacterBody3D
## Voiture jouable originale (avant local +Z, gauche conducteur +X).
## Compatible avec vehicle_damage.gd et vehicule_realiste.gd, avec maillage de
## repli léger et reprise physique après blocage ou retournement.
signal debloquee(raison: String)

const Damage = preload("res://vehicle_damage.gd")
const Realiste = preload("res://vehicule_realiste.gd")
const Reglages = preload("res://conduite/reglages.gd")
const Regles = preload("res://conduite/regles.gd")

const HALF_LENGTH := 2.18
const HALF_WIDTH := 0.92
const WHEEL_RADIUS := 0.33
const GRAVITE := 22.0
const VITESSE_IMPACT_REF := 11.0
const TAILLE_COLLIDER := Vector3(1.84, 1.42, 4.36)

var damage = Damage.new()
var realiste: Node3D
var carrosserie: Node3D
var collider: CollisionShape3D
var coat: StandardMaterial3D
var brake_material: StandardMaterial3D
var reverse_material: StandardMaterial3D
var plate_labels: Array[Label3D] = []
var taxi_sign: Array[Node3D] = []
var front_lights: Array[MeshInstance3D] = []
var rear_lights: Array[MeshInstance3D] = []
var wheels: Array[Node3D] = []
var wheel_pivots: Array[Node3D] = []
var aspect: Dictionary = {}

var plate_id := "VV 0100"
var is_taxi := false
var autorisee := true
var occupee := false
var solidite := 1.0
var vitesse := 0.0
var braquage := 0.0
var feux_stop := false
var feux_recul := false
var rapport := "N"
var contact_latched := false
var reglages: Dictionary = Reglages.defaults()

var _tangage := 0.0
var _roulis := 0.0
var _ouverture_porte := 0.0
var _porte_cible := 0.0
var _porte_timer := 0.0
var _dernier_point_sur := Vector3.ZERO
var _dernier_cap_sur := 0.0
var _a_point_sur := false
var _etat_blocage := {
    "temps_bloque": 0.0,
    "temps_retourne": 0.0,
    "recharge_restante": 0.0,
    "est_retourne": false,
    "est_coince": false,
    "bloquee": false,
    "peut_debloquer": true,
    "declencher_auto": false,
}

func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var inst := MeshInstance3D.new()
    inst.mesh = mesh
    inst.material_override = mat
    inst.position = at
    parent.add_child(inst)
    return inst

func _tire(parent: Node3D, radius: float, width: float, mat: Material, offset := 0.0) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = width
    mesh.radial_segments = 20
    var inst := MeshInstance3D.new()
    inst.mesh = mesh
    inst.material_override = mat
    inst.position = Vector3(offset, 0.0, 0.0)
    inst.rotation.z = PI * 0.5
    parent.add_child(inst)

func configurer(id: String, peinture: Color, est_taxi: bool, autorisation: bool = true) -> void:
    plate_id = id
    is_taxi = est_taxi
    autorisee = autorisation
    name = id.replace(" ", "_")
    collision_layer = 1
    collision_mask = 3
    floor_max_angle = deg_to_rad(45.0)
    floor_snap_length = 0.25

    var shape := BoxShape3D.new()
    shape.size = TAILLE_COLLIDER
    collider = CollisionShape3D.new()
    collider.shape = shape
    collider.position.y = 0.84
    add_child(collider)

    carrosserie = Node3D.new()
    carrosserie.name = "Carrosserie"
    add_child(carrosserie)

    coat = _mat(peinture, 0.34, 0.28)
    var dark := _mat(Color("#242a2c"), 0.79)
    var rubber := _mat(Color("#202020"), 0.94)
    var glass := _mat(Color("#293c45"), 0.19, 0.25)
    var chrome := _mat(Color("#a6abae"), 0.28, 0.65)
    var light := _mat(Color("#e9e9dc"), 0.21)
    brake_material = _mat(Color("#7d2525"), 0.35)
    brake_material.emission_enabled = true
    brake_material.emission = Color("#d63026")
    brake_material.emission_energy_multiplier = 0.12
    reverse_material = _mat(Color("#dcdad0"), 0.30)
    reverse_material.emission_enabled = true
    reverse_material.emission = Color("#fff8e6")
    reverse_material.emission_energy_multiplier = 0.0

    # Silhouette simple (repli au loin ou sans modèles détaillés).
    _box(carrosserie, Vector3(0.0, 0.66, 0.0), Vector3(1.80, 0.66, 4.30), coat)
    _box(carrosserie, Vector3(0.0, 1.24, -0.08), Vector3(1.42, 0.50, 2.20), glass)
    _box(carrosserie, Vector3(0.0, 1.49, -0.08), Vector3(1.32, 0.07, 1.45), coat)
    _box(carrosserie, Vector3(0.0, 0.45, 2.15), Vector3(1.48, 0.12, 0.10), dark)
    _box(carrosserie, Vector3(0.0, 0.44, -2.15), Vector3(1.50, 0.12, 0.10), dark)

    for z_val: float in [1.32, -1.32]:
        for side: float in [1.0, -1.0]:
            var pivot := Node3D.new()
            pivot.position = Vector3(side * 0.83, WHEEL_RADIUS, z_val)
            add_child(pivot)
            wheel_pivots.append(pivot)
            var wheel := Node3D.new()
            pivot.add_child(wheel)
            _tire(wheel, WHEEL_RADIUS, 0.23, rubber)
            _tire(wheel, 0.21, 0.024, chrome, side * 0.12)
            wheels.append(wheel)

    for side: float in [-1.0, 1.0]:
        front_lights.append(_box(carrosserie, Vector3(side * 0.58, 0.73, 2.15), Vector3(0.42, 0.17, 0.05), light))
        rear_lights.append(_box(carrosserie, Vector3(side * 0.61, 0.80, -2.15), Vector3(0.40, 0.18, 0.05), brake_material))
        _box(carrosserie, Vector3(side * 0.34, 0.80, -2.16), Vector3(0.14, 0.14, 0.04), reverse_material)

    for facing: float in [-1.0, 1.0]:
        _box(carrosserie, Vector3(0.0, 0.51, 2.19 * facing), Vector3(0.38, 0.12, 0.03), light)
        var plate := Label3D.new()
        plate.text = plate_id
        plate.font_size = 32
        plate.pixel_size = 0.002
        plate.modulate = Color("#182021")
        plate.outline_size = 0
        plate.position = Vector3(0.0, 0.51, 2.21 * facing)
        plate.rotation.y = 0.0 if facing > 0.0 else PI
        carrosserie.add_child(plate)
        plate_labels.append(plate)

    taxi_sign.append(_box(carrosserie, Vector3(0.0, 1.59, 0.0), Vector3(0.45, 0.14, 0.26), _mat(Color("#e9d57d"), 0.5)))
    for facing: float in [-1.0, 1.0]:
        var sign_label := Label3D.new()
        sign_label.text = "TAXI"
        sign_label.font_size = 40
        sign_label.pixel_size = 0.0025
        sign_label.outline_size = 0
        sign_label.modulate = Color("#242b29")
        sign_label.position = Vector3(0.0, 1.59, 0.135 * facing)
        sign_label.rotation.y = 0.0 if facing > 0.0 else PI
        carrosserie.add_child(sign_label)
        taxi_sign.append(sign_label)
    for node in taxi_sign:
        node.visible = is_taxi

func habiller(modele: String, peinture: Color, plaque: String, detaille: bool) -> void:
    plate_id = plaque
    is_taxi = modele == "taxi"
    if coat != null:
        coat.albedo_color = peinture
    for label in plate_labels:
        label.text = plaque
    for node in taxi_sign:
        node.visible = is_taxi
    var voulu := {"modele": modele, "peinture": peinture, "plaque": plaque} if detaille else {}
    if voulu == aspect:
        return
    aspect = voulu
    if realiste != null:
        realiste.queue_free()
        realiste = null
    _montrer_simple(true)
    if voulu.is_empty() or not Realiste.disponible(modele):
        return
    var essai: Node3D = Realiste.new()
    carrosserie.add_child(essai)
    if not essai.installer(modele, peinture, plaque):
        essai.queue_free()
        return
    realiste = essai
    _montrer_simple(false)
    refresh_damage()

func _montrer_simple(montre: bool) -> void:
    for child in carrosserie.get_children():
        if child == realiste:
            continue
        var noeuds := child.find_children("*", "GeometryInstance3D", true, false)
        noeuds.append(child)
        for node in noeuds:
            if node is GeometryInstance3D:
                node.layers = 1 if montre else 0
    for pivot in wheel_pivots:
        for node in pivot.find_children("*", "GeometryInstance3D", true, false):
            if node is GeometryInstance3D:
                node.layers = 1 if montre else 0

func montrer_detail(proche: bool) -> void:
    if realiste == null or realiste.visible == proche:
        return
    realiste.visible = proche
    realiste.process_mode = Node.PROCESS_MODE_INHERIT if proche else Node.PROCESS_MODE_DISABLED
    _montrer_simple(not proche)

func installer_conducteur(modele_personnage: String) -> void:
    retirer_conducteur()
    if realiste != null and not modele_personnage.is_empty():
        realiste.asseoir(modele_personnage)

func retirer_conducteur() -> void:
    if realiste != null and realiste.conducteur != null:
        realiste.conducteur.queue_free()
        realiste.conducteur = null

func animer_portiere() -> void:
    _porte_cible = 1.0
    _porte_timer = 0.55

func appliquer_reglages(r: Dictionary) -> void:
    reglages = r.duplicate(true)
    solidite = maxf(0.25, float(reglages.get("solidite", 100)) / 100.0)

func refresh_damage() -> void:
    for lamp in front_lights:
        lamp.visible = damage.level(&"front") < 0.72
    for lamp in rear_lights:
        lamp.visible = damage.level(&"rear") < 0.72
    if realiste != null:
        for zone in Damage.ZONES:
            realiste.appliquer_degats(zone, damage.level(zone))

func apply_impact(local_point: Vector3, intensity: float) -> bool:
    if not damage.apply_impact(local_point, intensity / solidite):
        return false
    refresh_damage()
    return true

func register_contact(local_point: Vector3, intensity: float) -> bool:
    if contact_latched or not apply_impact(local_point, intensity):
        return false
    contact_latched = true
    return true

func repair_damage() -> void:
    damage.repair()
    contact_latched = false
    refresh_damage()

func restore_damage(state: Dictionary) -> bool:
    if not damage.restore(state):
        return false
    contact_latched = false
    refresh_damage()
    return true

func etat_blocage() -> Dictionary:
    return _etat_blocage.duplicate()

func simuler_renversement(angle_z: float = PI) -> void:
    rotation.z = angle_z
    vitesse = 0.0
    velocity = Vector3.ZERO

func memoriser_point_sur() -> void:
    _dernier_point_sur = global_position
    _dernier_cap_sur = rotation.y
    _a_point_sur = true

func piloter(commandes: Dictionary, delta: float, humidite: float = 0.0, nuit: bool = false) -> Dictionary:
    var dt := maxf(0.0, delta)
    if not _a_point_sur and is_inside_tree():
        memoriser_point_sur()

    var avant_pos := global_position
    var up_y := global_transform.basis.y.y
    var retourne := up_y < Regles.SEUIL_RETOURNEMENT_Y

    var dyn := Regles.calculer_dynamique(
        {"vitesse": vitesse, "braquage": braquage},
        commandes if occupee and not retourne else {"gaz": 0.0, "frein": 0.0, "direction": 0.0, "frein_main": not occupee},
        dt,
        humidite,
        damage.speed_factor(),
        reglages
    )
    vitesse = float(dyn.vitesse)
    braquage = float(dyn.braquage)
    feux_stop = bool(dyn.feux_stop)
    feux_recul = bool(dyn.feux_recul)
    rapport = String(dyn.rapport)

    if not retourne:
        rotation.y = wrapf(rotation.y + float(dyn.vitesse_lacet) * dt, -PI, PI)

    var avant_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
    var gauche_dir := Vector3(cos(rotation.y), 0.0, -sin(rotation.y))
    var vitesse_lat := Vector3(velocity.x, 0.0, velocity.z).dot(gauche_dir)
    var amortissement_lat := lerpf(5.0, 14.0, float(dyn.adherence)) * (0.45 if bool(commandes.get("frein_main", false)) else 1.0)
    vitesse_lat = move_toward(vitesse_lat, 0.0, amortissement_lat * dt)
    var horiz := avant_dir * vitesse + gauche_dir * vitesse_lat
    velocity.x = horiz.x
    velocity.z = horiz.z
    velocity.y = 0.0 if is_on_floor() else maxf(velocity.y - GRAVITE * dt, -28.0)

    var vitesse_avant_collision := vitesse
    move_and_slide()

    var en_collision := false
    var max_intensite := 0.0
    var point_impact := Vector3.ZERO
    var objet_heurte: Object = null
    for i in get_slide_collision_count():
        var col := get_slide_collision(i)
        var normale := col.get_normal()
        if normale.y > 0.65:
            continue
        en_collision = true
        var rel := avant_dir * vitesse_avant_collision - col.get_collider_velocity()
        var impact_v := maxf(0.0, -rel.dot(normale))
        var intensite := clampf(impact_v / VITESSE_IMPACT_REF, 0.0, 1.0)
        if intensite > max_intensite:
            max_intensite = intensite
            point_impact = col.get_position()
            objet_heurte = col.get_collider()

    var vitesse_reelle := Vector3(velocity.x, 0.0, velocity.z).dot(avant_dir)
    if en_collision:
        vitesse = vitesse_reelle
        if max_intensite >= 0.12 and register_contact(to_local(point_impact), max_intensite):
            if is_instance_valid(objet_heurte) and objet_heurte.has_method("register_contact"):
                objet_heurte.register_contact(objet_heurte.to_local(point_impact), max_intensite)
            elif is_instance_valid(objet_heurte) and objet_heurte.has_method("apply_incident") and max_intensite > 0.26:
                objet_heurte.apply_incident(1 if max_intensite < 0.55 else 2 if max_intensite < 0.85 else 3)
    else:
        var dist_parcourue := Vector2(global_position.x - avant_pos.x, global_position.z - avant_pos.z).length()
        if dist_parcourue > 0.04:
            contact_latched = false

    var deplacement := Vector2(global_position.x - avant_pos.x, global_position.z - avant_pos.z).length()
    if not en_collision and not retourne and is_on_floor() and deplacement > 0.02:
        memoriser_point_sur()

    var commande_active := float(commandes.get("gaz", 0.0)) > 0.1 or float(commandes.get("frein", 0.0)) > 0.1
    _etat_blocage = Regles.evaluer_blocage(
        _etat_blocage,
        occupee,
        commande_active,
        deplacement,
        global_transform.basis.y.y,
        en_collision,
        dt,
        reglages
    )

    _animer(deplacement * (1.0 if vitesse >= 0.0 else -1.0), float(dyn.tangage_cible), float(dyn.roulis_cible), nuit, dt)
    return {
        "deplacement": deplacement,
        "en_collision": en_collision,
        "vitesse": vitesse,
        "blocage": _etat_blocage.duplicate(),
    }

func _animer(distance_signee: float, tangage_cible: float, roulis_cible: float, nuit: bool, dt: float) -> void:
    var lissage := 1.0 - exp(-10.0 * dt)
    _tangage = lerpf(_tangage, tangage_cible, lissage)
    _roulis = lerpf(_roulis, roulis_cible, lissage)
    if carrosserie != null:
        carrosserie.rotation.x = _tangage
        carrosserie.rotation.z = _roulis
    for i in wheel_pivots.size():
        if i < 2:
            wheel_pivots[i].rotation.y = braquage
    for w in wheels:
        w.rotate_x(distance_signee / WHEEL_RADIUS)
    if brake_material != null:
        brake_material.emission_energy_multiplier = 2.0 if feux_stop else (0.5 if nuit else 0.12)
    if reverse_material != null:
        reverse_material.emission_energy_multiplier = 1.6 if feux_recul else 0.0
    if realiste != null:
        realiste.rouler(distance_signee, braquage)
        realiste.regler_feux(feux_stop, nuit)
        if _porte_timer > 0.0:
            _porte_timer = maxf(0.0, _porte_timer - dt)
            if _porte_timer == 0.0:
                _porte_cible = 0.0
        _ouverture_porte = move_toward(_ouverture_porte, _porte_cible, dt * 4.5)
        if realiste.piece("porte_avant_g") != null:
            realiste.ouvrir("porte_avant_g", _ouverture_porte)

func _espace_libre_boite(transform_test: Transform3D, exclusions: Array[RID]) -> bool:
    if not is_inside_tree():
        return true
    var space := get_world_3d().direct_space_state
    if space == null:
        return true
    var shape := BoxShape3D.new()
    shape.size = TAILLE_COLLIDER * Vector3(0.94, 0.88, 0.94)
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = shape
    q.transform = Transform3D(transform_test.basis, transform_test.origin + Vector3(0.0, 0.92, 0.0))
    q.collision_mask = 3
    q.exclude = exclusions
    return space.intersect_shape(q, 1).is_empty()

func _sol_sous(point: Vector3, exclusions: Array[RID]) -> Dictionary:
    if not is_inside_tree():
        return {"ok": true, "y": point.y}
    var space := get_world_3d().direct_space_state
    if space == null:
        return {"ok": true, "y": point.y}
    var depart := Vector3(point.x, point.y + 1.8, point.z)
    var arrivee := Vector3(point.x, point.y - 3.0, point.z)
    var q := PhysicsRayQueryParameters3D.create(depart, arrivee, 1, exclusions)
    var hit := space.intersect_ray(q)
    if hit.is_empty():
        return {"ok": false, "y": point.y}
    return {"ok": true, "y": float(hit.position.y)}

## Reprend la voiture après un retournement ou un blocage contre un obstacle.
func debloquer(forcer: bool = false, exclusions_extra: Array[RID] = []) -> Dictionary:
    if not forcer and not bool(_etat_blocage.get("peut_debloquer", true)):
        return {"ok": false, "raison": "Patiente un instant avant une nouvelle reprise."}
    var exclusions: Array[RID] = [get_rid()]
    exclusions.append_array(exclusions_extra)
    var point_sur := _dernier_point_sur if _a_point_sur else global_position
    var cap_sur := _dernier_cap_sur if _a_point_sur else rotation.y
    var candidats := Regles.points_deblocage_candidats(global_position, rotation.y, point_sur, cap_sur)
    var choisi: Dictionary = {}
    for c in candidats:
        var pos: Vector3 = c.position
        var cap: float = float(c.cap)
        var sol := _sol_sous(pos, exclusions)
        if not sol.ok:
            continue
        var pose := Vector3(pos.x, float(sol.y) + 0.06, pos.z)
        var tr := Transform3D(Basis(Vector3.UP, cap), pose)
        if _espace_libre_boite(tr, exclusions):
            choisi = {"position": pose, "cap": cap}
            break
    if choisi.is_empty():
        var pose_secours := Vector3(point_sur.x, maxf(point_sur.y, 0.035) + 0.12, point_sur.z)
        choisi = {"position": pose_secours, "cap": cap_sur}

    var raison := "Voiture redressée." if bool(_etat_blocage.get("est_retourne", false)) else "Voiture dégagée."
    global_position = choisi.position
    rotation = Vector3(0.0, float(choisi.cap), 0.0)
    vitesse = 0.0
    braquage = 0.0
    velocity = Vector3.ZERO
    contact_latched = false
    reset_physics_interpolation()
    _etat_blocage = {
        "temps_bloque": 0.0,
        "temps_retourne": 0.0,
        "recharge_restante": float(reglages.get("recharge_deblocage", 3.0)),
        "est_retourne": false,
        "est_coince": false,
        "bloquee": false,
        "peut_debloquer": false,
        "declencher_auto": false,
    }
    debloquee.emit(raison)
    return {"ok": true, "raison": raison, "position": global_position, "cap": rotation.y}

## Cherche une position au sol libre d'obstacle pour faire descendre le joueur.
func trouver_sortie(exclusions_extra: Array[RID] = []) -> Dictionary:
    var exclusions: Array[RID] = [get_rid()]
    exclusions.append_array(exclusions_extra)
    var transform_droit := Transform3D(Basis(Vector3.UP, rotation.y), global_position)
    var candidats := Regles.points_sortie_candidats(transform_droit)
    var space := get_world_3d().direct_space_state if is_inside_tree() else null
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.30
    capsule.height = 1.76

    for i in candidats.size():
        var p := candidats[i]
        var sol := _sol_sous(p, exclusions)
        var y_sol: float = float(sol.y) + 0.05 if sol.ok else maxf(p.y, global_position.y + 0.05)
        var point_final := Vector3(p.x, y_sol, p.z)
        if space == null:
            return {"ok": true, "position": point_final, "cote": i}
        var q := PhysicsShapeQueryParameters3D.new()
        q.shape = capsule
        q.transform = Transform3D(Basis.IDENTITY, point_final + Vector3(0.0, 0.92, 0.0))
        q.collision_mask = 1
        q.exclude = exclusions
        if space.intersect_shape(q, 1).is_empty():
            return {"ok": true, "position": point_final, "cote": i}
    return {"ok": true, "position": global_position + Vector3(0.0, 1.85, 0.0), "cote": candidats.size() - 1}

func instantane() -> Dictionary:
    return {
        "plate_id": plate_id,
        "position": [global_position.x, global_position.y, global_position.z],
        "cap": rotation.y,
        "autorisee": autorisee,
        "degats": damage.snapshot(),
    }

func restaurer(etat: Dictionary) -> bool:
    var pos: Variant = etat.get("position")
    var cap: Variant = etat.get("cap")
    var deg: Variant = etat.get("degats")
    if not (pos is Array) or pos.size() != 3 or not (cap is float or cap is int) or not is_finite(float(cap)):
        return false
    for c in pos:
        if not (c is float or c is int) or not is_finite(float(c)):
            return false
    if not (deg is Dictionary):
        return false
    var deg_normalise := {}
    for zone in Damage.ZONES:
        var cle_str := String(zone)
        if deg.has(zone):
            deg_normalise[zone] = deg[zone]
        elif deg.has(cle_str):
            deg_normalise[zone] = deg[cle_str]
        else:
            return false
    if not restore_damage(deg_normalise):
        return false
    global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
    rotation = Vector3(0.0, float(cap), 0.0)
    vitesse = 0.0
    velocity = Vector3.ZERO
    autorisee = bool(etat.get("autorisee", autorisee))
    memoriser_point_sur()
    return true
