extends Node3D
## Enveloppe d'un modèle de voiture (modeles/vehicules/taxi.glb, berline.glb).
## Avant : +Z, comme traffic_vehicle.gd. Les niveaux de dégâts 0..1 viennent de
## vehicle_damage.gd ; ce script ne fait que les montrer.
const DOSSIER := "res://modeles/vehicules/%s.glb"
const VITRE_BRISEE = preload("res://modeles/vehicules/vitre_brisee.png")
const CARACTERES = preload("res://modeles/vehicules/plaque_caracteres.png")
const Personnage = preload("res://personnage_realiste.gd")
const ALPHABET := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const FOND_PLAQUE := Color8(236,234,224)
## vehicle_damage.gd appelle « right » le côté x positif, qui est la gauche du
## conducteur : les suffixes _g et _d des pièces suivent le conducteur.
const FORMES := {&"front":&"degat_avant",&"rear":&"degat_arriere",&"left":&"degat_droite",&"right":&"degat_gauche"}
const VITRES := {&"front":["parebrise"],&"rear":["lunette"],
    &"left":["porte_avant_d_vitre","porte_arriere_d_vitre"],&"right":["porte_avant_g_vitre","porte_arriere_g_vitre"]}
const ROUES := ["roue_avant_g","roue_avant_d","roue_arriere_g","roue_arriere_d"]
const RAYON := .312
const SEUIL_PHARE := .72
const PLACE_CONDUCTEUR := Vector3(.35,.265,-.10)
var seuil_vitre := .55
var racine: Node3D
var conducteur: Node3D
var niveaux := {&"front":0.0,&"rear":0.0,&"left":0.0,&"right":0.0}
var _mailles: Array[MeshInstance3D] = []
var _roues: Array[Node3D] = []
var _pieces: Dictionary = {}
var _vitre: StandardMaterial3D
var _stop: StandardMaterial3D
var _phare: StandardMaterial3D
var _angle := 0.0
var _rayon := RAYON
var _place := PLACE_CONDUCTEUR
var _nuit := false
var _freinage := false
var _braquage := 0.0
var _vernis: StandardMaterial3D
var _plaques: Array[StandardMaterial3D] = []
var _inscription: String

static func disponible(modele: String) -> bool:
    return not modele.is_empty() and ResourceLoader.exists(DOSSIER % modele)

func installer(modele: String, peinture: Color, plaque: String) -> bool:
    var scene := load(DOSSIER % modele) as PackedScene
    if scene==null:
        return false
    racine = scene.instantiate()
    if modele in ["car", "car_loin"]:
        _rayon = .355
        _place = Vector3(.46,.61,1.53)
    add_child(racine)
    for noeud: Node in racine.find_children("*","Node3D",true,false):
        _pieces[String(noeud.name)] = noeud
        if noeud is MeshInstance3D and noeud.get_blend_shape_count()>0:
            _mailles.append(noeud)
    if _pieces.has("plaques"):
        _pieces["plaque_avant"] = _pieces["plaques"]
        _pieces["plaque_arriere"] = _pieces["plaques"]
    if piece("conducteur_loin") != null:
        piece("conducteur_loin").hide()
    for nom: String in ROUES:
        _roues.append(_pieces[nom])
    _vitre = StandardMaterial3D.new()
    _vitre.albedo_texture = VITRE_BRISEE
    _vitre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _vitre.roughness = .25
    _vitre.cull_mode = BaseMaterial3D.CULL_DISABLED
    _stop = _copie("feu_rouge",Color("#ff2a1c"))
    _phare = _copie("ampoule",Color("#fff0cf"))
    if modele!="taxi":
        # La texture est un blanc sali : la couleur de carrosserie la teinte.
        _vernis = _copie("peinture",Color.BLACK)
        if _vernis!=null:
            _vernis.emission_enabled = false
    for nom in ["plaque_avant","plaque_arriere"]:
        var matiere := _copie(nom,Color.BLACK)
        if matiere!=null:
            matiere.emission_enabled = false
            _plaques.append(matiere)
    regler_identite(peinture, plaque)
    regler_feux(false,false)
    return true

func regler_identite(peinture: Color, plaque: String) -> void:
    if _vernis != null:
        _vernis.albedo_color = peinture
    if _plaques.is_empty() or (_inscription == plaque and _plaques[0].albedo_texture != null):
        return
    var texture := _texture_plaque(plaque)
    if texture != null:
        _inscription = plaque
        for matiere in _plaques:
            matiere.albedo_texture = texture

