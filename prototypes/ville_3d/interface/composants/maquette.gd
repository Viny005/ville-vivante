extends Node3D
## Douala en maquette : vraies rues, vraies emprises de bâtiments. 1 unité = 100 m, x est, z sud.
const VV = preload("../style.gd")
const Objets = preload("objets.gd")
var donnees: Dictionary
var camera: Camera3D
var cible := Vector2.ZERO    ## mètres
var distance := 38.0
var angle := 52.0            ## degrés au-dessus de l'horizon
var lacet := 0.0

func construire(sombre: bool = false) -> void:
    donnees = JSON.parse_string(FileAccess.get_file_as_string(VV.dossier()+"/carte/carte.json"))
    var k := 0
    for nom in ["agglomeration","ville","akwa"]:
        var e: Array = donnees.emprises[nom]
        var plan := PlaneMesh.new()
        plan.size = Vector2(e[2]-e[0],e[3]-e[1])*.01
        var m := StandardMaterial3D.new()
        m.albedo_texture = VV.ressource("carte/%s.webp" % nom)
        m.albedo_color = Color(.80,.85,.92) if sombre else Color(1.06,1.03,.98)
        m.roughness = .95
        m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        Objets.piece(self,plan,Vector3((e[0]+e[2])*.005,k*.004,(e[1]+e[3])*.005),m)
        k += 1
    _batiments(sombre)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#0b1112") if sombre else Color("#1a2526")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#7f97a8") if sombre else Color("#a9bac4")
    env.ambient_light_energy = .85 if sombre else .72
    env.fog_enabled = true
    env.fog_light_color = env.background_color
    env.fog_density = .0030 if sombre else .0075
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var soleil := DirectionalLight3D.new()
    soleil.rotation_degrees = Vector3(-34,58,0)
    soleil.light_color = Color("#ffb27a") if sombre else Color("#ffe3b8")
    soleil.light_energy = 1.1 if sombre else 1.5
    soleil.shadow_enabled = true
    soleil.shadow_blur = 1.2
    soleil.directional_shadow_max_distance = 90
    add_child(soleil)
    camera = Camera3D.new()
    camera.fov = 34
    camera.far = 600
    add_child(camera)
    cadrer()

func _batiments(sombre: bool) -> void:
    var brut := FileAccess.get_file_as_bytes(VV.dossier()+"/carte/batiments.bin")
    var n := brut.size()/12
    var boite := BoxMesh.new()
    boite.size = Vector3.ONE
    var m := StandardMaterial3D.new()
    m.vertex_color_use_as_albedo = true
    m.roughness = .85
    boite.material = m
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = boite
    mm.instance_count = n
    # Toits vus d'en haut : tôle claire, tôle rouillée, béton
    var toits := [Color("#8e8f88"),Color("#a39c8c"),Color("#7d5a45"),Color("#6f6f69"),Color("#8a6a50"),Color("#b3ad9d"),Color("#7b8482")]
    var tampon := PackedFloat32Array()
    tampon.resize(n*16)
    for i in n:
        var o := i*12
        var h := brut.decode_u16(o+8)*.001*1.7
        var a := brut.decode_u16(o+10)/65535.0*PI
        var l := brut.decode_u16(o+4)*.001
        var p := brut.decode_u16(o+6)*.001
        var c := cos(a)
        var s := sin(a)
        var k := i*16
        tampon[k] = c*l; tampon[k+2] = -s*p; tampon[k+3] = (brut.decode_u16(o)*.25-8192)*.01
        tampon[k+5] = h; tampon[k+7] = h*.5
        tampon[k+8] = s*l; tampon[k+10] = c*p; tampon[k+11] = (brut.decode_u16(o+2)*.25-8192)*.01
        var t: Color = toits[(i*7919+(i>>3))%7]
        if sombre:
            t = t.lerp(Color("#3a444a"),.62)
        t = t.srgb_to_linear()
        tampon[k+12] = t.r; tampon[k+13] = t.g; tampon[k+14] = t.b; tampon[k+15] = 1
    mm.buffer = tampon
    var noeud := MultiMeshInstance3D.new()
    noeud.multimesh = mm
    add_child(noeud)

func cadrer() -> void:
    var c := Vector3(cible.x*.01,0,cible.y*.01)
    var b := Basis.from_euler(Vector3(-deg_to_rad(angle),lacet,0))
    camera.position = c+b*Vector3(0,0,distance)
    camera.basis = b

func ruban(points: Array, large: float, couleur: Color, haut: float = .16) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in points.size()-1:
        var a := Vector2(points[i][0],points[i][1])*.01
        var b := Vector2(points[i+1][0],points[i+1][1])*.01
        var d := (b-a).normalized()
        a -= d*large*.35
        b += d*large*.35
        var nn := d.orthogonal()*large*.5
        for q in [a+nn,b+nn,b-nn,a+nn,b-nn,a-nn]:
            st.add_vertex(Vector3(q.x,haut,q.y))
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color = couleur
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.no_depth_test = true
    m.render_priority = 5
    m.disable_fog = true
    var n := MeshInstance3D.new()
    n.mesh = st.commit()
    n.material_override = m
    add_child(n)

func ecran(m: Vector2, haut: float = 0.0) -> Vector2:
    return camera.unproject_position(Vector3(m.x*.01,haut,m.y*.01))

func visible_a(m: Vector2) -> bool:
    return not camera.is_position_behind(Vector3(m.x*.01,0,m.y*.01))
