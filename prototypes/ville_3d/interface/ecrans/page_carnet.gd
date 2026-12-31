extends Control
## Double page 2400 x 1560, réglure Seyès. « lisible » remplace l'écriture par la police de lecture.
const VV = preload("../style.gd")
const P := 1200.0
const LIGNE := 80.0
var etat
var vue := "missions"
var choix := 0
var lisible: bool:
    get: return etat.lire("reglages").carnet==1
var missions: Array:
    get: return etat.lire("carnet").missions

func _ready() -> void:
    size = Vector2(2400,1560)

func main(p: Vector2, t: String, corps: float = 62, c: Color = VV.ENCRE, align: int = 0) -> float:
    var memo := VV.echelle_texte
    VV.echelle_texte = 1.0
    var l := VV.texte(self,p,t,"texte" if lisible else "stylo",corps*(.92 if lisible else 1.0),c,align)
    VV.echelle_texte = memo
    return l

func trait_main(a: Vector2, b: Vector2, c: Color = VV.ENCRE, e: float = 5.0) -> void:
    var p := PackedVector2Array()
    var n := maxi(3,int(a.distance_to(b)/40))
    for i in n+1:
        var t := float(i)/n
        p.append(a.lerp(b,t)+Vector2(sin(i*2.3+a.x),cos(i*1.9+a.y))*2.2)
    draw_polyline(p,c,e,true)

func _draw() -> void:
    draw_texture_rect(VV.ressource("objets/papier.webp"),Rect2(0,0,P,1560),false)
    draw_texture_rect(VV.ressource("objets/papier.webp"),Rect2(P,0,P,1560),false,Color(.99,.99,.99))
    var y := 150.0
    while y<1540:
        for i in 4:
            draw_line(Vector2(0,y+i*LIGNE/4),Vector2(2400,y+i*LIGNE/4),Color("#7c74b8",.55) if i==0 else Color("#7fa9cf",.26),2.2 if i==0 else 1.4)
        y += LIGNE
    for x in [150.0,P+150.0]:
        draw_line(Vector2(x,0),Vector2(x,1560),Color("#d0475a",.6),2.6)
    match vue:
        "missions": _missions()
        "situation": _situation()
        _: _comptes()
    VV.degrade(self,Rect2(P-170,0,170,1560),Color(0,0,0,0),Color(.12,.08,.03,.42))
    VV.degrade(self,Rect2(P,0,120,1560),Color(.12,.08,.03,.34),Color(0,0,0,0))

