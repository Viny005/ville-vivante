extends Node3D
## Enveloppe d'un modèle humain articulé (modeles/personnages/*.glb).
## Avant du modèle : -Z, origine au sol. Ne décide de rien : player.gd garde la
## physique, l'état et les vitesses, ce script choisit seulement ce qu'on voit.
const DOSSIER := "res://modeles/personnages/%s.glb"
const Telephone = preload("res://geste_telephone.gd")
const Regard = preload("res://regard.gd")
const Matieres = preload("res://apparence/matieres.gd")
const Accessoires = preload("res://apparence/accessoires.gd")
const Gestuelle = preload("res://apparence/gestuelle.gd")
const EXPRESSIONS: Array[StringName] = [&"sourire",&"surprise",&"colere",&"tristesse",&"douleur",&"peur",
    &"parle_A",&"parle_O",&"parle_E",&"parle_M"]
## Vitesse nominale (m/s) de chaque allure. La cadence suit la vitesse réelle,
## donc les pieds ne glissent pas.
const ALLURES := {&"Marche_1m05":1.05,&"Marche_1m40":1.40,&"Trot_3m20":3.2,&"Course_5m60":5.6}
const VITESSE_BLESSE := .55
const DUREE_CLIN := .14
## Au repos les paupières sont déjà un peu baissées : un clin complet demande moins.
const AMPLITUDE_CLIN := .84
var lecteur: AnimationPlayer
var squelette: Skeleton3D
var bras_telephone: SkeletonModifier3D
var telephone: Node3D
var regard: SkeletonModifier3D
var tabouret: Node3D
var bassine: Node3D
var _charge := false
var _avant_rire := randf_range(6.0,16.0)
var _rit := 0.0
const PARLE: Array[StringName] = [&"Conversation",&"Conversation_hanche",&"Negociation",&"Appel_telephone",&"Etal_appeler"]
const VITESSE_CHARGE := 1.05
var _visages: Array[MeshInstance3D] = []
var _clin := 2.0
var _expression: StringName
var _force := 0.0
var _syllabe := 0.0
var _demande: StringName
## Geste montré pour l'activité demandée. Chacun a ses habitudes, son rythme et sa
## propre horloge : deux voisins ne font pas le même mouvement au même moment.
var _choix: Dictionary = {}   ## activité -> {nom, fin}
var _gouts: Dictionary = {}
var _hasard := RandomNumberGenerator.new()
var _vivacite := 1.0
var _bras_pris := false
var balai: Node3D
var eventail: Node3D
## Personne représentée : deux habitants qui partagent un modèle diffèrent par la
## taille, la carnation et les couleurs. 0 : le modèle tel quel.
var graine := 0
## Eau sur la peau : la chaleur, l'effort et la pluie s'ajoutent, puis tout sèche.
const ESSOUFFLE := 2.2   ## allure, en m/s, à partir de laquelle on transpire
var moiteur := 0.0
var _sueur := 0.0
var _pluie := 0.0
var _peaux: Array[MeshInstance3D] = []
## Bout des tresses : il suit la tête avec un peu de retard, comme au bout d'un ressort.
const RAPPEL := 42.0
const FROTTEMENT := 5.5
const ECART_MAX := .05
var _nattes: Array[MeshInstance3D] = []
var _bout := Vector3.INF
var _elan := Vector3.ZERO
var _penche := Vector3.ZERO
var allegee := false   ## une figure d'une seule pièce prend le relais au loin
## Distance à la caméra -> secondes entre deux poses. De loin, le corps bouge par petits pas.
const CADENCES := [[45.0,.125],[20.0,.066]]
var _retard := 0.0
var stature := 1.0
## Uniforme scolaire ou de patrouille : mêmes couleurs pour tous.
const UNIFORMES := ["junior_ecolier","mireille_ecoliere","lyceen_boris","lyceenne_aicha","patrouille_femme","patrouille_homme"]
var _nom := ""
var partenaire: Node3D   ## autre personnage détaillé avec qui celui-ci converse
var _geste := &""   ## geste demandé par le jeu, avant le tour de parole
var _ecoute := 0.0   ## retombe vite dès que la conversation s'arrête
const TOUR := 5.5   ## durée d'un tour de parole, en secondes
var _lit := false   ## téléphone en main : le regard y descend

static func disponible(modele: String) -> bool:
    return not modele.is_empty() and ResourceLoader.exists(DOSSIER % modele)

