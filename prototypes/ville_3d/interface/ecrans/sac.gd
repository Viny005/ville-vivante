extends "base.gd"
## Sac : on le vide sur la natte. Les objets sont ceux du monde, en 3D, à leur vraie taille relative.
var monde: Node3D
var cam: Camera3D
var choix := 0
var objets := []

func construire() -> void:
    onglet = "Sac"
    aides = [["ZQSD","Choisir"],["Espace","Prendre en main"],["F","Donner"],["X","Poser au sol"],["Échap","Retour à la rue"]]
    monde = Node3D.new()
    vue_3d().add_child(monde)
    Objets.lumiere_table(monde,true,1.3)
    var pv := SubViewport.new()
    pv.size = Vector2i(540,1170)
    add_child(pv)
    var ecran = preload("../composants/ecran_telephone.gd").new()
    ecran.etat = etat
    pv.add_child(ecran)
    var bouteille := Objets.modele("WaterBottle",7.2)
    bouteille.get_child(0).rotation_degrees = Vector3(90,0,0)
    var poisson := Objets.modele("BarramundiFish",3.3)
    poisson.get_child(0).rotation_degrees = Vector3(0,0,90)
    var avocats := Node3D.new()
    for k in 2:
        var a := Objets.modele("Avocado",15)
        a.get_child(0).rotation_degrees = Vector3([-90,-80][k],0,[20,-40][k])
        a.position = Vector3([0.0,.62][k],.2,[0.0,.34][k])
        avocats.add_child(a)
    var radio := Objets.modele("BoomBox",50)
    radio.get_child(0).rotation_degrees = Vector3(-90,180,0)
    objets = [
        {"nom":"Tickets de Béa","etat":"5 tickets, adresse imprécise","poids":0.02,"n":Objets.tickets(self),"p":Vector3(-1.0,0,-.25),"r":12.0,"h":0.1,
            "texte":"« Je suis devant », dit la cliente. L'adresse du ticket ne nomme aucun repère.","usages":["Montrer à Samuel","Corriger au stylo"]},
        {"nom":"Téléphone","etat":"Batterie 18 %, écran fêlé","poids":0.2,"n":Objets.telephone(pv.get_texture()),"p":Vector3(-2.45,.045,-.35),"r":-8.0,"h":.05},
        {"nom":"Batterie de secours","etat":"À moitié pleine","poids":0.3,"n":Objets.batterie(),"p":Vector3(-3.55,0,-.55),"r":7.0,"h":.1},
        {"nom":"Eau","etat":"Encore 0,3 L","poids":0.4,"n":bouteille,"p":Vector3(.85,.4,-.35),"r":-12.0,"h":.4},
        {"nom":"Torche","etat":"Pour les délestages","poids":0.25,"n":Objets.torche(),"p":Vector3(-3.3,0,1.35),"r":14.0,"h":.2},
        {"nom":"Clés","etat":"Chambre et cour","poids":0.05,"n":Objets.cles(),"p":Vector3(-1.7,0,1.28),"r":-30.0,"h":.05},
        {"nom":"Avocats","etat":"Mûrs, à manger aujourd'hui","poids":0.6,"n":avocats,"p":Vector3(-.8,0,1.4),"r":0.0,"h":.2},
        {"nom":"Bar du Wouri","etat":"Frais jusqu'à ce soir","poids":1.4,"n":poisson,"p":Vector3(1.62,.25,1.5),"r":-62.0,"h":.3},
        {"nom":"Carnet","etat":"Missions et comptes","poids":0.2,"n":Objets.carnet_ferme(),"p":Vector3(-1.1,0,-1.95),"r":4.0,"h":.14},
        {"nom":"Petite radio","etat":"Capte la FM","poids":0.9,"n":radio,"p":Vector3(-3.05,.47,-2.0),"r":8.0,"h":.6},
        {"nom":"Monnaie","etat":"250 F en pièces","poids":0.05,"n":Objets.monnaie(),"p":Vector3(.05,0,-1.55),"r":0.0,"h":.05}
    ]
    for o in objets:
        o.n.position = o.p
        o.n.rotation_degrees.y = o.r
        monde.add_child(o.n)
    cam = Camera3D.new()
    cam.fov = 30
    cam.position = Vector3(.55,10.9,3.6)
    monde.add_child(cam)
    cam.look_at(Vector3(.55,0,-.18))

func naviguer(sens: Vector2i) -> void:
    var ici: Vector3 = objets[choix].p
    var mieux := -1
    var score := 1e9
    for i in objets.size():
        var d: Vector3 = objets[i].p-ici
        var v := Vector2(d.x,d.z)
        var avance := v.dot(Vector2(sens))
        if i!=choix and avance>.2 and v.length()+absf(v.dot(Vector2(sens).orthogonal()))*1.5<score:
            score = v.length()+absf(v.dot(Vector2(sens).orthogonal()))*1.5
            mieux = i
    if mieux>=0:
        choix = mieux

func dessiner(c: Control) -> void:
    VV.degrade(c,Rect2(size.x-920,0,500,size.y),Color(.03,.03,.02,0),Color(.03,.03,.02,.9))
    c.draw_rect(Rect2(size.x-420,0,420,size.y),Color(.03,.03,.02,.9))
    var total := 0.0
    for i in objets.size():
        var o: Dictionary = objets[i]
        total += o.poids
        var leve: float = .28 if i==choix else 0.0
        o.n.position.y = move_toward(o.n.position.y,o.p.y+leve,.04)
        var p := cam.unproject_position(o.p+Vector3(0,0,{"Carnet":1.2,"Téléphone":1.0,"Petite radio":.85,"Bar du Wouri":.78,"Batterie de secours":1.35,"Eau":1.18,"Clés":.98,"Avocats":.78}.get(o.nom,.62)))
        VV.texte(c,p,o.nom,"gras",29 if i==choix else 26,VV.TAXI if i==choix else VV.CRAIE,1,true)
    var s: Dictionary = objets[choix]
    var x := size.x-590.0
    VV.texte(c,Vector2(x,236),s.nom,"enseigne",60)
    VV.texte(c,Vector2(x+2,280),s.etat,"texte",28,VV.GRIS)
    var y := 344.0
    if s.has("texte"):
        y += VV.paragraphe(c,Vector2(x,y),s.texte,"texte",30,520)+26
    for u in s.get("usages",["Prendre en main"]):
        VV.icone(c,"arrow-elbow-up-right",Vector2(x+14,y-10),28,VV.TAXI)
        VV.texte(c,Vector2(x+40,y),u,"gras",31,VV.CRAIE)
        y += 48
    y = size.y-250
    VV.texte(c,Vector2(x,y),("%.1f kg" % total).replace(".",","),"enseigne",54)
    VV.texte(c,Vector2(x+2,y+42),"Tu peux encore courir. Au-delà de 12 kg, non.","texte",26,VV.GRIS)
    c.draw_rect(Rect2(x,y+64,520,8),Color(VV.CRAIE,.22))
    c.draw_rect(Rect2(x,y+64,520*total/12.0,8),VV.CRAIE)
