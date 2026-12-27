extends CharacterBody3D
## Véhicule générique original, sans marque. Avant local +Z.
## Les volumes profilés sont des maillages réels ; pas de texture de voiture externe.
const Damage = preload("res://vehicle_damage.gd")
const Realiste = preload("res://vehicule_realiste.gd")
const Gabarits = preload("res://gabarits.gd")
var genre := Gabarits.DEFAUT
var demi_longueur := HALF_LENGTH
var demi_largeur := HALF_WIDTH
var rayon_roue := WHEEL_RADIUS
var damage = Damage.new()
var realiste: Node3D
var aspect: Dictionary = {}
var coat: StandardMaterial3D
var plate_labels: Array[Label3D] = []
var taxi_sign: Array[Node3D] = []
var contact_latched := false
var shell_parts: Array[Dictionary] = []
var trim_positions: Dictionary = {}
var front_lights: Array[MeshInstance3D] = []
var rear_lights: Array[MeshInstance3D] = []
var wheels: Array[Node3D] = []
var brake_material: StandardMaterial3D
var plate_id := ""
var speed := 0.0
var direction := 1.0
var lane := 0.0
var is_taxi := false
var solidite := 1.0   ## réglage F2 : 2.0 = deux fois moins de dégâts
## Hors de la rue, faute de place libre : invisible, sans collision, ignoré.
var en_attente := false
var passagers := true   ## un client derrière le conducteur des motos-taxis
const CLIENTS := ["passante_estelle","passante_nadine","passant_armand"]
const HALF_LENGTH := 2.18
const HALF_WIDTH := .92
const WHEEL_RADIUS := .33

func attendre(oui: bool) -> void:
    if oui==en_attente:
        return
    en_attente = oui
    visible = not oui
    speed = 0.0
    for enfant in find_children("*","CollisionShape3D",true,false):
        enfant.disabled = oui

## Léger cap vers la nouvelle ligne pendant un écart, puis retour dans l'axe.
func orienter(lateral: float, avance: float) -> void:
    var voulu := clampf(atan2(lateral*direction,maxf(avance,.0001)),-.22,.22) if avance>.002 else 0.0
    var base := 0.0 if direction>0 else PI
    var actuel := wrapf(rotation.y-base,-PI,PI)
    rotation.y = base+lerpf(actuel,voulu,.12)

func material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = color
    result.roughness = roughness
    result.metallic = metallic
    return result

