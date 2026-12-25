class_name AtmosphereDouala
extends Node3D
## Soleil, ciel, météo et profils de qualité. Autonome : à ajouter dans n'importe
## quelle scène. Aucun WorldEnvironment ni DirectionalLight3D ne doit déjà exister.

enum Qualite { BASSE, MOYENNE, ELEVEE }

const LATITUDE := 4.05
const LONGITUDE := 9.70
const CIEL := preload("res://shaders/ciel.gdshader")

@export_range(0.0, 24.0) var heure := 15.5:
	set(v):
		heure = fposmod(v, 24.0)
		_a_jour = false
@export_range(1, 365) var jour_annee := 359:
	set(v):
		jour_annee = v
		_a_jour = false
@export_range(0.0, 1.0) var couverture := 0.45:
	set(v):
		couverture = v
		_a_jour = false
## Intensité de la pluie. L'humidité et les flaques suivent avec retard.
@export_range(0.0, 1.0) var pluie := 0.0:
	set(v):
		pluie = v
		_a_jour = false
@export var qualite := Qualite.MOYENNE

var humidite := 0.0
var flaques := 0.0
var environnement: Environment
var soleil: DirectionalLight3D
var lune: DirectionalLight3D
var bruit: Texture2D
var _ciel: ShaderMaterial
# Le mode Compatibility rend le ciel nuageux en noir : il reçoit un dégradé simple.
var _ciel_simple: ProceduralSkyMaterial
var _gouttes: GPUParticles3D
var _a_jour := false

func _ready() -> void:
	if bruit == null:
		bruit = creer_bruit()
	_ciel = ShaderMaterial.new()
	_ciel.shader = CIEL
	_ciel.set_shader_parameter("bruit_tex", bruit)
	var ciel := Sky.new()
	if forward_plus():
		ciel.sky_material = _ciel
	else:
		_ciel_simple = ProceduralSkyMaterial.new()
		ciel.sky_material = _ciel_simple
	ciel.radiance_size = Sky.RADIANCE_SIZE_256
	# La radiance se recalcule par étapes : pas d'à-coup quand l'heure avance.
	ciel.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environnement = Environment.new()
	environnement.background_mode = Environment.BG_SKY
	environnement.sky = ciel
	environnement.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environnement.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environnement.tonemap_mode = Environment.TONE_MAPPER_AGX
	environnement.tonemap_agx_contrast = 1.5
	environnement.adjustment_enabled = true
	environnement.adjustment_saturation = 1.12
	environnement.glow_enabled = true
	environnement.glow_intensity = 0.35
	environnement.fog_enabled = true
	environnement.fog_sky_affect = 0.0
	var noeud := WorldEnvironment.new()
	noeud.environment = environnement
	add_child(noeud)
	soleil = _astre(0.53)
	lune = _astre(0.5)
	lune.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	lune.light_color = Color(0.62, 0.72, 1.0)
	_creer_pluie()
	appliquer_qualite(qualite)
	actualiser()

static func creer_bruit() -> NoiseTexture2D:
	var source := FastNoiseLite.new()
	source.seed = 237
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = 0.008
	source.fractal_octaves = 5
	var texture := NoiseTexture2D.new()
	texture.width = 1024
	texture.height = 1024
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = source
	return texture

func _astre(diametre: float) -> DirectionalLight3D:
	var lumiere := DirectionalLight3D.new()
	lumiere.light_angular_distance = diametre
	lumiere.shadow_enabled = true
	lumiere.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	lumiere.directional_shadow_blend_splits = true
	lumiere.shadow_bias = 0.04
	lumiere.shadow_normal_bias = 1.2
	add_child(lumiere)
	return lumiere

