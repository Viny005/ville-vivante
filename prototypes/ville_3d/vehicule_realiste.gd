extends Node3D
## Enveloppe d'un modèle de modeles/vehicules : voitures, 4x4, camion, moto-taxi, vélo.
## Avant : +Z, comme traffic_vehicle.gd. Les niveaux de dégâts 0..1 viennent de
## vehicle_damage.gd ; ce script ne fait que les montrer.
const DOSSIER := "res://modeles/vehicules/%s.glb"
const VITRE_BRISEE = preload("res://modeles/vehicules/vitre_brisee.png")
const CARACTERES = preload("res://modeles/vehicules/plaque_caracteres.png")
const Personnage = preload("res://personnage_realiste.gd")
const Gabarits = preload("res://gabarits.gd")
const ALPHABET := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const FOND_PLAQUE := Color8(236,234,224)
## vehicle_damage.gd appelle « right » le côté x positif, qui est la gauche du
## conducteur : les suffixes _g et _d des pièces suivent le conducteur.
const FORMES := {&"front":&"degat_avant",&"rear":&"degat_arriere",&"left":&"degat_droite",&"right":&"degat_gauche"}
const VITRES := {&"front":["parebrise"],&"rear":["lunette"],
    &"left":["porte_avant_d_vitre","porte_arriere_d_vitre"],&"right":["porte_avant_g_vitre","porte_arriere_g_vitre"]}
const ROUES := ["roue_avant_g","roue_avant_d","roue_arriere_g","roue_arriere_d"]
const ROUES_DEUX := ["roue_avant","roue_arriere"]
const SEUIL_PHARE := .72
var genre := Gabarits.DEFAUT
var gabarit: Dictionary = Gabarits.de(Gabarits.DEFAUT)
var seuil_vitre := .55
var racine: Node3D
var conducteur: Node3D
var niveaux := {&"front":0.0,&"rear":0.0,&"left":0.0,&"right":0.0}
var _mailles: Array[MeshInstance3D] = []
var _roues: Array[Node3D] = []
var _roues_repos: Array[Basis] = []
var _faisceau: SpotLight3D
var _pedalage := 0.0
var _pieces: Dictionary = {}
var _vitre: StandardMaterial3D
var _stop: StandardMaterial3D
var _phare: StandardMaterial3D
var _angle := 0.0
var _nuit := false

static func disponible(modele: String) -> bool:
    return not modele.is_empty() and ResourceLoader.exists(DOSSIER % modele)

func installer(modele: String, peinture: Color, plaque: String) -> bool:
    var scene := load(DOSSIER % modele) as PackedScene
    if scene==null:
        return false
    genre = Gabarits.genre_du_modele(modele)
    gabarit = Gabarits.de(genre)
    racine = scene.instantiate()
    add_child(racine)
    for noeud: Node in racine.find_children("*","Node3D",true,false):
        _pieces[String(noeud.name)] = noeud
        if noeud is MeshInstance3D and noeud.get_blend_shape_count()>0:
            _mailles.append(noeud)
    for nom: String in (ROUES_DEUX if Gabarits.deux_roues(genre) else ROUES):
        _roues.append(_pieces[nom])
        _roues_repos.append(_pieces[nom].basis)
    _vitre = StandardMaterial3D.new()
    _vitre.albedo_texture = VITRE_BRISEE
    _vitre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _vitre.roughness = .25
    _vitre.cull_mode = BaseMaterial3D.CULL_DISABLED
    _stop = _copie("feu_rouge",Color("#ff2a1c"))
    _phare = _copie("reflecteur" if genre=="moto_taxi" else "ampoule",Color("#fff0cf"))
    if _phare!=null:
        _creer_faisceau()
    if modele!="taxi":
        # La texture est un blanc sali : la couleur de carrosserie la teinte.
        var vernis := _copie("peinture_moto" if genre=="moto_taxi" else "peinture",Color.BLACK)
        if vernis!=null:
            vernis.albedo_color = peinture
            vernis.emission_enabled = false
    var texture := _texture_plaque(plaque)
    if texture!=null:
        for nom in ["plaque_avant","plaque_arriere","plaque_moto"]:
            var matiere := _copie(nom,Color.BLACK)
            if matiere!=null:
                matiere.albedo_texture = texture
                matiere.emission_enabled = false
    regler_feux(false,false)
    return true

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
    var propre := texte.to_upper().strip_edges().left(10)
    var lignes: Array[String] = [propre]
    var taille := Vector2i(640,160)
    if genre=="moto_taxi":
        # Plaque presque carrée, sur deux lignes, coupée au premier espace.
        var coupe := propre.find(" ")
        if coupe<0:
            coupe = ceili(propre.length()*.5)
        lignes = [propre.left(coupe),propre.substr(coupe).strip_edges()]
        taille = Vector2i(maxi(320,58*maxi(lignes[0].length(),lignes[1].length())+30),280)
    var plaque := Image.create_empty(taille.x,taille.y,false,Image.FORMAT_RGB8)
    plaque.fill(FOND_PLAQUE)
    for l in lignes.size():
        var x := taille.x/2-lignes[l].length()*29
        for lettre in lignes[l]:
            var rang := ALPHABET.find(lettre)
            if rang>=0:
                plaque.blit_rect(atlas,Rect2i(rang*64,0,64,112),Vector2i(x,24+l*124))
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
        if _pieces.has(nom):
            (_pieces[nom] as MeshInstance3D).material_override = _vitre if vitre_cassee(zone) else null

