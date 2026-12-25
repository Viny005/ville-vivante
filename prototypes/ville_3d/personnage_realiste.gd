extends Node3D
## Enveloppe d'un modèle humain articulé (modeles/personnages/*.glb).
## Avant du modèle : -Z, origine au sol. Ne décide de rien : player.gd garde la
## physique, l'état et les vitesses, ce script choisit seulement ce qu'on voit.
const DOSSIER := "res://modeles/personnages/%s.glb"
const Telephone = preload("res://geste_telephone.gd")
const Regard = preload("res://regard.gd")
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
var _visages: Array[MeshInstance3D] = []
var _clin := 2.0
var _expression: StringName
var _force := 0.0
var _syllabe := 0.0
var _demande: StringName

static func disponible(modele: String) -> bool:
    return not modele.is_empty() and ResourceLoader.exists(DOSSIER % modele)

func installer(modele: String) -> bool:
    var scene := load(DOSSIER % modele) as PackedScene
    if scene==null:
        return false
    var racine := scene.instantiate()
    add_child(racine)
    lecteur = racine.find_children("*","AnimationPlayer",true,false)[0]
    squelette = racine.find_children("*","Skeleton3D",true,false)[0]
    var diffusion := RenderingServer.get_current_rendering_method()=="forward_plus"
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        if maille.find_blend_shape_by_name(&"clignement")>=0:
            _visages.append(maille)
        for i in maille.mesh.get_surface_count():
            var matiere := maille.mesh.surface_get_material(i) as BaseMaterial3D
            if diffusion and matiere!=null and matiere.resource_name.ends_with("_peau"):
                # Lumière qui diffuse sous la peau, propre à Forward+.
                matiere.subsurf_scatter_enabled = true
                matiere.subsurf_scatter_skin_mode = true
                matiere.subsurf_scatter_strength = .05
            if matiere!=null and matiere.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                # Bords des cheveux et cils adoucis avec l'anticrénelage MSAA.
                matiere.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
    bras_telephone = Telephone.new()
    bras_telephone.source = lecteur.get_animation(&"Telephone_main_droite")
    squelette.add_child(bras_telephone)
    regard = Regard.new()
    squelette.add_child(regard)
    _creer_telephone()
    # Décaler les cycles pour que deux passants ne marchent pas au même pas.
    jouer(&"Repos",0.0)
    lecteur.seek(randf()*lecteur.current_animation_length,true)
    _clin = randf_range(.5,5.0)
    return true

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

func jouer(nom: StringName, fondu: float = .25, cadence: float = 1.0) -> void:
    if _demande!=nom:
        _demande = nom
        lecteur.play(nom,fondu)
        if lecteur.get_animation(nom).loop_mode==Animation.LOOP_NONE:
            lecteur.queue(&"Repos")
    lecteur.speed_scale = cadence

## Appelé après chaque déplacement par player.gd.
func suivre(vitesse: float, geste: StringName, blesse: bool, secours: bool, au_telephone: bool) -> void:
    bras_telephone.cible = 1.0 if au_telephone else 0.0
    telephone.visible = au_telephone
    if secours:
        jouer(&"Besoin_de_secours",.4)
        exprimer(&"douleur",.7)
        return
    if vitesse<.08:
        jouer(geste if lecteur.has_animation(geste) else &"Repos",.35)
    elif blesse:
        jouer(&"Marche_blesse",.3,vitesse/VITESSE_BLESSE)
    else:
        var allure := &"Marche_1m05"
        for nom: StringName in ALLURES:
            if absf(ALLURES[nom]-vitesse)<absf(ALLURES[allure]-vitesse):
                allure = nom
        jouer(allure,.25,vitesse/ALLURES[allure])
    if blesse:
        exprimer(&"douleur",.4)
    elif geste==&"Salut":
        exprimer(&"sourire",.8)
    else:
        exprimer(&"",0.0)

## Point du monde à regarder, ou null pour laisser l'animation seule.
func regarder(point: Variant) -> void:
    regard.cible = point

func hauteur_yeux() -> Vector3:
    return squelette.global_transform*squelette.get_bone_global_pose(squelette.find_bone("head")).origin+Vector3(0,.06,0)

func exprimer(nom: StringName, force: float = 1.0) -> void:
    _expression = nom
    _force = clampf(force,0.0,1.0)

func _process(delta: float) -> void:
    if _visages.is_empty() or not is_visible_in_tree():
        return
    _clin -= delta
    if _clin<-DUREE_CLIN:
        _clin = randf_range(2.0,6.0)
    var paupiere := sin(clampf(-_clin/DUREE_CLIN,0.0,1.0)*PI)*AMPLITUDE_CLIN
    var parle := lecteur.current_animation==&"Conversation"
    _syllabe += delta*7.0
    for visage in _visages:
        visage.set_blend_shape_value(visage.find_blend_shape_by_name(&"clignement"),paupiere)
        for nom in EXPRESSIONS:
            var i := visage.find_blend_shape_by_name(nom)
            if i<0:
                continue
            var but := _force if nom==_expression else 0.0
            if parle and nom==&"parle_A":
                but = maxf(0.0,sin(_syllabe))*.6
            elif parle and nom==&"parle_O":
                but = maxf(0.0,sin(_syllabe*.63+1.3))*.45
            visage.set_blend_shape_value(i,move_toward(visage.get_blend_shape_value(i),but,delta*5.0))
