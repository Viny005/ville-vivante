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
var active := false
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

func _physics_process(_delta: float) -> void:
    # Le monde parent vient de placer la caméra et de résoudre les murs.
    if not active:
        return
    var world := get_parent()
    if not world.has_method("update_camera"):
        return
    var camera: Camera3D = world.camera
    if camera == null or not camera.current:
        return
    var center := global_position + Vector3.UP * 1.53
    var offset: Vector3 = Basis.from_euler(Vector3(world.pitch, world.heading, 0)) * world.camera_offset
    var space := get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(center, center + offset, 1, [get_rid()])
    var grazing := camera.global_position.is_equal_approx(ray.to)
    if grazing:
        # Le rayon central peut raser un poteau qui couvre encore l'objectif.
        var side := Vector3.UP.cross(offset).normalized() * .30
        var lens := camera.global_position - offset.normalized() * camera.near
        ray.from = lens - side
        ray.to = lens + side
        ray.hit_from_inside = true
    var hit := space.intersect_ray(ray)
    if hit.is_empty() or not hit.collider is StaticBody3D:
        return
    # La ville regroupe murs et poteaux dans un même corps. Ne jamais
    # exclure ce corps entier, même pour le second rayon.
    var body: StaticBody3D = hit.collider
    var owner_id := body.shape_find_owner(hit.shape)
    var shape := body.shape_owner_get_owner(owner_id) as CollisionShape3D
    if shape == null or not shape.shape is BoxShape3D:
        return
    var size: Vector3 = shape.shape.size * shape.global_basis.get_scale().abs()
    if maxf(size.x, size.z) > .25 or size.y < 2.0:
        return
    # Essayer les deux côtés en conservant la distance et la hauteur F2.
    var clearance := Vector2(size.x, size.z).length() * .5 + .22
    var pole := (shape.global_position - center).slide(Vector3.UP)
    var angle := asin(clearance / maxf(pole.length(), clearance))
    var bearing := offset.slide(Vector3.UP).signed_angle_to(pole, Vector3.UP)
    ray.from = center
    ray.hit_from_inside = true
    # Si seul le bord de l'objectif est touché, rester du côté déjà libre.
    # En cas de choc frontal, garder un côté stable au passage du centre.
    if grazing and bearing > 0.0:
        angle = -angle
    for turn: float in [bearing + angle, bearing - angle]:
        var target := center + offset.rotated(Vector3.UP, turn)
        ray.to = target + (target - center).normalized() * .22
        if space.intersect_ray(ray).is_empty():
            camera.global_position = target
            camera.look_at(center + Vector3.UP * .12, Vector3.UP)
            return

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