func _missions() -> void:
    main(Vector2(180,140),"À faire",92)
    trait_main(Vector2(180,164),Vector2(470,160),VV.ENCRE,6)
    var y := 310.0
    # Cinq missions par page : la liste glisse avec le choix.
    var debut := clampi(choix-2,0,maxi(0,missions.size()-5))
    for i in range(debut,mini(debut+5,missions.size())):
        var m: Dictionary = missions[i]
        if i==choix:
            draw_colored_polygon(PackedVector2Array([Vector2(168,y-56),Vector2(1040,y-62),Vector2(1046,y+12),Vector2(172,y+16)]),Color("#f6d64a",.62))
        main(Vector2(180,y),m.titre,66)
        main(Vector2(180,y+LIGNE),m.lieu,50,Color(VV.ENCRE,.78))
        if m.get("faite",false):
            trait_main(Vector2(172,y-20),Vector2(1040,y-26),VV.ENCRE,5)
        if m.gain>0:
            main(Vector2(1060,y+LIGNE),VV.montant(m.gain),50,VV.ENCRE,2)
        if m.get("suivie",false):
            draw_arc(Vector2(98,y-22),28,.3,TAU+.1,30,VV.ENCRE_ROUGE,6,true)
            draw_circle(Vector2(98,y-22),9,VV.ENCRE_ROUGE,true,-1,true)
        y += LIGNE*3
    # Page de droite : la mission suivie
    var x := P+180
    var suivie: Dictionary = etat.lire("carnet").suivie
    if suivie.is_empty():
        return
    main(Vector2(x,140),suivie.titre,80)
    y = 310
    for e in suivie.etapes.slice(-9):
        var l := main(Vector2(x,y),e[0],58 if e[0].length()<40 else 50)
        if e[1]:
            trait_main(Vector2(x-10,y-18),Vector2(x+l+14,y-24),VV.ENCRE,5)
        y += LIGNE
    y += LIGNE
    y += paragraphe(Vector2(x,y),suivie.get("note",""),54,1000,VV.ENCRE_ROUGE)
    if suivie.get("croquis",false):
        _croquis(Rect2(x-10,980,500,500))
    var photo: Texture2D = etat.lire("photos").get(suivie.get("photo",""))
    if photo==null:
        return
    draw_set_transform(Vector2(P+905,1110),.055)
    draw_rect(Rect2(-186,-236,392,492),Color(0,0,0,.22))
    draw_rect(Rect2(-196,-246,392,492),Color("#f7f6f1"))
    draw_texture_rect(photo,Rect2(-176,-226,352,372),false)
    main(Vector2(0,212),suivie.photo,48,VV.ENCRE,1)
    draw_colored_polygon(PackedVector2Array([Vector2(-70,-270),Vector2(74,-278),Vector2(78,-224),Vector2(-66,-218)]),Color("#e9dfae",.72))
    draw_set_transform(Vector2.ZERO)

## Écrit un paragraphe sur les lignes du cahier. Retourne la hauteur, en lignes entières.
func paragraphe(p: Vector2, t: String, corps: float, large: float, c: Color = VV.ENCRE) -> float:
    if t.is_empty():
        return 0.0
    var memo := VV.echelle_texte
    VV.echelle_texte = 1.0
    var police := "texte" if lisible else "stylo"
    var k := .92 if lisible else 1.0
    var ligne := ""
    var h := 0.0
    for mot in t.split(" "):
        var essai := mot if ligne.is_empty() else ligne+" "+mot
        if VV.largeur(essai,police,corps*k)>large and not ligne.is_empty():
            main(p+Vector2(0,h),ligne,corps,c)
            h += LIGNE
            ligne = mot
        else:
            ligne = essai
    main(p+Vector2(0,h),ligne,corps,c)
    VV.echelle_texte = memo
    return h+LIGNE

