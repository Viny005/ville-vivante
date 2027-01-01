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
    aides = [["Échap","Retour à la rue"]]
    if "appeler" in etat.lire("commandes"):
        aides.push_front(["Espace","Appeler"])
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

func demander(signal_jeu: Signal) -> void:
    if choix<gens.size() and gens[choix].get("present",false):
        signal_jeu.emit("rejoindre",gens[choix].id)

func _process(delta: float) -> void:
    temps += delta
    choix = clampi(choix,1,maxi(1,gens.size()-1))
    if "rejoindre" in etat.lire("commandes"):
        aides = [["Échap","Retour à la rue"]]
        if gens.size()>2:
            aides.push_front(["Q D","Choisir"])
        if choix<gens.size() and gens[choix].get("present",false):
            aides.push_front(["Espace","Rejoindre"])
    super(delta)

func _arc(a: Vector2, b: Vector2) -> PackedVector2Array:
    var p := PackedVector2Array()
    var haut := a.distance_to(b)*.26
    for i in 41:
        var t := i/40.0
        p.append(a.lerp(b,t)-Vector2(0,sin(t*PI)*haut))
    return p

## Écarte les gens d'une même rue pour que chaque nom se lise ; un trait fin
## ramène au vrai lieu.
func _ecarter(vrais: Array) -> Array:
    var p := vrais.duplicate()
    var cadre := Rect2(150,190,size.x-880,size.y-330)
    for i in p.size():
        p[i] += Vector2.from_angle(i*2.4)*.5*i   # deux personnes au même point se séparent
    for _tour in 40:
        for i in p.size():
            for j in range(i+1,p.size()):
                var d: Vector2 = p[j]-p[i]
                var norme := Vector2(d.x/200.0,d.y/96.0)
                if norme.length()<1.0:
                    var pousse := (norme.normalized() if norme.length()>.001 else Vector2.RIGHT)*(1.0-norme.length())*.5
                    p[i] -= Vector2(pousse.x*190.0,pousse.y*92.0)
                    p[j] += Vector2(pousse.x*190.0,pousse.y*92.0)
        for i in p.size():
            p[i] = p[i].clamp(cadre.position,cadre.end)
    return p

func dessiner(c: Control) -> void:
    if gens.size()<2:
        VV.texte(c,Vector2(64,240),"Personne pour l'instant","enseigne",62)
        VV.paragraphe(c,Vector2(66,300),"Salue les gens dans la rue. Ceux que tu connais apparaîtront ici.","texte",30,700)
        return
    var vrais := gens.map(func(g): return maquette.ecran(Vector2(g.x,g.z),.3))
    var pos := _ecarter(vrais)
    for i in pos.size():
        if pos[i].distance_to(vrais[i])>24:
            c.draw_line(vrais[i],pos[i],Color(VV.CRAIE,.4),2,true)
            c.draw_circle(vrais[i],4,Color(VV.CRAIE,.6),true,-1,true)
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
        VV.texte(c,p+Vector2(0,48 if i==choix else 40),g.nom,"enseigne" if i==choix else "gras",42 if i==choix else 30,t,1,true)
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
    VV.texte(c,Vector2(x,y+12),"Se méfie de toi" if g.get("mefiant",false) else LIENS[g.lien],"gras",32,VV.LATERITE if g.get("mefiant",false) else VV.TAXI)
    y += 70
    if not g.memoire.is_empty():
        VV.texte(c,Vector2(x,y),"Entre vous","gras",27,VV.GRIS)
    y += 40
    for m in g.memoire:
        y += VV.paragraphe(c,Vector2(x,y),m,"texte",28,large)+4
    y -= 40
    if g.has("rumeur"):
        y += 66
        VV.texte(c,Vector2(x,y),"Ce qu'on lui a dit de toi","gras",27,VV.LATERITE)
        VV.paragraphe(c,Vector2(x,y+40),g.rumeur,"texte",28,large)