func _creer_pluie() -> void:
	var trait_ := QuadMesh.new()
	trait_.size = Vector2(0.006, 0.42)
	var materiau := ShaderMaterial.new()
	materiau.shader = preload("res://shaders/pluie.gdshader")
	trait_.material = materiau
	var chute := ParticleProcessMaterial.new()
	chute.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	chute.emission_box_extents = Vector3(16, 0.5, 16)
	chute.direction = Vector3(0.06, -1, 0.03)
	chute.spread = 1.5
	chute.initial_velocity_min = 13.0
	chute.initial_velocity_max = 16.0
	chute.gravity = Vector3.ZERO
	_gouttes = GPUParticles3D.new()
	_gouttes.amount = 9000
	_gouttes.lifetime = 1.0
	_gouttes.preprocess = 1.0
	_gouttes.process_material = chute
	_gouttes.draw_pass_1 = trait_
	_gouttes.visibility_aabb = AABB(Vector3(-20, -18, -20), Vector3(40, 22, 40))
	_gouttes.emitting = false
	add_child(_gouttes)

## Renvoie la direction vers le soleil (est = +X, nord = -Z).
func direction_soleil() -> Vector3:
	# Même formule (NOAA) que prototypes/ville_3d/ambiance.gd : midi solaire vers 12 h 20.
	var g := TAU * (float(jour_annee - 1) + (heure - 12.0) / 24.0) / 365.0
	var equation := 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2.0 * g) - 0.040849 * sin(2.0 * g))
	var declinaison := 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2.0 * g) + 0.000907 * sin(2.0 * g) - 0.002697 * cos(3.0 * g) + 0.00148 * sin(3.0 * g)
	var angle := deg_to_rad((heure * 60.0 + equation + 4.0 * LONGITUDE - 60.0) / 4.0 - 180.0)
	var lat := deg_to_rad(LATITUDE)
	var haut := sin(lat) * sin(declinaison) + cos(lat) * cos(declinaison) * cos(angle)
	var est := -cos(declinaison) * sin(angle)
	var nord := cos(lat) * sin(declinaison) - sin(lat) * cos(declinaison) * cos(angle)
	return Vector3(est, haut, -nord).normalized()

func forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

func appliquer_qualite(niveau: Qualite) -> void:
	qualite = niveau
	var avance := forward_plus()
	var eleve := niveau == Qualite.ELEVEE
	var moyen := niveau >= Qualite.MOYENNE
	environnement.sdfgi_enabled = avance and moyen
	# L'occlusion des sondes noircit les rues étroites de cet îlot : laissée inactive.
	environnement.sdfgi_use_occlusion = false
	environnement.sdfgi_energy = 1.25
	environnement.sdfgi_cascades = 6 if eleve else 4
	environnement.sdfgi_min_cell_size = 0.2
	environnement.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	environnement.ssao_enabled = avance
	environnement.ssao_radius = 1.2
	environnement.ssil_enabled = avance and eleve
	environnement.ssr_enabled = avance and moyen
	environnement.ssr_max_steps = 128 if eleve else 56
	environnement.ssr_depth_tolerance = 0.35
	environnement.volumetric_fog_enabled = avance and moyen
	environnement.volumetric_fog_length = 120.0
	for lumiere in [soleil, lune]:
		lumiere.directional_shadow_max_distance = 220.0 if eleve else (140.0 if moyen else 70.0)
	var vue := get_viewport()
	if avance:
		# FSR 2 fait à la fois l'agrandissement et l'anticrénelage temporel.
		vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vue.scaling_3d_scale = 1.0 if eleve else (0.67 if moyen else 0.5)
		vue.msaa_3d = Viewport.MSAA_DISABLED
	else:
		vue.msaa_3d = Viewport.MSAA_4X if moyen else Viewport.MSAA_2X

func _process(delta: float) -> void:
	# Une averse mouille en une minute, les flaques sèchent en plusieurs.
	var h := move_toward(humidite, clampf(pluie * 1.6, 0.0, 1.0), delta / (40.0 if pluie > 0.0 else 240.0))
	var f := move_toward(flaques, clampf(pluie, 0.0, 0.9), delta / (90.0 if pluie > 0.0 else 600.0))
	if h != humidite or f != flaques:
		humidite = h
		flaques = f
		_a_jour = false
	if not _a_jour:
		actualiser()
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_gouttes.global_position = camera.global_position + Vector3(0, 9, 0)

