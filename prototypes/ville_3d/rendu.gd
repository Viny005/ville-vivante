extends Node3D
## Couche de rendu réaliste, posée par-dessus la ville sans la modifier.
## city.gd garde ses matériaux et ses instances : ici, on les recouvre
## (material_override) ou on les masque. Retirer ce nœud rend l'ancien aspect.
## La météo reste décidée par weather.gd et l'heure par world.gd.

const QUALITES := ["Basse","Moyenne","Élevée","Ultra"]
## Réglages modifiables dans l'atelier F2. La validation, les valeurs par défaut
## et le formulaire se construisent tous depuis cette table : ajouter une ligne
## suffit. « affichage » convertit la valeur stockée en valeur montrée.
const CHAMPS := {
    "qualite":{"titre":"Qualité graphique (0 basse, 1 moyenne, 2 élevée, 3 ultra)","min":0,"max":3,"pas":1,"defaut":1},
    "echelle":{"titre":"Résolution interne (%)","min":0.5,"max":1.0,"pas":1,"defaut":0.77,"affichage":100.0},
    "images_max":{"titre":"Images par seconde maximales (0 = illimité)","min":0,"max":240,"pas":1,"defaut":0},
    "exposition":{"titre":"Exposition (%)","min":0.5,"max":2.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "contraste":{"titre":"Contraste (%)","min":0.7,"max":1.4,"pas":1,"defaut":1.0,"affichage":100.0},
    "saturation":{"titre":"Saturation des couleurs (%)","min":0.0,"max":1.6,"pas":1,"defaut":1.0,"affichage":100.0},
    "halo":{"titre":"Halo autour des lumières (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.3,"affichage":100.0},
    "brume":{"titre":"Voile de chaleur et de poussière (%)","min":0.0,"max":3.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "nuages":{"titre":"Nuages par temps sec (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.42,"affichage":100.0},
    "salissure":{"titre":"Usure, coulures et salissures (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.6,"affichage":100.0},
    "relief_murs":{"titre":"Relief des façades (%)","min":0.0,"max":1.5,"pas":1,"defaut":0.55,"affichage":100.0},
    "vitres":{"titre":"Fenêtres éclairées la nuit (%)","min":0.0,"max":1.0,"pas":1,"defaut":0.45,"affichage":100.0},
    "lampadaires":{"titre":"Puissance des lampadaires (%)","min":0.0,"max":3.0,"pas":1,"defaut":1.0,"affichage":100.0},
    "feuillage":{"titre":"Densité du feuillage (%)","min":0.2,"max":1.0,"pas":1,"defaut":1.0,"affichage":100.0}
}
const ENTIERS := ["qualite","images_max"]
const OPTIONS := {
    "actif":{"titre":"Rendu réaliste (décocher pour l'ancien aspect)","defaut":true},
    "soleil_reel":{"titre":"Course réelle du soleil à Douala","defaut":true},
    "reflets":{"titre":"Reflets de la rue dans l'eau et les vitres","defaut":true},
    "facades_detaillees":{"titre":"Fenêtres, boutiques, enseignes et feuillages détaillés (toujours simples en qualité basse)","defaut":true},
    "synchro":{"titre":"Synchronisation verticale","defaut":true}
}
const Marche = preload("res://marche/marche.gd")
var marche: Node3D
const LATITUDE := 4.05
const LONGITUDE := 9.70
## 25 décembre. weather.start_day, s'il existe dans la configuration, le remplace.
const JOUR_ANNEE := 359
const DOSSIER := "res://materiaux/"
const CARTES := {"couleur_tex":"_couleur.jpg","normale_tex":"_normale.png","orm_tex":"_orm.jpg"}
## Couleur moyenne linéaire des textures, calculée par materiaux/generer.py.
const MOYENNES := {
    "bitume":Color(.025,.023,.019),"beton":Color(.129,.121,.105),"enduit":Color(.549,.542,.517),
    "metal_peint":Color(.509,.499,.496),"terre":Color(.108,.027,.008),"ecorce":Color(.074,.056,.035)
}

var reglages: Dictionary = defaults()
var world: Node3D
var ciel: ShaderMaterial
var lune := false
var nuit := 0.0
var actif := false
var surfaces: Dictionary = {}
var recouverts: Dictionary = {}
var masques: Array[Node3D] = []
var touffes: Array[MultiMeshInstance3D] = []
var _origine: Dictionary = {}
var _ciel_prototype: Material
var _bitumes: Array[ShaderMaterial] = []

static func defaults() -> Dictionary:
    var valeurs := {}
    for cle in CHAMPS:
        valeurs[cle] = CHAMPS[cle].defaut
    for cle in OPTIONS:
        valeurs[cle] = OPTIONS[cle].defaut
    return valeurs

static func valider(candidat: Variant) -> String:
    if not (candidat is Dictionary):
        return "Section graphique invalide."
    for cle in CHAMPS:
        var valeur: Variant = candidat.get(cle)
        var regle: Dictionary = CHAMPS[cle]
        if not (valeur is int or valeur is float) or not is_finite(float(valeur)) or float(valeur)<float(regle.min)-.0001 or float(valeur)>float(regle.max)+.0001:
            return "Réglage graphique hors limites : %s." % regle.titre
        if cle in ENTIERS and float(valeur)!=floorf(float(valeur)):
            return "Réglage graphique entier attendu : %s." % regle.titre
    for cle in OPTIONS:
        if not (candidat.get(cle) is bool):
            return "Option graphique invalide : %s." % OPTIONS[cle].titre
    return ""

static func normaliser(candidat: Dictionary) -> Dictionary:
    var valeurs := {}
    for cle in CHAMPS:
        valeurs[cle] = int(candidat[cle]) if cle in ENTIERS else float(candidat[cle])
    for cle in OPTIONS:
        valeurs[cle] = candidat[cle]
    return valeurs

static func forward_plus() -> bool:
    return RenderingServer.get_current_rendering_method()=="forward_plus"

## À appeler une fois, après la construction de la ville et de la caméra.
func installer(monde: Node3D) -> void:
    world = monde
    var env: Environment = world.scene_environment
    for propriete in ["ambient_light_source","ambient_light_energy","ambient_light_sky_contribution","ambient_light_color","tonemap_mode","tonemap_exposure","glow_enabled","adjustment_enabled","fog_sky_affect","fog_aerial_perspective"]:
        _origine[propriete] = env.get(propriete)
    _origine["soleil"] = world.sun.rotation
    _origine["soleil_couleur"] = world.sun.light_color
    _ciel_prototype = env.sky.sky_material
    ciel = ShaderMaterial.new()
    ciel.shader = load("res://shaders/ciel.gdshader")
    ciel.set_shader_parameter("bruit_tex",load(DOSSIER+"taches.png"))
    _habiller()
    _planter()
    _regler_flaques()
    marche = Marche.new()
    add_child(marche)
    marche.installer(world)
    regler(reglages)

# --- Matières -----------------------------------------------------------------

func _habiller() -> void:
    for cle in world.city._materials:
        surfaces[world.city._materials[cle]] = str(cle).get_slice(":",1)
    for noeud in world.city.get_children():
        if noeud is MultiMeshInstance3D:
            var source := noeud.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
            if source==null:
                continue # Lots posés par un autre module, déjà habillés.
            if source.albedo_color.to_html(false)=="a2b3b0":
                masques.append(noeud) # Faux reflet peint : les vitres en ont de vrais.
                continue
            var materiau := matiere(source.albedo_color,surfaces.get(source,"solid"))
            if materiau!=null:
                recouverts[noeud] = materiau

## Choisit une matière d'après la couleur et la surface déclarées par city.gd.
static func classer(couleur: Color, surface: String) -> String:
    var hexa := couleur.to_html(false)
    if surface=="foliage":
        return "feuillage"
    if surface=="glass":
        # Les rideaux métalliques gris ont la même forme qu'une vitre.
        return "vitre" if couleur.s>.12 else "metal_peint"
    if surface=="asphalt":
        return "bitume"
    if hexa=="f1e2bb":
        return "lampe"
    if hexa=="e6dfc7":
        return "marquage"
    if hexa=="b4ad99":
        return "terre_battue"
    if hexa in ["807967","8c8375","8e836c","6e6146"]:
        return "sable"
    if hexa=="786c57" or couleur.is_equal_approx(Color("#786c57").darkened(.16)):
        return "ecorce"
    if surface=="concrete" or hexa in ["989185","908e83","8e8d81","9a9485"]:
        return "beton"
    if surface=="plaster":
        return "enduit"
    # Reprises de goudron : gris-bleu très sombres, proches de la chaussée.
    if couleur.v<.262 and couleur.s<.12 and couleur.b>couleur.r and hexa!="353d3c":
        return "bitume"
    # Huisseries claires et teintes vives : menuiserie métallique peinte.
    if couleur.s>.30 or couleur.v<.50 or hexa in ["e1ded1","6c7472","8c8a7b","635f53"]:
        return "metal_peint"
    if absf(couleur.r-couleur.b)<.045 and couleur.v<.72:
        return "metal_peint"
    return "enduit"

func matiere(couleur: Color, surface: String) -> ShaderMaterial:
    var genre := classer(couleur,surface)
    var resultat := ShaderMaterial.new()
    match genre:
        "vitre":
            resultat.shader = load("res://shaders/vitre.gdshader")
            resultat.set_shader_parameter("teinte",couleur)
            resultat.set_shader_parameter("taches_tex",load(DOSSIER+"taches.png"))
            return resultat
        "lampe":
            resultat.shader = load("res://shaders/lampe.gdshader")
            return resultat
        "feuillage":
            # Repli sans affichage : les vraies feuilles sont posées par _planter().
            return null
    var texture: String = {"marquage":"bitume","terre_battue":"terre","sable":"terre"}.get(genre,genre)
    resultat.shader = load("res://shaders/surface.gdshader")
    for role in CARTES:
        resultat.set_shader_parameter(role,load(DOSSIER+texture+CARTES[role]))
    resultat.set_shader_parameter("taches_tex",load(DOSSIER+"taches.png"))
    # Teinte = couleur voulue / couleur moyenne de la texture, en linéaire.
    var voulue := couleur.srgb_to_linear()
    if genre=="bitume":
        # Liant neutre légèrement chaud : le bleu du ciel teinte déjà la chaussée.
        voulue = Color(1.10,1.0,.88)*(voulue.get_luminance()*1.25)
    elif genre=="marquage":
        voulue = Color(.042,.044,.045)
    elif genre=="beton" and surface=="concrete":
        # Dalles de trottoir : ciment vieilli par la poussière, jamais blanc.
        voulue = Color(voulue.r*.60,voulue.g*.57,voulue.b*.52)
    elif genre=="terre_battue":
        voulue = Color(.235,.135,.080)
    elif genre=="sable":
        voulue = Color(.19,.135,.09)
    var moyenne: Color = MOYENNES[texture]
    resultat.set_shader_parameter("teinte",Vector3(voulue.r/moyenne.r,voulue.g/moyenne.g,voulue.b/moyenne.b))
    resultat.set_shader_parameter("fond",Vector3(moyenne.r,moyenne.g,moyenne.b)*1.08)
    var valeurs: Dictionary = {
        "bitume":{"echelle":.5,"contraste":.6,"relief":.7,"chaussee":1.0,"arrondi":0.0,"porosite":.8},
        "marquage":{"echelle":.5,"chaussee":1.0,"arrondi":0.0,"marquage":1.0},
        "beton":{"echelle":.42,"contraste":.65,"chaussee":.7 if surface=="concrete" else 0.0,"arrondi":.02,"porosite":.85},
        "enduit":{"echelle":.36,"peint":1.0,"usure":.55,"facade":1.0 if surface=="plaster" else 0.0,"arrondi":.02,"porosite":.5},
        "metal_peint":{"echelle":.8,"peint":1.0,"usure":.7,"arrondi":.008,"porosite":.2,"metal":0.0},
        "terre_battue":{"echelle":.4,"porosite":.7,"chaussee":.6,"arrondi":0.0},
        "sable":{"echelle":.6,"porosite":.7,"arrondi":0.0},
        "ecorce":{"echelle":.9,"relief":1.6,"arrondi":.09,"porosite":.6}
    }[genre]
    for cle in valeurs:
        resultat.set_shader_parameter(cle,valeurs[cle])
    if valeurs.get("chaussee",0.0)>0.0:
        _bitumes.append(resultat)
    return resultat

# Les flaques de city.gd donnent leur place ; l'eau est dessinée dans la chaussée,
# seule façon d'y voir la rue se refléter.
func _regler_flaques() -> void:
    var lieux := PackedVector4Array()
    for flaque in world.city.puddles:
        lieux.append(Vector4(flaque.position.x,flaque.position.z,.62,1.15))
    for materiau in _bitumes:
        materiau.set_shader_parameter("creux",lieux)
        materiau.set_shader_parameter("nombre_creux",lieux.size())

# --- Végétation ---------------------------------------------------------------

func _planter() -> void:
    # Sans affichage, le moteur ne rend pas les matrices des MultiMesh.
    if DisplayServer.get_name()=="headless":
        return
    var ronds: Array[Transform3D] = []
    var palmes: Array[Transform3D] = []
    for noeud in world.city.get_children():
        if not (noeud is MultiMeshInstance3D) or surfaces.get(noeud.multimesh.mesh.surface_get_material(0),"")!="foliage":
            continue
        for i in noeud.multimesh.instance_count:
            var t: Transform3D = noeud.multimesh.get_instance_transform(i)
            if t.basis.y.length()<t.basis.x.length()*.3:
                palmes.append(t)
            else:
                ronds.append(t)
        masques.append(noeud)
    if not ronds.is_empty():
        _semer(ronds,_maillage_touffe(),0.0)
    if not palmes.is_empty():
        _semer(palmes,_maillage_palme(),1.0)

func _semer(places: Array[Transform3D], maillage: ArrayMesh, palme: float) -> void:
    var materiau := ShaderMaterial.new()
    materiau.shader = load("res://shaders/feuillage.gdshader")
    materiau.set_shader_parameter("couleur_tex",load(DOSSIER+"rameau_couleur.png"))
    materiau.set_shader_parameter("normale_tex",load(DOSSIER+"rameau_normale.png"))
    materiau.set_shader_parameter("palme",palme)
    maillage.surface_set_material(0,materiau)
    # Ordre mélangé : réduire la densité éclaircit partout, pas un seul arbre.
    var rng := RandomNumberGenerator.new()
    rng.seed = 4077
    for i in range(places.size()-1,0,-1):
        var j := rng.randi_range(0,i)
        var echange := places[i]
        places[i] = places[j]
        places[j] = echange
    var lot := MultiMesh.new()
    lot.transform_format = MultiMesh.TRANSFORM_3D
    lot.mesh = maillage
    lot.instance_count = places.size()
    for i in places.size():
        lot.set_instance_transform(i,places[i])
    var noeud := MultiMeshInstance3D.new()
    noeud.name = "Palmes" if palme>0.0 else "Feuillage"
    noeud.multimesh = lot
    add_child(noeud)
    touffes.append(noeud)

## Touffe : rameaux plantés sur une sphère de rayon 0,5, tournés vers l'extérieur.
static func _maillage_touffe() -> ArrayMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = 90417
    var outil := SurfaceTool.new()
    outil.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 16:
        var y := 1.0-2.0*(float(i)+.5)/16.0
        var a := float(i)*2.39996
        var dehors := Vector3(cos(a)*sqrt(1.0-y*y),y,sin(a)*sqrt(1.0-y*y))
        var pousse := (dehors+Vector3(rng.randf_range(-.5,.5),rng.randf_range(-.55,.25),rng.randf_range(-.5,.5))).normalized()
        var cote := pousse.cross(Vector3(rng.randf_range(-1,1),rng.randf_range(-.3,1),rng.randf_range(-1,1)).normalized()).normalized()
        var taille := rng.randf_range(.62,.82)
        var pied := dehors*.16
        var coins := [pied-cote*taille*.5,pied+cote*taille*.5,pied+cote*taille*.5+pousse*taille,pied-cote*taille*.5+pousse*taille]
        var uv := [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
        for k in [0,1,2,0,2,3]:
            var bout: float = 1.0 if k>=2 else 0.0
            # R = souplesse au vent, V = lumière reçue (cœur sombre, dehors clair).
            outil.set_color(Color(.35+.65*bout,.45+.55*bout,0))
            outil.set_uv(uv[k])
            # Normales gonflées : la touffe prend la lumière comme un volume.
            outil.set_normal((dehors*.8+coins[k]*.6+Vector3.UP*.25).normalized())
            outil.set_tangent(Plane(cote,1.0))
            outil.add_vertex(coins[k])
    return outil.commit()

## Palme : nervure arquée et 26 paires de folioles, dans une boîte unité.
static func _maillage_palme() -> ArrayMesh:
    var outil := SurfaceTool.new()
    outil.begin(Mesh.PRIMITIVE_TRIANGLES)
    for etage in 2:
        for i in 26:
            var u := (float(i)+.5)/26.0
            var x := u-.5
            var haut := .9*sin(u*PI)-u*1.1-etage*.5
            var longueur := .62*pow(sin(clampf(u*.92+.08,0,1)*PI),.6)
            for sens in [-1.0,1.0]:
                var pied := Vector3(x,haut,0)
                var pointe := Vector3(x+.09,haut-1.0-etage*.4,sens*longueur)
                var large := Vector3(.016,0,0)
                var points := [pied-large*.6,pied+large*.6,(pied+pointe)*.5+large+Vector3(0,.35,0),pointe,(pied+pointe)*.5-large+Vector3(0,.35,0)]
                var uv := [Vector2(.4,0),Vector2(.6,0),Vector2(1,.5),Vector2(.5,1),Vector2(0,.5)]
                for k in [0,1,2,0,2,4,4,2,3]:
                    outil.set_color(Color(.3+.7*uv[k].y,.7+.3*uv[k].y,0))
                    outil.set_uv(uv[k])
                    outil.set_normal(Vector3(0,.9,sens*.4).normalized())
                    outil.set_tangent(Plane(1,0,0,1))
                    outil.add_vertex(points[k])
    return outil.commit()

# --- Réglages -----------------------------------------------------------------

func regler(valeurs: Dictionary) -> void:
    reglages = valeurs.duplicate(true)
    var bascule: bool = actif!=reglages.actif
    actif = reglages.actif
    if world==null:
        return
    var env: Environment = world.scene_environment
    if bascule:
        for noeud in recouverts:
            noeud.material_override = recouverts[noeud] if actif else null
        for noeud in masques:
            noeud.visible = not actif
        for noeud in touffes:
            noeud.visible = actif
        for flaque in world.city.puddles:
            flaque.layers = 0 if actif else 1
        if not actif:
            for propriete in _origine:
                if not propriete.begins_with("soleil"):
                    env.set(propriete,_origine[propriete])
            world.sun.rotation = _origine.soleil
            world.sun.light_color = _origine.soleil_couleur
            for lampe in world.city.street_lights:
                lampe.light_energy = 1.2
        env.sky.sky_material = ciel if actif and forward_plus() else _ciel_prototype
    for lot in touffes:
        lot.multimesh.visible_instance_count = roundi(lot.multimesh.instance_count*reglages.feuillage)
    if not world.test_mode:
        Engine.max_fps = reglages.images_max
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if reglages.synchro else DisplayServer.VSYNC_DISABLED)
    _qualite(env)

func _qualite(env: Environment) -> void:
    var avance := actif and forward_plus()
    var niveau: int = reglages.qualite
    env.sky.radiance_size = Sky.RADIANCE_SIZE_256
    env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if avance else Sky.PROCESS_MODE_AUTOMATIC
    env.sdfgi_enabled = avance and niveau>=1
    # L'occlusion des sondes noircit les rues étroites : laissée inactive.
    env.sdfgi_use_occlusion = false
    env.sdfgi_energy = 1.7
    env.sdfgi_bounce_feedback = .6
    env.sdfgi_cascades = 6 if niveau>=2 else 4
    env.sdfgi_min_cell_size = .2
    env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
    env.ssao_enabled = avance and niveau>=1
    env.ssao_radius = 1.2
    env.ssil_enabled = avance and niveau>=3
    env.ssr_enabled = avance and niveau>=1 and reglages.reflets
    env.ssr_max_steps = 128 if niveau>=2 else 56
    env.ssr_depth_tolerance = .35
    env.volumetric_fog_enabled = avance and niveau>=1
    env.volumetric_fog_length = 120.0
    env.volumetric_fog_anisotropy = .55
    if actif:
        env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if avance else Environment.AMBIENT_SOURCE_COLOR
        # Sans lumière indirecte ni occlusion, le ciel éclairait aussi les recoins.
        env.ambient_light_sky_contribution = .45 if avance and niveau==0 else 1.0
        env.ambient_light_color = _origine.ambient_light_color.darkened(.8) if avance and niveau==0 else _origine.ambient_light_color
        env.tonemap_mode = Environment.TONE_MAPPER_AGX if avance else Environment.TONE_MAPPER_ACES
        env.tonemap_agx_contrast = 1.25
        env.adjustment_enabled = true
        env.adjustment_contrast = reglages.contraste
        env.adjustment_saturation = 1.10*reglages.saturation
        env.glow_enabled = reglages.halo>0.0
        env.glow_intensity = reglages.halo
        env.fog_sky_affect = 0.0
    var soleil: DirectionalLight3D = world.sun
    soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if actif and niveau>=1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    soleil.directional_shadow_blend_splits = actif and niveau>=1
    soleil.directional_shadow_max_distance = [60.0,110.0,160.0,220.0][niveau] if actif else 90.0
    soleil.shadow_bias = .04 if actif else .1
    soleil.shadow_normal_bias = 1.2 if actif else 2.0
    if world.city.architecture!=null:
        world.city.architecture.regler_rendu(niveau if actif else 3,actif and niveau>=1 and reglages.facades_detaillees,reglages.relief_murs if actif else 1.0)
    if DisplayServer.get_name()!="headless":
        RenderingServer.directional_shadow_atlas_set_size([2048,3072,4096,4096][niveau] if actif else 4096,true)
    var vue := get_viewport()
    if vue==null:
        return
    # Écart toléré, en pixels, avant de simplifier un modèle lointain.
    vue.mesh_lod_threshold = [2.0,1.5,1.0,1.0][niveau] if actif else 1.0
    if avance:
        # FSR 2 agrandit et supprime le crénelage en même temps, mais il coûte
        # cher aux petites cartes : la qualité basse agrandit simplement l'image.
        vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if niveau>=1 else Viewport.SCALING_3D_MODE_BILINEAR
        vue.scaling_3d_scale = reglages.echelle
        # Cheveux, cils et feuilles découpés gardent des bords doux avec MSAA.
        vue.msaa_3d = Viewport.MSAA_2X
    else:
        vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
        vue.scaling_3d_scale = reglages.echelle if actif else 1.0
        vue.msaa_3d = Viewport.MSAA_4X if actif and niveau>=1 else Viewport.MSAA_DISABLED

# --- Heure et météo -----------------------------------------------------------

## Direction vers le soleil (est = +X, nord = -Z), formule de la NOAA.
static func direction_soleil(heure: float, jour_annee: int = JOUR_ANNEE) -> Vector3:
    var g := TAU*(float(jour_annee-1)+(heure-12.0)/24.0)/365.0
    var equation := 229.18*(.000075+.001868*cos(g)-.032077*sin(g)-.014615*cos(2.0*g)-.040849*sin(2.0*g))
    var declinaison := .006918-.399912*cos(g)+.070257*sin(g)-.006758*cos(2.0*g)+.000907*sin(2.0*g)-.002697*cos(3.0*g)+.00148*sin(3.0*g)
    var angle := deg_to_rad((heure*60.0+equation+4.0*LONGITUDE-60.0)/4.0-180.0)
    var lat := deg_to_rad(LATITUDE)
    var haut := sin(lat)*sin(declinaison)+cos(lat)*cos(declinaison)*cos(angle)
    var est := -cos(declinaison)*sin(angle)
    var nord := cos(lat)*sin(declinaison)-sin(lat)*cos(declinaison)*cos(angle)
    return Vector3(est,haut,-nord).normalized()

## Appelé par world.gd après son propre calcul, une fois par minute de jeu.
## Toutes les valeurs sont recalculées depuis l'heure et la météo : aucune dérive.
func actualiser(minute: int) -> void:
    if marche!=null:
        marche.actualiser(minute)
    if world==null or not actif:
        return
    var meteo: Dictionary = world.weather_state
    var env: Environment = world.scene_environment
    var soleil: DirectionalLight3D = world.sun
    var depart: int = world.configuration.data.weather.get("start_day",JOUR_ANNEE)
    var vers := direction_soleil(float(minute%1440)/60.0,posmod(depart-1+int(minute/1440.0),365)+1)
    var pluie: float = meteo.rain
    var couvert := clampf(maxf(maxf(meteo.cloud,pluie*.95),reglages.nuages),0.0,1.0)
    var jour := smoothstep(-.10,.12,vers.y)
    nuit = 1.0-jour
    var dore := smoothstep(.42,.04,vers.y)*smoothstep(-.16,0.0,vers.y)*(1.0-couvert*.7)
    lune = vers.y<-.06
    if lune:
        # Une seule lumière directionnelle : la nuit, elle devient la lune.
        soleil.rotation_degrees = Vector3(-55,40,0)
        soleil.light_color = Color(.62,.72,1.0)
        soleil.light_energy = .035*(1.0-couvert*.6)
    else:
        if reglages.soleil_reel:
            soleil.look_at_from_position(soleil.position,soleil.position-vers,Vector3.UP if absf(vers.y)<.99 else Vector3.RIGHT)
        else:
            soleil.rotation = _origine.soleil
        soleil.light_color = Color(1.0,.95,.87).lerp(Color(1.0,.58,.28),dore)
        soleil.light_energy = 2.7*smoothstep(-.03,.20,vers.y)*lerpf(1.0,.04,smoothstep(.55,.95,couvert))
    soleil.light_angular_distance = lerpf(.53,6.0,smoothstep(.4,.9,couvert))
    ciel.set_shader_parameter("couverture",couvert)
    ciel.set_shader_parameter("nuit",nuit)
    ciel.set_shader_parameter("dore",dore)
    ciel.set_shader_parameter("vent",Vector2(.003,.0015)*(1.0+3.0*float(meteo.wind)))
    env.background_energy_multiplier = lerpf(1.35,1.2,pluie)
    env.tonemap_exposure = reglages.exposition*lerpf(1.2,1.5,nuit)*lerpf(1.0,1.15,pluie)
    # L'air de Douala est humide : voile léger même par temps clair.
    env.fog_light_color = Color(.66,.70,.72).lerp(Color(.92,.62,.40),dore).lerp(Color(.045,.036,.030),nuit)
    var supplement: float = world.configuration.data.weather.fog*pluie
    env.fog_density = (lerpf(.0008,.003,pluie)+supplement*.5)*reglages.brume
    env.fog_aerial_perspective = .35*jour
    env.volumetric_fog_density = (lerpf(.004,lerpf(.013,.008,nuit),pluie)+supplement*.5)*reglages.brume
    for lampe in world.city.street_lights:
        lampe.light_color = Color(1.0,.76,.47)
        lampe.light_energy = 3.6*reglages.lampadaires
        lampe.omni_attenuation = 1.3
        lampe.omni_range = 14.0
        lampe.light_size = .15
    var goutte: StandardMaterial3D = world.rain_visual.multimesh.mesh.material
    goutte.albedo_color = Color(.77,.85,.96,.29).lerp(Color(.20,.19,.18,.22),nuit)
    var courant := Vector3.ZERO
    for i in 3:
        var secteur: String = ["bureaux","commerces","cour"][i]
        courant[i] = 1.0 if world.conditions.active(secteur,"power",minute)==false else 0.0
    var humidite: float = meteo.wetness
    var globaux := {
        "vv_humidite":humidite,"vv_pluie":pluie,"vv_nuit":nuit,"vv_vent":float(meteo.wind),
        "vv_flaques":humidite if world.configuration.data.weather.puddles else 0.0,
        "vv_salissure":reglages.salissure,"vv_vitres":reglages.vitres,"vv_courant":courant
    }
    for nom in globaux:
        RenderingServer.global_shader_parameter_set(nom,globaux[nom])
