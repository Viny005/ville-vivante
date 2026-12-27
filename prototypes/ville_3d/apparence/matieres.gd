extends RefCounted
## Matières détaillées des personnages : peau, yeux, cheveux, tissus. Les modèles
## gardent leurs matières d'origine ; celles-ci se posent par-dessus et s'enlèvent.
const Reglages = preload("res://reglages/apparence.gd")
const PEAU = preload("res://apparence/peau.gdshader")
const OEIL = preload("res://apparence/oeil.gdshader")
const CORNEE = preload("res://apparence/cornee.gdshader")
const TISSU = preload("res://apparence/tissu.gdshader")
const CHEVEUX = preload("res://apparence/cheveux.gdshader")
const NATTES = preload("res://apparence/nattes.gdshader")
const PORES = preload("res://apparence/pores.png")
const TOILE = preload("res://apparence/toile.png")
const SERGE = preload("res://apparence/serge.png")
const GOUTTES = preload("res://apparence/gouttes.png")
const BOUCLES = preload("res://apparence/boucles.png")
const BOUCLES_MATIERE = preload("res://apparence/boucles.gdshader")
const FIGURE = preload("res://apparence/silhouette.gdshader")
const JERSEY = preload("res://apparence/jersey.png")
## Fin du nom de matière -> trame, répétitions, duvet, rugosité.
const TISSUS := {
    "casualsuit01":[JERSEY,62.0,.40,.92], "casualsuit03":[TOILE,70.0,.22,.86], "casualsuit04":[JERSEY,62.0,.40,.92],
    "casualsuit06":[JERSEY,62.0,.40,.92], "suit":[SERGE,80.0,.30,.82], "tunic":[TOILE,64.0,.14,.70],
    "kaba":[TOILE,16.0,.14,.70], "foulard":[TOILE,12.0,.14,.70], "pagne":[TOILE,12.0,.14,.70],
    "elegantsuit01":[TOILE,70.0,.22,.84], "worksuit01":[SERGE,70.0,.26,.90], "jupe":[SERGE,16.0,.24,.88], "tablier":[TOILE,14.0,.22,.86],
    "_sac":[TOILE,9.0,.12,.72], "casquette":[SERGE,12.0,.26,.88], "calotte":[SERGE,14.0,.30,.90], "fedora01":[TOILE,26.0,.30,.9]}
## Pièces invisibles de loin : bouche, cils et barbe complète. Au-delà de la
## distance réglée, une barbe allégée prend le relais.
const DE_PRES: Array[String] = ["_teeth_base","_tongue01","_eyelashes","_barbe"]
const DE_LOIN := "_barbe_loin"
## Cheveux crépus : vraies boucles de près, coques d'origine de loin.
const COIFFURES := "res://modeles/coiffures/%s.res"
## Personne vue de loin : une pièce et une matière au lieu d'une dizaine.
const SILHOUETTES := "res://modeles/silhouettes/%s"
const FIGURE_NOM := "Figure_eloignee"
## Trop petites pour que leur ombre se voie.
const SANS_OMBRE: Array[String] = ["_teeth_base","_tongue01","_eyelashes","_eyebrow","_high-poly"]
const GROUPE := &"personnages_detailles"
static var valeurs: Dictionary = Reglages.defaults()
## Matière d'origine -> matière détaillée, partagée par tous les personnages.
const FORCE_RENVOI := 1.0
static var _jour := 0.0
static var _lu := -1.0
static var _faites: Dictionary = {}
static var _boucles: ShaderMaterial
static var _figures: Dictionary = {}

static func regler(nouvelles: Dictionary, arbre: SceneTree = null) -> void:
    var bascule: bool = nouvelles.actif!=valeurs.actif
    valeurs = nouvelles.duplicate()
    if arbre!=null:
        for racine in arbre.get_nodes_in_group(GROUPE):
            if bascule:
                habiller(racine)
            else:
                _eloigner(racine)
            if racine.get_parent().has_method("varier") and racine.get_parent().graine>0:
                racine.get_parent().varier(racine.get_parent().graine)
    for matiere: ShaderMaterial in _faites.values():
        _doser(matiere)
    if _boucles!=null:
        _doser(_boucles)
    for figure: ShaderMaterial in _figures.values():
        figure.set_shader_parameter("varie",1.0 if valeurs.actif else 0.0)

