extends Control
## Contenu de l'écran du téléphone, 540 x 1170. Dessin pur : aucune règle de jeu ici.
const VV = preload("../style.gd")
const L := 540.0
const H := 1170.0
const APPLIS := [
    ["Messages","chat-circle-text","#2f7d6d"],["Appels","phone","#3f7a3a"],["Taxi","taxi","#d9a514"],["MoniSawa","wallet","#0f6f8a"],
    ["Kongossa","ear","#b8452a"],["Carte","map-trifold","#5a6f45"],["Photos","image","#6b5a8a"],["Réglages","gear-six","#59605d"]
]
var etat
var page := "accueil"
var choix := 0
var fil := []          ## [{de, texte, heure, vocal}]
var contact := "Béa"
var reponses := []
var publications := []

func _ready() -> void:
    size = Vector2(L,H)

func _barre(clair: bool = false) -> void:
    var c := VV.NUIT if clair else VV.CRAIE
    VV.texte(self,Vector2(36,48),etat.lire("heure"),"gras",25,c)
    VV.icone(self,"cell-signal-medium",Vector2(L-104,40),27,c)
    VV.icone(self,"battery-low",Vector2(L-54,40),34,c)
    VV.texte(self,Vector2(L-126,48),"3G","gras",20,c,2)
    draw_circle(Vector2(L*.5,38),10,Color("#050606"))

func _entete(titre: String, sous: String, fond: Color) -> void:
    draw_rect(Rect2(0,0,L,176),fond)
    _barre()
    VV.icone(self,"caret-left",Vector2(38,122),32)
    VV.texte(self,Vector2(68,122),titre,"gras",37)
    if not sous.is_empty():
        VV.texte(self,Vector2(68,154),sous,"texte",23,Color(VV.CRAIE,.8))

func _boite(r: Rect2, c: Color, rayon: int = 22, queue: int = 0) -> void:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.set_corner_radius_all(rayon)
    if queue==1:
        s.corner_radius_bottom_left = 5
    elif queue==2:
        s.corner_radius_bottom_right = 5
    s.draw(get_canvas_item(),r)

func _draw() -> void:
    match page:
        "accueil": _accueil()
        "veille": _veille()
        "messages": _conversation()
        "appel": _appel()
        "monisawa": _monisawa()
        "kongossa": _kongossa()
        "taxi": _taxi()
    # Usure : l'écran de ce téléphone a déjà vécu
    var f := Color(.9,.95,1,.20)
    for trait_ in [[Vector2(540,62),Vector2(498,92),Vector2(486,128),Vector2(452,150)],[Vector2(498,92),Vector2(470,84),Vector2(446,60),Vector2(438,0)],[Vector2(486,128),Vector2(510,170),Vector2(540,186)]]:
        draw_polyline(PackedVector2Array(trait_),f,1.6,true)
        draw_polyline(PackedVector2Array(trait_.map(func(p): return p+Vector2(1.6,1.2))),Color(0,0,0,.35),1.2,true)
    draw_rect(Rect2(L*.5-62,H-16,124,5),Color(VV.CRAIE,.65))

## Écran posé, sans notification : tout ce qui s'y lit vient du jeu.
func _veille() -> void:
    draw_texture_rect_region(VV.ressource("objets/natte_couleur.webp"),Rect2(0,0,L,H),Rect2(0,0,630,1365),Color(.36,.41,.45))
    _barre()
    VV.texte(self,Vector2(L*.5,330),etat.lire("heure"),"enseigne",140,VV.CRAIE,1)
    VV.texte(self,Vector2(L*.5,386),"%s, %s" % [String(etat.lire("jour")).capitalize(),etat.lire("quartier")],"texte",31,VV.CRAIE,1)

func _accueil() -> void:
    # Fond d'écran : la natte du projet, dans la pénombre
    draw_texture_rect_region(VV.ressource("objets/natte_couleur.webp"),Rect2(0,0,L,H),Rect2(0,0,630,1365),Color(.5,.56,.6))
    VV.degrade(self,Rect2(0,0,L,H),Color(.02,.04,.07,.30),Color(.02,.03,.05,.86),true)
    _barre()
    VV.texte(self,Vector2(34,206),etat.lire("heure"),"enseigne",116)
    VV.texte(self,Vector2(40,252),"%s, %s" % [String(etat.lire("jour")).capitalize(),etat.lire("quartier")],"texte",29)
    VV.texte(self,Vector2(40,292),"Crédit 450 F. Internet 120 Mo jusqu'à demain","texte",23,VV.GRIS)
    var y := 352.0
    for n in [["chat-circle-text","Béa","Tu es où ? La cliente est déjà là."],["lightning-slash","Quartier","Délestage annoncé à Akwa, 12:00 à 12:35"]]:
        _boite(Rect2(24,y,L-48,98),Color(.04,.06,.07,.72),20)
        VV.icone(self,n[0],Vector2(66,y+49),38,VV.TAXI)
        VV.texte(self,Vector2(104,y+42),n[1],"gras",26)
        VV.texte(self,Vector2(104,y+75),n[2],"texte",22,VV.GRIS)
        y += 112
    for i in APPLIS.size():
        var c := Vector2(86+(i%4)*122.7,H-372+int(i/4.0)*172)
        if i==choix:
            _boite(Rect2(c-Vector2(54,54),Vector2(108,108)),VV.CRAIE,32)
        _boite(Rect2(c-Vector2(47,47),Vector2(94,94)),Color(APPLIS[i][2]),26)
        VV.icone(self,APPLIS[i][1],c,56)
        VV.texte(self,c+Vector2(0,82),APPLIS[i][0],"texte",21,VV.CRAIE,1)

