extends CharacterBody3D
## Capsule physique, vêtements profilés et personnage articulé.
## Surfaces originales, générées sans ressources externes. Le modèle détaillé,
## facultatif, remplace seulement l'affichage quand la caméra est proche.

const Condition = preload("res://character_condition.gd")
var condition = Condition.new()
const Realiste = preload("res://personnage_realiste.gd")
var realiste: Node3D
var modele := ""
## Geste continu à l'arrêt (« Conversation » pour un groupe), puis geste bref.
var geste_continu := &"Repos"
var _geste_bref := &""
var _geste_reste := 0.0
var identity := ""
var active := false:
    set(valeur):
        active = valeur
        _synchroniser_suivi_camera()
var _cote_evitement := 0
var _camera_geree := false
var _derniere_camera_pos := Vector3.ZERO
var marche := 3.2   ## m/s, réglages F2 pour les protagonistes
var course := 5.6
var direction := 0.0
var figure: Node3D
var hips: Node3D
var head: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_shin: Node3D
var right_shin: Node3D
var left_foot: Node3D
var right_foot: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_forearm: Node3D
var right_forearm: Node3D
var phase := 0.0
var phone: Node3D
var _materials: Dictionary = {}
const HIP_HEIGHT := .91
const CAMERA_H_CIBLE := 1.53
const CAMERA_H_REGARD := 0.12
const CAMERA_MARGE_MUR := 0.22
const CAMERA_RAYON_MUR := 0.18
const CAMERA_RAYON_POTEAU := 0.50
const CAMERA_FLANC_RAYON := 0.30
const CAMERA_FLANC_CANDIDAT := 0.24
const POTEAU_LARGEUR_MAX := 0.60
const POTEAU_HAUTEUR_MIN := 0.45
const CAMERA_DECALAGES := [0.55, 0.80, 1.05, 1.35]
const CAMERA_RETRAITS := [0.60, 1.00, 1.45]
const CAMERA_DIST_MIN := 0.85
const CAMERA_SAUTS_MAX := 6

func _ready() -> void:
    _synchroniser_suivi_camera()

func _synchroniser_suivi_camera() -> void:
    var parent := get_parent()
    var suivre := active and parent != null and "camera" in parent and "camera_offset" in parent
    process_physics_priority = 10 if suivre else 0
    process_priority = 10 if suivre else 0
    set_physics_process(suivre)
    set_process(suivre)
    if not suivre:
        _cote_evitement = 0
        _camera_geree = false

func _physics_process(_delta: float) -> void:
    ajuster_camera_depuis_parent()

func _process(_delta: float) -> void:
    ajuster_camera_depuis_parent()

func configure(display_name: String, shirt: Color, pants: Color, skin: Color) -> void:
    identity = display_name
    name = display_name
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.30
    capsule.height = 1.76
    var collider := CollisionShape3D.new()
    collider.shape = capsule
    collider.position.y = .88
    add_child(collider)
    collision_layer = 2
    collision_mask = 1
    floor_snap_length = .25
    floor_max_angle = deg_to_rad(48)
    figure = Node3D.new()
    add_child(figure)
    hips = Node3D.new()
    hips.position.y = HIP_HEIGHT
    figure.add_child(hips)

    var broad := 1.08 if display_name == "Idriss" else .91 if display_name == "Nadia" else .96
    var hip_width := .175 if display_name == "Idriss" else .188
    var shoulder := .217 * broad

    # Les sections sont Vector4(hauteur, demi-largeur, demi-profondeur, centre Z).
    # Torse continu avec variations de largeur au niveau de la taille et des
    # omoplates. Les deux manches empiètent sur l'emmanchure du vêtement.
    profile(hips,Vector3.ZERO,[
        Vector4(-.100,hip_width*.88,.100,.006),
        Vector4(-.056,hip_width,.111,.008),
        Vector4(.012,hip_width*1.03,.115,.008),
        Vector4(.095,hip_width,.109,.002),
        Vector4(.128,hip_width*.95,.104,0)],pants)
    profile(hips,Vector3.ZERO,[
        Vector4(.066,hip_width*1.01,.108,.003),
        Vector4(.088,hip_width*1.04,.112,.003),
        Vector4(.126,.170*broad,.111,.004),
        Vector4(.177,.159*broad,.107,.005),
        Vector4(.215,.165*broad,.112,.007),
        Vector4(.292,.177*broad,.119,.009),
        Vector4(.365,.197*broad,.124,.011),
        Vector4(.417,.205*broad,.114,.015),
        Vector4(.463,shoulder,.091,.012),
        Vector4(.491,.167*broad,.075,.010),
        Vector4(.514,.092,.057,.003)],shirt)
    # Ourlet de t-shirt; couture au bord du col. Les coutures colorées sont
    # également de vrais maillages et apparaissent dans l'export.
    profile(hips,Vector3.ZERO,[
        Vector4(.069,hip_width*1.017,.109,.003),
        Vector4(.079,hip_width*1.040,.113,.003),
        Vector4(.088,hip_width*1.041,.113,.003)],shirt.darkened(.13))
    profile(hips,Vector3.ZERO,[
        Vector4(.505,.091,.066,.002),
        Vector4(.518,.078,.063,0),
        Vector4(.529,.070,.062,0)],shirt.darkened(.18))
    profile(hips,Vector3.ZERO,[
        Vector4(.504,.054,.052,0),
        Vector4(.545,.052,.049,-.003),
        Vector4(.590,.052,.048,-.006),
        Vector4(.614,.060,.060,-.004)],skin)

    head = Node3D.new()
    head.position.y = .578
    hips.add_child(head)
    sculpt_head(head,skin,display_name)

    # Une coupe de pantalon cohérente, chaque jambe réellement articulée.
    left_leg = joint(hips,Vector3(-hip_width*.57,-.050,.008))
    right_leg = joint(hips,Vector3(hip_width*.57,-.050,.008))
    left_shin = trouser_leg(left_leg,pants,1 if display_name == "Idriss" else 0)
    right_shin = trouser_leg(right_leg,pants,1 if display_name == "Idriss" else 0)
    left_foot = shoe(left_shin,pants)
    right_foot = shoe(right_shin,pants)
    # Poches arrière légèrement rapportées et coutures discrètes.
    for side in [-1,1]:
        var back_pocket := part(hips,Vector3(side*.096,.000,.109),Vector3(.099,.112,.007),pants.lightened(.045))
        back_pocket.rotation.z = side*.07
        var pocket_top := part(hips,Vector3(side*.096,.055,.114),Vector3(.102,.007,.006),pants.darkened(.17))
        pocket_top.rotation.z = side*.07
    # Épaule, coude, poignet et doigts. Le téléphone pivote avec la main.
    left_arm = joint(hips,Vector3(-shoulder,.456,.007))
    right_arm = joint(hips,Vector3(shoulder,.456,.007))
    left_forearm = arm(left_arm,shirt,skin,-1)
    right_forearm = arm(right_arm,shirt,skin,1)
    phone = joint(right_forearm,Vector3(0,-.301,-.059))
    part(phone,Vector3(0,.034,0),Vector3(.073,.142,.012),Color("#252b31"),.45)
    part(phone,Vector3(0,.034,.007),Vector3(.064,.128,.002),Color("#5a787d"),.25)
    part(phone,Vector3(0,.092,.009),Vector3(.021,.004,.001),Color("#151b21"),.5)
    phone.visible = false

