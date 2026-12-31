extends Control
## Affichage en jeu. Chaque élément n'existe que lorsqu'il sert ; rien n'est permanent sauf la mini-carte (masquable).
const VV = preload("../style.gd")
const MiniCarte = preload("mini_carte.gd")
var etat
var telephone            ## telephone.gd, posé par interface.gd : il cache la droite de l'écran
var mini
var temps := 0.0

func _ready() -> void:
    set_anchors_preset(PRESET_FULL_RECT)
    mouse_filter = MOUSE_FILTER_IGNORE
    mini = MiniCarte.new()
    mini.etat = etat
    add_child(mini)
    etat.change.connect(func(_c): queue_redraw())

func _process(delta: float) -> void:
    temps += delta
    mini.visible = etat.lire("indications")
    mini.size = Vector2(430,290)
    mini.position = Vector2(34,size.y-mini.size.y-112)
    queue_redraw()

func _draw() -> void:
    var b := size.y
    var d := size.x
    if etat.lire("indications"):
        VV.voile(self,Vector2(0,b),Vector2(880,300),.72)
    # Lieu et heure, sous la mini-carte
    if etat.lire("indications"):
        var l := VV.texte(self,Vector2(64,b-76),etat.lire("quartier"),"enseigne",40,VV.CRAIE,0,true)
        VV.texte(self,Vector2(64+l+18,b-77),etat.lire("heure"),"gras",30,VV.CRAIE,0,true)
        VV.texte(self,Vector2(64,b-42),etat.lire("rue"),"texte",24,VV.CRAIE,0,true)
        var x := 64+VV.largeur(etat.lire("rue"),"texte",24)+26
        if not etat.lire("courant"):
            VV.icone(self,"lightning-slash",Vector2(x+12,b-50),27,VV.TAXI,true)
            x += 32+VV.texte(self,Vector2(x+30,b-42),"Délestage"+(" jusqu'à "+etat.lire("retour_courant") if not String(etat.lire("retour_courant")).is_empty() else ""),"texte",23,VV.TAXI,0,true)+20
        if not etat.lire("eau"):
            VV.icone(self,"drop",Vector2(x+12,b-50),27,VV.WOURI,true)
            VV.texte(self,Vector2(x+30,b-42),"Eau coupée","texte",23,VV.WOURI,0,true)
    _situation()
    if not String(etat.lire("sante")).is_empty():
        VV.texte(self,Vector2(64,b-430),etat.lire("sante"),"gras",28,VV.LATERITE,0,true)
    _objectif()
    _actions()
    _taxi()
    _vehicule()
    var v: Dictionary = etat.lire("variation")
    if not v.is_empty():
        var teinte: Color = VV.CRAIE if int(v.montant)<0 else VV.WOURI
        VV.texte(self,Vector2(d-64,b-84),VV.montant(v.montant,true),"enseigne",46,teinte,2,true)
        VV.texte(self,Vector2(d-64,b-46),"%s. Reste %s en poche" % [v.motif,VV.montant(etat.lire("argent").poche)],"texte",24,VV.GRIS,2,true)
    var an: Dictionary = etat.lire("annonce")
    if not an.is_empty() and v.is_empty():
        VV.voile(self,Vector2(d,b-60),Vector2(760,170),.7)
        VV.texte(self,Vector2(d-64,b-84),an.titre,"enseigne",42,VV.WOURI if an.get("bien",true) else VV.LATERITE,2,true)
        VV.texte(self,Vector2(d-64,b-46),an.detail,"texte",24,VV.CRAIE,2,true)
    var st: Dictionary = etat.lire("sous_titre")
    if not st.is_empty() and etat.lire("reglages").sous_titres!=2:
        var z := zone_sous_titre()
        var milieu := z.get_center().x
        VV.voile(self,Vector2(milieu,z.position.y+z.size.y*.5+18),Vector2(z.size.x*.5+70,z.size.y*.5+48),.6)
        VV.texte(self,Vector2(milieu,z.position.y+24*VV.echelle_texte),st.qui,"gras",27,VV.TAXI,1,true)
        VV.paragraphe(self,Vector2(z.position.x,z.position.y+62*VV.echelle_texte),st.texte,"texte",31,z.size.x,VV.CRAIE,1,true)