## Où j'en suis : trois choses différentes, jamais additionnées. À gauche ce que
## valent mes relations, à droite ce qui se dit en ce moment et ce que fait la police.
func _situation() -> void:
    var rep: Dictionary = etat.lire("reputation")
    main(Vector2(180,140),"Ma réputation",92)
    trait_main(Vector2(180,164),Vector2(700,160),VV.ENCRE,6)
    var y := 310.0
    var lieux: Dictionary = etat.lire("reputations")
    if lieux.is_empty():
        lieux = {etat.lire("quartier"):rep.valeur}
    for lieu in lieux:
        var v: float = lieux[lieu]
        var c := VV.ENCRE_ROUGE if v<-20 else VV.ENCRE
        main(Vector2(180,y),lieu,60)
        main(Vector2(1070,y),rep.libelle if lieu==etat.lire("quartier") and not String(rep.libelle).is_empty() else VV.reputation(v),52,c,2)
        # Règle tracée à la main : on voit d'où l'on part et où l'on va
        trait_main(Vector2(186,y+LIGNE-18),Vector2(1066,y+LIGNE-18),Color(VV.ENCRE,.7),3)
        trait_main(Vector2(626,y+LIGNE-34),Vector2(626,y+LIGNE-4),Color(VV.ENCRE,.7),3)
        var cx := 626+v*4.3
        draw_arc(Vector2(cx,y+LIGNE-18),17,.2,TAU+.2,24,c,6,true)
        y += LIGNE*2
    if not String(rep.motif).is_empty():
        y += paragraphe(Vector2(180,y),rep.motif+(". " if not String(rep.motif).ends_with(".") else " ")+rep.retour,48,880)
    _demarches(maxf(y+LIGNE,870.0))
    y = 140.0
    for q in [["population","Les gens"],["police","La police"]]:
        var s: Dictionary = etat.lire(q[0])
        var x := P+180
        main(Vector2(x,y),q[1],80)
        trait_main(Vector2(x,y+24),Vector2(x+330,y+20),VV.ENCRE,6)
        # Bâtons d'écolier : le niveau se compte
        for k in 5:
            var bx := 2110.0+k*44
            trait_main(Vector2(bx,y-52),Vector2(bx-6,y+6),VV.ENCRE_ROUGE if k<s.niveau else Color(VV.ENCRE,.22),8 if k<s.niveau else 4)
        y += LIGNE*2
        if int(s.get("alerte_dans_min",-1))>=0:
            y += paragraphe(Vector2(x,y),"Quelqu'un appelle, il reste %d min." % maxi(1,s.alerte_dans_min),58,900,VV.ENCRE_ROUGE)
        else:
            y += paragraphe(Vector2(x,y),VV.nom_niveau(q[0],s),62,900,VV.ENCRE_ROUGE if s.niveau>0 else VV.ENCRE)
        if s.niveau>0:
            y += paragraphe(Vector2(x,y),VV.motif(s),50,900)
        if not String(s.retour).is_empty():
            y += paragraphe(Vector2(x,y),"→ "+s.retour,50,900)
        var attente := VV.attente(int(s.reste_min))
        if s.niveau>0 and not attente.is_empty():
            main(Vector2(x,y),"Si je reste calme : "+attente,46,Color(VV.ENCRE,.7))
        y = 940.0

func _demarches(y: float) -> void:
    var liste: Array = etat.lire("demarches")
    if liste.is_empty():
        return
    main(Vector2(180,y),"Ce que je peux faire",66)
    y += LIGNE
    for i in liste.size():
        var d: Dictionary = liste[i]
        var c := VV.ENCRE if d.possible else Color(VV.ENCRE,.45)
        if i==choix:
            draw_colored_polygon(PackedVector2Array([Vector2(168,y-52),Vector2(1080,y-58),Vector2(1086,y+16),Vector2(172,y+20)]),Color("#f6d64a",.62))
        main(Vector2(180,y),d.nom,54,c)
        if d.possible:
            var temps: int = d.duree
            main(Vector2(1070,y),"%s, %s" % ["gratuit" if d.cout==0 else VV.montant(d.cout),VV.duree(temps)],48,c,2)
        elif i==choix:
            main(Vector2(180,y+LIGNE),d.raison,44,VV.ENCRE_ROUGE)
            y += LIGNE
        y += LIGNE

## Croquis tracé d'après l'itinéraire réel, comme un plan griffonné.
func _croquis(r: Rect2) -> void:
    main(r.position+Vector2(0,10),"Le chemin",50)
    var o := r.position+Vector2(40,110)
    trait_main(o+Vector2(0,60),o+Vector2(400,330),VV.ENCRE,5)
    trait_main(o+Vector2(26,30),o+Vector2(425,298),VV.ENCRE,5)
    trait_main(o+Vector2(300,0),o+Vector2(120,250),VV.ENCRE,5)
    trait_main(o+Vector2(340,14),o+Vector2(164,276),VV.ENCRE,5)
    for q in [Vector2(60,-20),Vector2(330,120)]:
        var c: Vector2 = o+q
        for s in [[0,0,80,0],[80,0,80,96],[80,96,0,96],[0,96,0,0],[27,0,27,96],[54,0,54,96],[0,32,80,32],[0,64,80,64]]:
            if q.x>200 and s[0]==27: break
            trait_main(c+Vector2(s[0],s[1]),c+Vector2(s[2],s[3]),VV.ENCRE,4)
    main(o+Vector2(60,-34),"tour",38)
    main(o+Vector2(430,172),"tél.",38)
    var cr := o+Vector2(196,236)
    trait_main(cr+Vector2(-24,-24),cr+Vector2(24,24),VV.ENCRE_ROUGE,8)
    trait_main(cr+Vector2(24,-24),cr+Vector2(-24,24),VV.ENCRE_ROUGE,8)
    main(o+Vector2(20,400),"av. King Akwa",42)

