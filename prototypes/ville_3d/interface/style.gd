extends RefCounted
## Système visuel commun : couleurs, polices, textes lisibles sur la rue, touches.
## Aucun panneau : le texte se pose sur l'image avec un contour sombre diffus.

const CRAIE := Color("#f4f5f0")       ## texte principal
const GRIS := Color("#c3c8c1")        ## texte secondaire
const TAXI := Color("#f6c62b")        ## but, sélection : le jaune des taxis
const LATERITE := Color("#e0623a")    ## réactions des gens, danger, dette
const WOURI := Color("#63c2ae")       ## argent mobile, confirmation
const NUIT := Color("#111514")        ## fonds
const ENCRE := Color("#1d2f73")       ## stylo du carnet
const ENCRE_ROUGE := Color("#b3261e")

const POLICE := Color("#7db4f2")      ## recherches policières, jamais mêlé à la rumeur

## Libellés de secours, identiques à reglages/consequences.gd. En jeu, le nom, le
## motif et le retour viennent du système ; l'interface ne décide d'aucun niveau.
const POPULATION := ["Indifférente","Attentive","Méfiante","Tendue","Hostile","Quartier fermé"]
const RECHERCHES := ["Aucune recherche","Vigilance","Signalé","Recherché dans le quartier","Recherché en ville","Recherche générale"]
const REPUTATION := [[-40,"Rejeté"],[-10,"Mal vu"],[10,"Peu connu"],[40,"Apprécié"],[101,"Respecté"]]

static func nom_niveau(systeme: String, s: Dictionary) -> String:
    var nom: String = s.nom
    if nom.is_empty():
        nom = (POPULATION if systeme=="population" else RECHERCHES)[s.niveau]
    return nom

## Ce qui s'est passé, puis ce que cela change dans la rue.
static func motif(s: Dictionary) -> String:
    var m: String = s.motif
    if not m.is_empty() and not m.ends_with("."):
        m += "."
    return (m+" "+String(s.rue)).strip_edges()

static func duree(minutes: int) -> String:
    return "%d\u00a0min" % minutes if minutes<60 else "%d\u00a0h" % roundi(minutes/60.0) if minutes<1440 else "%d\u00a0jours" % roundi(minutes/1440.0) if minutes>=2160 else "%d\u00a0jour" % roundi(minutes/1440.0)

static func reputation(valeur: float) -> String:
    for palier in REPUTATION:
        if valeur<palier[0]:
            return palier[1]
    return REPUTATION[-1][1]

## Attente en minutes de jeu, dite comme on la dirait. -1 : rien à attendre.
static func attente(minutes: int) -> String:
    if minutes<0:
        return ""
    if minutes<60:
        return "encore %d min" % maxi(1,minutes)
    if minutes<1440:
        return "encore %d h" % roundi(minutes/60.0)
    var jours := roundi(minutes/1440.0)
    return "encore 1 jour" if jours==1 else "encore %d jours" % jours

static var echelle_texte := 1.0       ## réglage d'accessibilité : 1.0 à 1.5
static var contraste_fort := false    ## ajoute un fond sombre derrière les textes posés sur la rue
## Manette : quand elle est en main, chaque touche s'affiche sous le nom du bouton.
static var manette := false
static var dans_menu := false
static var boutons_rue := {}          ## touche -> bouton, d'après les réglages F2
const BOUTONS_MENU := {"A":"LB","E":"RB","Espace":"A","Échap":"B","X":"X","F":"Y","R":"X","Z S":"Croix","Q D":"Croix","ZQSD":"Croix","D":"Croix"}
static var _polices := {}
static var _dossier := ""
static var _ressources := {}
static var _voile: GradientTexture2D

## Dossier de l'interface, où qu'il soit copié dans le projet hôte.
static func dossier() -> String:
    if _dossier.is_empty():
        _dossier = (new() as RefCounted).get_script().resource_path.get_base_dir()
    return _dossier