func installer(modele: String) -> bool:
    var scene := load(DOSSIER % modele) as PackedScene
    if scene==null:
        return false
    var racine := scene.instantiate()
    add_child(racine)
    _nom = modele
    lecteur = racine.find_children("*","AnimationPlayer",true,false)[0]
    squelette = racine.find_children("*","Skeleton3D",true,false)[0]
    var gestes := Gestuelle.bibliotheque(modele,lecteur.get_animation_library(&""))
    lecteur.remove_animation_library(&"")
    lecteur.add_animation_library(&"",gestes)
    _prendre_habitudes(get_instance_id())
    var diffusion := RenderingServer.get_current_rendering_method()=="forward_plus"
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        if maille.find_blend_shape_by_name(&"clignement")>=0:
            _visages.append(maille)
        for i in maille.mesh.get_surface_count():
            var matiere := maille.mesh.surface_get_material(i) as BaseMaterial3D
            if matiere!=null and matiere.resource_name.ends_with("_peau"):
                _peaux.append(maille)
            if matiere!=null and matiere.resource_name.ends_with("_nattes"):
                _nattes.append(maille)
            if diffusion and matiere!=null and matiere.resource_name.ends_with("_peau"):
                # Lumière qui diffuse sous la peau, propre à Forward+.
                matiere.subsurf_scatter_enabled = true
                matiere.subsurf_scatter_skin_mode = true
                matiere.subsurf_scatter_strength = .05
            if matiere!=null and matiere.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                # Bords des cheveux et cils adoucis avec l'anticrénelage MSAA.
                matiere.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
    allegee = Matieres.silhouetter(racine,modele)
    Matieres.habiller(racine)
    bras_telephone = Telephone.new()
    bras_telephone.source = lecteur.get_animation(&"Telephone_main_droite")
    squelette.add_child(bras_telephone)
    regard = Regard.new()
    squelette.add_child(regard)
    _creer_telephone()
    jouer(&"Repos",0.0)
    _clin = randf_range(.5,5.0)
    return true

## Sans matière ni maillage de plus : le coût d'affichage ne change pas.
func varier(nouvelle: int) -> void:
    graine = nouvelle
    if graine>0:
        _prendre_habitudes(graine)
    var part: float = Matieres.valeurs.variete if graine>0 else 0.0
    var alea := RandomNumberGenerator.new()
    alea.seed = hash(graine)
    var taille := 1.0+alea.randf_range(-.045,.045)*part
    var carrure := taille*(1.0+alea.randf_range(-.035,.05)*part)
    scale = Vector3(carrure,taille,carrure)*stature
    var reglages := {&"virage":alea.randf_range(-PI,PI)*part,&"passe":alea.randf_range(.12,.72)*part,&"clarte":1.0+alea.randf_range(-.28,.18)*part,&"carnation":1.0+alea.randf_range(-.24,.20)*part}
    if _nom in UNIFORMES:
        reglages[&"virage"] = 0.0
        reglages[&"passe"] = 0.0
        reglages[&"clarte"] = 1.0
    for maille: MeshInstance3D in squelette.find_children("*","MeshInstance3D",true,false):
        for nom: StringName in reglages:
            maille.set_instance_shader_parameter(nom,reglages[nom])

## Pièces portées par-dessus la tenue ; ne refait rien si la demande n'a pas changé.
var accessoires: Array[String] = []
var _demandees: Array = []
func equiper(pieces: Array) -> void:
    if pieces==_demandees:
        return
    _demandees = pieces.duplicate()
    accessoires = Accessoires.equiper(self,_nom,pieces,graine)

## chaleur et pluie de 0 à 1. Courir fait transpirer en une demi-minute ; la peau
## met environ deux minutes à sécher, trois après une averse.
func transpirer(delta: float, allure: float, chaleur: float, pluie: float) -> void:
    if allure>ESSOUFFLE:
        _sueur = minf(1.0,_sueur+delta/lerpf(45.0,25.0,chaleur))
    else:
        _sueur = maxf(0.0,_sueur-delta/lerpf(90.0,140.0,chaleur))
    _pluie = move_toward(_pluie,pluie,delta/(15.0 if pluie>_pluie else 180.0))
    var voulue := clampf((chaleur*.30+_sueur*.60+_pluie*.80)*Matieres.valeurs.moiteur,0.0,1.0)
    # La matière n'est touchée que si la différence se voit.
    if absf(voulue-moiteur)<.01 and not (voulue==0.0 and moiteur>0.0):
        return
    moiteur = voulue
    for peau in _peaux:
        peau.set_instance_shader_parameter(&"moiteur",moiteur)

