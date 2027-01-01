extends RefCounted
## Fabrique des objets 3D de l'interface. 1 unité = 10 cm. Matières PBR.
const VV = preload("../style.gd")

static func matiere(teinte: Color, rugosite: float = .6, metal: float = 0.0, image: Texture2D = null) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = teinte
    m.roughness = rugosite
    m.metallic = metal
    m.albedo_texture = image
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m

static func _contour(l: float, h: float, r: float, retrait: float) -> PackedVector2Array:
    var p := PackedVector2Array()
    var rr := maxf(r-retrait,.001)
    for coin in 4:
        var c := Vector2((l*.5-r)*[1,-1,-1,1][coin],(h*.5-r)*[1,1,-1,-1][coin])
        for i in 9:
            var a := coin*PI*.5+i*PI*.5/8
            p.append(c+Vector2(cos(a),sin(a))*rr)
    return p

## Plaque à coins arrondis et arêtes biseautées, posée sur le plan XZ (dessus vers +Y).
static func plaque(l: float, h: float, e: float, r: float, biseau: float, dessus: Material, corps: Material) -> MeshInstance3D:
    var maillage := ArrayMesh.new()
    var couches := []
    for i in 5:
        var a := i*PI*.5/4
        couches.append([biseau*(1-sin(a)),e*.5-biseau+biseau*sin(a)])
    couches.reverse()
    for i in 5:
        var a := i*PI*.5/4
        couches.append([biseau*(1-cos(a)),-(e*.5-biseau+biseau*sin(a))])
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_smooth_group(0)
    for k in couches.size()-1:
        var p := _contour(l,h,r,couches[k][0])
        var q := _contour(l,h,r,couches[k+1][0])
        for i in p.size():
            var j := (i+1)%p.size()
            var quad := [Vector3(p[i].x,couches[k][1],p[i].y),Vector3(p[j].x,couches[k][1],p[j].y),Vector3(q[j].x,couches[k+1][1],q[j].y),Vector3(q[i].x,couches[k+1][1],q[i].y)]
            for n in [0,1,2,0,2,3]:
                st.add_vertex(quad[n])
    st.generate_normals()
    st.commit(maillage)
    for face in [1,-1]:
        var c: Array = couches[0] if face==1 else couches[-1]
        var p := _contour(l,h,r,c[0])
        st = SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_normal(Vector3(0,face,0))
        for i in p.size():
            for q in [Vector2.ZERO,p[i],p[(i+1)%p.size()]]:
                st.set_uv(Vector2(q.x/l+.5,q.y/h+.5))
                st.add_vertex(Vector3(q.x,c[1],q.y))
        st.commit(maillage)
    maillage.surface_set_material(0,corps)
    maillage.surface_set_material(1,dessus)
    maillage.surface_set_material(2,corps)
    var noeud := MeshInstance3D.new()
    noeud.mesh = maillage
    return noeud

