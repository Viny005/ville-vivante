extends "base.gd"
## Planche de référence : les trois systèmes distincts (document de conception, pas un écran de jeu).
const MiniCarte = preload("../composants/mini_carte.gd")
const Etat = preload("../etat.gd")
const RETOURS := {
    "population":["","S'excuser, ou attendre 20 min","S'excuser, aider quelqu'un","S'excuser, ou s'éloigner 2 h","S'éloigner, laisser passer le jour","Régler la cause, puis attendre un jour"],
    "police":["","S'excuser, ou 45 min de calme","Dédommager, ou 3 h de calme","Médiation, poste, ou 1 jour","Se présenter, ou 3 jours","Se présenter, ou 7 jours"]}

func construire() -> void:
    var fond := ColorRect.new()
    fond.color = Color("#141817")
    add_child(fond)
    fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    for rang in 2:
        for i in 6:
            var e := Etat.new()
            e.definir({["population","police"][rang]:{"niveau":i,"zone":etat.lire("position")+Vector2(-30,-20),"rayon":60.0+i*22},"cap":-.7,"position":etat.lire("position")})
            var m := MiniCarte.new()
            m.etat = e
            m.position = Vector2(56+i*304,196+rang*368)
            m.size = Vector2(270,186)
            add_child(m)

func dessiner(c: Control) -> void:
    VV.texte(c,Vector2(64,88),"Trois systèmes, trois lectures","enseigne",52)
    for rang in 2:
        var cle: String = ["population","police"][rang]
        var teinte: Color = [VV.LATERITE,VV.POLICE][rang]
        var y := 168+rang*368.0
        var l := VV.texte(c,Vector2(64,y),["Les gens","La police"][rang],"enseigne",38,teinte)
        VV.texte(c,Vector2(64+l+22,y),["Les cercles suivent le joueur. Ça monte vite, ça retombe vite.","La zone reste là où l'on t'a vu en dernier. Il faut un témoin qui appelle."][rang],"texte",26,VV.GRIS)
        for i in 6:
            var x := 64+i*304.0
            var nom: String = [VV.POPULATION,VV.RECHERCHES][rang][i]
            VV.texte(c,Vector2(x,y+240),str(i),"enseigne",34,teinte if i>0 else VV.CRAIE)
            var h := VV.paragraphe(c,Vector2(x+30,y+238),nom,"gras",26,240)
            VV.paragraphe(c,Vector2(x+30,y+238+h+4),RETOURS[cle][i],"texte",22,240,VV.WOURI)
    var y := 922.0
    var l := VV.texte(c,Vector2(64,y),"La réputation","enseigne",38)
    VV.texte(c,Vector2(64+l+22,y),"Une par quartier. Lente à gagner, lente à perdre. Bonne, elle retarde les appels et ouvre la médiation.","texte",26,VV.GRIS)
    var bornes := [-100,-40,-10,10,40,100]
    for i in 5:
        var a: float = 64+(bornes[i]+100)*8.96
        var b: float = 64+(bornes[i+1]+100)*8.96
        c.draw_rect(Rect2(a,y+34,b-a-6,8),VV.LATERITE.lerp(VV.WOURI,i/4.0))
        VV.texte(c,Vector2((a+b)*.5-3,y+78),VV.REPUTATION[i][1],"gras",26,VV.CRAIE,1)
