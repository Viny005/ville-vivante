extends Control
## Téléphone 3D tenu devant la caméra. Le monde continue derrière : jamais de pause.
const VV = preload("../style.gd")
const Objets = preload("objets.gd")
const Ecran = preload("ecran_telephone.gd")
var etat
var ecran
var vue: SubViewport
var appareil: Node3D
var ouvert := false
var sortie := 0.0       ## 0 rangé, 1 en main
var inclinaison := Vector3(76,0,-4)
var libre := false      ## vrai : position fixée par l'appelant (planche)

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    var contenu := SubViewport.new()
    contenu.size = Vector2i(540,1170)
    contenu.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(contenu)
    ecran = Ecran.new()
    ecran.etat = etat
    contenu.add_child(ecran)
    vue = SubViewport.new()
    vue.size = Vector2i(1160,1740)
    vue.transparent_bg = true
    vue.own_world_3d = true
    vue.msaa_3d = Viewport.MSAA_4X
    vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(vue)
    var scene := Node3D.new()
    vue.add_child(scene)
    Objets.lumiere_table(scene,false,1.0)
    appareil = Objets.telephone(contenu.get_texture())
    scene.add_child(appareil)
    var cam := Camera3D.new()
    cam.fov = 26
    cam.position = Vector3(0,0,3.95)
    vue.add_child(cam)
    etat.change.connect(func(_c): ecran.queue_redraw())

func montrer(page: String) -> void:
    ouvert = true
    ecran.page = page
    ecran.queue_redraw()

func ranger() -> void:
    ouvert = false

func _process(delta: float) -> void:
    sortie = move_toward(sortie,1.0 if ouvert else 0.0,delta*4.5)
    var e := 1-pow(1-sortie,3)
    appareil.rotation_degrees = inclinaison+Vector3(-34*(1-e),0,0)
    visible = sortie>0
    if not libre:
        size = Vector2(700,1050)
        var hote := get_parent_area_size()
        position = Vector2(hote.x-size.x+34,hote.y-size.y+42+(1-e)*900)
    queue_redraw()

func _draw() -> void:
    if libre:
        draw_texture_rect(vue.get_texture(),Rect2(Vector2.ZERO,size),false)
        return
    var ombre := StyleBoxFlat.new()
    ombre.bg_color = Color(0,0,0,0)
    ombre.draw_center = false
    ombre.set_corner_radius_all(50)
    ombre.shadow_color = Color(0,0,0,.36)
    ombre.shadow_size = 46
    ombre.shadow_offset = Vector2(-12,26)
    draw_set_transform(size*.5,deg_to_rad(inclinaison.z*-1.0),Vector2.ONE*size.y/1050.0)
    ombre.draw(get_canvas_item(),Rect2(-204,-430,408,860))
    draw_set_transform(Vector2.ZERO)
    draw_texture_rect(vue.get_texture(),Rect2(Vector2.ZERO,size),false)
