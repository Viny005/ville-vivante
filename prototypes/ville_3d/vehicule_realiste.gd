extends Node3D
## Enveloppe d'un modèle de modeles/vehicules : voitures, 4x4, camion, moto-taxi, vélo.
## Avant : +Z, comme traffic_vehicle.gd. Les niveaux de dégâts 0..1 viennent de
## vehicle_damage.gd ; ce script ne fait que les montrer.
const DOSSIER := "res://modeles/vehicules/%s.glb"
const DOSSIER_MOTOS := "res://modeles/motos/%s.glb"
const VITRE_BRISEE = preload("res://modeles/vehicules/vitre_brisee.png")
const CARACTERES = preload("res://modeles/vehicules/plaque_caracteres.png")
const Personnage = preload("res://personnage_realiste.gd")
const Gabarits = preload("res://gabarits.gd")
const Figure = preload("res://vehicules_loin/figure_vehicule.gd")
const RAYURES = preload("res://rayures.gdshader")
const ALPHABET := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const FOND_PLAQUE := Color8(222,96,44)   ## orange, comme les plaques vues à Douala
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
var figure: MeshInstance3D   ## le véhicule en une seule pièce, vu de loin ; null dans la galerie
var conducteur: Node3D
var niveaux := {&"front":0.0,&"rear":0.0,&"left":0.0,&"right":0.0}
var _mailles: Array[MeshInstance3D] = []
var _roues: Array[Node3D] = []
var _roues_repos: Array[Basis] = []
var _faisceau: SpotLight3D
var _pedalage := 0.0
var _peintures: Array[MeshInstance3D] = []
var _rayures: ShaderMaterial
var _clignotant: StandardMaterial3D
var _warnings := false
var _battement := 0.0
var _fumee: CPUParticles3D
var _triangle: Node3D
var _corde: MeshInstance3D
var _couche := 0.0
var _a_l_arret := false
var _descendu := false   ## conducteur hors du véhicule : ses gestes viennent de l'aléa en cours
var passager: Node3D
var conducteur_nom := ""
var passager_nom := ""
var _place := Vector3.ZERO
var _pieces: Dictionary = {}
var _ouverts: Dictionary = {}   ## portes, capot ou coffre ouverts
var _vitre: StandardMaterial3D
var _stop: StandardMaterial3D
var _phare: StandardMaterial3D
var _angle := 0.0
var _braquage := 0.0
var _nuit := false

static func chemin(modele: String) -> String:
    return (DOSSIER_MOTOS if modele in Gabarits.MOTOS else DOSSIER) % modele

static func disponible(modele: String) -> bool:
    return not modele.is_empty() and ResourceLoader.exists(chemin(modele))

## Dans la rue : place la version d'une seule pièce à côté de ce modèle, déjà installé.
func alleger(modele: String) -> void:
    if not Figure.disponible(modele):
        return
    figure = Figure.new()
    get_parent().add_child(figure)
    figure.installer(modele,self)

func deux_roues() -> bool:
    return Gabarits.deux_roues(genre)

func est_ouvert() -> bool:
    return not _ouverts.is_empty()

func installer(modele: String, peinture: Color, plaque: String) -> bool:
    var scene := load(chemin(modele)) as PackedScene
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
    _clignotant = _copie("clignotant",Color("#ff8a12"))
    if _clignotant!=null:
        _clignotant.emission_energy_multiplier = 0.0
    _preparer_rayures()
    set_process(false)
    regler_feux(false,false)
    return true

## Les rayures sont une seconde passe, posée seulement sur un véhicule abîmé.
func _preparer_rayures() -> void:
    _rayures = ShaderMaterial.new()
    _rayures.shader = RAYURES
    _rayures.set_shader_parameter("demi",Vector2(gabarit.large,gabarit.long))
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        for i in maille.mesh.get_surface_count():
            var matiere := maille.mesh.surface_get_material(i)
            if matiere!=null and matiere.resource_name in ["peinture","peinture_moto"]:
                var ou := maille.transform
                var parent := maille.get_parent()
                while parent!=self and parent is Node3D:
                    ou = parent.transform*ou
                    parent = parent.get_parent()
                maille.set_instance_shader_parameter("decalage",ou.origin)
                _peintures.append(maille)
                break