## Espace les poses d'une personne lointaine. Vrai quand son visage ne se voit plus.
func _loin(delta: float) -> bool:
    var camera := get_viewport().get_camera_3d()
    var ecart := camera.global_position.distance_to(global_position) if camera!=null else 0.0
    var attente := 0.0
    for cadence: Array in CADENCES:
        if ecart>cadence[0]:
            attente = cadence[1]
            break
    lecteur.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if attente>0.0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
    if attente>0.0:
        _retard += delta
        if _retard>=attente:
            lecteur.advance(_retard)
            _retard = 0.0
    return allegee and ecart>Matieres.valeurs.distance_figure+3.0

func balancer(delta: float) -> void:
    var camera := get_viewport().get_camera_3d()
    var force: float = Matieres.valeurs.balancement if Matieres.valeurs.actif else 0.0
    var loin: bool = camera!=null and camera.global_position.distance_squared_to(global_position)>pow(Matieres.valeurs.distance_details*2.0,2.0)
    var tete := hauteur_yeux()
    if force==0.0 or loin or not _bout.is_finite() or _bout.distance_squared_to(tete)>1.0:
        # Personne lointaine, déplacée d'un coup ou réglage coupé : tresses au repos.
        _bout = tete
        _elan = Vector3.ZERO
    var pas := minf(delta,.06)
    _elan += ((tete-_bout)*RAPPEL-_elan*FROTTEMENT)*pas
    _bout += _elan*pas
    var ecart := (_bout-tete)*.16*force
    ecart.y *= .3
    var penche := squelette.global_basis.inverse()*ecart.limit_length(ECART_MAX)
    penche.z = maxf(penche.z,-.012)   # au freinage, le dos retient les tresses
    # Moins d'un millimètre d'écart ne se voit pas.
    if penche.distance_squared_to(_penche)<1e-6 and not (penche==Vector3.ZERO and _penche!=Vector3.ZERO):
        return
    _penche = penche
    for natte in _nattes:
        natte.set_instance_shader_parameter(&"balancement",_penche)

func _creer_telephone() -> void:
    var main := BoneAttachment3D.new()
    main.bone_name = "hand_r"
    squelette.add_child(main)
    telephone = MeshInstance3D.new()
    var forme := BoxMesh.new()
    forme.size = Vector3(.073,.150,.009)
    var matiere := StandardMaterial3D.new()
    matiere.albedo_color = Color("#15181b")
    matiere.roughness = .2
    forme.material = matiere
    telephone.mesh = forme
    main.add_child(telephone)
    telephone.position = Vector3(0,.122,.028)
    telephone.visible = false

func _prendre_habitudes(numero: int) -> void:
    _gouts = Gestuelle.habitudes(numero)
    _hasard.seed = hash(numero)+get_instance_id()
    _vivacite = 1.0+sin(float(numero)*12.9)*.13
    _choix.clear()

func jouer(nom: StringName, fondu: float = .25, cadence: float = 1.0) -> void:
    var instant := _instant()
    var pris: bool = _charge or bras_telephone.melange>.01
    if pris!=_bras_pris:
        _bras_pris = pris
        _choix.clear()
    var famille := Gestuelle.FAMILLES.has(nom)
    # Reprendre après un tour de parole la posture qu'on avait : on n'en change pas sans cesse.
    var perime: bool = famille and (not _choix.has(nom) or instant>=_choix[nom].fin)
    if _demande!=nom or perime:
        if _demande!=nom and nom==&"Assis" and tabouret==null:
            _creer_tabouret()
        if tabouret!=null:
            tabouret.visible = nom==&"Assis"
        _demande = nom
        var geste := nom
        if famille:
            if perime:
                _choisir(nom,instant)
            geste = _choix[nom].nom
            fondu = maxf(fondu,.45)
        if lecteur.current_animation!=geste:
            lecteur.play(geste,fondu)
            if lecteur.get_animation(geste).loop_mode==Animation.LOOP_NONE:
                lecteur.queue(&"Repos")
            else:
                # Décaler les cycles : deux passants ne marchent pas au même pas.
                lecteur.seek(_hasard.randf()*lecteur.current_animation_length)
        _outiller(geste)
    lecteur.speed_scale = cadence*(_vivacite if famille else 1.0)