func _conversation() -> void:
    draw_rect(Rect2(0,0,L,H),Color("#14191a"))
    _entete(contact,"en ligne","#22423b")
    VV.icone(self,"phone",Vector2(L-52,122),36)
    var y := 206.0
    for m in fil:
        var moi: bool = m.de=="moi"
        var large := 392.0
        var h := 66.0
        var mots := VV.police("texte")
        if not m.has("vocal"):
            large = minf(404,mots.get_string_size(m.texte,0,-1,VV.taille(26)).x+44)
            h = mots.get_multiline_string_size(m.texte,0,large-40,VV.taille(26)).y+50
        else:
            h = 92
        var x := L-large-20 if moi else 20.0
        _boite(Rect2(x,y,large,h),Color("#1f5a4c") if moi else Color("#2a3133"),20,2 if moi else 1)
        if m.has("vocal"):
            VV.icone(self,"play",Vector2(x+36,y+40),36)
            for i in 36:
                var a := 5+absf(sin(i*1.7)*sin(i*.43))*26
                draw_line(Vector2(x+70+i*7.6,y+40-a*.5),Vector2(x+70+i*7.6,y+40+a*.5),VV.TAXI if i<13 else Color(VV.CRAIE,.5),3.4,true)
            VV.texte(self,Vector2(x+70,y+80),m.vocal,"texte",18,VV.GRIS)
        else:
            VV.paragraphe(self,Vector2(x+20,y+36),m.texte,"texte",26,large-40)
        VV.texte(self,Vector2(x+large-16,y+h-11),m.heure,"texte",17,Color(VV.CRAIE,.62),2)
        y += h+14
    if not reponses.is_empty():
        var yy := H-44-reponses.size()*82.0
        VV.degrade(self,Rect2(0,yy-60,L,60),Color("#0d101000"),Color("#0d1010"),true)
        draw_rect(Rect2(0,yy,L,H-yy),Color("#0d1010"))
        for i in reponses.size():
            var apres := 24+VV.touche(self,Vector2(24,yy+12),str(i+1),42)+22
            VV.paragraphe(self,Vector2(apres,yy+42),reponses[i],"gras",25,L-apres-24)
            yy += 82

func _appel() -> void:
    draw_rect(Rect2(0,0,L,H),Color("#10201d"))
    VV.degrade(self,Rect2(0,0,L,H*.6),Color("#2c5a4d"),Color("#10201d"),true)
    _barre()
    var a: Dictionary = etat.lire("appel")
    VV.texte(self,Vector2(L*.5,360),a.get("qui","Béa"),"enseigne",96,VV.CRAIE,1)
    VV.texte(self,Vector2(L*.5,414),a.get("etat","Appel entrant"),"texte",30,VV.CRAIE,1)
    VV.texte(self,Vector2(L*.5,454),a.get("rappel","3 appels manqués ce matin"),"texte",25,VV.GRIS,1)
    for c in [[Vector2(150,900),"phone","#3f8f45","E","Décrocher"],[Vector2(390,900),"phone-disconnect","#a63a26","R","Plus tard"]]:
        draw_circle(c[0],72,Color(c[2]),true,-1,true)
        VV.icone(self,c[1],c[0],68)
        var l := VV.largeur(c[4],"gras",28)+54
        VV.touche(self,c[0]+Vector2(-l*.5,98),c[3],36)
        VV.texte(self,c[0]+Vector2(-l*.5+50,126),c[4],"gras",28)