func _montrer_rayures() -> void:
    var zones := Vector4(niveaux[&"front"],niveaux[&"rear"],niveaux[&"right"],niveaux[&"left"])
    _rayures.set_shader_parameter("zones",zones)
    var abime := maxf(maxf(zones.x,zones.y),maxf(zones.z,zones.w))>.03
    for maille in _peintures:
        maille.material_overlay = _rayures if abime else null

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
    var etait_cassee := vitre_cassee(zone)
    niveaux[zone] = clampf(niveau,0.0,1.0)
    _montrer_rayures()
    for maille in _mailles:
        var i := maille.find_blend_shape_by_name(FORMES[zone])
        if i>=0:
            maille.set_blend_shape_value(i,niveaux[zone])
    for nom: String in VITRES[zone]:
        if _pieces.has(nom):
            (_pieces[nom] as MeshInstance3D).material_override = _vitre if vitre_cassee(zone) else null
            if vitre_cassee(zone) and not etait_cassee and is_inside_tree():
                _projeter_eclats(_pieces[nom])
    if figure!=null:
        figure.degats(niveaux,FORMES,seuil_vitre)

## Petits éclats de verre feuilleté, une seule fois au moment du bris.
func _projeter_eclats(vitre: MeshInstance3D) -> void:
    var eclats := CPUParticles3D.new()
    var forme := PrismMesh.new()
    forme.size = Vector3(.018,.022,.004)
    var verre := StandardMaterial3D.new()
    verre.albedo_color = Color(.72,.86,.84,.75)
    verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    verre.roughness = .05
    verre.metallic_specular = .9
    forme.material = verre
    var boite := vitre.get_aabb()
    eclats.mesh = forme
    eclats.amount = 70
    eclats.lifetime = 1.3
    eclats.one_shot = true
    eclats.explosiveness = .96
    eclats.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    eclats.emission_box_extents = boite.size*.45
    eclats.position = boite.get_center()
    eclats.direction = Vector3.UP
    eclats.spread = 70.0
    eclats.initial_velocity_min = .4
    eclats.initial_velocity_max = 2.0
    eclats.angular_velocity_min = -500.0
    eclats.angular_velocity_max = 500.0
    eclats.angle_max = 360.0
    eclats.finished.connect(eclats.queue_free)
    vitre.add_child(eclats)
    eclats.emitting = true

func vitre_cassee(zone: StringName) -> bool:
    return niveaux[zone]>=seuil_vitre

func rouler(distance: float, braquage: float = 0.0) -> void:
    _angle = fmod(_angle+distance/float(gabarit.rayon),TAU)
    _braquage = braquage
    if genre=="velo":
        _pedalage = fposmod(_pedalage+distance/Gabarits.DEVELOPPEMENT_VELO,1.0)
    if figure==null or not figure.entiere:
        poser_roues()
    if Gabarits.deux_roues(genre):
        if distance>.0005:
            poser_cycliste()
        _poser_pied(distance<.0005)

## Roues et pédalier à leur angle du moment. La figure éloignée suit seule cet angle :
## elle rappelle cette fonction en rendant la main aux pièces.
func poser_roues() -> void:
    if Gabarits.deux_roues(genre):
        for i in _roues.size():
            _roues[i].basis = _roues_repos[i]*Basis(Vector3.RIGHT,_angle)
        if genre=="velo":
            var tour := _pedalage*TAU
            _pieces["pedalier"].rotation.x = tour
            for nom: String in ["pedale_g","pedale_d"]:
                _pieces[nom].rotation.x = -tour
        return
    for i in _roues.size():
        _roues[i].basis = Basis(Vector3.UP,_braquage if i<2 else 0.0)*Basis(Vector3.RIGHT,_angle)

## Un deux-roues arrêté pose un pied par terre et penche un peu de ce côté.
func _poser_pied(arrete: bool) -> void:
    if _descendu or arrete==_a_l_arret or conducteur==null or conducteur.lecteur==null:
        return
    _a_l_arret = arrete
    if arrete:
        conducteur.jouer(&"Arret_velo" if genre=="velo" else &"Arret_moto",.35)
    else:
        conducteur.jouer(gabarit.pose,.3,0.0 if genre=="velo" else 1.0)

