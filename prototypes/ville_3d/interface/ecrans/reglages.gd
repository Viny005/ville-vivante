extends "base.gd"
## Réglages de lecture et de confort. Pas de fond : la rue du jeu reste visible et sert d'aperçu.
var choix := 1
var lignes := [
    ["Mini-carte et repères",["Affichés","Masqués"],"reperes"],
    ["Taille du texte",["Normale","Grande","Très grande"],"texte"],
    ["Fond derrière les textes",["Non","Oui"],"fond"],
    ["Sous-titres",["Dialogues","Dialogues et bruits","Non"],"sous_titres"],
    ["Écriture du carnet",["À la main","Police de lecture"],"carnet"],
    ["Secousses de caméra",["Entières","Réduites","Aucune"],"secousses"],
    ["Clavier",["AZERTY","QWERTY"],"clavier"],
    ["Langue des dialogues",["Français et camfranglais","Français seul","English"],"langue"]
]

func valeur(i: int) -> int:
    return etat.lire("reglages")[lignes[i][2]]

func construire() -> void:
    onglet = "Réglages"
    lignes = lignes.filter(func(l): return not l[2] in ["secousses","langue"] or l[2] in etat.lire("commandes"))
    aides = [["Q D","Changer"],["Échap","Retour à la rue"]]
    if "atelier" in etat.lire("commandes"):
        aides.push_front(["F","Atelier du jeu"])

func action(touche: int, signal_jeu: Signal) -> void:
    if touche==KEY_F and "atelier" in etat.lire("commandes"):
        signal_jeu.emit("atelier",null)

func naviguer(sens: Vector2i) -> void:
    choix = posmod(choix+sens.y,lignes.size())
    if sens.x!=0:
        var r: Dictionary = etat.lire("reglages").duplicate()
        r[lignes[choix][2]] = posmod(valeur(choix)+sens.x,lignes[choix][1].size())
        appliquer(etat,r)

## Le jeu peut aussi appeler cette fonction au chargement d'une sauvegarde.
static func appliquer(cible, r: Dictionary) -> void:
    VV.echelle_texte = [1.0,1.2,1.4][r.texte]
    VV.contraste_fort = r.fond==1
    cible.definir({"reglages":r,"indications":r.reperes==0})

func dessiner(c: Control) -> void:
    var memo := VV.echelle_texte
    VV.echelle_texte = 1.0
    VV.degrade(c,Rect2(0,0,1250,size.y),Color(.02,.03,.03,.95),Color(.02,.03,.03,0))
    var y := 226.0
    for i in lignes.size():
        var l: Array = lignes[i]
        var t := VV.TAXI if i==choix else VV.CRAIE
        VV.texte(c,Vector2(64,y),l[0],"gras" if i==choix else "texte",34,t)
        VV.texte(c,Vector2(500,y),l[1][valeur(i)],"gras",34,t)
        if i==choix:
            for k in l[1].size():
                c.draw_rect(Rect2(502+k*46,y+18,38,6),VV.TAXI if k==valeur(i) else Color(VV.CRAIE,.3))
        y += 88
    VV.echelle_texte = [1.0,1.2,1.4][valeur(1)]
    var fort := VV.contraste_fort
    VV.contraste_fort = valeur(2)==1
    var p := Vector2(1440,size.y-226)
    VV.texte(c,p,"Samuel","gras",27,VV.TAXI,1,true)
    VV.paragraphe(c,p+Vector2(-370,42),"La dame de l'atelier ? Elle est passée, elle cherche la tour bleue.","texte",31,740,VV.CRAIE,1,true)
    VV.contraste_fort = fort
    VV.echelle_texte = memo
