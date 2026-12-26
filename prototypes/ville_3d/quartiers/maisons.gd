extends RefCounted
## Maisons de quartier populaire, bâties sur leurs emprises réelles. Repère d'une
## maison : origine au centre au niveau du sol, façade vers +Z, largeur selon X.
## Proportions relevées sur docs/REFERENCES_PHOTOS_DOUALA.md : surtout ciment, blanc et crème.
const MURS := ["mur_blanc","mur_ciment","mur_creme","mur_blanc","mur_ciment","mur_creme","mur_ocre","mur_saumon","mur_rose","mur_bleu","mur_vert"]
const TOLES := ["tole_grise","tole_grise","tole_neuve","tole_grise","tole_grise","tole_brune","tole_rouge"]
const PORTES := ["porte_bleue","porte_verte","porte_brune","porte_rouge"]
const LINGE := ["linge_a","linge_b","linge_c","linge_d","linge_e","linge_f","linge_b"]
var b                          ## batisseur.gd
var g := RandomNumberGenerator.new()
var reglages: Dictionary
var boutiques: Array = []      ## {"place":Transform3D,"large":float} pour les enseignes
var details := true
var cabanes := 0               ## nombre de baraques construites

func ouverture(x0: float, x1: float, y0: float, y1: float, genre: String) -> Dictionary:
    return {"x0":x0,"x1":x1,"y0":y0,"y1":y1,"genre":genre}

## Mur percé dans le plan local d'un côté. pose : origine en bas à gauche, X le long, Z dehors.
func mur(matiere: String, pose: Transform3D, large: float, bas: float, haut: float, trous: Array, socle := "") -> void:
    var avant: Transform3D = b.repere
    b.repere = avant*pose
    var bandes := [[bas,haut,matiere]]
    if not socle.is_empty() and bas<.1:
        bandes = [[-.8,.85,socle],[.85,haut,matiere]]
    elif bas<.1:
        bandes = [[-.8,haut,matiere]]
    for bande in bandes:
        var x := 0.0
        for t: Dictionary in trous+[ouverture(large,large,0,0,"")]:
            _pan(bande[2],x,t.x0,bande[0],bande[1],haut)
            if t.x1>t.x0:
                _pan(bande[2],t.x0,t.x1,bande[0],minf(bande[1],bas+t.y0),haut)
                _pan(bande[2],t.x0,t.x1,maxf(bande[0],bas+t.y1),bande[1],haut)
            x = t.x1
    for t: Dictionary in trous:
        _garnir(matiere,t,bas)
    b.repere = avant

func _pan(matiere: String, x0: float, x1: float, y0: float, y1: float, haut: float) -> void:
    if x1-x0>.01 and y1-y0>.01:
        b.quad(matiere,Vector3(x0,y0,0),Vector3(x1,y0,0),Vector3(x1,y1,0),Vector3(x0,y1,0),
            clampf(1.0-(haut-y1)/2.6,0,1),clampf(1.0-(haut-y0)/2.6,0,1))