func _monisawa() -> void:
    draw_rect(Rect2(0,0,L,H),Color("#0d1c22"))
    draw_rect(Rect2(0,0,L,404),Color("#0f5f76"))
    _barre()
    VV.texte(self,Vector2(36,126),"MoniSawa","enseigne",44)
    VV.texte(self,Vector2(36,214),"Disponible","texte",26,Color(VV.CRAIE,.85))
    VV.texte(self,Vector2(34,292),VV.montant(etat.lire("argent").mobile),"enseigne",82)
    VV.texte(self,Vector2(36,352),"Compte de %s, 6•• •• •• 41" % etat.lire("nom"),"texte",25,Color(VV.CRAIE,.85))
    var y := 404.0
    for i in 4:
        var a: Array = [["paper-plane-right","Envoyer","À un numéro"],["storefront","Payer","Chez un commerçant"],["arrow-up","Retirer","Au kiosque, frais 1 %"],["cell-signal-medium","Crédit","Appels et internet"]][i]
        if i==1:
            draw_rect(Rect2(0,y,L,104),VV.TAXI)
        var c := VV.NUIT if i==1 else VV.CRAIE
        VV.icone(self,a[0],Vector2(60,y+52),44,c)
        VV.texte(self,Vector2(108,y+48),a[1],"gras",32,c)
        VV.texte(self,Vector2(108,y+82),a[2],"texte",24,Color(c,.8))
        y += 104
    VV.texte(self,Vector2(36,y+58),"Derniers mouvements","gras",25,VV.GRIS)
    y += 106
    for m in [["Nadia","Course rendue",1500],["Kiosque Deïdo","Retrait",-5000],["Lise","Prêt",-1000]]:
        VV.texte(self,Vector2(36,y),m[0],"gras",28)
        VV.texte(self,Vector2(36,y+30),m[1],"texte",23,VV.GRIS)
        VV.texte(self,Vector2(L-36,y+8),VV.montant(m[2],true),"gras",30,VV.WOURI if m[2]>0 else VV.CRAIE,2)
        y += 78

func _kongossa() -> void:
    draw_rect(Rect2(0,0,L,H),Color("#17110f"))
    _entete("Kongossa","Ce qui se dit à %s" % etat.lire("quartier"),"#8f3520")
    var y := 176.0
    for p in publications:
        var sur_toi: bool = p.get("toi",false)
        var h := VV.police("texte").get_multiline_string_size(p.texte,0,L-72,VV.taille(29)).y
        var haut := h+148+(230 if etat.lire("photos").has(p.get("photo","")) else 0)
        if sur_toi:
            draw_rect(Rect2(0,y,L,haut),Color(VV.LATERITE,.17))
            draw_rect(Rect2(0,y,7,haut),VV.LATERITE)
        VV.texte(self,Vector2(36,y+46),p.qui,"gras",27)
        VV.texte(self,Vector2(L-36,y+46),p.quand,"texte",22,VV.GRIS,2)
        VV.paragraphe(self,Vector2(36,y+90),p.texte,"texte",29,L-72)
        var yy := y+72+h
        if etat.lire("photos").has(p.get("photo","")):
            draw_texture_rect(etat.lire("photos")[p.photo],Rect2(36,yy+10,L-72,214),false)
            yy += 230
        VV.icone(self,"ear",Vector2(50,yy+42),30,VV.LATERITE if sur_toi else VV.GRIS)
        VV.texte(self,Vector2(76,yy+51),p.portee,"texte",24,VV.LATERITE if sur_toi else VV.GRIS)
        y += haut
        draw_line(Vector2(0,y),Vector2(L,y),Color(1,1,1,.12),1)

func _taxi() -> void:
    draw_rect(Rect2(0,0,L,H),Color("#16150f"))
    _entete("Taxi","Commander un dépôt","#8a6a0c")
    draw_texture_rect_region(VV.ressource("carte/akwa.webp"),Rect2(0,176,L,430),Rect2(1300,1000,860,685))
    var route := PackedVector2Array([Vector2(90,250),Vector2(196,346),Vector2(300,430),Vector2(404,540)])
    draw_polyline(route,Color(0,0,0,.5),15,true)
    draw_polyline(route,VV.TAXI,8,true)
    draw_circle(route[0],14,VV.CRAIE,true,-1,true)
    draw_circle(route[3],16,VV.LATERITE,true,-1,true)
    VV.texte(self,Vector2(36,664),"Essomba, Corolla jaune","gras",32)
    VV.texte(self,Vector2(36,702),"LT 237 VV. À 4 minutes, avenue King Akwa","texte",24,VV.GRIS)
    draw_line(Vector2(36,730),Vector2(L-36,730),Color(1,1,1,.18),1)
    var y := 778.0
    for r in [["De","Portail noir, Akwa"],["Vers","Atelier de Béa, Bonapriso"],["Prix convenu","1 700 F, en espèces"]]:
        VV.texte(self,Vector2(36,y),r[0],"texte",25,VV.GRIS)
        VV.texte(self,Vector2(196,y),r[1],"gras",27)
        y += 50
    draw_rect(Rect2(0,H-196,L,92),VV.TAXI)
    VV.texte(self,Vector2(L*.5,H-138),"Confirmer le dépôt","gras",34,VV.NUIT,1)