func _instant() -> float:
    return float(Engine.get_physics_frames())/Engine.physics_ticks_per_second

func _choisir(famille: StringName, instant: float) -> void:
    var avant: StringName = _choix[famille].nom if _choix.has(famille) else &""
    var nom: StringName = Gestuelle.LIBRE
    if _bras_pris:
        nom = famille if lecteur.has_animation(famille) and famille!=&"Repos" and not _charge else Gestuelle.LIBRE
    else:
        nom = Gestuelle.tirer(famille,_gouts,avant,_hasard)
    if not lecteur.has_animation(nom):
        nom = Gestuelle.LIBRE
    var duree: float = Matieres.valeurs.duree_gestes*_hasard.randf_range(.6,1.4)
    if lecteur.get_animation(nom).loop_mode==Animation.LOOP_NONE:
        duree = lecteur.get_animation(nom).length/_vivacite-.4
    _choix[famille] = {"nom":nom,"fin":instant+duree}

## Appelé après chaque déplacement par player.gd.
func suivre(vitesse: float, geste: StringName, blesse: bool, secours: bool, au_telephone: bool) -> void:
    bras_telephone.cible = 1.0 if au_telephone else 0.0
    telephone.visible = au_telephone
    _lit = au_telephone and not secours
    _geste = geste if vitesse<.08 and not secours else &""
    if secours:
        jouer(&"Besoin_de_secours",.4)
        exprimer(&"douleur",.7)
        return
    if vitesse<.08 and _rit>0.0 and geste==&"Conversation":
        jouer(&"Rire",.3)
    elif vitesse<.08:
        # Chacun son tour : celui qui écoute laisse retomber ses mains.
        if geste in Gestuelle.PALABRES and not a_la_parole():
            geste = &"Repos"
            _ecoute = 1.0
            jouer(geste,.7)
        else:
            jouer(geste if lecteur.has_animation(geste) or Gestuelle.FAMILLES.has(geste) else &"Repos",.35)
    elif blesse:
        jouer(&"Marche_blesse",.3,vitesse/VITESSE_BLESSE)
    elif _charge and vitesse<1.8:
        jouer(&"Marche_charge_tete",.3,vitesse/VITESSE_CHARGE)
    else:
        var allure := &"Marche_1m05"
        for nom: StringName in ALLURES:
            if absf(ALLURES[nom]-vitesse)<absf(ALLURES[allure]-vitesse):
                allure = nom
        jouer(allure,.25,vitesse/(ALLURES[allure]*scale.y))
    if blesse:
        exprimer(&"douleur",.4)
    elif geste==&"Salut" or _demande==&"Rire":
        exprimer(&"sourire",.8)
    else:
        exprimer(&"",0.0)

## Point du monde à regarder, ou null pour laisser l'animation seule.
func regarder(point: Variant) -> void:
    # Une charge sur la tête garde la nuque droite.
    regard.cible = null if _charge else telephone.global_position if _lit else point

## Deux interlocuteurs se répondent sans se coordonner : ils lisent la même
## horloge et leur numéro départage les rôles, quelle que soit la personne
## regardée. Sans interlocuteur en conversation, la personne garde la parole.
func a_la_parole(instant := _instant()) -> bool:
    if _lit or not is_instance_valid(partenaire) or not partenaire._geste in Gestuelle.PALABRES or partenaire._lit:
        return true
    var ici := get_instance_id()
    var la := partenaire.get_instance_id()
    var tour := floori(instant/TOUR+float((ici^la)%97)*.13)
    return posmod(tour,2)==(0 if ici<la else 1)

## Bassine de marchandises portée sur la tête.
func porter(oui: bool) -> void:
    if oui==_charge:
        return
    _charge = oui
    if oui and bassine==null:
        _creer_bassine()
    if bassine!=null:
        bassine.visible = oui

func _matiere(couleur: Color, rugosite: float) -> StandardMaterial3D:
    var matiere := StandardMaterial3D.new()
    matiere.albedo_color = couleur
    matiere.roughness = rugosite
    return matiere

func _ajouter(parent: Node3D, forme: PrimitiveMesh, ou: Vector3, matiere: Material) -> MeshInstance3D:
    forme.material = matiere
    var piece := MeshInstance3D.new()
    piece.mesh = forme
    piece.position = ou
    parent.add_child(piece)
    return piece