func _garnir(matiere: String, t: Dictionary, bas: float) -> void:
    var y0: float = bas+t.y0
    var y1: float = bas+t.y1
    var x0: float = t.x0
    var x1: float = t.x1
    var r := -.16
    b.quad(matiere,Vector3(x0,y0,0),Vector3(x0,y0,r),Vector3(x0,y1,r),Vector3(x0,y1,0))
    b.quad(matiere,Vector3(x1,y0,r),Vector3(x1,y0,0),Vector3(x1,y1,0),Vector3(x1,y1,r))
    b.quad(matiere,Vector3(x0,y1,r),Vector3(x1,y1,r),Vector3(x1,y1,0),Vector3(x0,y1,0))
    match t.genre:
        "porte":
            var p: String = PORTES[g.randi()%PORTES.size()]
            b.quad(p,Vector3(x0,y0,r+.04),Vector3(x1,y0,r+.04),Vector3(x1,y1,r+.04),Vector3(x0,y1,r+.04))
            if details:
                for k in 3:
                    var y := lerpf(y0+.14,y1-.06,k/3.0)
                    b.boite(p,Vector3(x0+.10,y,r+.04),Vector3(x1-.10,y+(y1-y0)/3.0-.16,r+.065),"gdha")
            b.boite("beton",Vector3(x0-.1,y0-.5,-.05),Vector3(x1+.1,y0-.02,.42),"gdha")
        "fenetre":
            b.quad("vitre_"+["a","b","c"][g.randi()%3],Vector3(x0,y0,r),Vector3(x1,y0,r),Vector3(x1,y1,r),Vector3(x0,y1,r))
            b.boite("ciment",Vector3(x0-.06,y0-.07,-.04),Vector3(x1+.06,y0,.07),"gdhab")
            if details:
                # Lames de nacos, puis grille antivol.
                var lames := int((y1-y0)/.16)
                for k in lames:
                    b.quad("alu",Vector3(x0,y0+k*.16+.02,r+.02),Vector3(x1,y0+k*.16+.02,r+.02),Vector3(x1,y0+k*.16+.05,r+.05),Vector3(x0,y0+k*.16+.05,r+.05))
                var barres := maxi(3,int((x1-x0)/.18))
                for k in range(1,barres):
                    var x := lerpf(x0,x1,float(k)/barres)
                    b.quad("fer",Vector3(x-.008,y0,-.02),Vector3(x+.008,y0,-.02),Vector3(x+.008,y1,-.02),Vector3(x-.008,y1,-.02))
                for k in [.25,.75]:
                    var y := lerpf(y0,y1,k)
                    b.quad("fer",Vector3(x0,y-.01,-.018),Vector3(x1,y-.01,-.018),Vector3(x1,y+.01,-.018),Vector3(x0,y+.01,-.018))
        "claustra":
            b.quad("sombre",Vector3(x0,y0,r),Vector3(x1,y0,r),Vector3(x1,y1,r),Vector3(x0,y1,r))
            for k in 4:
                var y := lerpf(y0,y1,k/4.0)
                b.boite("ciment",Vector3(x0,y,r+.02),Vector3(x1,y+.04,-.01),"gdhab")
            var n := maxi(2,int((x1-x0)/.2))
            for k in n:
                var x := lerpf(x0,x1,float(k)/n)
                b.boite("ciment",Vector3(x,y0,r+.02),Vector3(x+.04,y1,-.012),"gda")
        "rideau":
            b.quad("rideau",Vector3(x0,y0,r),Vector3(x1,y0,r),Vector3(x1,y1,r),Vector3(x0,y1,r))
        "boutique":
            _boutique(x0,x1,y0,y1)

func _boutique(x0: float, x1: float, y0: float, y1: float) -> void:
    var f := -1.9
    b.quad("interieur",Vector3(x0,y0,f),Vector3(x1,y0,f),Vector3(x1,y1,f),Vector3(x0,y1,f))
    b.quad("ciment",Vector3(x0,y0,f),Vector3(x0,y0,-.16),Vector3(x0,y1,-.16),Vector3(x0,y1,f)) # retour gauche, vu de droite
    b.quad("ciment",Vector3(x0,y0,-.16),Vector3(x0,y0,f),Vector3(x0,y1,f),Vector3(x0,y1,-.16))
    b.quad("ciment",Vector3(x1,y0,f),Vector3(x1,y0,-.16),Vector3(x1,y1,-.16),Vector3(x1,y1,f))
    b.quad("ciment",Vector3(x1,y0,-.16),Vector3(x1,y0,f),Vector3(x1,y1,f),Vector3(x1,y1,-.16))
    b.quad("beton",Vector3(x0,y0,-.16),Vector3(x1,y0,-.16),Vector3(x1,y0,f),Vector3(x0,y0,f))
    b.quad("ciment",Vector3(x0,y1,f),Vector3(x1,y1,f),Vector3(x1,y1,-.16),Vector3(x0,y1,-.16))
    b.boite("bois",Vector3(x0+.05,y0,-.75),Vector3(x1-.75,y0+.95,-.30))
    for k in 3:
        var y := y0+.85+k*.48
        b.boite("bois",Vector3(x0+.03,y,f+.02),Vector3(x1-.03,y+.03,f+.34),"hab")
        var x := x0+.10
        while x<x1-.2:
            var l := g.randf_range(.10,.24)
            var h := g.randf_range(.12,.34)
            b.boite("produit_"+["a","b","c","d"][g.randi()%4],Vector3(x,y+.03,f+.08),Vector3(x+l,y+.03+h,f+.26),"gdha")
            x += l+g.randf_range(.01,.10)

## Côtés dans l'ordre : façade, droite, arrière, gauche. Renvoie [pose, longueur].
static func cotes(w: float, d: float) -> Array:
    return [
        [Transform3D(Basis.IDENTITY,Vector3(-w*.5,0,d*.5)),w],
        [Transform3D(Basis(Vector3.UP,PI*.5),Vector3(w*.5,0,d*.5)),d],
        [Transform3D(Basis(Vector3.UP,PI),Vector3(w*.5,0,-d*.5)),w],
        [Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-w*.5,0,-d*.5)),d]]

