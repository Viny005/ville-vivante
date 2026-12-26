extends Control
## Mini-carte sans cadre, couchée au sol. Les cercles rouges (réactions des gens) suivent le
## joueur ; la zone bleue (police) reste là où il a été vu en dernier.
const VV = preload("../style.gd")
const FORME := "shader_type canvas_item;
uniform float opacite = 1.0;
void fragment(){
    float v = UV.y; float prof = mix(1.75, 0.78, v);
    vec2 p = vec2(0.5 + (UV.x-0.5)*prof*0.60, 0.78 - (1.0/(v*0.62+0.42) - 1.0/(0.78*0.62+0.42))*0.66);
    vec4 c = texture(TEXTURE, p);
    vec2 d = (UV-vec2(0.5,0.54))*vec2(2.0,2.12);
    float bord = 1.0-smoothstep(0.62,1.0,pow(pow(abs(d.x),2.6)+pow(abs(d.y),2.6),1.0/2.6));
    COLOR = vec4(clamp((c.rgb-0.15)*1.45,0.0,1.0), bord*opacite*0.95);
}"
var etat
var vue: SubViewport
var plan: Node2D
var signes: Node2D
var temps := 0.0

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    vue = SubViewport.new()
    vue.size = Vector2i(768,768)
    vue.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
    vue.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    add_child(vue)
    plan = Node2D.new()
    vue.add_child(plan)
    var carte := JSON.parse_string(FileAccess.get_file_as_string(VV.dossier()+"/carte/carte.json")) as Dictionary
    for nom in ["ville","akwa"]:
        var e: Array = carte.emprises[nom]
        var image := Sprite2D.new()
        image.texture = VV.ressource("carte/%s.webp" % nom)
        image.centered = false
        image.position = Vector2(e[0],e[1])
        image.scale = Vector2(e[2]-e[0],e[3]-e[1])/image.texture.get_size()
        plan.add_child(image)
    signes = Node2D.new()
    signes.draw.connect(_signes)
    plan.add_child(signes)
    var ecran := TextureRect.new()
    ecran.texture = vue.get_texture()
    ecran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    ecran.set_anchors_preset(PRESET_FULL_RECT)
    ecran.mouse_filter = MOUSE_FILTER_IGNORE
    var matiere := ShaderMaterial.new()
    matiere.shader = Shader.new()
    matiere.shader.code = FORME
    ecran.material = matiere
    add_child(ecran)

func _process(delta: float) -> void:
    if etat==null:
        return
    temps += delta
    var pos: Vector2 = etat.lire("position")
    var z: float = etat.lire("zoom")*2.0
    plan.transform = Transform2D(-float(etat.lire("cap")),Vector2(z,z),0,Vector2(384,600))*Transform2D(0,-pos)
    signes.queue_redraw()

func _signes() -> void:
    var pos: Vector2 = etat.lire("position")
    var niveau: int = etat.lire("population").niveau
    var police: Dictionary = etat.lire("police")
    var u: float = 1.0/(float(etat.lire("zoom"))*2.0)
    if police.niveau>0:
        var centre: Vector2 = police.zone if police.zone is Vector2 else pos
        var rayon: float = police.rayon
        signes.draw_circle(centre,rayon,Color(VV.POLICE,.16))
        # Contour en tirets : lisible sans la couleur
        for k in 28:
            var a0 := k*TAU/28+temps*.12
            signes.draw_arc(centre,rayon,a0,a0+TAU/28*.58,6,Color(VV.POLICE,.95),9*u,true)
    for i in niveau:
        var r := (62.0+i*46.0)*u
        var onde := .72+.28*sin(temps*2.4-i*.9)
        signes.draw_circle(pos,r,Color(VV.LATERITE,.10))
        signes.draw_arc(pos,r,0,TAU,72,Color(VV.LATERITE,onde),(9.0-i)*u,true)
    var route: Array = etat.lire("itineraire")
    if route.size()>1:
        var p := PackedVector2Array(route)
        signes.draw_polyline(p,Color(0,0,0,.45),20*u,true)
        signes.draw_polyline(p,VV.TAXI,12*u,true)
    var a: float = etat.lire("cap")
    var fleche := PackedVector2Array()
    for q in [Vector2(0,-30),Vector2(21,24),Vector2(0,12),Vector2(-21,24)]:
        fleche.append(pos+(q*u).rotated(a))
    signes.draw_circle(pos,40*u,Color(0,0,0,.32))
    signes.draw_colored_polygon(fleche,VV.CRAIE)