func _cylindre(bas: float, haut: float, hauteur: float, fond: bool = true) -> CylinderMesh:
    var forme := CylinderMesh.new()
    forme.bottom_radius = bas
    forme.top_radius = haut
    forme.height = hauteur
    forme.cap_top = fond
    forme.radial_segments = 32
    return forme

func _creer_bassine() -> void:
    var os := squelette.find_bone("head")
    var tete := BoneAttachment3D.new()
    tete.bone_name = "head"
    squelette.add_child(tete)
    bassine = Node3D.new()
    var repos := squelette.get_bone_global_rest(os)
    bassine.transform = repos.affine_inverse()*Transform3D(Basis(),repos.origin+Vector3(0,.255,-.015))
    tete.add_child(bassine)
    var email := _matiere(Color("#dfe4e2"),.22)
    email.cull_mode = BaseMaterial3D.CULL_DISABLED
    _ajouter(bassine,_cylindre(.085,.095,.035),Vector3(0,-.012,0),_matiere(Color("#8c3b2a"),.95))   # torchon roulé
    _ajouter(bassine,_cylindre(.13,.225,.13,false),Vector3(0,.07,0),email)
    var bord := TorusMesh.new()
    bord.inner_radius = .219
    bord.outer_radius = .235
    _ajouter(bassine,bord,Vector3(0,.135,0),_matiere(Color("#24488c"),.25))
    var alea := RandomNumberGenerator.new()
    alea.seed = 7
    for i in 22:
        var fruit := SphereMesh.new()
        fruit.radius = alea.randf_range(.034,.042)
        fruit.height = fruit.radius*2.0
        fruit.radial_segments = 16
        fruit.rings = 8
        var angle := i*2.4
        var rayon := .17*sqrt(i/22.0)
        var teinte := Color("#d9761c").lerp(Color("#6f8f2a"),alea.randf()*.6)
        _ajouter(bassine,fruit,Vector3(cos(angle)*rayon,.165-rayon*.22,sin(angle)*rayon),_matiere(teinte,.55))

## Tabouret en plastique, présent tant que la personne est assise.
func _creer_tabouret() -> void:
    tabouret = Node3D.new()
    tabouret.position = Vector3(0,0,.37)
    add_child(tabouret)
    var plastique := _matiere(Color("#2f62a8"),.42)
    _ajouter(tabouret,_cylindre(.165,.158,.035),Vector3(0,.432,0),plastique)
    _ajouter(tabouret,_cylindre(.150,.150,.05),Vector3(0,.395,0),plastique)
    for i in 4:
        var angle := PI*.25+i*PI*.5
        var pied := _ajouter(tabouret,_cylindre(.017,.024,.42),Vector3(cos(angle)*.142,.205,sin(angle)*.142),plastique)
        pied.basis = Basis(Vector3(sin(angle),0,-cos(angle)),-.07)

## Balai court en nervures de palmier et éventail de carton, dans le poing droit.
## Ils prolongent la main du côté du pouce.
func _outiller(geste: StringName) -> void:
    if geste==&"Balayer" and balai==null:
        balai = _tenir()
        var nervures := _matiere(Color("#a98a52"),.95)
        var brins := MeshInstance3D.new()
        brins.mesh = _nervures()
        var paille := _matiere(Color("#a98a52"),.95)
        paille.cull_mode = BaseMaterial3D.CULL_DISABLED
        brins.material_override = paille
        balai.add_child(brins)
        _ajouter(balai,_cylindre(.022,.020,.05),Vector3(0,.205,0),_matiere(Color("#7a2f2a"),.9))   # lien de tissu
    if geste==&"Eventer" and eventail==null:
        eventail = _tenir()
        _ajouter(eventail,_boite(Vector3(.27,.20,.004)),Vector3(0,.135,0),_matiere(Color("#b08a5c"),.95))
    if balai!=null:
        balai.visible = geste==&"Balayer"
    if eventail!=null:
        eventail.visible = geste==&"Eventer"