func _percer(large: float, facade: bool, etage: bool, boutique: bool) -> Array:
    var trous := []
    if large<2.2:
        return trous
    if boutique:
        var l := clampf(large*.42,1.9,3.0)
        var x := .35
        trous.append(ouverture(x,x+l,0.02,2.35,"boutique" if g.randf()<.62 else "rideau"))
        x += l+.45
        if large-x>1.3:
            trous.append(ouverture(x,x+.92,0.05,2.10,"porte"))
            x += 1.5
        if large-x>1.6:
            trous.append(ouverture(x+.2,x+1.3,1.0,2.05,"fenetre"))
        return trous
    var pas := g.randf_range(2.3,3.1)
    var n := maxi(1,int(large/pas))
    var porte := g.randi()%n if facade and not etage else -1
    for i in n:
        var c := large*(i+.5)/n
        if i==porte:
            trous.append(ouverture(c-.46,c+.46,.05,2.12,"porte"))
        elif facade or etage or g.randf()<.42:
            var l := g.randf_range(.42,.62)
            if g.randf()<.18 and not facade:
                trous.append(ouverture(c-.35,c+.35,1.75,2.2,"claustra"))
            else:
                trous.append(ouverture(c-l,c+l,.98,2.05,"fenetre"))
    return trous

func maison(w: float, d: float, pres_rue: bool, pres_canal := false) -> float:
    var aire := w*d
    b.decalage = Vector2(g.randf(),g.randf())*7.0
    if aire<15.0 or pres_canal and aire<60.0 and g.randf()<float(reglages.baraques):
        return cabane(w,d)
    if aire>95.0 and minf(w,d)>6.5 and g.randf()<float(reglages.etages):
        return immeuble(w,d,1+g.randi()%2+(1 if g.randf()<.25 else 0),pres_rue)
    var h := g.randf_range(2.75,3.15)
    var nu := g.randf()<float(reglages.parpaing)
    var peinture: String = MURS[g.randi()%MURS.size()]
    var boutique := pres_rue and w>3.6 and g.randf()<float(reglages.commerces)
    var socle := "socle" if not nu and g.randf()<.45 else ""
    var i := 0
    for c in cotes(w,d):
        # Souvent, seule la façade est enduite et peinte.
        var m := "parpaing" if nu or (i>0 and g.randf()<.25) else peinture
        mur(m,c[0],c[1],0,h,_percer(c[1],i==0,false,boutique and i==0),socle if m!="parpaing" else "")
        i += 1
    if boutique:
        _enseigne(w,d,h)
    if minf(w,d)<4.6 or g.randf()<.18:
        appentis(w,d,h,"parpaing" if nu else peinture)
    else:
        deux_pans(w,d,h,"parpaing" if nu else peinture)
    if details:
        _abords(w,d)
        if g.randf()<.30:
            parabole(Vector3(w*g.randf_range(-.35,.35),h+.35,d*.5-.25))
    return h

func _enseigne(w: float, d: float, h: float) -> void:
    var l := clampf(w*.42,1.9,3.0)
    var x0 := -w*.5+.30
    # Avancée de tôle sur deux poteaux, enseigne peinte au-dessus de l'ouverture.
    var t: String = TOLES[g.randi()%TOLES.size()]
    var y := minf(h-.05,2.72)
    b.feuille(t,Vector3(x0-.2,y-.42,d*.5+1.55),Vector3(x0+l+.3,y-.42,d*.5+1.55),Vector3(x0+l+.3,y,d*.5+.02),Vector3(x0-.2,y,d*.5+.02))
    for x in [x0-.1,x0+l+.2]:
        b.boite("bois",Vector3(x-.04,-.4,d*.5+1.40),Vector3(x+.04,y-.40,d*.5+1.48))
    b.boite("enseigne_"+str(g.randi()%4),Vector3(x0-.1,y-.62,d*.5+1.56),Vector3(x0+l+.2,y-.18,d*.5+1.60),"gdhar")
    boutiques.append({"place":b.repere*Transform3D(Basis.IDENTITY,Vector3(x0+l*.5+.05,y-.40,d*.5+1.615)),"large":l+.1})