## Change la tenue sans changer de personne : position, état et avancement restent.
func rhabiller(haut: Color, bas: Color, peau: Color) -> void:
    var nom_affiche := identity
    var orientation := figure.rotation
    var detail := modele
    for enfant in get_children():
        enfant.free()
    realiste = null
    modele = ""
    _materials.clear()
    configure(String(name),haut,bas,peau)
    identity = nom_affiche
    figure.rotation = orientation
    habiller(detail)

func joint(parent: Node3D, at: Vector3) -> Node3D:
    var node := Node3D.new()
    node.position = at
    parent.add_child(node)
    return node

func material(tint: Color, roughness: float) -> StandardMaterial3D:
    var key := str(tint.to_html()) + "_" + str(roughness)
    if not _materials.has(key):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = roughness
        _materials[key] = mat
    return _materials[key] as StandardMaterial3D

func part(parent: Node3D, at: Vector3, size: Vector3, tint: Color, roughness: float = .86) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material(tint,roughness)
    instance.position = at
    parent.add_child(instance)
    return instance

func rounded(parent: Node3D, at: Vector3, size: Vector3, tint: Color, roughness: float = .84) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radial_segments = 24
    mesh.rings = 12
    instance.mesh = mesh
    instance.scale = size
    instance.position = at
    instance.material_override = material(tint,roughness)
    parent.add_child(instance)
    return instance

func profile(parent: Node3D, at: Vector3, rings: Array, tint: Color, roughness: float = .86, slices: int = 24) -> MeshInstance3D:
    # Maillage elliptique profilé. SurfaceTool construit les normales lissées
    # et des UV; les indices sont dans l'ordre horaire utilisé par Godot.
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    for row in rings.size():
        var ring: Vector4 = rings[row]
        for j in slices + 1:
            var u := float(j)/slices
            var theta := u*TAU
            builder.set_uv(Vector2(u,float(row)/maxi(1,rings.size()-1)))
            builder.set_smooth_group(0)
            builder.add_vertex(Vector3(cos(theta)*ring.y,ring.x,sin(theta)*ring.z+ring.w))
    var stride := slices+1
    for i in rings.size()-1:
        for j in slices:
            var a := i*stride+j
            var b := (i+1)*stride+j
            builder.add_index(a)
            builder.add_index(a+1)
            builder.add_index(b)
            builder.add_index(a+1)
            builder.add_index(b+1)
            builder.add_index(b)
    # Fermer les extrémités, avec de petites surfaces planes orientées.
    var bottom: Vector4 = rings[0]
    var top: Vector4 = rings[-1]
    var offset := rings.size()*stride
    builder.set_uv(Vector2(.5,.5))
    builder.set_smooth_group(-1)
    builder.add_vertex(Vector3(0,bottom.x,bottom.w))
    builder.set_uv(Vector2(.5,.5))
    builder.set_smooth_group(-1)
    builder.add_vertex(Vector3(0,top.x,top.w))
    for j in slices:
        builder.add_index(offset)
        builder.add_index(j+1)
        builder.add_index(j)
        builder.add_index(offset+1)
        builder.add_index((rings.size()-1)*stride+j)
        builder.add_index((rings.size()-1)*stride+j+1)
    builder.generate_normals()
    var mesh := builder.commit()
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material(tint,roughness)
    node.position = at
    parent.add_child(node)
    return node