## Bord gauche de l'argent ou de l'annonce affichés en bas à droite.
func _bord_message() -> float:
    var bord := size.x-64
    var v: Dictionary = etat.lire("variation")
    var an: Dictionary = etat.lire("annonce")
    var lignes := []
    if not v.is_empty():
        lignes = [[VV.montant(v.montant,true),"enseigne",46],["%s. Reste %s en poche" % [v.motif,VV.montant(etat.lire("argent").poche)],"texte",24]]
    elif not an.is_empty():
        lignes = [[an.titre,"enseigne",42],[an.detail,"texte",24]]
    for l in lignes:
        bord = minf(bord,size.x-64-VV.largeur(l[0],l[1],l[2])-40)
    return bord

## Place du sous-titre : au milieu tant que rien ne gêne, sinon entre la mini-carte
## et ce qui occupe la droite. Une phrase plus longue monte, elle ne descend pas.
## Si un message ne laisse pas assez de largeur, le sous-titre passe au-dessus.
func zone_sous_titre() -> Rect2:
    var e := VV.echelle_texte
    var gauche := 464.0 if etat.lire("indications") else 64.0
    var droite := size.x-64
    var bas := size.y-40
    if telephone!=null and (telephone.ouvert or telephone.sortie>0.0):
        droite = size.x-580
    var message := _bord_message()
    if message-gauche>=560:
        droite = minf(droite,message)
    elif message<droite:
        bas = size.y-150*e
    var large := minf(980.0,droite-gauche)
    var milieu := clampf(size.x*.5,gauche+large*.5,droite-large*.5)
    var haut: float = VV.police("texte").get_multiline_string_size(String(etat.lire("sous_titre").get("texte","")),HORIZONTAL_ALIGNMENT_CENTER,large,VV.taille(31)).y
    var total := 38*e+maxf(haut,84*e)
    return Rect2(milieu-large*.5,bas-total,large,total)

## Police et population ne partagent ni couleur, ni signe : gyrophare bleu d'un
## côté, oreille rouge de l'autre. Rien ne s'affiche au niveau 0. Les deux se
## lisent au-dessus de la mini-carte, à l'écart du personnage et des sous-titres.
func _situation() -> void:
    var blocs := []
    for q in [["police","siren",VV.POLICE,"La police"],["population","ear",VV.LATERITE,"La rue"]]:
        var s: Dictionary = etat.lire(q[0])
        var alerte := int(s.get("alerte_dans_min",-1))
        if alerte>=0:   # dernier moment pour s'expliquer avant que la police sache
            blocs.append([s,q[1],q[2],"Appel en cours","Quelqu'un téléphone. Il reste %d min." % maxi(1,alerte),q[3],true])
        elif s.niveau>0:
            blocs.append([s,q[1],q[2],VV.nom_niveau(q[0],s),VV.motif(s),q[3],false])
    if blocs.is_empty():
        return
    var x := 64.0
    var e := VV.echelle_texte
    var large := 520.0*e
    var hauteurs := []
    var total := 0.0
    for q in blocs:
        var h := []
        for t in [q[4],_retour(q[0]) if etat.lire("montrer_retour") else ""]:
            h.append(0.0 if String(t).is_empty() else VV.police("texte").get_multiline_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,large,VV.taille(24)).y)
        hauteurs.append(h)
        total += 84*e+h[0]+h[1]+26
    var y := size.y-(430.0 if etat.lire("indications") else 190.0)-(46*e if not String(etat.lire("sante")).is_empty() else 0.0)-total
    VV.voile(self,Vector2(x+150,y+total*.5),Vector2(760*e,total*.5+190),.92)
    for i in blocs.size():
        var q: Array = blocs[i]
        VV.texte(self,Vector2(x,y+20*e),q[5],"texte",23,VV.GRIS,0,true)
        y += 26*e
        VV.icone(self,q[1],Vector2(x+20,y+25*e),42*e,q[2],true)
        var l := VV.texte(self,Vector2(x+54*e,y+40*e),q[3],"enseigne",38,q[2],0,true)
        for k in 0 if q[6] else 5:   # le niveau se compte, sans lire de chiffre ni distinguer les couleurs
            var c := Vector2(x+54*e+l+24+k*20,y+27*e)
            draw_circle(c+Vector2(0,1),8,Color(0,0,0,.45),true,-1,true)
            draw_circle(c,6.5,q[2] if k<q[0].niveau else Color(VV.CRAIE,.32),true,-1,true)
        y += 58*e
        VV.paragraphe(self,Vector2(x,y+22*e),q[4],"texte",24,large,VV.CRAIE,0,true)
        y += hauteurs[i][0]
        if hauteurs[i][1]>0:
            VV.paragraphe(self,Vector2(x,y+22*e),_retour(q[0]),"texte",24,large,VV.WOURI,0,true)
        y += hauteurs[i][1]+26