## Les jambes du cycliste suivent le pédalier. Sur les derniers centimètres avant
## l'arrêt, rien ne tourne plus que la roue. Rien à faire quand il est figé au loin.
func poser_cycliste() -> void:
    if genre!="velo" or figure!=null and figure.figes:
        return
    if conducteur!=null and conducteur.lecteur!=null and conducteur.lecteur.current_animation==&"Conduite_velo":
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
    if figure!=null:
        figure.feux(_stop.emission_energy_multiplier if _stop!=null else 0.0,_phare.emission_energy_multiplier if _phare!=null else 0.0)

func freiner(freinage: bool) -> void:
    regler_feux(freinage,_nuit)

## Portes, capot et coffre. part : 0 fermé, 1 ouvert.
func ouvrir(nom: String, part: float) -> void:
    if not _pieces.has(nom):
        return
    match nom:
        "hayon": _pieces[nom].rotation.x = -1.6*part
        "capot": _pieces[nom].rotation.x = -.95*part
        "coffre": _pieces[nom].rotation.x = (1.35 if genre in ["tout_terrain","citadine","monospace"] else .95)*part
        _: _pieces[nom].rotation.y = (-1.1 if nom.ends_with("_g") else 1.1)*part
    var avant := est_ouvert()
    if part>0.0:
        _ouverts[nom] = true
    else:
        _ouverts.erase(nom)
    if figure!=null and est_ouvert()!=avant:
        figure.ouvrir(est_ouvert())

## Feux de détresse, capot, triangle et fumée d'un véhicule immobilisé.
func signaler_panne(oui: bool, fume: bool) -> void:
    _warnings = oui
    _battement = 0.0
    set_process(oui)
    if _clignotant!=null and not oui:
        _clignotant.emission_energy_multiplier = 0.0
    if figure!=null:
        figure.detresse(oui)
    ouvrir("capot",1.0 if oui else 0.0)
    if _triangle==null and oui:
        _triangle = _creer_triangle()
    if _triangle!=null:
        _triangle.visible = oui
    if _fumee==null and oui and fume:
        _fumee = _creer_fumee()
    if _fumee!=null:
        _fumee.emitting = oui and fume

func eteindre_fumee() -> void:
    if _fumee!=null:
        _fumee.emitting = false

func _process(delta: float) -> void:
    _battement = fmod(_battement+delta,.72)
    if _clignotant!=null:
        _clignotant.emission_energy_multiplier = 4.0 if _warnings and _battement<.38 else 0.0

func _creer_triangle() -> Node3D:
    var support := Node3D.new()
    var rouge := StandardMaterial3D.new()
    rouge.albedo_color = Color("#d42a1e")
    rouge.emission_enabled = true
    rouge.emission = Color("#d42a1e")
    rouge.emission_energy_multiplier = .35
    for i in 3:
        var barre := MeshInstance3D.new()
        var forme := BoxMesh.new()
        forme.size = Vector3(.46,.05,.012)
        forme.material = rouge
        barre.mesh = forme
        var angle := i*TAU/3.0
        barre.position = Vector3(sin(angle)*.13,.17-cos(angle)*.13,0)
        barre.rotation.z = angle
        support.add_child(barre)
    support.position = Vector3(0,.03,-float(gabarit.long)-3.2)
    add_child(support)
    return support

func _creer_fumee() -> CPUParticles3D:
    var fumee := CPUParticles3D.new()
    var bouffee := QuadMesh.new()
    bouffee.size = Vector2(.55,.55)
    var grise := StandardMaterial3D.new()
    grise.albedo_color = Color(.80,.81,.82,.16)
    grise.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    grise.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
    grise.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    grise.vertex_color_use_as_albedo = true
    var rond := GradientTexture2D.new()
    rond.fill = GradientTexture2D.FILL_RADIAL
    rond.fill_from = Vector2(.5,.5)
    rond.fill_to = Vector2(.5,0.0)
    var fondu := Gradient.new()
    fondu.set_color(0,Color.WHITE)
    fondu.set_color(1,Color(1,1,1,0))
    rond.gradient = fondu
    grise.albedo_texture = rond
    bouffee.material = grise
    fumee.mesh = bouffee
    fumee.amount = 26
    fumee.lifetime = 2.6
    fumee.direction = Vector3.UP
    fumee.spread = 16.0
    fumee.gravity = Vector3(.12,.35,0)
    fumee.initial_velocity_min = .35
    fumee.initial_velocity_max = .8
    fumee.scale_amount_min = .5
    fumee.scale_amount_max = 1.7
    fumee.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    fumee.emission_box_extents = Vector3(.35,.03,.2)
    fumee.position = Vector3(0,.95,float(gabarit.long)*.68)
    add_child(fumee)
    return fumee