func part(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = mat
    instance.position = at
    parent.add_child(instance)
    return instance

func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return part(parent,mesh,at,mat)

func tire(parent: Node3D, radius: float, width: float, mat: Material, offset := 0.0) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = width
    mesh.radial_segments = 24
    var node := part(parent,mesh,Vector3(offset,0,0),mat)
    node.rotation.z = PI/2

# Section Vector4(z, half width, bottom, top), octogonal for soft body edges.
func shell(sections: Array[Vector4], mat: Material) -> void:
    var node := part(self,make_shell(sections,mat),Vector3.ZERO,mat)
    shell_parts.append({"node":node,"sections":sections,"material":mat})

func make_shell(sections: Array[Vector4], mat: Material) -> ArrayMesh:
    var rings: Array = []
    for s in sections:
        var w := s.y
        var b := s.z
        var t := s.w
        var h := t-b
        rings.append(PackedVector3Array([
            Vector3(-w*.86,b,s.x),Vector3(w*.86,b,s.x),
            Vector3(w,b+h*.23,s.x),Vector3(w,t-h*.24,s.x),
            Vector3(w*.86,t,s.x),Vector3(-w*.86,t,s.x),
            Vector3(-w,t-h*.24,s.x),Vector3(-w,b+h*.23,s.x)]))
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(mat)
    for i in range(rings.size()-1):
        for j in 8:
            var k := (j+1)%8
            triangle(surface,rings[i][j],rings[i+1][j],rings[i+1][k])
            triangle(surface,rings[i][j],rings[i+1][k],rings[i][k])
    for j in range(1,7):
        triangle(surface,rings[0][0],rings[0][j],rings[0][j+1])
        var last: PackedVector3Array = rings[-1]
        triangle(surface,last[0],last[j+1],last[j])
    surface.generate_normals()
    surface.index()
    return surface.commit()

func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
    surface.add_vertex(damage.deform(a))
    surface.add_vertex(damage.deform(b))
    surface.add_vertex(damage.deform(c))

func configure(id: String, paint: Color, taxi: bool, lane_x: float, travel_direction: float,
        genre_voulu: String = Gabarits.DEFAUT) -> void:
    plate_id = id
    genre = genre_voulu
    var gabarit := Gabarits.de(genre)
    demi_longueur = gabarit.long
    demi_largeur = gabarit.large
    is_taxi = taxi and genre==Gabarits.DEFAUT
    lane = lane_x
    direction = travel_direction
    name = id.replace(" ","_")
    rotation.y = 0.0 if direction>0 else PI
    # Layer 1: characters already collide with scenery. Layer 2: protagonists.
    collision_layer = 1
    collision_mask = 3
    motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0*demi_largeur,gabarit.haut,2.0*demi_longueur)
    var collider := CollisionShape3D.new()
    collider.shape = shape
    collider.position.y = .13+float(gabarit.haut)*.5
    add_child(collider)
    coat = material(paint,.34,.28)
    if genre!=Gabarits.DEFAUT:
        rayon_roue = gabarit.rayon
        _silhouette_simple(gabarit)
        return
    var dark := material(Color("#242a2c"),.79)
    var rubber := material(Color("#202020"),.94)
    var glass := material(Color("#293c45"),.19,.25)
    var chrome := material(Color("#a6abae"),.28,.65)
    var light := material(Color("#e9e9dc"),.21)
    brake_material = material(Color("#7d2525"),.35)
    brake_material.emission_enabled = true
    brake_material.emission = Color("#d63026")
    brake_material.emission_energy_multiplier = .12
    shell([Vector4(-2.18,.64,.40,.88),Vector4(-2.01,.85,.31,.99),
        Vector4(-1.38,.92,.35,1.03),Vector4(-.50,.91,.36,1.06),
        Vector4(.65,.92,.36,1.04),Vector4(1.42,.89,.34,.94),
        Vector4(2.03,.82,.32,.82),Vector4(2.18,.62,.40,.75)],coat)
    # Cabin silhouette: angled windshield, rear window, continuous roof.
    shell([Vector4(-1.26,.69,.97,1.02),Vector4(-.73,.72,1.02,1.40),
        Vector4(-.42,.73,1.03,1.50),Vector4(.48,.73,1.03,1.49),
        Vector4(.94,.73,1.01,1.30),Vector4(1.27,.70,.97,1.02)],glass)
    shell([Vector4(-.62,.65,1.40,1.43),Vector4(-.41,.67,1.47,1.52),
        Vector4(.43,.67,1.46,1.52),Vector4(.67,.64,1.40,1.43)],coat)
    for side in [-1.0,1.0]:
        box(self,Vector3(side*.737,1.26,-.04),Vector3(.048,.48,.10),coat)
        box(self,Vector3(side*.92,.89,-.35),Vector3(.035,.047,.16),dark)
        box(self,Vector3(side*.92,.88,.61),Vector3(.035,.047,.16),dark)
        box(self,Vector3(side*.93,.53,0),Vector3(.035,.038,2.25),dark)
        box(self,Vector3(side*.91,1.10,.83),Vector3(.18,.15,.23),coat)
        box(self,Vector3(side*.91,1.10,.72),Vector3(.13,.11,.015),chrome)
        for z in [-1.32,1.32]:
            var wheel := Node3D.new()
            wheel.position = Vector3(side*.83,WHEEL_RADIUS,z)
            add_child(wheel)
            tire(wheel,WHEEL_RADIUS,.23,rubber)
            tire(wheel,.217,.024,chrome,side*.12)
            tire(wheel,.070,.035,dark,side*.137)
            for i in 5:
                var angle := i*TAU/5.0
                var spoke := box(wheel,Vector3(side*.135,cos(angle)*.118,sin(angle)*.118),Vector3(.018,.21,.045),dark)
                spoke.rotation.x = angle
            wheels.append(wheel)
        front_lights.append(box(self,Vector3(side*.58,.73,2.135),Vector3(.42,.17,.045),light))
        rear_lights.append(box(self,Vector3(side*.61,.80,-2.14),Vector3(.43,.19,.045),brake_material))
    box(self,Vector3(0,.63,2.16),Vector3(.69,.17,.05),dark)
    for y in [.58,.63,.68]:
        box(self,Vector3(0,y,2.19),Vector3(.63,.017,.024),chrome)
    box(self,Vector3(0,.45,2.15),Vector3(1.29,.08,.08),dark)
    box(self,Vector3(0,.44,-2.15),Vector3(1.34,.08,.08),dark)
    for facing in [-1.0,1.0]:
        box(self,Vector3(0,.51,2.19*facing),Vector3(.36,.115,.025),light)
        var plate := Label3D.new()
        plate.text = plate_id
        plate.font_size = 32
        plate.pixel_size = .002
        plate.modulate = Color("#182021")
        plate.outline_size = 0
        plate.position = Vector3(0,.51,2.208*facing)
        plate.rotation.y = 0 if facing>0 else PI
        add_child(plate)
        plate_labels.append(plate)
    taxi_sign.append(box(self,Vector3(0,1.59,0),Vector3(.45,.14,.26),material(Color("#e9d57d"),.5)))
    for facing in [-1.0,1.0]:
        var sign_label := Label3D.new()
        sign_label.text = "TAXI"
        sign_label.font_size = 40
        sign_label.pixel_size = .0025
        sign_label.outline_size = 0
        sign_label.modulate = Color("#242b29")
        sign_label.position = Vector3(0,1.59,.135*facing)
        sign_label.rotation.y = 0 if facing>0 else PI
        add_child(sign_label)
        taxi_sign.append(sign_label)
    for node in taxi_sign:
        node.visible = is_taxi
    # Fixations visuelles : ne pas déformer les roues, la capsule ou les nœuds
    # contenant un maillage de carrosserie déjà modifié par ses sommets.
    var shells: Array = shell_parts.map(func(entry): return entry.node)
    for child in get_children():
        if (child is MeshInstance3D or child is Label3D) and child not in shells:
            trim_positions[child] = child.position