static func habiller(racine: Node) -> void:
    racine.add_to_group(GROUPE)
    if valeurs.actif:
        _coiffer(racine)
    _eloigner(racine)
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        for i in maille.mesh.get_surface_count():
            var origine := maille.mesh.surface_get_material(i) as BaseMaterial3D
            maille.set_surface_override_material(i,_pour(origine) if valeurs.actif and origine!=null else null)

static func _eloigner(racine: Node) -> void:
    var figure := racine.find_child(FIGURE_NOM,true,false) as MeshInstance3D
    var fin: float = valeurs.distance_figure if figure!=null else 0.0   # 0 : visible à toute distance
    var limite: float = minf(valeurs.distance_details,fin) if figure!=null else valeurs.distance_details
    var boucles := racine.find_child("Boucles",true,false) as MultiMeshInstance3D
    if boucles!=null:
        boucles.visible = valeurs.actif
        _borner(boucles,0.0,limite)
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        var nom := String(maille.name)
        if SANS_OMBRE.any(func(p): return p in nom):
            maille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if maille==figure:
            _borner(maille,fin,0.0)
        elif nom.ends_with(DE_LOIN):
            _borner(maille,limite,fin)
        elif DE_PRES.any(func(p): return p in nom):
            _borner(maille,0.0,limite)
        elif nom.ends_with("_afro") and boucles!=null and valeurs.actif:
            _borner(maille,limite,fin)
        else:
            _borner(maille,0.0,fin)
        # Deux distances égales : le relais n'aurait aucune place.
        if limite==fin and fin>0.0 and maille.visibility_range_begin==fin and maille!=figure:
            maille.visible = false
        else:
            maille.visible = true

static func _borner(piece: GeometryInstance3D, debut: float, fin: float) -> void:
    piece.visibility_range_begin = debut
    piece.visibility_range_begin_margin = .5 if debut>0.0 else 0.0
    piece.visibility_range_end = fin
    piece.visibility_range_end_margin = .5 if fin>0.0 else 0.0

## Ajoute la figure éloignée, posée sur le même squelette.
static func silhouetter(racine: Node, modele: String) -> bool:
    if not ResourceLoader.exists(SILHOUETTES % modele+".res"):
        return false
    if not _figures.has(modele):
        var matiere := ShaderMaterial.new()
        matiere.shader = FIGURE
        matiere.set_shader_parameter("couleur",load(SILHOUETTES % modele+".png"))
        matiere.set_shader_parameter("varie",1.0 if valeurs.actif else 0.0)
        _figures[modele] = matiere
    var squelette: Skeleton3D = racine.find_children("*","Skeleton3D",true,false)[0]
    var exemple: MeshInstance3D = squelette.find_children("*","MeshInstance3D",true,false)[0]
    var figure := MeshInstance3D.new()
    figure.name = FIGURE_NOM
    figure.mesh = load(SILHOUETTES % modele+".res")
    figure.skin = exemple.skin
    figure.material_override = _figures[modele]
    squelette.add_child(figure)
    figure.skeleton = NodePath("..")
    return true

## Un seul appel d'affichage par tête : toutes les boucles sont dans le même MultiMesh.
static func _coiffer(racine: Node) -> void:
    if racine.find_child("Boucles",true,false)!=null:
        return
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        var nom := String(maille.name)
        if not (nom.ends_with("_afro") or nom.ends_with("_nattes")):
            continue
        var chemin := COIFFURES % nom.trim_suffix("_afro").trim_suffix("_nattes")
        if not ResourceLoader.exists(chemin):
            return
        if _boucles==null:
            _boucles = ShaderMaterial.new()
            _boucles.shader = BOUCLES_MATIERE
            _boucles.set_shader_parameter("couleur",BOUCLES)
            _doser(_boucles)
        var squelette: Skeleton3D = racine.find_children("*","Skeleton3D",true,false)[0]
        var tete := BoneAttachment3D.new()
        tete.name = "Coiffure"
        tete.bone_name = "head"
        squelette.add_child(tete)
        var boucles := MultiMeshInstance3D.new()
        boucles.name = "Boucles"
        boucles.multimesh = load(chemin)
        boucles.material_override = _boucles
        boucles.transform = squelette.get_bone_global_rest(squelette.find_bone("head")).affine_inverse()
        tete.add_child(boucles)

