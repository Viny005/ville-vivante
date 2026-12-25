extends "base.gd"
## Carnet : missions, situation (réputation, gens, police) et comptes, écrits à la main dans le même cahier d'écolier.
const Page = preload("page_carnet.gd")
const VUES := ["missions","situation","comptes"]
var page
var cahier: Node3D

func construire() -> void:
    onglet = "Carnet"
    _aides("missions")
    var monde := Node3D.new()
    vue_3d().add_child(monde)
    Objets.lumiere_table(monde)
    var pv := SubViewport.new()
    pv.size = Vector2i(2400,1560)
    pv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(pv)
    page = Page.new()
    page.etat = etat
    pv.add_child(page)
    cahier = _cahier(pv.get_texture())
    cahier.rotation_degrees.y = 1.2
    monde.add_child(cahier)
    var s := Objets.stylo()
    s.position = Vector3(2.12,.0,.35)
    s.scale = Vector3.ONE*1.15
    s.rotation_degrees.y = 17
    monde.add_child(s)
    var k := Objets.cles()
    k.position = Vector3(-2.62,0,-.62)
    k.rotation_degrees.y = 32
    monde.add_child(k)
    var m := Objets.monnaie()
    m.position = Vector3(-2.5,0,.75)
    monde.add_child(m)
    var t := Objets.tickets(self)
    t.position = Vector3(2.45,0,-.75)
    t.rotation_degrees.y = -24
    monde.add_child(t)
    var cam := Camera3D.new()
    cam.fov = 27
    cam.position = Vector3(0,6.25,1.62)
    monde.add_child(cam)
    cam.look_at(Vector3(0,0,-.07))

func _cahier(image: Texture2D) -> Node3D:
    var n := Node3D.new()
    var couv := Objets.matiere(Color("#25493f"),.55)
    var c := Objets.plaque(3.76,2.46,.03,.05,.008,couv,couv)
    c.position.y = .016
    n.add_child(c)
    # Feuilles bombées près de la reliure
    var m := Objets.matiere(Color(.95,.95,.95),.93,0,image)
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var nb := 96
    var hauteur := func(u: float) -> float:
        var d := absf(u-.5)*2
        return .045+.15*pow(1-d,2.2)*(1-exp(-d*26))+.018*(1-d)
    for i in nb:
        for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
            var u: float = float(i+q[0])/nb
            st.set_uv(Vector2(u,q[1]))
            st.add_vertex(Vector3((u-.5)*3.66,hauteur.call(u),(q[1]-.5)*2.38))
    st.generate_normals()
    var f := MeshInstance3D.new()
    f.mesh = st.commit()
    f.material_override = m
    n.add_child(f)
    var tranche := Objets.matiere(Color("#d8d5c8"),.95)
    for cote in [-1,1]:
        for k in 3:
            var p := Objets.plaque(1.82,2.385,.008,.02,.003,tranche,tranche)
            p.position = Vector3(cote*(.915+k*.004),.034+k*.004,.004*k)
            n.add_child(p)
    return n

func _aides(vue: String) -> void:
    aides = [["D","Tourner la page"],["Échap","Retour à la rue"]]
    if vue=="missions" and "suivre" in etat.lire("commandes"):
        aides = [["Z S","Choisir"],["Espace","Suivre"]]+aides
    elif vue=="situation" and not etat.lire("demarches").is_empty():
        aides = [["Z S","Choisir"],["Espace","Faire la démarche"]]+aides

func naviguer(sens: Vector2i) -> void:
    if sens.x!=0:
        page.vue = VUES[posmod(VUES.find(page.vue)+sens.x,VUES.size())]
        page.choix = maxi(0,etat.lire("demarches").find_custom(func(d): return d.possible)) if page.vue=="situation" else 0
        _aides(page.vue)
    var n: int = etat.lire("demarches").size() if page.vue=="situation" else page.missions.size()
    if n>0:
        page.choix = posmod(page.choix+sens.y,n)
    page.queue_redraw()

## Le jeu décide : l'interface dit seulement quelle démarche ou quelle mission est choisie.
func demander(signal_jeu: Signal) -> void:
    if page.vue!="situation":
        if page.vue=="missions" and page.choix<page.missions.size() and page.missions[page.choix].has("id"):
            signal_jeu.emit("suivre",page.missions[page.choix].id)
        else:
            signal_jeu.emit("Carnet",page.choix)
        return
    var liste: Array = etat.lire("demarches")
    if page.choix<liste.size() and liste[page.choix].possible:
        signal_jeu.emit("demarche",liste[page.choix].id)
