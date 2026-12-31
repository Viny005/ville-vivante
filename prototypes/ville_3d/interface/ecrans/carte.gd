extends "base.gd"
## Carte : la ville en maquette. Les trajets se comparent en temps, en argent et en humeur de la rue.
const Maquette = preload("../composants/maquette.gd")
const MAJEURS := ["Akwa","Bonanjo","Bonapriso","Deido","Bonaberi","New Bell","Bali","Koumassi","Bépanda","Youpwe","Nkololoun","Camp Yabassi","Ndokoti","Bassa","Bessengue","Makepe II Bonamoussadi","Logbaba","Bonamoussadi","New Deido","Nylon","Congo","Besseke"]
const ECRIT := {"Deido":"Deïdo","Bonaberi":"Bonabéri","New Bell":"New Bell","Youpwe":"Youpwè","Makepe II Bonamoussadi":"Makepe","Bessengue":"Bessengué","New Deido":"New Deïdo","Besseke":"Besséké"}
var maquette
var choix := 0
var trajet: Dictionary:   ## {itineraire, arrivee, detail, moyens:[[nom, durée, prix, icône, note]]}
    get: return etat.lire("trajet")

func construire() -> void:
    onglet = "Carte"
    aides = [["R","Repère"],["Espace","Y aller"],["Échap","Retour à la rue"]]
    maquette = Maquette.new()
    vue_3d().add_child(maquette)
    maquette.construire()
    maquette.cible = Vector2(-330,560)
    maquette.distance = 72
    maquette.angle = 50
    maquette.lacet = -.16
    maquette.cadrer()
    if not "y_aller" in etat.lire("commandes"):
        aides = [["Échap","Retour à la rue"]]
        if not trajet.is_empty():
            aides.push_front(["Z S","Comparer"])
    if trajet.is_empty():
        return
    choix = trajet.get("choix",0)
    var pts := _trace()
    if pts.is_empty():
        return
    maquette.ruban(pts,.52,Color(.05,.05,.03,.9),.15)
    maquette.ruban(pts,.32,VV.TAXI,.17)

## Points du trajet à dessiner. Vide quand le quartier n'a pas d'itinéraire tracé :
## la carte garde alors les prix, les noms et les crédits.
func _trace() -> Array:
    var connus: Dictionary = maquette.donnees.itineraires
    var nom := str(trajet.get("itineraire",""))
    return connus[nom].points if connus.has(nom) else []

func naviguer(sens: Vector2i) -> void:
    if not trajet.is_empty():
        choix = posmod(choix+sens.y,trajet.moyens.size())

func dessiner(c: Control) -> void:
    VV.degrade(c,Rect2(0,0,820,size.y),Color(.02,.03,.03,.86),Color(.02,.03,.03,0))
    var occupes: Array[Rect2] = [Rect2(0,0,640,size.y),Rect2(0,0,size.x,110),Rect2(size.x-680,size.y-90,680,90)]
    var reperes := [[maquette.ecran(etat.lire("position"),.2),"Toi",VV.CRAIE]]
    var pts := _trace()
    if not pts.is_empty():
        var fin: Array = pts[-1]
        reperes.append([maquette.ecran(Vector2(fin[0],fin[1]),.2),trajet.arrivee,VV.TAXI])
    for q in reperes:
        c.draw_line(q[0],q[0]-Vector2(0,54),q[2],4,true)
        c.draw_circle(q[0],9,q[2],true,-1,true)
        VV.texte(c,q[0]-Vector2(0,66),q[1],"gras",30,q[2],1,true)
        occupes.append(Rect2(q[0]-Vector2(VV.largeur(q[1],"gras",30)*.5+6,96),Vector2(VV.largeur(q[1],"gras",30)+12,106)))
    for nom in MAJEURS:
        for n in maquette.donnees.noms:
            if n.nom!=nom:
                continue
            var p: Vector2 = maquette.ecran(Vector2(n.x,n.z),.3)
            var rang := MAJEURS.find(nom)
            var corps := 46.0 if rang<6 else 30.0
            var ecrit: String = ECRIT.get(nom,nom)
            var l := VV.largeur(ecrit,"enseigne",corps)
            # Le nom glisse autour de son point pour ne rien recouvrir
            var libre := false
            for ecart in [Vector2.ZERO,Vector2(0,60),Vector2(0,-60),Vector2(130,20),Vector2(-130,20),Vector2(150,-60),Vector2(-130,-70)]:
                var r := Rect2(p.x+ecart.x-l*.5-8,p.y+ecart.y-corps,l+16,corps*1.3)
                if occupes.any(func(o): return o.intersects(r)) or r.end.x>size.x or r.end.y>size.y-20:
                    continue
                occupes.append(r)
                p += ecart
                libre = true
                break
            if not libre:
                break
            VV.texte(c,p,ecrit,"enseigne" if rang<6 else "enseigne_fine",corps,VV.CRAIE,1,true)
            break
    VV.texte(c,maquette.ecran(Vector2(-1500,-1500),0),"Wouri","enseigne_fine",50,Color("#9cc4c4"),1,true)
    var x := 64.0
    var y := 226.0
    if not trajet.is_empty():
        VV.texte(c,Vector2(x,y),trajet.arrivee,"enseigne",62)
        VV.texte(c,Vector2(x+2,270),trajet.detail,"texte",28,VV.GRIS)
        y = 356.0
        for i in trajet.moyens.size():
            var m: Array = trajet.moyens[i]
            var actif: bool = i==choix
            var t := VV.TAXI if actif else VV.CRAIE
            VV.icone(c,m[3],Vector2(x+24,y-12),46 if actif else 38,t)
            VV.texte(c,Vector2(x+68,y),m[0],"gras",36 if actif else 30,t)
            VV.texte(c,Vector2(x+372,y),m[1],"texte",30,t,2)
            VV.texte(c,Vector2(x+510,y),m[2],"gras",30,t,2)
            y += 36
            if actif and not String(m[4]).is_empty():
                y += 6+VV.paragraphe(c,Vector2(x+68,y+6),m[4],"texte",25,430,VV.CRAIE)
            y += 38
        y += 26
    var faits: Array = etat.lire("en_ce_moment")   # [[icône, phrase]]
    if not faits.is_empty():
        VV.texte(c,Vector2(x,y),"En ce moment","gras",28,VV.GRIS)
    for e in faits:
        y += 48
        VV.icone(c,e[0],Vector2(x+18,y-9),32,VV.CRAIE)
        VV.texte(c,Vector2(x+50,y),e[1],"texte",28)
    VV.texte(c,Vector2(x,size.y-48),"Données © contributeurs OpenStreetMap","texte",20,VV.GRIS,0,true)
