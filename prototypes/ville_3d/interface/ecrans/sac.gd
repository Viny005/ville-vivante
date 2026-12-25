extends "base.gd"
## Sac : on le vide sur la natte. Les objets sont ceux du monde, en 3D, à leur vraie taille relative.
## Place préférée de chaque forme : [x, z, rotation, décalage du nom vers le bas].
const PLACES := {"tickets":[-1.0,-.25,12.0,.62],"telephone":[-2.45,-.35,-8.0,1.0],"batterie":[-3.55,-.55,7.0,1.35],"bouteille":[.85,-.35,-12.0,1.18],
    "torche":[-3.3,1.35,14.0,.62],"cles":[-1.7,1.28,-30.0,.98],"avocats":[-.35,1.4,0.0,.78],"poisson":[1.62,1.5,-62.0,.78],"carnet":[-1.1,-1.95,4.0,1.2],
    "radio":[-3.05,-2.0,8.0,.85],"monnaie":[.05,-1.55,0.0,.62]}
const BAS := {"enveloppe":.92,"colis":.9}
const REDUIT := {"enveloppe":.62,"colis":.48}   ## trop grands pour la natte à côté du reste
var monde: Node3D
var cam: Camera3D
var ecran_tel: SubViewport
var choix := 0
var objets := []          ## [{o: fiche, n: nœud, p: place, b: décalage du nom}]
var _signature := []

func construire() -> void:
    onglet = "Sac"
    monde = Node3D.new()
    vue_3d().add_child(monde)
    Objets.lumiere_table(monde,true,1.3)
    ecran_tel = SubViewport.new()
    ecran_tel.size = Vector2i(540,1170)
    add_child(ecran_tel)
    var ecran = preload("../composants/ecran_telephone.gd").new()
    ecran.etat = etat
    ecran.page = "accueil" if "accueil" in etat.lire("commandes") else "veille"
    ecran_tel.add_child(ecran)
    cam = Camera3D.new()
    cam.fov = 30
    cam.position = Vector3(.55,10.9,3.6)
    monde.add_child(cam)
    cam.look_at(Vector3(.55,0,-.18))
    _ranger()

## Pose les objets du sac. Appelé à nouveau quand le contenu change.
func _ranger() -> void:
    var liste: Array = etat.lire("sac").objets
    _signature = liste.map(func(o): return [o.id,o.forme])
    for e in objets:
        e.n.queue_free()
    objets.clear()
    var libres := ["poisson","avocats","tickets","torche","batterie","monnaie","cles","radio","bouteille","carnet","telephone"]
    for o in liste:   # chaque forme d'abord à sa place, le reste dans les trous
        if o.forme in libres:
            libres.erase(o.forme)
            objets.append({"o":o,"place":o.forme})
        else:
            objets.append({"o":o,"place":""})
    for e in objets:
        if e.place.is_empty():
            e.place = libres.pop_front() if not libres.is_empty() else "tickets"
        var q: Array = PLACES[e.place]
        var n: Node3D = Objets.objet(e.o.forme,self,ecran_tel.get_texture())
        n.scale = Vector3.ONE*float(REDUIT.get(e.o.forme,1.0))
        e["p"] = Vector3(q[0],.045 if e.o.forme=="telephone" else 0.0,q[1])
        e["b"] = BAS.get(e.o.forme,PLACES[e.o.forme][3] if PLACES.has(e.o.forme) else .8)
        e["n"] = n
        n.position = e.p
        n.rotation_degrees.y = q[2]
        monde.add_child(n)
    choix = clampi(choix,0,maxi(0,objets.size()-1))

func fiche() -> Dictionary:
    return {} if objets.is_empty() else objets[choix].o

func _process(delta: float) -> void:
    if etat.lire("sac").objets.map(func(o): return [o.id,o.forme])!=_signature:
        _ranger()
    aides = [["Échap","Retour à la rue"]]
    if not objets.is_empty():
        if "poser" in etat.lire("commandes"):
            aides.push_front(["X","Poser au sol"])
        if not String(etat.lire("sac").pres).is_empty() and fiche().get("donner",false):
            aides.push_front(["F","Offrir à "+etat.lire("sac").pres])
        aides.push_front(["ZQSD","Choisir"])
    super(delta)

func action(touche: int, signal_jeu: Signal) -> void:
    if objets.is_empty():
        return
    if touche==KEY_X and "poser" in etat.lire("commandes"):
        signal_jeu.emit("poser",fiche().id)
    elif touche==KEY_F and not String(etat.lire("sac").pres).is_empty() and fiche().get("donner",false):
        signal_jeu.emit("offrir",fiche().id)

func naviguer(sens: Vector2i) -> void:
    if objets.is_empty():
        return
    var ici: Vector3 = objets[choix].p
    var mieux := -1
    var score := 1e9
    for i in objets.size():
        var d: Vector3 = objets[i].p-ici
        var v := Vector2(d.x,d.z)
        var avance := v.dot(Vector2(sens))
        var ecart := v.length()+absf(v.dot(Vector2(sens).orthogonal()))*1.5
        if i!=choix and avance>.2 and ecart<score:
            score = ecart
            mieux = i
    if mieux>=0:
        choix = mieux

func dessiner(c: Control) -> void:
    VV.degrade(c,Rect2(size.x-920,0,500,size.y),Color(.03,.03,.02,0),Color(.03,.03,.02,.9))
    c.draw_rect(Rect2(size.x-420,0,420,size.y),Color(.03,.03,.02,.9))
    var x := size.x-590.0
    var total := 0.0
    for i in objets.size():
        var e: Dictionary = objets[i]
        total += e.o.poids
        e.n.position.y = move_toward(e.n.position.y,e.p.y+(.28 if i==choix else 0.0),.04)
        var p := cam.unproject_position(e.p+Vector3(0,0,e.b))
        VV.texte(c,p,e.o.nom,"gras",29 if i==choix else 26,VV.TAXI if i==choix else VV.CRAIE,1,true)
    if objets.is_empty():
        VV.texte(c,Vector2(x,236),"Rien sur toi","enseigne",60)
    else:
        var s := fiche()
        var haut := VV.paragraphe(c,Vector2(x,236),s.nom,"enseigne",60 if s.nom.length()<17 else 46,520)
        VV.texte(c,Vector2(x+2,216+haut),s.etat,"texte",28,VV.GRIS)
        var y := 280.0+haut
        if not String(s.get("texte","")).is_empty():
            y += VV.paragraphe(c,Vector2(x,y),s.texte,"texte",30,520)+26
        for u in s.get("usages",[]):
            VV.icone(c,"arrow-elbow-up-right",Vector2(x+14,y-10),28,VV.TAXI)
            VV.texte(c,Vector2(x+40,y),u,"gras",31,VV.CRAIE)
            y += 48
    var limite := maxf(.001,etat.lire("sac").poids_course)
    var bas := size.y-250
    var lourd := total>limite
    VV.texte(c,Vector2(x,bas),("%.1f kg" % total).replace(".",","),"enseigne",54,VV.LATERITE if lourd else VV.CRAIE)
    var borne := ("%.1f" % limite).trim_suffix(".0").replace(".",",")
    VV.texte(c,Vector2(x+2,bas+42),"Trop lourd pour courir, au-delà de %s kg." % borne if lourd else "Tu peux encore courir. Au-delà de %s kg, non." % borne,"texte",26,VV.GRIS)
    c.draw_rect(Rect2(x,bas+64,520,8),Color(VV.CRAIE,.22))
    c.draw_rect(Rect2(x,bas+64,520*minf(1.0,total/limite),8),VV.LATERITE if lourd else VV.CRAIE)