## Volumes simples des autres genres : vus de loin, ou si le modèle détaillé est
## désactivé. Mêmes tableaux de roues et de feux que la voiture.
func _silhouette_simple(gabarit: Dictionary) -> void:
    var sombre := material(Color("#23282a"),.8)
    var gomme := material(Color("#202020"),.94)
    var clair := material(Color("#e9e9dc"),.21)
    var verre := material(Color("#293c45"),.19,.25)
    brake_material = material(Color("#7d2525"),.35)
    brake_material.emission_enabled = true
    brake_material.emission = Color("#d63026")
    brake_material.emission_energy_multiplier = .12
    var bout := demi_longueur
    if Gabarits.deux_roues(genre):
        var moto := genre=="moto_taxi"
        for z in ([-.62,.64] if moto else [-.50,.55]):
            _roue_simple(Vector3(0,rayon_roue,z),.10 if moto else .04,gomme)
        box(self,Vector3(0,.62,0),Vector3(.24 if moto else .05,.34 if moto else .10,.95),coat)
        box(self,Vector3(0,.84,-.28),Vector3(.24,.08,.62 if moto else .24),sombre)
        box(self,Vector3(0,1.04,.38),Vector3(.62,.05,.05),sombre)
        # Conducteur réduit à trois volumes.
        var tenue := material(Color("#5b6148"),.9)
        box(self,Vector3(0,1.16,-.20),Vector3(.38,.56,.24),tenue)
        box(self,Vector3(0,.80,.05),Vector3(.34,.18,.50),sombre)
        var tete := SphereMesh.new()
        tete.radius = .12
        tete.height = .25
        part(self,tete,Vector3(0,1.60,-.13),material(Color("#4a2f22"),.7))
        if moto:
            front_lights.append(box(self,Vector3(0,.92,.55),Vector3(.18,.18,.05),clair))
        rear_lights.append(box(self,Vector3(0,.72,-.80 if moto else -.86),Vector3(.12,.07,.04),brake_material))
    else:
        var camion := genre=="camion"
        for cote in [-1.0,1.0]:
            for z in ([-1.95,2.36] if camion else [-1.41,1.41]):
                _roue_simple(Vector3(cote*.82,rayon_roue,z),.25,gomme)
            front_lights.append(box(self,Vector3(cote*.68,.82,bout-.03),Vector3(.30,.18,.05),clair))
            rear_lights.append(box(self,Vector3(cote*.72,.84,-bout+.03),Vector3(.22,.18,.05),brake_material))
        if camion:
            box(self,Vector3(0,1.42,2.24),Vector3(2.0,1.78,1.66),coat)
            box(self,Vector3(0,1.78,2.30),Vector3(2.03,.62,1.60),verre)
            box(self,Vector3(0,.72,-.85),Vector3(.95,.22,4.4),sombre)
            box(self,Vector3(0,1.42,-.86),Vector3(2.06,.98,4.40),material(Color("#6b4a30"),.9))
        else:
            box(self,Vector3(0,.80,0),Vector3(1.90,.66,4.56),coat)
            box(self,Vector3(0,1.36,-.42),Vector3(1.60,.50,3.20),verre)
            box(self,Vector3(0,1.66,-.48),Vector3(1.50,.10,2.90),coat)
    if genre=="velo":
        return
    for sens in [-1.0,1.0]:
        if genre=="moto_taxi" and sens>0:
            continue
        var label := Label3D.new()
        label.text = plate_id
        label.font_size = 32
        label.pixel_size = .0012 if genre=="moto_taxi" else .002
        label.outline_size = 0
        label.modulate = Color("#182021")
        label.position = Vector3(0,.55,(bout+.02)*sens)
        label.rotation.y = 0.0 if sens>0 else PI
        add_child(label)
        plate_labels.append(label)