func sculpt_head(parent: Node3D, skin: Color, display_name: String) -> void:
    # Le visage est tourné vers -Z. Menton, mâchoire, joues, front et crâne.
    profile(parent,Vector3.ZERO,[
        Vector4(.004,.039,.037,-.020),
        Vector4(.024,.060,.054,-.014),
        Vector4(.045,.074,.071,-.004),
        Vector4(.080,.083,.086,-.005),
        Vector4(.120,.086,.091,0),
        Vector4(.153,.088,.090,.002),
        Vector4(.183,.082,.084,.007),
        Vector4(.215,.060,.064,.010),
        Vector4(.230,.028,.034,.009)],skin,.68,32)
    for side in [-1,1]:
        rounded(parent,Vector3(side*.086,.099,.009),Vector3(.036,.064,.034),skin.darkened(.02),.72)
        rounded(parent,Vector3(side*.092,.102,-.007),Vector3(.017,.036,.012),skin.darkened(.19),.76)
        rounded(parent,Vector3(side*.035,.133,-.082),Vector3(.037,.013,.012),Color("#d4c8b6"),.45)
        rounded(parent,Vector3(side*.035,.132,-.089),Vector3(.013,.012,.008),Color("#2b251e"),.42)
        var brow := rounded(parent,Vector3(side*.033,.149,-.081),Vector3(.046,.008,.009),Color("#30221d"))
        brow.rotation.z = side*.06
    rounded(parent,Vector3(0,.105,-.088),Vector3(.023,.055,.025),skin.lightened(.025),.72)
    rounded(parent,Vector3(0,.084,-.103),Vector3(.036,.025,.023),skin,.72)
    rounded(parent,Vector3(0,.046,-.078),Vector3(.060,.014,.014),skin.darkened(.21),.67)
    rounded(parent,Vector3(0,.036,-.074),Vector3(.048,.011,.013),skin.lightened(.045),.67)
    var hair := Color("#211b17")
    # Masse capillaire sombre et micro-boucles superposées sur le dessus.
    profile(parent,Vector3.ZERO,[
        Vector4(.138,.087,.078,.018),
        Vector4(.158,.090,.089,.009),
        Vector4(.187,.085,.084,.007),
        Vector4(.218,.068,.071,.008),
        Vector4(.241,.041,.045,.009),
        Vector4(.248,.010,.012,.011)],hair,.98,28)
    if display_name == "Idriss":
        # Coupe courte à silhouette régulière.
        for band in 4:
            var h := .187 + band*.013
            var radius := .073 * sqrt(maxf(.02,1.0-pow((h-.184)/.071,2)))
            for j in 17:
                var theta := float(j)/17*TAU+band*.36
                rounded(parent,Vector3(cos(theta)*radius,h,sin(theta)*radius+.007),Vector3(.022,.016,.022),hair.lightened(float((j+band)%3)*.018),.98)
    else:
        # Coiffures relevées, avec mèches groupées et chignon. Les mèches ne se
        # superposent pas au visage ni à la nuque du t-shirt.
        for j in 12:
            var theta := float(j)/12*TAU
            var point := Vector3(cos(theta)*.075,.193+sin(theta)*.015,sin(theta)*.072+.016)
            var twist := rounded(parent,point,Vector3(.026,.043,.028),hair.lightened(float(j%3)*.022),.96)
            twist.rotation.z = -cos(theta)*.42
        var bun_height := .242 if display_name == "Maya" else .181
        var bun_z := .082 if display_name == "Maya" else .093
        rounded(parent,Vector3(0,bun_height,bun_z),Vector3(.121,.112,.118),hair,.98)
        for j in 8:
            var theta := float(j)/8*TAU
            rounded(parent,Vector3(cos(theta)*.042,bun_height+sin(theta)*.036,bun_z+.039),Vector3(.041,.045,.043),hair.lightened(float(j%3)*.016),.98)
        rounded(parent,Vector3(0,bun_height+.009,bun_z-.048),Vector3(.088,.057,.027),Color("#352f37"),.91)
        for side in [-1,1]:
            rounded(parent,Vector3(side*.086,.068,-.006),Vector3(.014,.019,.012),Color("#b28a51"),.38)

func trouser_leg(top: Node3D, pants: Color, loose: int) -> Node3D:
    var w := 1.1 if loose == 1 else .98
    profile(top,Vector3.ZERO,[
        Vector4(-.428,.061*w,.062,.007),
        Vector4(-.406,.066*w,.065,-.004),
        Vector4(-.356,.073*w,.070,.009),
        Vector4(-.310,.073*w,.069,.004),
        Vector4(-.251,.077*w,.078,.010),
        Vector4(-.185,.083*w,.087,.012),
        Vector4(-.120,.085*w,.093,.017),
        Vector4(-.043,.083*w,.093,.014),
        Vector4(.035,.076*w,.083,.008)],pants)
    var knee := joint(top,Vector3(0,-.405,0))
    profile(knee,Vector3.ZERO,[
        Vector4(-.394,.048*w,.055,-.005),
        Vector4(-.378,.052*w,.061,-.008),
        Vector4(-.347,.051*w,.059,-.014),
        Vector4(-.315,.054*w,.064,-.004),
        Vector4(-.261,.057*w,.066,.007),
        Vector4(-.206,.062*w,.072,.012),
        Vector4(-.143,.064*w,.073,.014),
        Vector4(-.080,.060*w,.066,.007),
        Vector4(-.016,.063*w,.063,0),
        Vector4(.057,.061*w,.061,.003)],pants)
    profile(knee,Vector3.ZERO,[
        Vector4(-.386,.052*w,.061,-.008),
        Vector4(-.377,.053*w,.061,-.009),
        Vector4(-.369,.053*w,.062,-.009)],pants.darkened(.11))
    return knee

