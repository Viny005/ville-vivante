extends RefCounted
## Matières détaillées des personnages : peau, yeux, cheveux, tissus. Les modèles
## gardent leurs matières d'origine ; celles-ci se posent par-dessus et s'enlèvent.
const Reglages = preload("res://reglages/apparence.gd")
const PEAU = preload("res://apparence/peau.gdshader")
const OEIL = preload("res://apparence/oeil.gdshader")
const CORNEE = preload("res://apparence/cornee.gdshader")
const TISSU = preload("res://apparence/tissu.gdshader")
const CHEVEUX = preload("res://apparence/cheveux.gdshader")
const PORES = preload("res://apparence/pores.png")
const TOILE = preload("res://apparence/toile.png")
const SERGE = preload("res://apparence/serge.png")
const GOUTTES = preload("res://apparence/gouttes.png")
const JERSEY = preload("res://apparence/jersey.png")
## Fin du nom de matière -> trame, répétitions, duvet, rugosité.
const TISSUS := {
    "casualsuit01":[JERSEY,62.0,.40,.92], "casualsuit03":[TOILE,70.0,.22,.86], "casualsuit04":[JERSEY,62.0,.40,.92],
    "casualsuit06":[JERSEY,62.0,.40,.92], "suit":[SERGE,80.0,.30,.82], "tunic":[TOILE,64.0,.14,.70],
    "kaba":[TOILE,16.0,.14,.70], "foulard":[TOILE,12.0,.14,.70], "calotte":[SERGE,14.0,.30,.90], "fedora01":[TOILE,26.0,.30,.9]}
## Pièces invisibles de loin : bouche, cils et barbe complète. Au-delà de la
## distance réglée, une barbe allégée prend le relais.
const DE_PRES: Array[String] = ["_teeth_base","_tongue01","_eyelashes","_barbe"]
const DE_LOIN := "_barbe_loin"
const GROUPE := &"personnages_detailles"
static var valeurs: Dictionary = Reglages.defaults()
## Matière d'origine -> matière détaillée, partagée par tous les personnages.
static var _faites: Dictionary = {}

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

static func habiller(racine: Node) -> void:
    racine.add_to_group(GROUPE)
    _eloigner(racine)
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        for i in maille.mesh.get_surface_count():
            var origine := maille.mesh.surface_get_material(i) as BaseMaterial3D
            maille.set_surface_override_material(i,_pour(origine) if valeurs.actif and origine!=null else null)

static func _eloigner(racine: Node) -> void:
    var limite: float = valeurs.distance_details
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        var nom := String(maille.name)
        if nom.ends_with(DE_LOIN):
            maille.visibility_range_begin = limite
            maille.visibility_range_begin_margin = .5
        elif DE_PRES.any(func(p): return p in nom):
            maille.visibility_range_end = limite
            maille.visibility_range_end_margin = .5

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
    elif nom.ends_with("_yeux"):
        m.shader = OEIL
        var cornee := ShaderMaterial.new()
        cornee.shader = CORNEE
        cornee.set_shader_parameter("couleur",origine.albedo_texture)
        m.next_pass = cornee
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

static func _doser(m: ShaderMaterial) -> void:
    match m.shader:
        PEAU:
            m.set_shader_parameter("grain",valeurs.grain_peau)
            m.set_shader_parameter("brillance",valeurs.brillance_peau)
        OEIL:
            m.set_shader_parameter("eclat",valeurs.eclat_yeux)
            (m.next_pass as ShaderMaterial).set_shader_parameter("eclat",valeurs.eclat_yeux)
        CHEVEUX: m.set_shader_parameter("eclat",valeurs.eclat_cheveux)
        TISSU: m.set_shader_parameter("grain",valeurs.grain_tissu)
