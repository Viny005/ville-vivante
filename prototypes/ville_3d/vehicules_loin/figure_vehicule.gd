extends MeshInstance3D
## Véhicule entier en une seule pièce, à la place des quelque cent pièces du modèle détaillé
## dès que l'œil est à plus de SEUIL mètres. De près, elle ne sert plus qu'à porter l'ombre.
## Créée par vehicule_realiste.gd, placée à côté de lui : elle reste affichée quand il est caché.
const DOSSIER := "res://vehicules_loin/figures/"
const CHEMIN := DOSSIER+"%s.res"
const CHEMIN_MOTOS := "res://modeles/motos/%s.res"
const Gabarits = preload("res://gabarits.gd")
const CARROSSERIE = preload("res://vehicules_loin/carrosserie.gdshader")
const VITRAGE = preload("res://vehicules_loin/vitrage.gdshader")
const OCCUPANT = preload("res://vehicules_loin/occupant.gdshader")
## Ordre des zones de vehicle_damage.gd dans les vecteurs des shaders.
const ZONES: Array[StringName] = [&"front",&"rear",&"right",&"left"]
const SEUIL := 13.0
## Derrière les vitres ou à moto, le conducteur se fige un peu plus loin.
const SEUIL_OCCUPANTS := 22.0
const MARGE := 1.0
var modele: Node3D            ## vehicule_realiste.gd
var entiere := false          ## vrai : la figure remplace les pièces
var figes := false            ## vrai : les occupants figés remplacent les personnages
var occupants: Array[MeshInstance3D] = []
var _corps: ShaderMaterial
var _verre: ShaderMaterial
var _feux := Vector2(-1,-1)

static func chemin(nom: String) -> String:
    return (CHEMIN_MOTOS if nom in Gabarits.MOTOS else CHEMIN) % nom

static func disponible(nom: String) -> bool:
    return ResourceLoader.exists(chemin(nom))

func installer(nom: String, realiste: Node3D) -> void:
    modele = realiste
    name = "figure"
    mesh = load(chemin(nom))
    for s in mesh.get_surface_count():
        var copie: ShaderMaterial = mesh.surface_get_material(s).duplicate()
        set_surface_override_material(s,copie)
        if copie.shader==CARROSSERIE:
            _corps = copie
        else:
            _verre = copie
            _verre.set_shader_parameter("brisee",modele.VITRE_BRISEE)
    _corps.set_shader_parameter("demi",Vector2(modele.gabarit.large,modele.gabarit.long))
    for piece: MeshInstance3D in modele.racine.find_children("*","MeshInstance3D",true,false):
        piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var matiere := piece.get_active_material(0) as StandardMaterial3D
        match matiere.resource_name:
            "peinture","peinture_moto":
                _corps.set_shader_parameter("vernis",matiere.albedo_texture)
                _corps.set_shader_parameter("peinture",matiere.albedo_color)
            "ridelle":
                _corps.set_shader_parameter("bois",matiere.albedo_texture)
            "plaque_avant","plaque_arriere","plaque_moto":
                _corps.set_shader_parameter("plaque",matiere.albedo_texture)
    lod_bias = .6
    _montrer(false)

func _process(_delta: float) -> void:
    actualiser()

## Choisit entre les pièces et la figure selon la distance à l'œil.
func actualiser() -> void:
    var oeil := get_viewport().get_camera_3d()
    var distance := oeil.global_position.distance_to(global_position) if oeil!=null else 0.0
    var detaille: bool = modele.visible
    var remplace: bool = not detaille or (distance>SEUIL-(MARGE if entiere else 0.0) and not modele.est_ouvert())
    if remplace!=entiere:
        _montrer(remplace)
    transform = modele.transform*modele.racine.transform
    if entiere:
        _corps.set_shader_parameter("angle_roues",modele._angle)
        _corps.set_shader_parameter("angle_pedalier",0.0 if figes else modele._pedalage*TAU)
    _figer(not detaille or (distance>SEUIL_OCCUPANTS-(MARGE if figes else 0.0) and _peut_figer()))

## À moto, on ne se fige qu'en roulant : à l'arrêt, un pied se pose. Un cycliste pédale toujours.
func _peut_figer() -> bool:
    return not modele._descendu and modele.genre!="velo" and not modele._a_l_arret

func _montrer(oui: bool) -> void:
    entiere = oui
    if not oui:
        modele.poser_roues()
    modele.racine.visible = not oui
    visible = oui or not modele.est_ouvert()
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## Portes ou capot ouverts : seules les pièces détaillées peuvent en donner l'ombre.
func ouvrir(ouvert: bool) -> void:
    for piece: MeshInstance3D in modele.racine.find_children("*","MeshInstance3D",true,false):
        piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ouvert else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    visible = not ouvert or entiere

func _figer(oui: bool) -> void:
    if oui==figes:
        if oui:
            _suivre()
        return
    figes = oui
    var personnes := [modele.conducteur,modele.passager]
    var noms := [modele.conducteur_nom,modele.passager_nom]
    if oui and occupants.is_empty():
        for i in 2:
            var corps := MeshInstance3D.new()
            get_parent().add_child(corps)
            occupants.append(corps)
            if personnes[i]!=null:
                var pose: StringName = &"Passager_moto" if i==1 else modele.gabarit.pose
                var chemin: String = CHEMIN % (noms[i]+"_"+String(pose).to_lower())
                if ResourceLoader.exists(chemin):
                    corps.mesh = load(chemin)
            if not modele.deux_roues():
                corps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for i in occupants.size():
        occupants[i].visible = oui
        # Sans figure préparée, le personnage reste affiché tant que le modèle l'est.
        if personnes[i]!=null and occupants[i].mesh!=null:
            personnes[i].visible = not oui
    if not oui:
        modele.poser_cycliste()
    _suivre()

func _suivre() -> void:
    var personnes := [modele.conducteur,modele.passager]
    for i in occupants.size():
        if personnes[i]!=null:
            occupants[i].transform = modele.transform*personnes[i].transform

func retirer() -> void:
    for corps in occupants:
        corps.queue_free()
    mesh = null   # sinon le rendu sans écran signale une matière déjà libérée
    queue_free()

func degats(niveaux: Dictionary, formes: Dictionary, seuil_vitre: float) -> void:
    var zones := Vector4.ZERO
    var bris := Vector4.ZERO
    for z in ZONES.size():
        zones[z] = niveaux[ZONES[z]]
        bris[z] = 1.0 if zones[z]>=seuil_vitre else 0.0
        var i := find_blend_shape_by_name(formes[ZONES[z]])
        if i>=0:
            set_blend_shape_value(i,zones[z])
    _corps.set_shader_parameter("zones",zones)
    if _verre!=null:
        _verre.set_shader_parameter("bris",bris)

func feux(stop: float, phare: float) -> void:
    if _feux!=Vector2(stop,phare):
        _feux = Vector2(stop,phare)
        _corps.set_shader_parameter("feux",_feux)

func detresse(oui: bool) -> void:
    _corps.set_shader_parameter("detresse",1.0 if oui else 0.0)