func _comptes() -> void:
    main(Vector2(180,140),"Comptes",92)
    trait_main(Vector2(180,164),Vector2(520,160),VV.ENCRE,6)
    main(Vector2(860,150),"mouvement",44,Color(VV.ENCRE,.7),2)
    main(Vector2(1070,150),"reste",44,Color(VV.ENCRE,.7),2)
    var y := 310.0
    for c in etat.lire("carnet").comptes:
        main(Vector2(130,y),c[0],46,Color(VV.ENCRE,.75),2)
        main(Vector2(180,y),c[1],56)
        if c[2]!=0:
            main(Vector2(860,y),VV.montant(c[2],true),56,VV.ENCRE_ROUGE if c[2]<0 else VV.ENCRE,2)
        main(Vector2(1070,y),VV.montant(c[3]).replace("\u00a0F",""),56,VV.ENCRE,2)
        y += LIGNE
    if y>320:
        trait_main(Vector2(900,y-52),Vector2(1080,y-56),VV.ENCRE,6)
    main(Vector2(180,y+LIGNE),"En poche",66)
    main(Vector2(1070,y+LIGNE),VV.montant(etat.lire("argent").poche),82,VV.ENCRE,2)
    var x := P+180
    var a: Dictionary = etat.lire("argent")
    main(Vector2(x,140),"Où est l'argent",80)
    y = 310
    for q in [["Poche",a.poche],["MoniSawa",a.mobile],["Crédit Sawa, compte",a.banque]].filter(func(e): return e[0]=="Poche" or e[1]>0):
        main(Vector2(x,y),q[0],60)
        main(Vector2(2320,y),VV.montant(q[1]),60,VV.ENCRE,2)
        y += LIGNE
    trait_main(Vector2(2010,y-54),Vector2(2325,y-58),VV.ENCRE,6)
    main(Vector2(x,y),"Tout ensemble",60)
    main(Vector2(2320,y),VV.montant(a.poche+a.mobile+a.banque),66,VV.ENCRE,2)
    y += LIGNE*2
    for q in etat.lire("carnet").dettes:
        main(Vector2(x,y),q[0],60,VV.ENCRE_ROUGE if q[2] else VV.ENCRE)
        main(Vector2(2320,y),VV.montant(q[1]),60,VV.ENCRE_ROUGE if q[2] else VV.ENCRE,2)
        y += LIGNE
    var nj: Dictionary = etat.lire("carnet").njangi
    if nj.is_empty():
        return
    y += LIGNE
    main(Vector2(x,y),"Njangi, %d personnes, %s" % [nj.membres,VV.montant(nj.part)],60)
    y += 120
    for i in int(nj.membres):
        var c := Vector2(x+40+i*116,y)
        draw_arc(c,42,.2+i,TAU+i+.1,40,VV.ENCRE_ROUGE if i==nj.mon_tour-1 else VV.ENCRE,6,true)
        main(c+Vector2(0,18),str(i+1),48,VV.ENCRE_ROUGE if i==nj.mon_tour-1 else VV.ENCRE,1)
        if i<nj.passes:
            trait_main(c+Vector2(-40,34),c+Vector2(40,-34),VV.ENCRE,5)
    main(Vector2(x,y+134),"Mon tour : le %de, je reçois %s" % [nj.mon_tour,VV.montant(nj.membres*nj.part)],56,VV.ENCRE_ROUGE)