func deux_pans(w: float, d: float, h: float, pignon: String) -> void:
    var tourne := d>w
    var avant: Transform3D = b.repere
    if tourne:
        b.repere = avant*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
        var e := w
        w = d
        d = e
    var f := g.randf_range(.17,.29)*d*.5
    var o := g.randf_range(.35,.60)
    var pente := f/(d*.5)
    var t: String = TOLES[g.randi()%TOLES.size()]
    var x := w*.5+o*.7
    var z := d*.5+o
    var y := h-o*pente
    b.triangle(pignon,Vector3(w*.5,h,d*.5),Vector3(w*.5,h,-d*.5),Vector3(w*.5,h+f,0))
    b.triangle(pignon,Vector3(-w*.5,h,-d*.5),Vector3(-w*.5,h,d*.5),Vector3(-w*.5,h+f,0))
    b.feuille(t,Vector3(-x,y,z),Vector3(x,y,z),Vector3(x,h+f,0),Vector3(-x,h+f,0))
    b.feuille(TOLES[g.randi()%TOLES.size()] if g.randf()<.3 else t,Vector3(x,y,-z),Vector3(-x,y,-z),Vector3(-x,h+f,0),Vector3(x,h+f,0))
    b.boite(t,Vector3(-x,h+f+.005,-.16),Vector3(x,h+f+.03,.16),"gdhar")
    # Panneaux dépareillés, posés par-dessus les anciens.
    for k in g.randi_range(0,3):
        var l := g.randf_range(.9,2.6)
        var c := g.randf_range(-x,maxf(-x,x-l))
        var s := 1.0 if g.randf()<.5 else -1.0
        var bas := Vector3(c if s>0 else c+l,y+.025,s*z)
        var fin := Vector3(c+l if s>0 else c,y+.025,s*z)
        b.quad(TOLES[g.randi()%TOLES.size()],bas,fin,Vector3(fin.x,h+f+.025,0),Vector3(bas.x,h+f+.025,0))
    if details:
        for s in [-1.0,1.0]:
            b.boite("bois",Vector3(-x,y-.13,s*z-.012),Vector3(x,y-.005,s*z+.012),"gdabr")
        for k in int(w/1.1):
            var c := -w*.5+.5+k*1.1
            for s in [-1.0,1.0]:
                b.barre("bois",Vector3(c,h-.03,s*d*.5),Vector3(c,y-.05,s*z),.07)
    _lest(w,d,h,f)
    b.repere = avant

func appentis(w: float, d: float, h: float, mur_: String) -> void:
    var f := d*.16
    var o := .4
    var t: String = TOLES[g.randi()%TOLES.size()]
    b.quad(mur_,Vector3(w*.5,h,-d*.5),Vector3(-w*.5,h,-d*.5),Vector3(-w*.5,h+f,-d*.5),Vector3(w*.5,h+f,-d*.5),1.0,.7)
    b.triangle(mur_,Vector3(w*.5,h,d*.5),Vector3(w*.5,h,-d*.5),Vector3(w*.5,h+f,-d*.5))
    b.triangle(mur_,Vector3(-w*.5,h,-d*.5),Vector3(-w*.5,h,d*.5),Vector3(-w*.5,h+f,-d*.5))
    var p := f/d
    b.feuille(t,Vector3(-w*.5-o,h-o*p+.02,d*.5+o),Vector3(w*.5+o,h-o*p+.02,d*.5+o),Vector3(w*.5+o,h+f+o*p+.02,-d*.5-o),Vector3(-w*.5-o,h+f+o*p+.02,-d*.5-o))
    b.boite("bois",Vector3(-w*.5-o,h-o*p-.11,d*.5+o-.02),Vector3(w*.5+o,h-o*p+.01,d*.5+o),"gdabr")

## Parpaings et vieux pneus posés pour tenir les tôles.
func _lest(w: float, d: float, h: float, f: float) -> void:
    for k in g.randi_range(1,5):
        var x := g.randf_range(-w*.45,w*.45)
        var z := g.randf_range(-d*.42,d*.42)
        var y := h+f*(1.0-absf(z)/(d*.5))
        if g.randf()<.25:
            b.rond("pneu",Vector3(x,y-.02,z),.30,.30,.17,10)
        else:
            b.boite("parpaing",Vector3(x-.2,y-.05,z-.1),Vector3(x+.2,y+.15,z+.1))

