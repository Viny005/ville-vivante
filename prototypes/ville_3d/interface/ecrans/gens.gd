extends "base.gd"
## Les gens : chacun est là où sa journée l'a mené. Les fils montrent qui parle à qui, donc où va la rumeur.
const Maquette = preload("../composants/maquette.gd")
const LIENS := ["De vue","On se salue","On se parle","On se confie","La famille"]
var maquette
var choix := 1
var gens: Array:
    get: return etat.lire("gens")
var fils: Array:
    get: return etat.lire("liens").get("fils",[])
var rumeur_fils: Array:
    get: return etat.lire("liens").get("rumeur",[])
var temps := 0.0

func construire() -> void:
    onglet = "Gens"
    aides = [["Espace","Appeler"],["R","Le rejoindre"],["Échap","Retour à la rue"]]
    maquette = Maquette.new()
    vue_3d().add_child(maquette)
    maquette.construire(true)
    maquette.cible = Vector2(700,-150)
    maquette.distance = 92
    maquette.angle = 54
    maquette.lacet = -.1
    maquette.cadrer()

func naviguer(sens: Vector2i) -> void:
    if gens.size()<2:
        return
    choix = posmod(choix-1+sens.y+sens.x,gens.size()-1)+1

func _process(delta: float) -> void:
    temps += delta
    super(delta)

func _arc(a: Vector2, b: Vector2) -> PackedVector2Array:
    var p := PackedVector2Array()
    var haut := a.distance_to(b)*.26
    for i in 41:
        var t := i/40.0
        p.append(a.lerp(b,t)-Vector2(0,sin(t*PI)*haut))
    return p

func dessiner(c: Control) -> void:
    var pos := gens.map(func(g): return maquette.ecran(Vector2(g.x,g.z),.3))
    for f in fils:
        var vif: bool = f[0]==choix or f[1]==choix
        var arc := _arc(pos[f[0]],pos[f[1]])
        c.draw_polyline(arc,Color(0,0,0,.35),2.0+f[2]*2.2+3,true)
        c.draw_polyline(arc,Color(VV.CRAIE,.92 if vif else .5),1.0+f[2]*1.6,true)
    for f in rumeur_fils:
        var arc := _arc(pos[f[0]],pos[f[1]])
        for i in range(0,40,4):
            var k := (i+int(temps*8))%40
            c.draw_line(arc[k],arc[k+1],VV.LATERITE,6,true)
    for i in gens.size():
        var g: Dictionary = gens[i]
        var p: Vector2 = pos[i]
        var t := VV.TAXI if i==choix else VV.CRAIE
        c.draw_circle(p,15 if i==choix else 10,Color(0,0,0,.5),true,-1,true)
        c.draw_circle(p,11 if i==choix else 7,t,true,-1,true)
        VV.texte(c,p+Vector2(0,-26 if i==choix else 40),g.nom,"enseigne" if i==choix else "gras",42 if i==choix else 30,t,1,true)
    VV.degrade(c,Rect2(size.x-820,0,260,size.y),Color(.02,.03,.03,0),Color(.02,.03,.03,.9))
    c.draw_rect(Rect2(size.x-560,0,560,size.y),Color(.02,.03,.03,.9))
    var x := size.x-560.0
    var large := 496.0
    var g: Dictionary = gens[choix]
    var y := 128.0
    var photo: Texture2D = etat.lire("photos").get(g.nom)
    if photo!=null:
        c.draw_texture_rect(photo,Rect2(x,y,large,250),false)
        y += 250
    y += 70
    VV.texte(c,Vector2(x,y),g.nom,"enseigne",66)
    if not g.has("role"):
        VV.texte(c,Vector2(x,y+48),LIENS[g.lien],"texte",29,VV.GRIS)
        return
    VV.texte(c,Vector2(x+2,y+44),g.role,"texte",28,VV.CRAIE)
    VV.texte(c,Vector2(x+2,y+80),g.ou,"texte",28,VV.GRIS)
    y += 148
    # Le lien se dit en mots, pas en pourcentage
    var xx := x
    for i in LIENS.size():
        var ici: bool = i==g.lien
        c.draw_rect(Rect2(xx,y-34,large/5-6,6),VV.TAXI if i<=g.lien else Color(VV.CRAIE,.25))
        xx += large/5
    VV.texte(c,Vector2(x,y+12),LIENS[g.lien],"gras",32,VV.TAXI)
    y += 70
    VV.texte(c,Vector2(x,y),"Il se souvient","gras",27,VV.GRIS)
    for m in g.memoire:
        y += 40
        VV.texte(c,Vector2(x,y),m,"texte",28)
    if g.has("rumeur"):
        y += 66
        VV.texte(c,Vector2(x,y),"On parle de toi chez lui","gras",27,VV.LATERITE)
        VV.paragraphe(c,Vector2(x,y+40),g.rumeur,"texte",28,large)
