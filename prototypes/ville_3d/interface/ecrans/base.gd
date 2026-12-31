extends Control
## Base des écrans plein cadre : vue 3D en fond, onglets, aides de touches.
const VV = preload("../style.gd")
const Objets = preload("../composants/objets.gd")
var etat
var vue: SubViewport
var calque: Control
var onglet := ""
var aides := []

func _ready() -> void:
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    calque = Control.new()
    calque.set_anchors_preset(PRESET_FULL_RECT)
    calque.mouse_filter = MOUSE_FILTER_IGNORE
    construire()
    add_child(calque)
    calque.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    calque.draw.connect(func():
        dessiner(calque)
        _cadre(calque))

func vue_3d() -> SubViewport:
    var c := SubViewportContainer.new()
    c.stretch = true
    c.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(c)
    c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    vue = SubViewport.new()
    vue.own_world_3d = true
    vue.msaa_3d = Viewport.MSAA_4X
    vue.size = Vector2i(1920,1080)
    c.add_child(vue)
    return vue

func construire() -> void: pass
func dessiner(_c: Control) -> void: pass
func naviguer(_sens: Vector2i) -> void: pass

func _process(_delta: float) -> void:
    calque.queue_redraw()

func _cadre(c: Control) -> void:
    if onglet.is_empty():
        return
    VV.degrade(c,Rect2(0,0,size.x,150),Color(0,0,0,.62),Color(0,0,0,0),true)
    VV.degrade(c,Rect2(0,size.y-120,size.x,120),Color(0,0,0,0),Color(0,0,0,.6),true)
    var x := 64.0
    x += VV.touche(c,Vector2(x,40),"A",36)+26
    for nom in ["Carte","Carnet","Gens","Sac","Réglages"].filter(func(n): return n in etat.lire("onglets")):
        var actif: bool = nom==onglet
        x += VV.texte(c,Vector2(x,71),nom,"enseigne" if actif else "enseigne_fine",40 if actif else 31,VV.TAXI if actif else VV.CRAIE,0,true)+38
    VV.touche(c,Vector2(x-10,40),"E",36)
    VV.texte(c,Vector2(size.x-64,71),"%s %s" % [String(etat.lire("jour")).capitalize(),etat.lire("heure")],"gras",29,VV.CRAIE,2,true)
    VV.aides(c,Vector2(size.x-64,size.y-48),aides)