func cabane(w: float, d: float) -> float:
    cabanes += 1
    var h := g.randf_range(2.1,2.4)
    var m: String = ["bois_gris","bois_gris","bois_gris","tole_rouille","tole_grise","parpaing"][g.randi()%6]
    var i := 0
    for c in cotes(w,d):
        var trous := [ouverture(c[1]*.5-.4,c[1]*.5+.4,.05,1.9,"porte")] if i==0 and c[1]>1.6 else []
        mur(m,c[0],c[1],0,h,trous)
        i += 1
    appentis(w,d,h,m)
    return h

func immeuble(w: float, d: float, etages: int, pres_rue: bool) -> float:
    var he := 3.0
    var peinture: String = MURS[g.randi()%MURS.size()]
    var chantier := g.randf()<.35
    var boutique := pres_rue and g.randf()<float(reglages.commerces)+.2
    for e in etages+1:
        var i := 0
        var brut := chantier and e==etages
        for c in cotes(w,d):
            var m := "parpaing" if brut or (i>0 and chantier) else peinture
            mur(m,c[0],c[1],e*he,(e+1)*he-.16,_percer(c[1],i==0,e>0,boutique and i==0 and e==0),"socle" if e==0 and m!="parpaing" else "")
            i += 1
        var a := 1.15 if e<etages and e>=0 else .25
        b.boite("ciment",Vector3(-w*.5-.12,(e+1)*he-.16,-d*.5-.12),Vector3(w*.5+.12,(e+1)*he,d*.5+a),"gdhabr")
        if e<etages:
            _balcon(w,d,(e+1)*he,a)
    if boutique:
        _enseigne(w,d,3.0)
    var h := (etages+1)*he
    # Terrasse : acrotère, fers en attente, réservoir d'eau.
    if not chantier:
        for c in cotes(w,d):
            var avant: Transform3D = b.repere
            b.repere = avant*c[0]
            b.boite(peinture,Vector3(0,h,-.14),Vector3(c[1],h+.75,0),"har",.8)
            b.repere = avant
    for x in [-w*.5+.25,0.0,w*.5-.25]:
        for z in [-d*.5+.25,d*.5-.25]:
            b.boite("ciment",Vector3(x-.13,h,z-.13),Vector3(x+.13,h+.45,z+.13))
            for k in 4:
                var q := Vector3(x+(.08 if k%2 else -.08),h+.4,z+(.08 if k<2 else -.08))
                b.barre("rouille",q,q+Vector3(g.randf_range(-.06,.06),g.randf_range(.5,1.0),g.randf_range(-.06,.06)),.016)
    if g.randf()<.7:
        var c := Vector3(g.randf_range(-w*.25,w*.25),h,g.randf_range(-d*.25,d*.25))
        b.boite("ciment",c+Vector3(-.6,0,-.6),c+Vector3(.6,.9,.6))
        b.rond("reservoir",c+Vector3(0,.9,0),.55,.50,1.25,24)
    return h

func _balcon(w: float, d: float, y: float, a: float) -> void:
    var z := d*.5+a-.06
    var plein := g.randf()<.4
    if plein:
        b.boite("ciment",Vector3(-w*.5,y,z-.10),Vector3(w*.5,y+.85,z),"gdhar",.5)
    else:
        for h in [.45,.95]:
            b.boite("fer",Vector3(-w*.5,y+h,z-.04),Vector3(w*.5,y+h+.035,z),"gdhabr")
        if details:
            for k in int(w/.16):
                b.quad("fer",Vector3(-w*.5+k*.16,y,z),Vector3(-w*.5+k*.16+.014,y,z),Vector3(-w*.5+k*.16+.014,y+.95,z),Vector3(-w*.5+k*.16,y+.95,z))
    if details and g.randf()<.6:
        _fil_linge(Vector3(-w*.4,y+1.9,z-.25),Vector3(w*g.randf_range(.0,.4),y+1.9,z-.25))

func _fil_linge(a: Vector3, c: Vector3) -> void:
    b.barre("fer",a,c,.008)
    var s := .15
    var longueur := a.distance_to(c)
    var dir := (c-a).normalized()
    var dehors := dir.cross(Vector3.UP).normalized()
    while s<longueur-.8:
        var p := a+dir*s
        var m: String = LINGE[g.randi()%LINGE.size()]
        var genre := g.randf()
        if genre<.40:
            s += _maillot(m,p,dir,dehors)
        elif genre<.62:
            s += _pantalon(m,p,dir,dehors)
        else:
            s += _pagne(m,p,dir,dehors,g.randf_range(.45,.75),g.randf_range(.55,1.0))
        s += g.randf_range(.05,.45)