func _retour(s: Dictionary) -> String:
    var t: String = s.retour
    if s.niveau>0 and int(s.reste_min)>=0:
        t = (t if t.is_empty() or t.ends_with(".") else t+".")+" En restant calme : %s." % VV.duree(maxi(1,int(s.reste_min)))
    return t.strip_edges()

func _objectif() -> void:
    var o: Dictionary = etat.lire("objectif")
    if o.is_empty() or not etat.lire("indications"):
        return
    VV.voile(self,Vector2(size.x,0),Vector2(1050,330),.74)
    VV.texte(self,Vector2(size.x-64,84),o.titre,"enseigne",38,VV.CRAIE,2,true)
    VV.texte(self,Vector2(size.x-64,122),o.detail,"texte",28,VV.CRAIE,2,true)
    if o.has("ecran"):
        var p: Vector2 = o.ecran
        var y := sin(temps*2.2)*3
        # Trait de craie : le repère est posé sur le lieu, pas dans un coin de l'écran
        draw_line(p+Vector2(0,y+10),p+Vector2(0,64),Color(0,0,0,.35),7,true)
        draw_line(p+Vector2(0,y+10),p+Vector2(0,64),VV.TAXI,3,true)
        VV.texte(self,p+Vector2(0,y),"%s m" % o.metres,"gras",28,VV.TAXI,1,true)

func _actions() -> void:
    for a in etat.lire("actions"):
        var p: Vector2 = a.ecran
        VV.voile(self,p+Vector2(130,20),Vector2(230,54),.5)
        var l := VV.touche(self,p,a.touche,38,a.get("maintien",0.0))
        VV.texte(self,p+Vector2(l+14,30*VV.echelle_texte),a.verbe,"gras",28,VV.CRAIE,0,true)
        if a.has("note"):
            VV.texte(self,p+Vector2(l+14,62*VV.echelle_texte),a.note,"texte",23,VV.GRIS,0,true)

## Héler un taxi : on annonce une destination et un prix. Le chauffeur klaxonne ou s'en va.
func _taxi() -> void:
    var t: Dictionary = etat.lire("taxi")
    if t.is_empty():
        return
    var c := Vector2(size.x*.5+190,size.y*.68)
    var dest := "« %s," % t.destination
    var prix := "%s ? »" % str(t.prix)
    var ld := VV.largeur(dest,"enseigne",76)
    var lp := VV.largeur(prix,"enseigne",76)
    var x := c.x-(ld+lp+24)*.5
    VV.voile(self,c+Vector2(0,20),Vector2(620,190),.6)
    if t.has("ecran"):
        var p: Vector2 = t.ecran
        for i in 3:
            draw_arc(p,26+i*17+fmod(temps*10,17),-PI*.5-.9,-PI*.5+.9,24,Color(VV.TAXI,.85-i*.26),4,true)
        VV.voile(self,p+Vector2(0,-100),Vector2(260,60),.6)
        VV.texte(self,p+Vector2(0,-92),t.reponse,"gras",29,VV.TAXI,1,true)
    VV.texte(self,Vector2(x,c.y),dest,"enseigne",76,VV.CRAIE,0,true)
    VV.texte(self,Vector2(x+ld+24,c.y),prix,"enseigne",76,VV.TAXI,0,true)
    VV.texte(self,Vector2(x+4,c.y+46),"Partagé, %s" % t.duree,"texte",26,VV.CRAIE,0,true)
    VV.texte(self,Vector2(x+ld+28,c.y+46),"Prix courant : %s" % t.usuel,"texte",26,VV.CRAIE,0,true)
    var y := c.y+82
    var k := x
    for paire in [["Q",""],["D","Destination"],["Z",""],["S","Prix"],["E",t.get("verbe","Héler")],["R","Laisser passer"]]:
        k += VV.touche(self,Vector2(k,y),paire[0],36)+8
        if not paire[1].is_empty():
            k += VV.texte(self,Vector2(k+4,y+27),paire[1],"texte",25,VV.CRAIE,0,true)+34