func shoe(shin: Node3D, pants: Color) -> Node3D:
    var foot := joint(shin,Vector3(0,-.389,0))
    var sneaker := Color("#46464a") if identity == "Idriss" else Color("#ddd8ca")
    var sole := Color("#353533") if identity == "Idriss" else Color("#b5b2a7")
    profile(foot,Vector3.ZERO,[
        Vector4(-.064,.061,.123,-.060),
        Vector4(-.056,.065,.129,-.062),
        Vector4(-.033,.064,.127,-.060)],sole,.82)
    profile(foot,Vector3.ZERO,[
        Vector4(-.036,.061,.122,-.061),
        Vector4(-.019,.063,.123,-.061),
        Vector4(-.001,.059,.112,-.050),
        Vector4(.016,.052,.079,-.027),
        Vector4(.037,.041,.049,.002),
        Vector4(.050,.039,.047,.003)],sneaker,.78)
    for j in 4:
        var lace := part(foot,Vector3(0,.011+j*.006,-.086+j*.014),Vector3(.058-j*.003,.003,.006),sole)
        lace.rotation.z = .04 if j%2==0 else -.04
    return foot

func arm(top: Node3D, shirt: Color, skin: Color, side: int) -> Node3D:
    profile(top,Vector3.ZERO,[
        Vector4(-.308,.034,.038,.007),
        Vector4(-.285,.039,.041,.007),
        Vector4(-.214,.047,.044,.002),
        Vector4(-.157,.056,.052,.002),
        Vector4(-.085,.054,.049,-.003),
        Vector4(-.013,.051,.046,0),
        Vector4(.015,.039,.039,0)],skin,.7)
    profile(top,Vector3.ZERO,[
        Vector4(-.171,.057,.056,0),
        Vector4(-.151,.060,.059,.002),
        Vector4(-.083,.062,.056,.002),
        Vector4(-.018,.062,.053,.001),
        Vector4(.018,.049,.040,0)],shirt)
    profile(top,Vector3.ZERO,[
        Vector4(-.173,.058,.056,0),
        Vector4(-.165,.059,.057,0)],shirt.darkened(.17))
    var elbow := joint(top,Vector3(0,-.286,.006))
    profile(elbow,Vector3.ZERO,[
        Vector4(-.247,.026,.026,-.001),
        Vector4(-.209,.027,.031,0),
        Vector4(-.150,.031,.037,.001),
        Vector4(-.092,.039,.041,.002),
        Vector4(-.039,.041,.041,.002),
        Vector4(.032,.035,.038,.003)],skin,.7)
    rounded(elbow,Vector3(0,-.286,-.003),Vector3(.063,.093,.037),skin,.7)
    for j in 4:
        var finger := rounded(elbow,Vector3((j-1.5)*.014,-.332+absf(j-1.5)*.003,-.006),Vector3(.014,.044-absf(j-1.5)*.005,.014),skin,.68)
        finger.rotation.x = -.20
    var thumb := rounded(elbow,Vector3(-side*.035,-.291,-.015),Vector3(.021,.050,.020),skin,.70)
    thumb.rotation.z = -side*.36
    return elbow

## Affiche un modèle détaillé ; une chaîne vide revient à la silhouette simple.
func habiller(nom: String) -> bool:
    if nom==modele:
        return realiste!=null
    if realiste!=null:
        realiste.queue_free()
        realiste = null
    modele = nom
    hips.visible = true
    if not Realiste.disponible(nom):
        return false
    var essai: Node3D = Realiste.new()
    add_child(essai)
    if not essai.installer(nom):
        essai.queue_free()
        return false
    realiste = essai
    realiste.rotation.y = figure.rotation.y
    hips.visible = false
    return true

func montrer_detail(proche: bool) -> void:
    if realiste==null or realiste.visible==proche:
        return
    realiste.visible = proche
    realiste.process_mode = Node.PROCESS_MODE_INHERIT if proche else Node.PROCESS_MODE_DISABLED
    hips.visible = not proche

func faire_geste(nom: StringName, duree: float) -> void:
    _geste_bref = nom
    _geste_reste = duree

func apply_incident(grade: int) -> bool:
    return condition.apply_incident(grade)