## Impose l'état du sol sans attendre (chargement de partie, tests, captures).
func fixer_sol(p_humidite: float, p_flaques: float) -> void:
	humidite = p_humidite
	flaques = p_flaques
	actualiser()

func actualiser() -> void:
	if soleil == null:
		return
	_a_jour = true
	var vers := direction_soleil()
	var jour := smoothstep(-0.10, 0.12, vers.y)
	var nuit := 1.0 - jour
	var ciel_couvert := maxf(couverture, pluie * 0.95)
	var dore := smoothstep(0.42, 0.04, vers.y) * smoothstep(-0.16, 0.0, vers.y) * (1.0 - ciel_couvert * 0.7)
	soleil.look_at_from_position(Vector3.ZERO, -vers, Vector3.UP if absf(vers.y) < 0.99 else Vector3.RIGHT)
	soleil.light_color = Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.58, 0.28), dore)
	soleil.light_energy = 3.4 * smoothstep(-0.02, 0.20, vers.y) * lerpf(1.0, 0.04, smoothstep(0.55, 0.95, ciel_couvert))
	soleil.visible = soleil.light_energy > 0.001
	soleil.light_angular_distance = lerpf(0.53, 6.0, smoothstep(0.4, 0.9, ciel_couvert))
	lune.rotation_degrees = Vector3(-55, 40, 0)
	lune.light_energy = 0.03 * nuit * (1.0 - ciel_couvert * 0.8)
	lune.visible = nuit > 0.9
	_ciel.set_shader_parameter("couverture", ciel_couvert)
	_ciel.set_shader_parameter("nuit", nuit)
	_ciel.set_shader_parameter("dore", dore)
	if _ciel_simple != null:
		var gris := Color(0.62, 0.65, 0.68)
		_ciel_simple.sky_top_color = Color(0.25, 0.42, 0.66).lerp(gris, ciel_couvert).lerp(Color(0.012, 0.016, 0.03), nuit)
		_ciel_simple.sky_horizon_color = Color(0.72, 0.77, 0.80).lerp(Color(0.95, 0.60, 0.36), dore).lerp(gris, ciel_couvert * 0.6).lerp(Color(0.05, 0.04, 0.035), nuit)
		_ciel_simple.ground_horizon_color = _ciel_simple.sky_horizon_color
		_ciel_simple.ground_bottom_color = _ciel_simple.sky_horizon_color.darkened(0.6)
	environnement.background_energy_multiplier = lerpf(1.0, 0.75, pluie)
	environnement.tonemap_exposure = lerpf(1.05, 1.5, nuit) * lerpf(1.0, 1.15, pluie)
	# L'air de Douala est chargé d'humidité : voile léger même par temps clair.
	var voile := Color(0.66, 0.70, 0.72).lerp(Color(0.92, 0.62, 0.40), dore).lerp(Color(0.045, 0.036, 0.030), nuit)
	environnement.fog_light_color = voile
	environnement.fog_density = lerpf(0.0008, 0.004, pluie)
	environnement.fog_aerial_perspective = 0.35 * jour
	environnement.volumetric_fog_density = lerpf(0.004, 0.018, pluie)
	environnement.volumetric_fog_anisotropy = 0.55
	_gouttes.emitting = pluie > 0.02
	_gouttes.amount_ratio = clampf(pluie, 0.05, 1.0)
	RenderingServer.global_shader_parameter_set("vv_humidite", humidite)
	RenderingServer.global_shader_parameter_set("vv_flaques", flaques)
	RenderingServer.global_shader_parameter_set("vv_pluie", pluie)
	RenderingServer.global_shader_parameter_set("vv_nuit", nuit)