static func _pour(origine: BaseMaterial3D) -> ShaderMaterial:
    if _faites.has(origine):
        return _faites[origine]
    var nom := origine.resource_name
    var m := ShaderMaterial.new()
    if nom.ends_with("_peau"):
        m.shader = PEAU
        m.set_shader_parameter("relief",origine.normal_texture)
        m.set_shader_parameter("orm",origine.roughness_texture)
        m.set_shader_parameter("pores",PORES)
        m.set_shader_parameter("gouttes",GOUTTES)
        var ombre := COIFFURES % (nom.trim_suffix("_peau")+"_ombre")
        if ResourceLoader.exists(ombre):
            m.set_shader_parameter("ombre_cheveux",load(ombre))
    elif nom.ends_with("_yeux"):
        m.shader = OEIL
        var cornee := ShaderMaterial.new()
        cornee.shader = CORNEE
        cornee.set_shader_parameter("couleur",origine.albedo_texture)
        m.next_pass = cornee
    elif nom.ends_with("_nattes"):
        m.shader = NATTES
        m.set_shader_parameter("relief",origine.normal_texture)
    elif nom.ends_with("_cheveux") and not "_afro" in nom or nom.ends_with("_sourcils"):
        m.shader = CHEVEUX
        m.set_shader_parameter("etirement",0.0 if nom.ends_with("_sourcils") else .45)
        # Forward+ adoucit le bord des poils et les amincit, Compatibility le coupe net.
        var fin := .30 if RenderingServer.get_current_rendering_method()=="forward_plus" else .42
        m.set_shader_parameter("decoupe",fin if nom.ends_with("_sourcils") else .38)
    else:
        var genre := _tissu(nom)
        if genre.is_empty():
            return null
        m.shader = TISSU
        m.set_shader_parameter("relief",origine.normal_texture)
        m.set_shader_parameter("trame",genre[0])
        m.set_shader_parameter("repetition",genre[1])
        m.set_shader_parameter("duvet",genre[2])
        m.set_shader_parameter("rugosite",genre[3])
        m.set_shader_parameter("decolore",.35 if genre[0]==TOILE and not "casualsuit" in nom else 1.0)
        m.set_shader_parameter("garde_jean",1.0 if "casualsuit" in nom else 0.0)
        m.set_shader_parameter("teinte_gris",.30 if nom.ends_with("suit") and not "casualsuit" in nom else 0.0)
    m.set_shader_parameter("couleur",origine.albedo_texture)
    m.resource_name = nom
    _doser(m)
    _faites[origine] = m
    return m

static func _tissu(nom: String) -> Array:
    for fin: String in TISSUS:
        if nom.ends_with(fin):
            return TISSUS[fin]
    return []

## Suit la lumière du jour, d'après l'ambiance réglée par world.gd : .20 la nuit, .66 à
## midi, moins sous les nuages. Une lecture par demi-seconde suffit pour toute la rue.
static func eclairer(monde: World3D, instant: float) -> void:
    if absf(instant-_lu)<.5 or monde==null or monde.environment==null:
        return
    _lu = instant
    var jour := smoothstep(.22,.60,monde.environment.ambient_light_energy)
    if absf(jour-_jour)<.01:
        return
    _jour = jour
    for matiere: ShaderMaterial in _faites.values():
        if matiere.shader==PEAU:
            _doser(matiere)

static func _doser(m: ShaderMaterial) -> void:
    match m.shader:
        PEAU:
            m.set_shader_parameter("grain",valeurs.grain_peau)
            m.set_shader_parameter("brillance",valeurs.brillance_peau)
            m.set_shader_parameter("renvoi",_jour*FORCE_RENVOI*valeurs.visages_ombre)
        OEIL:
            m.set_shader_parameter("eclat",valeurs.eclat_yeux)
            (m.next_pass as ShaderMaterial).set_shader_parameter("eclat",valeurs.eclat_yeux)
        CHEVEUX, BOUCLES_MATIERE, NATTES: m.set_shader_parameter("eclat",valeurs.eclat_cheveux)
        TISSU: m.set_shader_parameter("grain",valeurs.grain_tissu)