func drive(input: Vector2, camera_yaw: float, running: bool, delta: float, phone_open: bool) -> void:
    if active:
        var movement := Vector3(input.x,0,input.y).rotated(Vector3.UP,camera_yaw)
        var speed := (course if running and condition.can_run() else marche)*condition.mobility()
        velocity.x = move_toward(velocity.x,movement.x*speed,delta*24)
        velocity.z = move_toward(velocity.z,movement.z*speed,delta*24)
        if movement.length() > .1:
            direction = atan2(-movement.x,-movement.z)
        figure.rotation.y = lerp_angle(figure.rotation.y,direction,1.0-exp(-14.0*delta))
    else:
        velocity.x = 0
        velocity.z = 0
    velocity.y = 0 if is_on_floor() else maxf(velocity.y - delta*22,-25)
    move_and_slide()
    var pace := Vector2(velocity.x,velocity.z).length()
    phase = fmod(phase+delta*(4.0+pace*1.6),TAU)
    var swing := sin(phase)*minf(.50,pace*.12)
    var knee_bend := minf(.82,pace*.18)
    var smoothing := 1.0-exp(-18.0*delta)
    left_leg.rotation.x = lerpf(left_leg.rotation.x,swing,smoothing)
    right_leg.rotation.x = lerpf(right_leg.rotation.x,-swing,smoothing)
    left_shin.rotation.x = lerpf(left_shin.rotation.x,-maxf(0.0,-sin(phase))*knee_bend,smoothing)
    right_shin.rotation.x = lerpf(right_shin.rotation.x,-maxf(0.0,sin(phase))*knee_bend,smoothing)
    left_foot.rotation.x = lerpf(left_foot.rotation.x,-left_shin.rotation.x*.26,smoothing)
    right_foot.rotation.x = lerpf(right_foot.rotation.x,-right_shin.rotation.x*.26,smoothing)
    left_arm.rotation.x = lerpf(left_arm.rotation.x,-swing*.70,smoothing)
    left_arm.rotation.z = -.095
    right_arm.rotation.z = .16 if active and phone_open and condition.mobility()>0.0 else .095
    left_forearm.rotation.x = lerpf(left_forearm.rotation.x,.075+maxf(0.0,-swing)*.2,smoothing)
    var using_phone := active and phone_open and condition.mobility()>0.0
    right_arm.rotation.x = lerpf(right_arm.rotation.x,.60 if using_phone else swing*.7,smoothing)
    right_forearm.rotation.x = lerpf(right_forearm.rotation.x,1.32 if using_phone else .075+maxf(0.0,swing)*.2,smoothing)
    phone.rotation.x = -right_arm.rotation.x-right_forearm.rotation.x-.28
    phone.visible = using_phone
    head.rotation.x = lerpf(head.rotation.x,-.16 if using_phone else .0,smoothing)
    hips.position.y = HIP_HEIGHT + absf(sin(phase))*minf(.022,pace*.005)
    # Feedback d'animation provisoire : appui asymétrique en mouvement,
    # posture immobile penchée lorsqu'un personnage a besoin de secours.
    var tilt := 0.0
    var bend := 0.0
    if condition.state()==Condition.State.NEEDS_HELP:
        tilt = .10
        bend = .24
    elif not condition.can_run():
        tilt = .09+.035*sin(phase)*minf(pace,1.0)
        bend = .08
    figure.rotation.z = lerpf(figure.rotation.z,tilt,smoothing)
    figure.rotation.x = lerpf(figure.rotation.x,bend,smoothing)
    _geste_reste = maxf(0.0,_geste_reste-delta)
    if realiste!=null and realiste.visible:
        realiste.rotation.y = figure.rotation.y
        realiste.suivre(pace,_geste_bref if _geste_reste>0.0 else geste_continu,
            not condition.can_run(),condition.state()==Condition.State.NEEDS_HELP,using_phone)

## Indique si des dimensions monde correspondent à un obstacle fin vertical
## (lampadaire, poteau électrique, tronc) et non à un mur, un portail ou le sol.
static func classer_dimensions_obstacle(taille_monde: Vector3) -> bool:
    return taille_monde.x <= POTEAU_LARGEUR_MAX \
        and taille_monde.z <= POTEAU_LARGEUR_MAX \
        and taille_monde.y >= POTEAU_HAUTEUR_MIN

## Retourne la géométrie d'un obstacle fin touché par un rayon ou une sphère,
## ou un dictionnaire vide s'il s'agit d'un mur, d'une façade, d'un véhicule ou du sol.
static func est_obstacle_fin(collider: Object, shape_idx: int) -> Dictionary:
    if not (collider is CollisionObject3D) or shape_idx < 0:
        return {}
    var corps := collider as CollisionObject3D
    var owner_id := corps.shape_find_owner(shape_idx)
    if owner_id < 0:
        return {}
    var local_idx := -1
    var count := corps.shape_owner_get_shape_count(owner_id)
    for k in count:
        if corps.shape_owner_get_shape_index(owner_id, k) == shape_idx:
            local_idx = k
            break
    if local_idx < 0:
        return {}
    var forme := corps.shape_owner_get_shape(owner_id, local_idx)
    if forme == null:
        return {}
    var repere := corps.global_transform * corps.shape_owner_get_transform(owner_id)
    var demi := Vector3.ZERO
    var centre_local := Vector3.ZERO
    if forme is BoxShape3D:
        demi = (forme as BoxShape3D).size * 0.5
    elif forme is CylinderShape3D:
        var cyl := forme as CylinderShape3D
        demi = Vector3(cyl.radius, cyl.height * 0.5, cyl.radius)
    elif forme is CapsuleShape3D:
        var cap := forme as CapsuleShape3D
        demi = Vector3(cap.radius, cap.height * 0.5, cap.radius)
    elif forme is SphereShape3D:
        var sph := forme as SphereShape3D
        demi = Vector3(sph.radius, sph.radius, sph.radius)
    elif forme is ConvexPolygonShape3D:
        var pts := (forme as ConvexPolygonShape3D).points
        if pts.is_empty():
            return {}
        var mn := pts[0]
        var mx := pts[0]
        for p in pts:
            mn = mn.min(p)
            mx = mx.max(p)
        demi = (mx - mn) * 0.5
        centre_local = (mn + mx) * 0.5
    else:
        return {}
    var b := repere.basis
    var ext_x := absf(b.x.x) * demi.x + absf(b.y.x) * demi.y + absf(b.z.x) * demi.z
    var ext_y := absf(b.x.y) * demi.x + absf(b.y.y) * demi.y + absf(b.z.y) * demi.z
    var ext_z := absf(b.x.z) * demi.x + absf(b.y.z) * demi.y + absf(b.z.z) * demi.z
    var taille_monde := Vector3(ext_x, ext_y, ext_z) * 2.0
    if not classer_dimensions_obstacle(taille_monde):
        return {}
    var repere_centre := Transform3D(repere.basis, repere * centre_local)
    return {
        "centre": repere_centre.origin,
        "demi_boite": demi,
        "repere": repere_centre,
        "taille": taille_monde,
        "rayon": maxf(ext_x, ext_z),
    }