## Les ressources restent en mémoire : une texture libérée après _draw s'afficherait en blanc.
static func ressource(chemin: String) -> Resource:
    if not _ressources.has(chemin):
        _ressources[chemin] = load(dossier().path_join(chemin))
    return _ressources[chemin]

## Ombre douce posée sous un groupe de textes pour les détacher d'un ciel ou d'un trottoir clair.
static func voile(ci: CanvasItem, centre: Vector2, rayon: Vector2, force: float = .5) -> void:
    if _voile==null:
        var g := Gradient.new()
        g.offsets = PackedFloat32Array([0,.35,.7,1])
        g.colors = PackedColorArray([Color(0,0,0,1),Color(0,0,0,.74),Color(0,0,0,.22),Color(0,0,0,0)])
        _voile = GradientTexture2D.new()
        _voile.gradient = g
        _voile.width = 256
        _voile.height = 256
        _voile.fill = GradientTexture2D.FILL_RADIAL
        _voile.fill_from = Vector2(.5,.5)
        _voile.fill_to = Vector2(1,.5)
    ci.draw_texture_rect(_voile,Rect2(centre-rayon,rayon*2),false,Color(1,1,1,force))

static func _variante(fichier: String, axes: Dictionary) -> Font:
    var police := FontVariation.new()
    police.base_font = ressource("polices/"+fichier)
    var reglage := {}
    for axe in axes:
        reglage[TextServerManager.get_primary_interface().name_to_tag(axe)] = axes[axe]
    police.variation_opentype = reglage
    return police

static func police(nom: String) -> Font:
    if not _polices.has(nom):
        match nom:
            "enseigne": _polices[nom] = _variante("Ojuju.ttf",{"wght":780})
            "enseigne_fine": _polices[nom] = _variante("Ojuju.ttf",{"wght":560})
            "gras": _polices[nom] = _variante("NotoSans.ttf",{"wght":680,"wdth":82})
            "stylo": 
                var main := FontVariation.new()
                main.base_font = ressource("polices/Mynerve.ttf")
                main.variation_embolden = .35
                main.fallbacks = [ressource("polices/NotoSans.ttf")]
                _polices[nom] = main
            _: _polices[nom] = _variante("NotoSans.ttf",{"wght":480,"wdth":86})
    return _polices[nom]

static func taille(valeur: float) -> int:
    return roundi(valeur*echelle_texte)

static func largeur(texte: String, nom: String, corps: float) -> float:
    return police(nom).get_string_size(texte,HORIZONTAL_ALIGNMENT_LEFT,-1,taille(corps)).x

## Texte simple. align : 0 gauche, 1 centre, 2 droite, autour de pos.x. pos.y est la ligne de base.
static func texte(ci: CanvasItem, pos: Vector2, contenu: String, nom: String, corps: float, couleur: Color = CRAIE, align: int = 0, sur_rue: bool = false) -> float:
    var fonte := police(nom)
    var t := taille(corps)
    var l := fonte.get_string_size(contenu,HORIZONTAL_ALIGNMENT_LEFT,-1,t).x
    pos.x -= l*align*.5
    if sur_rue:
        if contraste_fort:
            ci.draw_rect(Rect2(pos.x-10,pos.y-t*1.02,l+20,t*1.36),Color(0,0,0,.78*couleur.a))
        var noir := Color(.02,.03,.03,.17*couleur.a)
        for epais in [int(t*.2)+6,int(t*.08)+3]:
            ci.draw_string_outline(fonte,pos+Vector2(0,1.5),contenu,HORIZONTAL_ALIGNMENT_LEFT,-1,t,epais,noir)
    ci.draw_string(fonte,pos,contenu,HORIZONTAL_ALIGNMENT_LEFT,-1,t,couleur)
    return l