## Corde tendue jusqu'à un point du monde, ou null pour la retirer.
func tendre_corde(vers: Variant) -> void:
    if vers==null:
        if _corde!=null:
            _corde.visible = false
        return
    if _corde==null:
        _corde = MeshInstance3D.new()
        var forme := CylinderMesh.new()
        forme.top_radius = .014
        forme.bottom_radius = .014
        forme.height = 1.0
        forme.radial_segments = 6
        var chanvre := StandardMaterial3D.new()
        chanvre.albedo_color = Color("#b8924f")
        chanvre.roughness = .95
        forme.material = chanvre
        _corde.mesh = forme
        add_child(_corde)
    var a := Vector3(0,.42,float(gabarit.long)-.04)
    var ecart := to_local(vers)-a
    _corde.visible = true
    _corde.position = a+ecart*.5
    _corde.basis = Basis(Quaternion(Vector3.UP,ecart.normalized()))*Basis.from_scale(Vector3(1,ecart.length(),1))

## Deux-roues couché : 0 debout, 1 au sol. Le conducteur n'est pas entraîné.
func coucher(part: float) -> void:
    _couche = clampf(part,0.0,1.0)
    racine.rotation.z = 1.36*_couche
    racine.position.y = .10*_couche

## Conducteur descendu : place et geste dans le repère du véhicule.
func descendre(place: Vector3, cap: float, geste: StringName, au_telephone: bool = false) -> void:
    if conducteur==null:
        return
    _descendu = true
    conducteur.position = place
    conducteur.rotation.y = cap
    conducteur.jouer(geste,.12 if geste==&"Chute_arriere" else .35)
    if geste==&"Chute_arriere":
        conducteur.lecteur.clear_queue()   # rester au sol jusqu'à la suite
    conducteur.telephone.visible = au_telephone

func remonter() -> void:
    if conducteur==null:
        return
    conducteur.telephone.visible = false
    conducteur.position = _place
    conducteur.rotation.y = PI
    _descendu = false
    _a_l_arret = false
    _installer_passager(.35)
    conducteur.jouer(gabarit.pose,.2,0.0 if genre=="velo" else 1.0)

## Client descendu en même temps que le conducteur.
func ecarter_passager(place: Vector3, cap: float, geste: StringName) -> void:
    if passager!=null:
        passager.position = place
        passager.rotation.y = cap
        passager.jouer(geste,.35)
        if geste==&"Chute_arriere":
            passager.lecteur.clear_queue()

## Client assis derrière le conducteur d'une moto-taxi.
func prendre_passager(modele: String) -> bool:
    if genre!="moto_taxi" or passager!=null or not Personnage.disponible(modele):
        return false
    passager = Personnage.new()
    passager_nom = modele
    add_child(passager)
    if not passager.installer(modele):
        return false
    _installer_passager(0.0)
    return true

func _installer_passager(fondu: float) -> void:
    if passager!=null:
        ecarter_passager(gabarit.place+Vector3(0,0,-.36),PI,&"Passager_moto")
        if fondu<=0.0:
            passager.lecteur.advance(.4)

func asseoir(modele: String) -> bool:
    if not Personnage.disponible(modele):
        return false
    conducteur = Personnage.new()
    conducteur_nom = modele
    add_child(conducteur)
    if not conducteur.installer(modele):
        return false
    _place = gabarit.place
    conducteur.position = _place
    conducteur.rotation.y = PI
    conducteur.jouer(gabarit.pose,0.0,0.0 if genre=="velo" else 1.0)
    if gabarit.has("plafond"):
        conducteur.lecteur.advance(.1)
        var sommet: float = conducteur.position.y+conducteur.hauteur_tete()
        _place.y -= maxf(0.0,sommet-float(gabarit.plafond))
        conducteur.position = _place
    return true