static func _distance_sortie_boite(point: Vector3, dir: Vector3, infos: Dictionary) -> float:
    var repere: Transform3D = infos["repere"]
    var demi: Vector3 = infos["demi_boite"]
    var inv := repere.affine_inverse()
    var p_loc := inv * point
    var d_loc := inv.basis * dir
    var t_min := INF
    for k in 3:
        var dk := d_loc[k]
        if absf(dk) > 1e-5:
            var bord := demi[k] if dk > 0.0 else -demi[k]
            var t := (bord - p_loc[k]) / dk
            if t >= 0.0:
                t_min = minf(t_min, t)
    if not is_finite(t_min):
        return 0.10
    return clampf(t_min, 0.02, 1.20)

static func _tracer_rayon_camera(
    espace: PhysicsDirectSpaceState3D,
    depart: Vector3,
    arrivee: Vector3,
    exclusions: Array[RID]
) -> Dictionary:
    var delta := arrivee - depart
    var dist_totale := delta.length()
    if dist_totale < 1e-4:
        return {"mur": {}, "poteaux": []}
    var dir := delta / dist_totale
    var curseur := depart
    var parcouru := 0.0
    var poteaux: Array[Dictionary] = []
    var dedans := false
    for _etape in CAMERA_SAUTS_MAX:
        var q := PhysicsRayQueryParameters3D.create(curseur, arrivee, 1, exclusions)
        q.hit_from_inside = dedans
        var hit := espace.intersect_ray(q)
        if hit.is_empty():
            return {"mur": {}, "poteaux": poteaux}
        var infos := est_obstacle_fin(hit.get("collider"), int(hit.get("shape", -1)))
        if infos.is_empty():
            if dedans and (hit.get("normal", Vector3.UP) as Vector3).length_squared() < 1e-4 and not poteaux.is_empty():
                var mur_sur := hit.duplicate()
                mur_sur["position"] = poteaux[-1]["hit"]["position"]
                return {"mur": mur_sur, "poteaux": poteaux}
            return {"mur": hit, "poteaux": poteaux}
        poteaux.append({"hit": hit, "infos": infos})
        var sortie := _distance_sortie_boite(hit.position, dir, infos)
        var pas := curseur.distance_to(hit.position) + sortie + 0.02
        parcouru += pas
        if parcouru >= dist_totale - 0.01:
            return {"mur": {}, "poteaux": poteaux}
        curseur = depart + dir * parcouru
        dedans = true
    var q_fin := PhysicsRayQueryParameters3D.create(curseur, arrivee, 1, exclusions)
    q_fin.hit_from_inside = true
    var hit_fin := espace.intersect_ray(q_fin)
    if not hit_fin.is_empty() and est_obstacle_fin(hit_fin.get("collider"), int(hit_fin.get("shape", -1))).is_empty():
        if (hit_fin.get("normal", Vector3.UP) as Vector3).length_squared() < 1e-4 and not poteaux.is_empty():
            var mur_fin := hit_fin.duplicate()
            mur_fin["position"] = poteaux[-1]["hit"]["position"]
            return {"mur": mur_fin, "poteaux": poteaux}
        return {"mur": hit_fin, "poteaux": poteaux}
    return {"mur": {}, "poteaux": poteaux}

static func _obstacles_dans_sphere(
    espace: PhysicsDirectSpaceState3D,
    pos: Vector3,
    rayon: float,
    exclusions: Array[RID]
) -> Dictionary:
    var q := PhysicsShapeQueryParameters3D.new()
    var sph := SphereShape3D.new()
    sph.radius = rayon
    q.shape = sph
    q.transform = Transform3D(Basis.IDENTITY, pos)
    q.collision_mask = 1
    q.exclude = exclusions
    var hits := espace.intersect_shape(q, 16)
    var murs := 0
    var poteaux: Array[Dictionary] = []
    for h in hits:
        var infos := est_obstacle_fin(h.get("collider"), int(h.get("shape", -1)))
        if infos.is_empty():
            murs += 1
        else:
            poteaux.append(infos)
    return {"murs": murs, "poteaux": poteaux}