## Véhicule : vitesse, rapport, carburant en litres, avaries localisées sur la caisse.
func _vehicule() -> void:
    var v: Dictionary = etat.lire("vehicule")
    if v.is_empty():
        return
    var o := Vector2(size.x-70,size.y-70)
    VV.voile(self,Vector2(size.x,size.y),Vector2(1000,620),.86)
    var l := VV.texte(self,o+Vector2(0,-46),str(v.vitesse),"enseigne",128,VV.CRAIE,2,true)
    VV.texte(self,o+Vector2(-l-22,-46),str(v.rapport),"enseigne",56,VV.CRAIE,2,true)
    VV.texte(self,o+Vector2(0,-4),"km/h","texte",26,VV.CRAIE,2,true)
    var bas: bool = v.carburant<6
    VV.icone(self,"gas-pump",o+Vector2(-l-190,-12),30,VV.TAXI if bas else VV.CRAIE,true)
    VV.texte(self,o+Vector2(-l-168,-3),"%s L" % str(v.carburant).replace(".",","),"gras",28,VV.TAXI if bas else VV.CRAIE,0,true)
    # Caisse vue de dessus
    var c := o+Vector2(-l-250,-150)
    draw_set_transform(c,0,Vector2(1.05,1.05))
    var zones := {
        "avant":PackedVector2Array([Vector2(-36,-62),Vector2(-30,-88),Vector2(-16,-96),Vector2(16,-96),Vector2(30,-88),Vector2(36,-62)]),
        "pare_brise":PackedVector2Array([Vector2(-33,-58),Vector2(33,-58),Vector2(26,-30),Vector2(-26,-30)]),
        "toit":PackedVector2Array([Vector2(-26,-26),Vector2(26,-26),Vector2(26,30),Vector2(-26,30)]),
        "lunette":PackedVector2Array([Vector2(-26,34),Vector2(26,34),Vector2(32,54),Vector2(-32,54)]),
        "arriere":PackedVector2Array([Vector2(-36,58),Vector2(36,58),Vector2(32,84),Vector2(20,90),Vector2(-20,90),Vector2(-32,84)]),
        "gauche":PackedVector2Array([Vector2(-38,-56),Vector2(-30,-28),Vector2(-30,32),Vector2(-37,54)]),
        "droite":PackedVector2Array([Vector2(38,-56),Vector2(30,-28),Vector2(30,32),Vector2(37,54)])
    }
    for zone in zones:
        var mal: float = v.get("avaries",{}).get(zone,0.0)
        var pts: PackedVector2Array = zones[zone]
        draw_colored_polygon(pts,Color(0,0,0,.38))
        draw_colored_polygon(pts,Color(VV.LATERITE,.95) if mal>.5 else Color(VV.TAXI,.92) if mal>0 else Color(VV.CRAIE,.62))
    draw_set_transform(Vector2.ZERO)
    var y := o.y-262
    for note in v.get("notes",[]):
        VV.texte(self,Vector2(o.x,y),note,"texte",25,VV.CRAIE,2,true)
        y -= 34*VV.echelle_texte
    var g: Dictionary = etat.lire("gps")
    if not g.is_empty():
        VV.voile(self,Vector2(size.x*.5,-10),Vector2(900,270),.8)
        VV.icone(self,g.icone,Vector2(size.x*.5-VV.largeur(g.rue,"enseigne",42)*.5-52,82),66,VV.TAXI,true)
        VV.texte(self,Vector2(size.x*.5,84),g.rue,"enseigne",42,VV.CRAIE,1,true)
        VV.texte(self,Vector2(size.x*.5,124),g.detail,"texte",27,VV.CRAIE,1,true)