## Paragraphe. Retourne la hauteur occupée.
static func paragraphe(ci: CanvasItem, pos: Vector2, contenu: String, nom: String, corps: float, large: float, couleur: Color = CRAIE, align: int = 0, sur_rue: bool = false) -> float:
    var fonte := police(nom)
    var t := taille(corps)
    var sens: int = [HORIZONTAL_ALIGNMENT_LEFT,HORIZONTAL_ALIGNMENT_CENTER,HORIZONTAL_ALIGNMENT_RIGHT][align]
    if sur_rue:
        for epais in [int(t*.2)+6,int(t*.08)+3]:
            ci.draw_multiline_string_outline(fonte,pos+Vector2(0,1.5),contenu,sens,large,t,-1,epais,Color(.02,.03,.03,.24*couleur.a))
    ci.draw_multiline_string(fonte,pos,contenu,sens,large,t,-1,couleur)
    return fonte.get_multiline_string_size(contenu,sens,large,t).y

## 47350 -> « 47 350 F ». Toujours des entiers.
static func montant(valeur: int, signe: bool = false) -> String:
    var chiffres := str(absi(valeur))
    var res := ""
    for i in chiffres.length():
        if i>0 and (chiffres.length()-i)%3==0:
            res += "\u00a0"
        res += chiffres[i]
    return ("−" if valeur<0 else "+" if signe else "")+res+"\u00a0F"

static func nom_touche(lettre: String) -> String:
    return str((BOUTONS_MENU if dans_menu else boutons_rue).get(lettre,lettre)) if manette else lettre

## Touche physique. Retourne la largeur. maintien 0..1 dessine l'appui prolongé.
static func touche(ci: CanvasItem, pos: Vector2, lettre: String, cote: float = 38.0, maintien: float = 0.0) -> float:
    lettre = nom_touche(lettre)
    cote *= echelle_texte
    var l := maxf(cote,largeur(lettre,"gras",cote*.6/echelle_texte)+cote*.6)
    var boite := StyleBoxFlat.new()
    boite.set_corner_radius_all(int(cote*.2))
    boite.anti_aliasing = true
    boite.shadow_size = 7
    boite.shadow_color = Color(0,0,0,.34)
    boite.bg_color = Color("#a9ada5")
    boite.draw(ci.get_canvas_item(),Rect2(pos,Vector2(l,cote+3)))
    boite.shadow_size = 0
    boite.bg_color = CRAIE
    boite.draw(ci.get_canvas_item(),Rect2(pos,Vector2(l,cote-1)))
    if maintien>0:
        ci.draw_rect(Rect2(pos+Vector2(4,cote-7),Vector2((l-8)*maintien,4)),LATERITE)
    texte(ci,pos+Vector2(l*.5,cote*.71),lettre,"gras",cote*.6/echelle_texte,NUIT,1)
    return l

static func icone(ci: CanvasItem, nom: String, centre: Vector2, cote: float, couleur: Color = CRAIE, sur_rue: bool = false) -> void:
    var image: Texture2D = ressource("icones/%s.svg" % nom)
    var r := Rect2(centre-Vector2.ONE*cote*.5,Vector2.ONE*cote)
    if sur_rue:
        for d in [Vector2(0,2),Vector2(2,0),Vector2(-2,0),Vector2(0,-1)]:
            ci.draw_texture_rect(image,Rect2(r.position+d,r.size),false,Color(0,0,0,.26*couleur.a))
    ci.draw_texture_rect(image,r,false,couleur)

## Ligne d'aide : [["E","Choisir"],["Échap","Fermer"]] alignée à droite de pos.
static func aides(ci: CanvasItem, pos: Vector2, liste: Array) -> void:
    var x := pos.x
    for i in range(liste.size()-1,-1,-1):
        x -= texte(ci,Vector2(x,pos.y),liste[i][1],"texte",24,CRAIE,2,true)+12
        var cote := 34.0
        var l := maxf(cote*echelle_texte,largeur(nom_touche(liste[i][0]),"gras",cote*.6)+cote*.6*echelle_texte)
        x -= l
        touche(ci,Vector2(x,pos.y-26*echelle_texte),liste[i][0],cote)
        x -= 34

static func degrade(ci: CanvasItem, r: Rect2, a: Color, b: Color, vertical: bool = false) -> void:
    var p := PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
    ci.draw_polygon(p,PackedColorArray([a,a,b,b] if vertical else [a,b,b,a]))