static func _candidat_camera_libre(
    espace: PhysicsDirectSpaceState3D,
    centre: Vector3,
    cand: Vector3,
    droite_h: Vector3,
    exclusions: Array[RID]
) -> bool:
    var q := PhysicsRayQueryParameters3D.create(centre, cand, 1, exclusions)
    if not espace.intersect_ray(q).is_empty():
        return false
    for signe: float in [-1.0, 1.0]:
        var dec_flanc: Vector3 = droite_h * (signe * CAMERA_FLANC_CANDIDAT)
        var q_flanc := PhysicsRayQueryParameters3D.create(centre + dec_flanc, cand + dec_flanc, 1, exclusions)
        var h_flanc := espace.intersect_ray(q_flanc)
        if not h_flanc.is_empty() and not est_obstacle_fin(h_flanc.get("collider"), int(h_flanc.get("shape", -1))).is_empty():
            return false
    var pres_mur := _obstacles_dans_sphere(espace, cand, CAMERA_RAYON_MUR, exclusions)
    if int(pres_mur["murs"]) > 0:
        return false
    var pres_poteau := _obstacles_dans_sphere(espace, cand, CAMERA_RAYON_POTEAU, exclusions)
    return (pres_poteau["poteaux"] as Array).is_empty()

static func _distance_au_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
    var ab := b - a
    var len_sq := ab.length_squared()
    if len_sq < 1e-6:
        return point.distance_to(a)
    var t := clampf((point - a).dot(ab) / len_sq, 0.0, 1.0)
    return point.distance_to(a + ab * t)

## Calcule une position de caméra qui évite de se coller aux poteaux fins
## en décalant vers le côté libre, tout en respectant strictement les murs.
static func calculer_position_camera(
    espace: PhysicsDirectSpaceState3D,
    centre: Vector3,
    desiree: Vector3,
    droite: Vector3,
    exclusions: Array[RID],
    cote_prefere: int = 0
) -> Dictionary:
    var droite_h := Vector3(droite.x, 0.0, droite.z)
    droite_h = droite_h.normalized() if droite_h.length_squared() > 1e-6 else Vector3.RIGHT
    var trace := _tracer_rayon_camera(espace, centre, desiree, exclusions)
    var mur_hit: Dictionary = trace["mur"]
    var base_cible := desiree
    var mur_touche := not mur_hit.is_empty()
    if mur_touche:
        var mur_pos: Vector3 = mur_hit["position"]
        var retour := centre - mur_pos
        base_cible = mur_pos + retour.normalized() * CAMERA_MARGE_MUR if retour.length_squared() > 1e-6 else centre
    var poteaux_detectes: Array[Dictionary] = []
    for item in trace["poteaux"] as Array:
        poteaux_detectes.append(item["infos"] as Dictionary)
    var proches := _obstacles_dans_sphere(espace, base_cible, CAMERA_RAYON_POTEAU, exclusions)
    for infos in proches["poteaux"] as Array:
        poteaux_detectes.append(infos as Dictionary)
    for signe: float in [-1.0, 1.0]:
        var q_flanc := PhysicsRayQueryParameters3D.create(centre, base_cible + droite_h * (signe * CAMERA_FLANC_RAYON), 1, exclusions)
        var h_flanc := espace.intersect_ray(q_flanc)
        if not h_flanc.is_empty():
            var infos_flanc := est_obstacle_fin(h_flanc.get("collider"), int(h_flanc.get("shape", -1)))
            if not infos_flanc.is_empty():
                poteaux_detectes.append(infos_flanc)
    if poteaux_detectes.is_empty():
        return {"position": base_cible, "cote": 0, "poteau_evite": false, "mur_touche": mur_touche}
    var pole_ref: Dictionary = poteaux_detectes[0]
    var dist_min := INF
    for p in poteaux_detectes:
        var pc: Vector3 = p["centre"]
        var d2 := Vector2(base_cible.x - pc.x, base_cible.z - pc.z).length_squared()
        if d2 < dist_min:
            dist_min = d2
            pole_ref = p
    var pc_ref: Vector3 = pole_ref["centre"]
    var ecart := (base_cible - pc_ref).dot(droite_h)
    var cote := cote_prefere
    if cote == 0 or absf(ecart) >= 0.25:
        cote = 1 if ecart >= -0.02 else -1
    for ordre in [cote, -cote]:
        for dec in CAMERA_DECALAGES:
            var cand := base_cible + droite_h * (float(ordre) * float(dec))
            if _candidat_camera_libre(espace, centre, cand, droite_h, exclusions):
                return {"position": cand, "cote": ordre, "poteau_evite": true, "mur_touche": mur_touche}
    var cand_haut := base_cible + Vector3.UP * 0.45
    if _candidat_camera_libre(espace, centre, cand_haut, droite_h, exclusions):
        return {"position": cand_haut, "cote": 0, "poteau_evite": true, "mur_touche": mur_touche}
    var vers_centre := centre - base_cible
    var dist_base := vers_centre.length()
    if dist_base > CAMERA_DIST_MIN + 0.15:
        var dir_retrait := vers_centre / dist_base
        for retrait in CAMERA_RETRAITS:
            var dist_retrait := float(retrait)
            if dist_base - dist_retrait < CAMERA_DIST_MIN:
                continue
            var cand_retrait := base_cible + dir_retrait * dist_retrait
            if _candidat_camera_libre(espace, centre, cand_retrait, droite_h, exclusions):
                return {"position": cand_retrait, "cote": 0, "poteau_evite": true, "mur_touche": mur_touche}
    var secours := _obstacles_dans_sphere(espace, base_cible, CAMERA_MARGE_MUR, exclusions)
    if int(secours["murs"]) == 0 and (secours["poteaux"] as Array).is_empty():
        return {"position": base_cible, "cote": 0, "poteau_evite": true, "mur_touche": mur_touche}
    var poteaux_rayon: Array = trace["poteaux"]
    if not poteaux_rayon.is_empty():
        var premier_hit: Dictionary = poteaux_rayon[0]["hit"]
        var pos_hit: Vector3 = premier_hit["position"]
        var recul := centre - pos_hit
        var replie := pos_hit + recul.normalized() * CAMERA_MARGE_MUR if recul.length_squared() > 1e-6 else centre
        return {"position": replie, "cote": 0, "poteau_evite": false, "mur_touche": mur_touche}
    return {"position": base_cible, "cote": 0, "poteau_evite": false, "mur_touche": mur_touche}