func vitre_cassee(zone: StringName) -> bool:
    return niveaux[zone]>=seuil_vitre

func rouler(distance: float, braquage: float = 0.0) -> void:
    _angle = fmod(_angle+distance/float(gabarit.rayon),TAU)
    if Gabarits.deux_roues(genre):
        for i in _roues.size():
            _roues[i].basis = _roues_repos[i]*Basis(Vector3.RIGHT,_angle)
        if genre=="velo":
            _pedaler(distance)
        return
    for i in _roues.size():
        _roues[i].basis = Basis(Vector3.UP,braquage if i<2 else 0.0)*Basis(Vector3.RIGHT,_angle)

## Pédalier, pédales et jambes du cycliste avancent ensemble. Sur les derniers
## centimètres avant l'arrêt, rien ne tourne plus que la roue.
func _pedaler(distance: float) -> void:
    _pedalage = fposmod(_pedalage+distance/Gabarits.DEVELOPPEMENT_VELO,1.0)
    var tour := _pedalage*TAU
    _pieces["pedalier"].rotation.x = tour
    for nom: String in ["pedale_g","pedale_d"]:
        _pieces[nom].rotation.x = -tour
    if conducteur!=null and conducteur.lecteur!=null:
        conducteur.lecteur.seek(_pedalage*conducteur.lecteur.current_animation_length,true)

## Faisceau de nuit, sans ombre portée pour rester léger.
func _creer_faisceau() -> void:
    _faisceau = SpotLight3D.new()
    _faisceau.light_color = Color("#ffe6bd")
    _faisceau.light_energy = 2.4
    _faisceau.spot_range = 17.0
    _faisceau.spot_angle = 30.0
    _faisceau.spot_attenuation = .9
    _faisceau.position = Vector3(0,.78,float(gabarit.long)+.06)
    _faisceau.rotation = Vector3(-.13,PI,0)
    _faisceau.visible = false
    add_child(_faisceau)

func regler_feux(freinage: bool, nuit: bool) -> void:
    _nuit = nuit
    if _stop!=null:
        var actif: bool = niveaux[&"rear"]<SEUIL_PHARE
        _stop.emission_energy_multiplier = 0.0 if not actif else 2.2 if freinage else .6 if nuit else .03
    if _phare!=null:
        var allume: bool = nuit and niveaux[&"front"]<SEUIL_PHARE
        _phare.emission_energy_multiplier = 5.0 if allume else 0.0
        _faisceau.visible = allume

func freiner(freinage: bool) -> void:
    regler_feux(freinage,_nuit)

## Portes, capot et coffre. part : 0 fermé, 1 ouvert.
func ouvrir(nom: String, part: float) -> void:
    if not _pieces.has(nom):
        return
    match nom:
        "hayon": _pieces[nom].rotation.x = -1.6*part
        "capot": _pieces[nom].rotation.x = -.95*part
        "coffre": _pieces[nom].rotation.x = (1.35 if genre=="tout_terrain" else .95)*part
        _: _pieces[nom].rotation.y = (-1.1 if nom.ends_with("_g") else 1.1)*part

func asseoir(modele: String) -> bool:
    if not Personnage.disponible(modele):
        return false
    conducteur = Personnage.new()
    add_child(conducteur)
    if not conducteur.installer(modele):
        return false
    conducteur.position = gabarit.place
    conducteur.rotation.y = PI
    conducteur.jouer(gabarit.pose,0.0,0.0 if genre=="velo" else 1.0)
    return true