## Botte de nervures serrées au poing, qui s'ouvre vers le sol.
static var _botte: ArrayMesh
static func _nervures() -> ArrayMesh:
    if _botte==null:
        var dessin := SurfaceTool.new()
        dessin.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in 70:
            var angle := i*2.4
            var rayon := sqrt((i+.5)/70.0)
            var sens := Vector3(cos(angle),0,sin(angle)*.5)*rayon
            var cote := Vector3(-sin(angle),0,cos(angle))*.0032
            var bout := .57+.05*sin(i*7.3)
            var bas := sens*.020+Vector3(0,-.05,0)
            var lien := sens*.018+Vector3(0,.21,0)
            var pointe := sens*.115+Vector3(0,bout,0)
            for paire: Array in [[bas,lien],[lien,pointe]]:
                for point: Vector3 in [paire[0]-cote,paire[1]-cote,paire[1]+cote,paire[0]-cote,paire[1]+cote,paire[0]+cote]:
                    dessin.set_normal((sens+Vector3(0,.2,0)).normalized())
                    dessin.add_vertex(point)
        _botte = dessin.commit()
    return _botte

func _boite(taille: Vector3) -> BoxMesh:
    var forme := BoxMesh.new()
    forme.size = taille
    return forme

func _tenir() -> Node3D:
    var main := squelette.get_bone_global_rest(squelette.find_bone("hand_r"))
    var index := squelette.get_bone_global_rest(squelette.find_bone("index_01_r")).origin
    var petit := squelette.get_bone_global_rest(squelette.find_bone("pinky_01_r")).origin
    var paume := (index+petit)*.5
    var haut := main.basis.inverse()*(index-petit).normalized()
    var doigts := main.basis.inverse()*(paume-main.origin).normalized()
    var cote := haut.cross(doigts).normalized()
    var outil := Node3D.new()
    outil.transform = Transform3D(Basis(cote.cross(haut),haut,cote).orthonormalized(),main.affine_inverse()*paume+Vector3(0,0,.028))
    var attache := BoneAttachment3D.new()
    attache.bone_name = "hand_r"
    squelette.add_child(attache)
    attache.add_child(outil)
    return outil

## Sommet du crâne au-dessus de l'origine du personnage, dans la pose actuelle.
func hauteur_tete() -> float:
    return squelette.get_bone_global_pose(squelette.find_bone("head")).origin.y+.20

func hauteur_yeux() -> Vector3:
    return squelette.global_transform*squelette.get_bone_global_pose(squelette.find_bone("head")).origin+Vector3(0,.06,0)

func exprimer(nom: StringName, force: float = 1.0) -> void:
    _expression = nom
    _force = clampf(force,0.0,1.0)

func _process(delta: float) -> void:
    if _visages.is_empty() or not is_visible_in_tree():
        return
    Matieres.eclairer(get_world_3d(),_instant())
    if not _nattes.is_empty():
        balancer(delta)
    _clin -= delta
    if _clin<-DUREE_CLIN:
        _clin = randf_range(2.0,6.0)
    var paupiere := sin(clampf(-_clin/DUREE_CLIN,0.0,1.0)*PI)*AMPLITUDE_CLIN
    var parle := StringName(lecteur.current_animation) in PARLE
    _ecoute = maxf(0.0,_ecoute-delta*4.0)
    regard.acquiesce = _ecoute
    # Une phrase, un silence : la bouche ne bouge pas en continu.
    var souffle := smoothstep(-.55,.1,sin(_syllabe*.27)+.35*sin(_syllabe*.11)) if parle else 0.0
    var humeur := _expression
    var intensite := _force
    if humeur==&"" and _ecoute>0.0:
        humeur = &"sourire"
        intensite = .30+.15*sin(_syllabe*.09)
    elif humeur==&"" and parle:
        humeur = &"surprise" if sin(_syllabe*.13)>0.0 else &"sourire"
        intensite = .28*absf(sin(_syllabe*.13))
    _rit -= delta
    _avant_rire -= delta
    if _avant_rire<0.0:
        _avant_rire = randf_range(11.0,24.0)
        _rit = 3.2
    _syllabe += delta*7.0
    if _loin(delta):
        return
    for visage in _visages:
        visage.set_blend_shape_value(visage.find_blend_shape_by_name(&"clignement"),paupiere)
        for nom in EXPRESSIONS:
            var i := visage.find_blend_shape_by_name(nom)
            if i<0:
                continue
            var but := intensite if nom==humeur else 0.0
            if parle and nom==&"parle_A":
                but = maxf(0.0,sin(_syllabe))*.6*souffle
            elif parle and nom==&"parle_O":
                but = maxf(0.0,sin(_syllabe*.63+1.3))*.45*souffle
            visage.set_blend_shape_value(i,move_toward(visage.get_blend_shape_value(i),but,delta*5.0))