static func piece(parent: Node3D, forme: Mesh, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = forme
    n.position = pos
    n.rotation_degrees = rot
    n.material_override = m
    parent.add_child(n)
    return n

static func cylindre(rayon: float, long: float, haut: float = -1.0) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.bottom_radius = rayon
    c.top_radius = rayon if haut<0 else haut
    c.height = long
    c.radial_segments = 40
    return c

static func tore(a: float, b: float) -> TorusMesh:
    var t := TorusMesh.new()
    t.inner_radius = a
    t.outer_radius = b
    t.rings = 48
    return t

static func modele(fichier: String, echelle: float) -> Node3D:
    var n := (VV.ressource("objets/%s.glb" % fichier) as PackedScene).instantiate() as Node3D
    n.scale = Vector3.ONE*echelle
    var pivot := Node3D.new()
    pivot.add_child(n)
    return pivot

## Objet de l'inventaire par sa forme (reglages/objets.gd). 1 unité = 10 cm.
## « hote » reçoit la page imprimée d'un ticket, « image » l'écran du téléphone.
static func objet(forme: String, hote: Node, image: Texture2D = null) -> Node3D:
    match forme:
        "telephone": return telephone(image)
        "carnet": return carnet_ferme()
        "cles": return cles()
        "torche": return torche()
        "batterie": return batterie()
        "monnaie": return monnaie()
        "tickets": return tickets(hote)
        "enveloppe": return enveloppe()
        "bouteille":
            var b := modele("WaterBottle",7.2)
            b.get_child(0).rotation_degrees = Vector3(90,0,0)
            b.get_child(0).position.y = .4
            return _pivot(b)
        "poisson":
            var p := modele("BarramundiFish",3.3)
            p.get_child(0).rotation_degrees = Vector3(0,0,90)
            p.get_child(0).position.y = .25
            return _pivot(p)
        "radio":
            var r := modele("BoomBox",50)
            r.get_child(0).rotation_degrees = Vector3(-90,180,0)
            r.get_child(0).position.y = .47
            return _pivot(r)
        "avocats":
            var n := Node3D.new()
            for k in 2:
                var a := modele("Avocado",15)
                a.get_child(0).rotation_degrees = Vector3([-90,-80][k],0,[20,-40][k])
                a.position = Vector3([0.0,.62][k],.2,[0.0,.34][k])
                n.add_child(a)
            return n
    return colis()

static func _pivot(n: Node3D) -> Node3D:
    var p := Node3D.new()
    p.add_child(n)
    return p

static func enveloppe() -> Node3D:
    var n := Node3D.new()
    var kraft := matiere(Color("#b98f5c"),.92)
    var corps := plaque(2.3,1.6,.05,.02,.008,kraft,kraft)
    corps.position.y = .03
    n.add_child(corps)
    var rabat := plaque(2.28,.5,.012,.02,.003,matiere(Color("#a67d4c"),.92),kraft)
    rabat.position = Vector3(0,.06,-.54)
    n.add_child(rabat)
    var etiquette := plaque(1.0,.5,.004,.01,.001,matiere(Color("#e9e6d8"),.9),matiere(Color("#e9e6d8"),.9))
    etiquette.position = Vector3(-.35,.058,.25)
    n.add_child(etiquette)
    return n

static func colis() -> Node3D:
    var n := Node3D.new()
    var carton := BoxMesh.new()
    carton.size = Vector3(3.2,2.0,2.3)
    piece(n,carton,Vector3(0,1.0,0),matiere(Color("#a5814f"),.94))
    var ruban := BoxMesh.new()
    ruban.size = Vector3(.5,2.01,2.31)
    piece(n,ruban,Vector3(0,1.005,0),matiere(Color("#c9b083"),.35))
    return n

static func telephone(image: Texture2D) -> Node3D:
    var n := Node3D.new()
    n.add_child(plaque(.74,1.58,.085,.085,.03,matiere(Color("#050606"),.12),matiere(Color("#23282b"),.36,.55)))
    var ecran := matiere(Color.WHITE,.1,0,image)
    ecran.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var dalle := plaque(.692,1.50,.004,.062,.001,ecran,ecran)
    dalle.position.y = .044
    n.add_child(dalle)
    var verre := matiere(Color(.75,.85,.9,.035),.04,.0)
    verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var vitre := plaque(.72,1.56,.004,.075,.001,verre,verre)
    vitre.position.y = .049
    n.add_child(vitre)
    var bouton := matiere(Color("#2b3033"),.4,.6)
    for z in [-.36,-.12]:
        var b := BoxMesh.new()
        b.size = Vector3(.012,.022,.13)
        piece(n,b,Vector3(.373,0,z),bouton)
    return n

static func torche() -> Node3D:
    var n := Node3D.new()
    var noir := matiere(Color("#1b1d1c"),.5,.1)
    var rouge := matiere(Color("#a32218"),.32)
    piece(n,cylindre(.16,1.0),Vector3(0,.16,0),rouge,Vector3(0,0,90))
    for i in 7:
        piece(n,cylindre(.168,.03),Vector3(-.32+i*.075,.16,0),noir,Vector3(0,0,90))
    piece(n,cylindre(.17,.24,.25),Vector3(.60,.2,0),noir,Vector3(0,0,-90))
    piece(n,cylindre(.25,.07),Vector3(.75,.2,0),matiere(Color("#c9cdd0"),.18,.9),Vector3(0,0,90))
    piece(n,cylindre(.21,.074),Vector3(.752,.2,0),matiere(Color("#eef3f0"),.05,.2),Vector3(0,0,90))
    piece(n,cylindre(.175,.07),Vector3(-.52,.16,0),noir,Vector3(0,0,90))
    var b := BoxMesh.new()
    b.size = Vector3(.15,.05,.07)
    piece(n,b,Vector3(.32,.33,0),noir)
    return n

static func cles() -> Node3D:
    var n := Node3D.new()
    var laiton := matiere(Color("#b8923f"),.32,.9)
    var acier := matiere(Color("#b9bdc0"),.27,.95)
    piece(n,tore(.165,.19),Vector3(0,.03,0),acier)
    for k in 2:
        var cle := Node3D.new()
        cle.rotation_degrees.y = [-28,24][k]
        n.add_child(cle)
        var m: Material = [laiton,acier][k]
        cle.add_child(plaque(.24,.26,.03,.1,.008,m,m))
        cle.get_child(0).position = Vector3(0,.03+k*.03,.32)
        var tige := plaque(.085,.42,.028,.012,.006,m,m)
        tige.position = Vector3(0,.03+k*.03,.64)
        cle.add_child(tige)
        for i in 5:
            var b := BoxMesh.new()
            b.size = Vector3([.05,.03,.06,.035,.05][i],.027,.032)
            piece(cle,b,Vector3(.05,.03+k*.03,.56+i*.055),m)
    var cuir := matiere(Color("#5c2f1c"),.7)
    var p := plaque(.22,.5,.035,.08,.01,cuir,cuir)
    p.position = Vector3(-.3,.03,-.24)
    p.rotation_degrees.y = 52
    n.add_child(p)
    return n

## Page dessinée en 2D puis posée sur un objet (tickets, billets fictifs, étiquettes).
static func imprime(hote: Node, taille: Vector2i, dessin: Callable) -> Texture2D:
    var v := SubViewport.new()
    v.size = taille
    v.render_target_update_mode = SubViewport.UPDATE_ONCE
    var c := Control.new()
    c.size = taille
    c.draw.connect(dessin.bind(c))
    v.add_child(c)
    hote.add_child(v)
    return v.get_texture()

static func tickets(hote: Node) -> Node3D:
    var n := Node3D.new()
    var image := imprime(hote,Vector2i(512,256),func(c: Control):
        c.draw_rect(Rect2(0,0,512,256),Color("#efe3c4"))
        c.draw_rect(Rect2(14,14,484,228),Color("#7c2f22"),false,4)
        VV.texte(c,Vector2(34,78),"Atelier Béa","enseigne",50,Color("#7c2f22"))
        VV.texte(c,Vector2(34,122),"Avenue King Akwa, Douala","texte",27,Color("#3a2a20"))
        VV.texte(c,Vector2(34,206),"N° 0147","gras",50,VV.ENCRE_ROUGE)
        for i in 13:
            c.draw_circle(Vector2(400,10+i*20),4,Color("#a08f6a")))
    var tranche := matiere(Color("#d9ceb0"),.9)
    for i in 5:
        var t := plaque(1.0,.5,.012,.01,.004,matiere(Color.WHITE,.85,0,image),tranche)
        t.position = Vector3(i*.012-.02,.012+i*.014,(i%3)*.012)
        t.rotation_degrees.y = [2,-3,1,4,-1][i]
        n.add_child(t)
    return n

static func carnet_ferme() -> Node3D:
    var n := Node3D.new()
    var couv := matiere(Color("#24483f"),.55)
    n.add_child(plaque(1.45,1.95,.13,.05,.012,couv,couv))
    n.get_child(0).position.y = .07
    var bande := plaque(.09,1.955,.135,.01,.004,matiere(Color("#141716"),.7),matiere(Color("#141716"),.7))
    bande.position = Vector3(.5,.07,0)
    n.add_child(bande)
    var etiquette := plaque(.8,.42,.004,.02,.001,matiere(Color("#e9e6d8"),.9),matiere(Color("#e9e6d8"),.9))
    etiquette.position = Vector3(-.16,.138,-.38)
    n.add_child(etiquette)
    return n

static func stylo() -> Node3D:
    var n := Node3D.new()
    var bleu := matiere(Color("#17348f"),.28)
    piece(n,cylindre(.042,1.05),Vector3(0,.05,0),matiere(Color("#dfe6ea"),.16,.0),Vector3(90,0,0))
    piece(n,cylindre(.05,.42),Vector3(0,.05,-.42),bleu,Vector3(90,0,0))
    piece(n,cylindre(.04,.16,.008),Vector3(0,.05,.60),bleu,Vector3(-90,0,180))
    var b := BoxMesh.new()
    b.size = Vector3(.02,.012,.34)
    piece(n,b,Vector3(0,.108,-.42),bleu)
    return n

## Monnaie fictive : pièces sans effigie, aucune reproduction de billets réels.
static func monnaie() -> Node3D:
    var n := Node3D.new()
    var or_ := matiere(Color("#b99243"),.34,.9)
    var arg := matiere(Color("#b4b8ba"),.3,.92)
    var k := 0
    for q in [[0,0,.13,1],[.27,.06,.13,0],[.1,.28,.11,1],[-.2,.2,.13,0],[.36,.33,.1,1],[.02,.03,.12,0]]:
        var y := .018 if k<5 else .052
        var m: Material = or_ if q[3]==1 else arg
        piece(n,cylindre(q[2],.03),Vector3(q[0],y,q[1]),m)
        piece(n,tore(q[2]-.018,q[2]),Vector3(q[0],y+.012,q[1]),m)
        piece(n,cylindre(q[2]*.4,.006),Vector3(q[0],y+.018,q[1]),arg if q[3]==1 else or_)
        k += 1
    return n

static func batterie() -> Node3D:
    var n := Node3D.new()
    n.add_child(plaque(.68,1.35,.2,.09,.05,matiere(Color("#2c3336"),.55),matiere(Color("#2c3336"),.5)))
    n.get_child(0).position.y = .1
    for i in 4:
        var led := matiere(Color("#7fe3c0") if i<2 else Color("#30383a"),.4)
        if i<2:
            led.emission_enabled = true
            led.emission = Color("#63c2ae")
        piece(n,cylindre(.014,.01),Vector3(-.09+i*.06,.2,.5),led)
    var cable := matiere(Color("#d7dad6"),.6)
    var courbe := Curve3D.new()
    for p in [Vector3(0,.09,.67),Vector3(.02,.05,.95),Vector3(.42,.035,1.08),Vector3(.72,.035,.72),Vector3(.66,.035,.2),Vector3(.86,.035,-.2)]:
        courbe.add_point(p)
    for i in range(1,courbe.point_count-1):
        var t := (courbe.get_point_position(i+1)-courbe.get_point_position(i-1))*.2
        courbe.set_point_in(i,-t)
        courbe.set_point_out(i,t)
    var pts := courbe.tessellate(4,3)
    for i in pts.size()-1:
        var c := CapsuleMesh.new()
        c.radius = .026
        c.height = pts[i].distance_to(pts[i+1])+.052
        var s := piece(n,c,(pts[i]+pts[i+1])*.5,cable)
        s.basis = Basis(Quaternion(Vector3.UP,(pts[i+1]-pts[i]).normalized()))
    var fiche := BoxMesh.new()
    fiche.size = Vector3(.1,.05,.18)
    piece(n,fiche,Vector3(.88,.035,-.28),cable,Vector3(0,-24,0))
    return n

static func lumiere_table(parent: Node3D, sol: bool = true, energie: float = 1.0) -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#0d0f0e")
    var ciel := Sky.new()
    var pano := PanoramaSkyMaterial.new()
    pano.panorama = VV.ressource("objets/reflets.webp")
    pano.energy_multiplier = .5
    ciel.sky_material = pano
    env.sky = ciel
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#b9c4cc")
    env.ambient_light_energy = .27*energie
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
    var we := WorldEnvironment.new()
    we.environment = env
    parent.add_child(we)
    var soleil := DirectionalLight3D.new()
    soleil.rotation_degrees = Vector3(-47,-128,0)
    soleil.light_color = Color("#ffe9c8")
    soleil.light_energy = .5*energie
    soleil.shadow_enabled = true
    soleil.shadow_blur = 2.2
    soleil.directional_shadow_max_distance = 40
    soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    parent.add_child(soleil)
    if sol:
        var plan := PlaneMesh.new()
        plan.size = Vector2(24,24)
        var m := matiere(Color("#d8d2c6"),.72,0,VV.ressource("objets/natte_couleur.webp"))
        m.normal_enabled = true
        m.normal_texture = VV.ressource("objets/natte_normale.webp")
        m.normal_scale = .9
        m.uv1_scale = Vector3(2.6,2.6,1)
        m.uv1_offset = Vector3(.12,.3,0)
        m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        piece(parent,plan,Vector3.ZERO,m)