## Copie propre à ce véhicule d'une matière partagée du modèle.
func _copie(nom: String, lueur: Color) -> StandardMaterial3D:
    var copie: StandardMaterial3D
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        for i in maille.mesh.get_surface_count():
            var matiere := maille.mesh.surface_get_material(i) as StandardMaterial3D
            if matiere==null or matiere.resource_name!=nom:
                continue
            if copie==null:
                copie = matiere.duplicate()
                copie.emission_enabled = true
                copie.emission = lueur
            maille.set_surface_override_material(i,copie)
    return copie

func _texture_plaque(texte: String) -> ImageTexture:
    var atlas := CARACTERES.get_image()
    if atlas==null:
        return null
    if atlas.is_compressed() and atlas.decompress()!=OK:
        return null
    atlas.convert(Image.FORMAT_RGB8)
    var plaque := Image.create_empty(640,160,false,Image.FORMAT_RGB8)
    plaque.fill(FOND_PLAQUE)
    var propre := texte.to_upper().left(10)
    var x := 320-propre.length()*29
    for lettre in propre:
        var rang := ALPHABET.find(lettre)
        if rang>=0:
            plaque.blit_rect(atlas,Rect2i(rang*64,0,64,112),Vector2i(x,24))
        x += 58
    plaque.generate_mipmaps()
    return ImageTexture.create_from_image(plaque)

func piece(nom: String) -> Node3D:
    return _pieces.get(nom)

func appliquer_degats(zone: StringName, niveau: float) -> void:
    niveaux[zone] = clampf(niveau,0.0,1.0)
    for maille in _mailles:
        var i := maille.find_blend_shape_by_name(FORMES[zone])
        if i>=0:
            maille.set_blend_shape_value(i,niveaux[zone])
    for nom: String in VITRES[zone]:
        (_pieces[nom] as MeshInstance3D).material_override = _vitre if vitre_cassee(zone) else null
    # Un choc ou une réparation peut survenir sans nouvelle commande des feux.
    if zone == &"front" or zone == &"rear":
        regler_feux(_freinage, _nuit)

func vitre_cassee(zone: StringName) -> bool:
    return niveaux[zone]>=seuil_vitre

func rouler(distance: float, braquage: float = 0.0) -> void:
    _braquage = braquage
    _angle = fmod(_angle+distance/_rayon,TAU)
    for i in _roues.size():
        _roues[i].basis = Basis(Vector3.UP,braquage if i<2 else 0.0)*Basis(Vector3.RIGHT,_angle)

func regler_feux(freinage: bool, nuit: bool) -> void:
    _freinage = freinage
    _nuit = nuit
    if _stop!=null:
        var actif: bool = niveaux[&"rear"]<SEUIL_PHARE
        _stop.emission_energy_multiplier = 0.0 if not actif else 2.2 if freinage else .6 if nuit else .03
    if _phare!=null:
        _phare.emission_energy_multiplier = 5.0 if nuit and niveaux[&"front"]<SEUIL_PHARE else 0.0

func freiner(freinage: bool) -> void:
    regler_feux(freinage,_nuit)

func regler_nuit(nuit: bool) -> void:
    regler_feux(_freinage,nuit)

## À la bascule entre deux représentations du même véhicule.
func reprendre_etat(source: Node3D) -> void:
    seuil_vitre = source.seuil_vitre
    for zone in FORMES:
        appliquer_degats(zone, source.niveaux[zone])
    _angle = source._angle
    rouler(0.0, source._braquage)
    regler_feux(source._freinage, source._nuit)

## Portes, capot et coffre. part : 0 fermé, 1 ouvert.
func ouvrir(nom: String, part: float) -> void:
    match nom:
        "capot": _pieces[nom].rotation.x = -.95*part
        "coffre": _pieces[nom].rotation.x = .95*part
        _: _pieces[nom].rotation.y = (-1.1 if nom.ends_with("_g") else 1.1)*part

func asseoir(modele: String) -> bool:
    if not Personnage.disponible(modele):
        return false
    if piece("conducteur_loin") != null:
        conducteur = piece("conducteur_loin")
        conducteur.show()
        return true
    conducteur = Personnage.new()
    add_child(conducteur)
    if not conducteur.installer(modele):
        return false
    conducteur.position = _place
    conducteur.rotation.y = PI
    conducteur.jouer(&"Conduite_voiture",0.0)
    return true