## Ajuste la caméra portée par world.gd après update_camera(), sans interférer
## avec une caméra externe (conduite, mode photo ou caméra de test fixe).
func ajuster_camera_depuis_parent() -> void:
    if not active or not is_inside_tree():
        return
    var parent := get_parent()
    if parent == null or not ("camera" in parent and "camera_offset" in parent and "heading" in parent and "pitch" in parent):
        return
    var cam := parent.get("camera") as Camera3D
    if cam == null or not is_instance_valid(cam):
        return
    var vp := get_viewport()
    if vp != null and vp.get_camera_3d() != cam:
        return
    var ed: Variant = parent.get("config_editor")
    if ed is Control and (ed as Control).visible:
        return
    var centre := global_position + Vector3(0.0, CAMERA_H_CIBLE, 0.0)
    var heading_val := float(parent.get("heading"))
    var pitch_val := float(parent.get("pitch"))
    var cam_off: Vector3 = parent.get("camera_offset")
    var desiree := centre + Basis.from_euler(Vector3(pitch_val, heading_val, 0.0)) * cam_off
    var cam_pos := cam.global_position
    var sur_rayon := _distance_au_segment(cam_pos, centre, desiree) <= 0.35
    var deja_placee := _camera_geree and cam_pos.distance_to(_derniere_camera_pos) <= 0.05
    if not sur_rayon and not deja_placee:
        _camera_geree = false
        return
    var monde_3d := get_world_3d()
    if monde_3d == null:
        return
    var droite := Basis.from_euler(Vector3(0.0, heading_val, 0.0)).x
    var res := calculer_position_camera(monde_3d.direct_space_state, centre, desiree, droite, [get_rid()], _cote_evitement)
    var nouvelle_pos: Vector3 = res["position"]
    _cote_evitement = int(res["cote"])
    _derniere_camera_pos = nouvelle_pos
    _camera_geree = true
    cam.global_position = nouvelle_pos
    var cible_regard := centre + Vector3(0.0, CAMERA_H_REGARD, 0.0)
    var delta_regard := cible_regard - nouvelle_pos
    if delta_regard.length_squared() > 0.0004 and absf(delta_regard.normalized().dot(Vector3.UP)) < 0.995:
        cam.look_at(cible_regard, Vector3.UP)

## Contrôle rapide autonome des règles de classement poteaux fins / murs.
static func verifier_regles_poteaux() -> Dictionary:
    var cas := [
        ["lampadaire 0.16x6.5x0.16", Vector3(0.16, 6.5, 0.16), true],
        ["poteau electrique 0.24x8.34x0.24", Vector3(0.24, 8.34, 0.24), true],
        ["tronc arbre 0.32x3.2x0.32", Vector3(0.32, 3.2, 0.32), true],
        ["tronc palmier 0.32x4.9x0.33", Vector3(0.32, 4.9, 0.33), true],
        ["corbeille 0.55x0.92x0.50", Vector3(0.55, 0.92, 0.50), true],
        ["socle lampadaire bas 0.48x0.34x0.48", Vector3(0.48, 0.34, 0.48), false],
        ["pilier portail 0.80x2.5x0.80", Vector3(0.80, 2.5, 0.80), false],
        ["grille portail fine mais large 0.18x2.1x7.8", Vector3(0.18, 2.1, 7.8), false],
        ["mur cloture 0.70x2.32x4.9", Vector3(0.70, 2.32, 4.9), false],
        ["facade immeuble 10.1x16x15", Vector3(10.1, 16.0, 15.0), false],
        ["sol 70x1x180", Vector3(70.0, 1.0, 180.0), false],
        ["vehicule 1.8x1.5x4.2", Vector3(1.8, 1.5, 4.2), false],
    ]
    var reussis := 0
    var echecs := 0
    var details: Array[String] = []
    for c in cas:
        var obtenu := classer_dimensions_obstacle(c[1] as Vector3)
        if obtenu == bool(c[2]):
            reussis += 1
        else:
            echecs += 1
            details.append("echec %s : attendu=%s obtenu=%s" % [str(c[0]), str(c[2]), str(obtenu)])
    return {"reussis": reussis, "echecs": echecs, "details": details}