func _maillot(m: String, p: Vector3, dir: Vector3, dehors: Vector3) -> float:
    var l := g.randf_range(.36,.50)
    var h := l*1.25
    var bat: Vector3 = dehors*g.randf_range(-.10,.10)
    _drap(m,p+dir*.12,dir*l,Vector3.DOWN*h+bat,dehors)
    for cote in [0.0,1.0]:
        var epaule: Vector3 = p+dir*(.12+l*cote)
        var bras: Vector3 = dir*(-.13 if cote==0.0 else .13)+Vector3.DOWN*.17+bat*.3
        b.feuille(m,epaule+Vector3.DOWN*.17,epaule+bras+Vector3.DOWN*.06,epaule+bras,epaule)
    return l+.24

func _pantalon(m: String, p: Vector3, dir: Vector3, dehors: Vector3) -> float:
    var l := g.randf_range(.34,.42)
    var h := g.randf_range(.5,.98)
    var bat: Vector3 = dehors*g.randf_range(-.08,.08)
    _drap(m,p,dir*l,Vector3.DOWN*.24,dehors)
    for cote in [0.0,.53]:
        _drap(m,p+dir*l*cote+Vector3.DOWN*.24,dir*l*.47,Vector3.DOWN*(h-.24)+bat*(1.0 if cote==0.0 else .4),dehors)
    return l

func _pagne(m: String, p: Vector3, dir: Vector3, dehors: Vector3, l: float, h: float) -> float:
    _drap(m,p,dir*l,Vector3.DOWN*h+dehors*g.randf_range(-.12,.12),dehors)
    return l

## Tissu suspendu, plissé et un peu creusé entre les pinces.
func _drap(m: String, p: Vector3, large: Vector3, chute: Vector3, dehors: Vector3) -> void:
    var n := maxi(2,int(large.length()/.09))
    var phase := g.randf()*TAU
    for k in n:
        var bords := []
        for i in [k,k+1]:
            var t := float(i)/n
            var pli := dehors*sin(phase+t*n*1.9)*.022
            var creux := Vector3.DOWN*.035*sin(t*PI)
            bords.append([p+large*t+creux+pli*.3,p+large*t+creux+chute*(1.0+.05*sin(phase+t*4.0))+pli])
        b.feuille(m,bords[0][1],bords[1][1],bords[1][0],bords[0][0])

## Vie devant la maison : bidons, bassines, marmites, linge, réserve de parpaings.
func _abords(w: float, d: float) -> void:
    var z := d*.5+.35
    for k in g.randi_range(0,4):
        bidon(Vector3(g.randf_range(-w*.5+.2,w*.5-.2),0,z+g.randf_range(0,.5)))
    if g.randf()<.5:
        b.rond("bassine_"+["a","b"][g.randi()%2],Vector3(g.randf_range(-w*.4,w*.4),0,z+.5),.22,.32,.20,14,false)
    if g.randf()<.35:
        var x := -w*.5-.5
        for k in g.randi_range(4,14):
            b.boite("parpaing",Vector3(x-.4-.42*(k%3),.2*int(k/3.0),-.1),Vector3(x-.42*(k%3),.2*int(k/3.0)+.19,.1))
    if g.randf()<.35 and w>4.0:
        var y := 1.8
        var c := d*.5+1.1
        for x in [-w*.4,w*.35]:
            b.barre("bois",Vector3(x,-.2,c),Vector3(x,y+.06,c),.06)
        _fil_linge(Vector3(-w*.4,y,c),Vector3(w*.35,y,c))

## Antenne parabolique tournée vers le ciel, sur un petit bras.
func parabole(p: Vector3) -> void:
    var avant: Transform3D = b.repere
    b.barre("fer",p-Vector3.UP*.45,p,.04)
    b.repere = avant*Transform3D(Basis.from_euler(Vector3(deg_to_rad(38),g.randf()*TAU,0)),p)
    b.rond("parabole",Vector3.ZERO,.06,.42,.13,16)
    b.barre("fer",Vector3(0,.10,0),Vector3(0,.50,.10),.02)
    b.repere = avant

func bidon(p: Vector3) -> void:
    var m: String = "bidon_"+["a","b","c"][g.randi()%3]
    b.boite(m,p+Vector3(-.12,0,-.09),p+Vector3(.12,.32,.09))
    b.boite(m,p+Vector3(-.08,.36,-.02),p+Vector3(.03,.40,.02),"gdhabr")
    b.rond(m,p+Vector3(.07,.32,0),.03,.03,.06,6)