func _roue_simple(ou: Vector3, largeur: float, gomme: Material) -> void:
    var roue := Node3D.new()
    roue.position = ou
    add_child(roue)
    tire(roue,rayon_roue,largeur,gomme)
    wheels.append(roue)

## Aspect choisi dans l'atelier : modèle, couleur, plaque affichée, conducteur.
## plate_id reste l'identifiant stable du véhicule.
func habiller(modele: String, peinture: Color, plaque: String, conducteur: String, detaille: bool) -> void:
    is_taxi = modele=="taxi"
    coat.albedo_color = peinture
    for label in plate_labels:
        label.text = plaque
    for node in taxi_sign:
        node.visible = is_taxi
    var client := genre=="moto_taxi" and modele!=Gabarits.MOTO_PARTICULIERE and passagers and direction>0 and not conducteur.is_empty()
    var voulu := {"modele":modele,"peinture":peinture,"plaque":plaque,"conducteur":conducteur,"client":client} if detaille else {}
    if voulu==aspect:
        return
    aspect = voulu
    if realiste!=null:
        if realiste.figure!=null:
            realiste.figure.retirer()
        realiste.queue_free()
        realiste = null
    _montrer_simple(true)
    if voulu.is_empty() or not Realiste.disponible(modele):
        return
    var essai: Node3D = Realiste.new()
    add_child(essai)
    if not essai.installer(modele,peinture,plaque):
        essai.queue_free()
        return
    realiste = essai
    if not conducteur.is_empty():
        realiste.asseoir(conducteur)
        if client:
            realiste.prendre_passager(CLIENTS[plaque.hash()%CLIENTS.size()])
    realiste.alleger(modele)
    _montrer_simple(false)
    refresh_damage()

func _montrer_simple(montre: bool) -> void:
    # Par couche de rendu : « visible » garde son sens (phares cassés, enseigne).
    for child in get_children():
        if child==realiste or (realiste!=null and realiste.figure!=null and (child==realiste.figure or child in realiste.figure.occupants)):
            continue
        var noeuds := child.find_children("*","GeometryInstance3D",true,false)
        noeuds.append(child)
        for node in noeuds:
            if node is GeometryInstance3D:
                node.layers = 1 if montre else 0

func montrer_detail(proche: bool) -> void:
    # Conducteur descendu (panne, chute) : sa pose change, il reste un vrai personnage.
    proche = proche or (realiste!=null and realiste.figure!=null and realiste._descendu)
    if realiste==null or realiste.visible==proche:
        return
    realiste.visible = proche
    realiste.process_mode = Node.PROCESS_MODE_INHERIT if proche else Node.PROCESS_MODE_DISABLED
    if realiste.figure!=null:
        realiste.figure.actualiser()   # le même véhicule, en une seule pièce
    else:
        _montrer_simple(not proche)

func refresh_damage() -> void:
    for entry in shell_parts:
        entry.node.mesh = make_shell(entry.sections,entry.material)
    for node in trim_positions:
        node.position = damage.deform(trim_positions[node])
    for lamp in front_lights:
        lamp.visible = damage.level(&"front")<.72
    for lamp in rear_lights:
        lamp.visible = damage.level(&"rear")<.72
    if realiste!=null:
        for zone in Damage.ZONES:
            realiste.appliquer_degats(zone,damage.level(zone))

func apply_impact(local_point: Vector3, intensity: float) -> bool:
    # Ramener le point aux proportions de la voiture, repère des zones de dégâts.
    var repere := Vector3(local_point.x*HALF_WIDTH/demi_largeur,local_point.y,local_point.z*HALF_LENGTH/demi_longueur)
    if not damage.apply_impact(repere,intensity/solidite):
        return false
    refresh_damage()
    return true

func register_contact(local_point: Vector3, intensity: float) -> bool:
    if contact_latched or not apply_impact(local_point,intensity):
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

func animate(distance: float, braking: bool) -> void:
    for wheel in wheels:
        wheel.rotate_x(distance/rayon_roue)
    brake_material.emission_energy_multiplier = 1.8 if braking else .12
    if realiste!=null and (realiste.visible or realiste.figure!=null):
        realiste.rouler(distance)
        realiste.freiner(braking)
