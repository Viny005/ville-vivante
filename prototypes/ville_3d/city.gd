extends Node3D
## Décor original d'un îlot inspiré d'Akwa. Lieux et distances fictifs.
## Construction déterministe, meshes instanciés par matériau, physique séparée.

var _batches: Dictionary = {}
var _materials: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _solids: StaticBody3D
var _built := false
var _lot_count := 0
## Commerce où l'on entre : enseigne d'origine, travée ouverte et taille du local (m).
const COMMERCE := "ALIMENTATION"
const COMMERCE_TRAVEE := 1
const COMMERCE_PROFONDEUR := 6.4
const COMMERCE_HAUTEUR := 2.75
var commerce_place := Transform3D.IDENTITY
## 0 tant qu'aucun local n'est ouvert (ville simple, autre quartier).
var commerce_largeur := 0.0
var street_lights: Array[OmniLight3D] = []
var wet_materials: Dictionary = {}
var puddles: Array[MeshInstance3D] = []
var puddle_material: StandardMaterial3D
var wetness := 0.0
const Architecture = preload("res://architecture/architecture.gd")
const Routes = preload("res://routes/chaussee.gd")
## Renseigné par world.gd depuis la configuration F2, avant build().
var decor: Dictionary = {}
var architecture: Node3D
## Chaussée et trottoirs détaillés. Les anciens volumes restent construits : ils
## reviennent quand le rendu réaliste est coupé dans F2.
var routes: Node3D
var anciennes_routes: Array[Node3D] = []
var _pose_route := false

const ROAD := Color("#3d4244")
const PAVEMENT := Color("#b5ada0")
const CURB := Color("#ccc8b7")
const WHITE_LINE := Color("#e6dfc7")
const GLASS := Color("#546c73")
const DARK := Color("#353d3c")
const FRAME := Color("#e1ded1")
const LEAF := Color("#396447")
const LEAF_LIGHT := Color("#557e46")
const TRUNK := Color("#786c57")
const METAL := Color("#6c7472")

func build() -> void:
	if _built:
		return
	_built = true
	_rng.seed = 92811
	if bool(decor.get("detailed",false)):
		architecture = Architecture.new()
		add_child(architecture)
		architecture.regler(decor)
	_solids = StaticBody3D.new()
	_solids.name = "CollisionsVille"
	add_child(_solids)
	_road()
	_blocks()
	_street_details()
	_background()
	_finish_batches()
	_build_puddles()
	if not "--export-geometry" in OS.get_cmdline_user_args():
		routes = Routes.new()
		add_child(routes)
		routes.construire()
		routes.hide()


func _solid(at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.transform = Transform3D(basis, at)
	_solids.add_child(shape)


func _surface(color: Color, size: Vector3, mesh_kind: String) -> String:
	if color == ROAD:
		return "asphalt"
	if color == PAVEMENT or color == CURB:
		return "concrete"
	if mesh_kind == "round" and color.g > color.r * 1.16 and color.g > color.b * 1.10:
		return "foliage"
	if size.y >= 1.0 and size.x >= 4.0 and size.z >= 4.0:
		return "plaster"
	if size.y >= .8 and size.x <= .09 and size.z >= .5 and color.b >= color.r * .96 and color.g >= color.r:
		return "glass"
	if size.y >= .3 and size.x >= .12 and size.z >= 1.0 and color.r > color.b and color.r > .50:
		return "plaster"
	return "solid"


func _material(color: Color, surface: String) -> StandardMaterial3D:
	var key := color.to_html()+":"+surface
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if surface == "glass":
			material.roughness = .24
			material.metallic = .25
		elif surface != "solid":
			var base := "res://textures/"+surface
			material.albedo_texture = load(base+"_color.png")
			material.normal_enabled = true
			material.normal_texture = load(base+"_normal.png")
			material.normal_scale = .48
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE*.32
		if surface in ["asphalt","concrete"]:
			wet_materials[material] = {"color":color,"roughness":material.roughness,"normal":material.normal_scale,"surface":surface}
		_materials[key] = material
	return _materials[key] as StandardMaterial3D


func _instance(at: Vector3, size: Vector3, color: Color, basis: Basis, mesh_kind: String) -> void:
	var surface := _surface(color,size,mesh_kind)
	var key := mesh_kind + ":" + color.to_html() + ":" + surface + (":route" if _pose_route else "")
	if not _batches.has(key):
		_batches[key] = {"color": color, "kind": mesh_kind, "surface":surface, "route":_pose_route, "transforms": []}
	var scaled_basis := basis.scaled_local(size)
	_batches[key]["transforms"].append(Transform3D(scaled_basis, at))


func _box(at: Vector3, size: Vector3, color: Color, collision := false, basis := Basis.IDENTITY) -> void:
	_instance(at, size, color, basis, "cube")
	if collision:
		_solid(at, size, basis)


func _round(at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	_instance(at, size, color, basis, "round")


func _finish_batches() -> void:
	for key in _batches:
		var batch: Dictionary = _batches[key]
		var mesh: PrimitiveMesh
		if batch["kind"] == "round":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 12
			sphere.rings = 6
			mesh = sphere
		else:
			mesh = BoxMesh.new()
		mesh.material = _material(batch["color"],batch["surface"])
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		var transforms: Array = batch["transforms"]
		multi.instance_count = transforms.size()
		for i in transforms.size():
			multi.set_instance_transform(i, transforms[i])
		var draw := MultiMeshInstance3D.new()
		draw.multimesh = multi
		add_child(draw)
		if batch["route"]:
			anciennes_routes.append(draw)
	if not "--export-geometry" in OS.get_cmdline_user_args():
		_batches.clear()


func _road() -> void:
	# La chaussée correspond à y=0. Les détails du trottoir sont volontairement
	# presque affleurants, sans petite marche bloquant un CharacterBody3D.
	_box(Vector3(0, -0.5, 0), Vector3(70, 1, 180), Color("#b4ad99"), true)
	_pose_route = true
	_box(Vector3(0, 0.012, 0), Vector3(9, 0.023, 174), ROAD)
	for side in [-1, 1]:
		var s := float(side)
		_box(Vector3(s * 6.85, 0.025, 0), Vector3(4.65, 0.05, 174), PAVEMENT)
		_box(Vector3(s * 4.6, 0.035, 0), Vector3(0.20, 0.07, 174), CURB)
		_box(Vector3(s * 8.6, 0.054, 0), Vector3(0.09, 0.014, 174), Color("#908e83"))
		_box(Vector3(s * 4.16, 0.026, 0), Vector3(0.08, 0.012, 166), WHITE_LINE)
		for z in range(-84, 86, 2):
			_box(Vector3(s * 6.86, 0.052, float(z)), Vector3(4.2, 0.006, 0.025), Color("#989185"))
		for z in [-60.0, -23.0, 31.0, 69.0]:
			_grate(s, z)
	for z in range(-80, 84, 7):
		_box(Vector3(0, 0.026, float(z)), Vector3(0.12, 0.012, 3.2), WHITE_LINE)
	# Usure de la chaussée, reprises de goudron, joints et caniveaux.
	var wear := RandomNumberGenerator.new()
	wear.seed = 71363
	for j in 35:
		var xx := wear.randf_range(-4.0,4.0)
		var zz := wear.randf_range(-79.0,79.0)
		_box(Vector3(xx,.025,zz),Vector3(wear.randf_range(.12,.6),.007,wear.randf_range(.3,1.8)),ROAD.darkened(.07 + .04*(j%3)),false,Basis(Vector3.UP,wear.randf_range(-.24,.24)))
	for side in [-1.0,1.0]:
		for z in range(-84,85,4):
			_box(Vector3(side*4.68,.074,z),Vector3(.32,.008,wear.randf_range(.65,1.9)),Color("#807967"))
			_box(Vector3(side*5.45,.055,z+.3),Vector3(.014,.007,wear.randf_range(.5,1.5)),Color("#8c8375"),false,Basis(Vector3.UP,wear.randf_range(-.75,.75)))
			if z%12==0:
				_box(Vector3(side*8.95,.061,z),Vector3(.35,.008,.75),Color("#8e836c"))
	# Passages piétons fictifs de l'îlot.
	for z in [-47.0, 64.0]:
		for i in range(-4, 5):
			_box(Vector3(float(i) * 0.93, 0.03, z), Vector3(0.56, 0.013, 2.4), WHITE_LINE)
	for z in [-85.0, 85.0]:
		_box(Vector3(0, 0.011, z), Vector3(58.0, 0.025, 8.0), ROAD)
	_pose_route = false
	# Limite physique basse du décor expérimental. Les routes seront ouvertes
	# au fur et à mesure de la construction des îlots adjacents.
	_solid(Vector3(0, 2.4, -89.6), Vector3(70, 4.8, 0.8))
	_solid(Vector3(0, 2.4, 89.6), Vector3(70, 4.8, 0.8))
	_solid(Vector3(-34.6, 2.4, 0), Vector3(0.8, 4.8, 180))
	_solid(Vector3(34.6, 2.4, 0), Vector3(0.8, 4.8, 180))


# Petites flaques originales au bord de la chaussée, à peine surélevées ;
# elles ne modifient pas les collisions et ne sont pas un miroir planaire.
func _build_puddles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5634
	puddle_material = StandardMaterial3D.new()
	puddle_material.albedo_color = Color(.17,.22,.25,.48)
	puddle_material.roughness = .12
	puddle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side in [-1.0,1.0]:
		for z in [-72.0,-52.0,-31.0,-11.0,12.0,35.0,60.0,76.0]:
			var outline: Array[Vector3] = []
			for i in 14:
				var angle := TAU*float(i)/14.0
				var radius := rng.randf_range(.60,1.0)
				outline.append(Vector3(cos(angle)*radius*.48,0,sin(angle)*radius*rng.randf_range(.72,1.2)))
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 14:
				for point in [Vector3.ZERO,outline[(i+1)%14],outline[i]]:
					tool.set_normal(Vector3.UP)
					tool.add_vertex(point)
			tool.set_material(puddle_material)
			var instance := MeshInstance3D.new()
			instance.mesh = tool.commit()
			instance.position = Vector3(side*rng.randf_range(3.43,3.8),.035,z+rng.randf_range(-1,1))
			instance.rotation.y = rng.randf_range(-.26,.26)
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			instance.visible = false
			add_child(instance)
			puddles.append(instance)


func set_wetness(value: float, show_puddles: bool = true) -> void:
	wetness = clampf(value,0,1)
	for material in wet_materials:
		var props: Dictionary = wet_materials[material]
		var base: Color = props.color
		material.albedo_color = base.darkened(wetness*(.35 if props.surface=="asphalt" else .23))
		material.roughness = lerpf(props.roughness,.24 if props.surface=="asphalt" else .42,wetness)
		material.normal_scale = lerpf(props.normal,props.normal*.6,wetness)
	puddle_material.albedo_color.a = lerpf(.20,.64,wetness)
	for puddle in puddles:
		puddle.visible = show_puddles and wetness>.40
		puddle.scale = Vector3.ONE*lerpf(.52,1.0,wetness)
	if architecture != null:
		architecture.mouiller(wetness)


func _grate(s: float, z: float) -> void:
	_box(Vector3(s * 4.95, 0.061, z), Vector3(0.42, 0.022, 1.05), DARK)
	for i in 7:
		_box(Vector3(s * 4.95, 0.076, z - 0.42 + i * 0.14), Vector3(0.4, 0.012, 0.047), METAL)


func _blocks() -> void:
	var palette := [
		Color("#c7c3ae"), Color("#b59b84"), Color("#ccb9a0"), Color("#aab5ac"),
		Color("#d0c9b9"), Color("#a5aaab"), Color("#bbb3a4")
	]
	# Centre en z et largeur des lots; les trois lieux de la mission gardent
	# un accès public libre dans la bande x=6 à 7.5.
	var right_z := [-75.0, -56.0, -37.5, -18.0, 1.0, 30.0, 43.0, 60.0, 76.0]
	var right_width := [13.0, 17.0, 14.0, 17.0, 15.0, 10.0, 12.0, 15.0, 12.0]
	for i in right_z.size():
		var floors := 2 + i % 4
		var sign_text: String = ["IMMEUBLE K.","SNACK DU COIN","SERVICES","TÉLÉPHONIE","PAPETERIE","AUDIO PHOTO","ATELIER BÉA","LIBRAIRIE","CAFÉ"][i]
		_building(1.0, right_z[i], right_width[i], floors, palette[i % palette.size()],
			Color("#36594e") if i == 3 else palette[(i + 2) % palette.size()].darkened(0.25), sign_text, i)
	_gate(1.0, 15.5)
	var left_z := [-74.0, -55.0, -30.0, -10.0, 9.0, 30.0, 50.0, 70.0]
	var left_width := [14.0, 17.0, 16.0, 17.0, 15.0, 17.0, 17.0, 14.0]
	for i in left_z.size():
		var sign_text: String = ["PRESSING","BUREAUX","TOUR BLEUE","BOULANGERIE","PIÈCES ET SERVICES","CHEZ LOUISE","OPTICIEN","ALIMENTATION"][i]
		_building(-1.0, left_z[i], left_width[i], 2 + (i + 1) % 4,
			palette[(i + 3) % palette.size()], Color("#876745") if i % 2 == 0 else Color("#4b6067"), sign_text, i + 3)
	# Repère de hauteur pour guider les trajets. Aucun édifice réel reproduit.
	_tower(-1.0, -30.0)


func _building(s: float, z: float, width: float, floors: int, wall: Color, accent: Color,
		sign_text: String, variant: int) -> void:
	var front := 9.55
	var depth := 9.0 + _rng.randf_range(0, 3)
	var height := 3.6 + floors * 2.75
	var centre := s * (front + depth * 0.5)
	if architecture != null:
		_detailed_building(s, z, width, wall, sign_text)
		return
	_box(Vector3(centre, height * 0.5, z), Vector3(depth, height, width), wall, true)
	_box(Vector3(centre, 3.52, z), Vector3(depth + 0.25, 0.24, width + 0.3), accent)
	_box(Vector3(s * (front - 0.09), 1.92, z), Vector3(0.22, 3.2, width - 0.6), wall.darkened(0.1))
	# Soubassement marqué par la pluie, évacuation et ruptures de peinture.
	for lane in 3:
		var offset_z := z-width*.34+lane*width*.34
		var streak_h := .35+.16*((variant+lane)%3)
		_box(Vector3(s*(front-.205),.25+streak_h*.5,offset_z),Vector3(.012,streak_h,.24+.08*lane),wall.darkened(.23))
	var pipe_z := z+width*.43
	_box(Vector3(s*(front-.19),height*.5,pipe_z),Vector3(.10,height,.10),Color("#8c8a7b"))
	for pipe_y in range(2,int(height),3):
		_box(Vector3(s*(front-.25),float(pipe_y),pipe_z),Vector3(.045,.07,.17),Color("#635f53"))
	# Couronnement, lignes de dalle, bandeau bas.
	_box(Vector3(centre, height + 0.1, z), Vector3(depth + 0.4, 0.28, width + 0.4), Color("#e0d9c9"))
	_box(Vector3(s * (front - 0.08), 0.19, z), Vector3(0.22, 0.38, width), wall.darkened(0.22))
	_box(Vector3(s * (front - 0.16), height + 0.52, z), Vector3(0.23, 0.7, width - 0.1), wall.darkened(0.12))
	# Petites couvertures de cages d'escalier et réserves.
	_box(Vector3(centre + s * 1.5, height + 0.7, z + width * 0.24),
		Vector3(3.1, 1.4, 3.4), wall.darkened(0.08))
	_box(Vector3(centre + s * 1.5, height + 1.43, z + width * 0.24),
		Vector3(3.4, 0.16, 3.7), accent)
	var bays: int = maxi(3, int((width - 0.6) / 2.8))
	var pitch := (width - 0.7) / bays
	for floor_index in floors:
		var floor_y := 3.6 + (floor_index + 0.5) * 2.75
		if variant % 3 != 1:
			_box(Vector3(s * (front - 0.13), floor_y - 1.28, z), Vector3(0.3, 0.15, width - 0.08), wall.darkened(0.16))
		for j in bays:
			var zz := z - (bays - 1) * pitch * 0.5 + j * pitch
			_window(s, front, floor_y, zz, minf(1.85, pitch * 0.69), 1.6, variant + j + floor_index)
			if variant % 3 != 0 and j % 3 == floor_index % 3:
				_balcony(s, front, floor_y, zz, minf(2.2, pitch * 0.87))
			elif (j + floor_index + variant) % 5 == 0:
				_air_conditioner(s, front, floor_y - 0.67, zz + 0.9)
	# Vitrines / rideaux des petits commerces.
	for j in bays:
		var zz := z - (bays - 1) * pitch * 0.5 + j * pitch
		var shop_width := pitch * 0.82
		_box(Vector3(s * (front - 0.18), 1.32, zz), Vector3(0.12, 2.48, shop_width), DARK)
		var is_open := (j + variant) % 4 != 2
		if is_open:
			_box(Vector3(s * (front - 0.26), 1.37, zz), Vector3(0.065, 2.24, shop_width - 0.18), GLASS.darkened(0.12))
			_box(Vector3(s * (front - 0.30), 1.37, zz), Vector3(0.06, 2.24, 0.065), FRAME)
			_box(Vector3(s * (front - 0.30), 1.7, zz), Vector3(0.06, 0.055, shop_width - 0.15), FRAME)
			_box(Vector3(s * (front - 0.32), 1.1, zz + 0.11), Vector3(0.06, 0.3, 0.055), Color("#cfb27a"))
			# Reflets simplifiés, un filet clair au-dessus de la vitrine.
			_box(Vector3(s * (front - 0.303), 2.25, zz + 0.26), Vector3(0.012, 0.12, shop_width * 0.66), Color("#a2b3b0"))
		else:
			var shutter := Color("#838c87").lightened(0.05 * (variant % 3))
			_box(Vector3(s * (front - 0.26), 1.35, zz), Vector3(0.06, 2.26, shop_width - 0.14), shutter)
			for slat in 10:
				_box(Vector3(s * (front - 0.30), 0.32 + slat * 0.22, zz), Vector3(0.025, 0.032, shop_width - 0.18), shutter.darkened(0.19))
		_box(Vector3(s * (front - 0.20), 0.075, zz), Vector3(0.44, 0.12, shop_width), CURB)
		var column_z := zz - pitch * 0.5
		_box(Vector3(s * (front - 0.24), 1.7, column_z), Vector3(0.48, 3.4, 0.25), wall.darkened(0.13))
	var sign_width := minf(11.0, width - 0.8)
	_box(Vector3(s * (front - 0.23), 3.14, z), Vector3(0.28, 0.63, sign_width), accent)
	_label(s, Vector3(s * (front - 0.39), 3.15, z), sign_text, 0.006, Color("#f9f4e3"))
	if variant % 2 == 1 or sign_text == "TÉLÉPHONIE":
		_awning(s, front, z, sign_width, accent)


# Modèles du kit de Douala, ajustés à chaque lot. Mêmes emprises et collisions.
func _detailed_building(s: float, z: float, width: float, wall: Color, sign_text: String) -> void:
	var narrow := ["immeuble_a_3t_r2", "immeuble_e_3t_r1"]
	var medium := ["immeuble_b_4t_r3", "immeuble_c_4t_r4_carrele", "immeuble_f_4t_chantier"]
	var wide := ["immeuble_g_5t_r3", "commerce_galerie_ancien", "immeuble_d_5t_r5"]
	var family: Array = narrow if width < 12.0 else medium if width < 15.5 else wide
	var paints := [Color("#d8b878"), Color("#a9bdb4"), Color("#c98a62"), Color("#dcd2bb"),
		Color("#8fa9b3"), Color("#c7b48f"), Color("#b9705a"), Color("#a8b08c")]
	var rank: int = decor.get("default_signs", []).find(sign_text)
	var pick: int = _lot_count
	_lot_count += 1
	var zone := "bureaux" if z < -28.0 else "cour" if z > 27.0 else "commerces"
	var ouvert := sign_text == COMMERCE
	var immeuble: Node3D = architecture.lot(family[pick % family.size()], s, 9.55, z, width, paints[(pick * 3) % paints.size()] if pick % 4 != 3 else wall, zone, rank, COMMERCE_TRAVEE if ouvert else -1)
	if ouvert and immeuble != null:
		_ouvrir_commerce(immeuble, s, z, width, width / Architecture.LARGEURS[family[pick % family.size()]])
		return
	_solid(Vector3(s * 14.6, 8.0, z), Vector3(10.1, 16.0, width))


# Rez-de-chaussée où l'on entre : la travée est vidée et la collision de
# l'immeuble laisse la place du local, que interieurs/commerce.gd aménage.
func _ouvrir_commerce(immeuble: Node3D, s: float, z: float, width: float, facteur: float) -> void:
	var milieu := (COMMERCE_TRAVEE + 0.5) * 3.4
	commerce_largeur = 3.06 * facteur
	commerce_place = Transform3D(Basis(Vector3.UP, -s * PI * 0.5), immeuble.transform * Vector3(milieu, 0, 0))
	architecture.percer(immeuble, AABB(Vector3(milieu - 1.54, -0.01, -2.3), Vector3(3.08, 2.77, 2.2)), ["rideau"])
	var centre := commerce_place.origin.z
	var profond := COMMERCE_PROFONDEUR
	var gauche := centre - commerce_largeur * 0.5 - (z - width * 0.5)
	var droite := z + width * 0.5 - (centre + commerce_largeur * 0.5)
	_solid(Vector3(s * 14.6, 8.0 + COMMERCE_HAUTEUR * 0.5, z), Vector3(10.1, 16.0 - COMMERCE_HAUTEUR, width))
	_solid(Vector3(s * 14.6, COMMERCE_HAUTEUR * 0.5, z - width * 0.5 + gauche * 0.5), Vector3(10.1, COMMERCE_HAUTEUR, gauche))
	_solid(Vector3(s * 14.6, COMMERCE_HAUTEUR * 0.5, z + width * 0.5 - droite * 0.5), Vector3(10.1, COMMERCE_HAUTEUR, droite))
	_solid(Vector3(s * (9.55 + (profond + 10.1) * 0.5), COMMERCE_HAUTEUR * 0.5, centre), Vector3(10.1 - profond, COMMERCE_HAUTEUR, commerce_largeur))


func _window(s: float, front: float, y: float, z: float, width: float, height: float, variant: int) -> void:
	_box(Vector3(s * (front - 0.035), y, z), Vector3(0.12, height + 0.16, width + 0.16), FRAME.darkened(0.11))
	var pane := GLASS.lerp(Color("#82989e"), float(variant % 5) * 0.13)
	_box(Vector3(s * (front - 0.11), y, z), Vector3(0.045, height, width), pane)
	_box(Vector3(s * (front - 0.14), y, z), Vector3(0.04, height, 0.075), FRAME)
	if variant % 4 == 0:
		_box(Vector3(s * (front - 0.15), y, z + width * 0.25), Vector3(0.03, height - 0.12, width * 0.42), Color("#bcc2b4"))
	_box(Vector3(s * (front - 0.15), y - height * 0.5, z), Vector3(0.27, 0.09, width + 0.22), FRAME)


func _balcony(s: float, front: float, y: float, z: float, width: float) -> void:
	_box(Vector3(s * (front - 0.56), y - 1.02, z), Vector3(1.18, 0.16, width), FRAME.darkened(0.09))
	# Garde-corps à barreaux et main courante.
	for i in 7:
		_box(Vector3(s * (front - 1.04), y - 0.48, z - width * 0.44 + i * width * 0.147), Vector3(0.05, 0.92, 0.05), DARK)
	_box(Vector3(s * (front - 1.04), y - 0.02, z), Vector3(0.07, 0.08, width - 0.05), DARK)
	for dz in [-width * 0.47, width * 0.47]:
		_box(Vector3(s * (front - 0.55), y - 0.04, z + dz), Vector3(0.95, 0.08, 0.06), DARK)


func _air_conditioner(s: float, front: float, y: float, z: float) -> void:
	_box(Vector3(s * (front - 0.17), y, z), Vector3(0.39, 0.4, 0.62), FRAME)
	for i in 4:
		_box(Vector3(s * (front - 0.38), y - 0.12 + i * 0.08, z), Vector3(0.03, 0.026, 0.46), DARK)


func _awning(s: float, front: float, z: float, width: float, accent: Color) -> void:
	# Toile en pente sur la façade; aucun poteau sur la bande piétonne.
	var awning_basis := Basis(Vector3(0.0, 0.0, 1.0), s * 0.13)
	_box(Vector3(s * (front - 0.85), 2.66, z), Vector3(1.48, 0.12, width + 0.06), accent, false, awning_basis)
	_box(Vector3(s * (front - 1.58), 2.46, z), Vector3(0.1, 0.28, width + 0.10), accent.darkened(0.10))


func _label(s: float, at: Vector3, words: String, pixel: float, color: Color) -> void:
	var label := Label3D.new()
	label.position = at
	label.rotation.y = -s * PI * 0.5
	label.text = words
	label.font_size = 52
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.no_depth_test = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)


func _gate(s: float, z: float) -> void:
	var front := 9.8
	var end_y := 2.5
	_box(Vector3(s * (front + 0.4), 1.16, z - 7.1), Vector3(0.7, 2.32, 4.9), Color("#8f8772"), true)
	_box(Vector3(s * (front + 0.4), 1.16, z + 6.8), Vector3(0.7, 2.32, 3.7), Color("#8f8772"), true)
	for zz in [z - 4.3, z + 4.3]:
		_box(Vector3(s * front, end_y * 0.5, zz), Vector3(0.8, end_y, 0.8), Color("#857d69"), true)
		_box(Vector3(s * front, end_y + 0.06, zz), Vector3(1.0, 0.12, 1.0), Color("#78705d"))
	var iron := Color("#35443d")
	_box(Vector3(s * front, 1.12, z), Vector3(0.18, 2.1, 7.8), iron.darkened(0.10), true)
	for i in 17:
		_box(Vector3(s * (front - 0.11), 1.35, z - 3.8 + i * 0.475), Vector3(0.075, 2.33, 0.09), iron)
	_box(Vector3(s * (front - 0.13), 1.58, z), Vector3(0.11, 0.1, 7.8), iron)
	_box(Vector3(s * (front - 0.13), 0.42, z), Vector3(0.11, 0.1, 7.8), iron)
	_box(Vector3(s * 16.0, 1.7, z), Vector3(0.5, 3.4, 11.0), Color("#d0c2ae"), true)
	_palm(s * 13.4, z + 3.5, 1.06)


func _tower(s: float, z: float) -> void:
	# Silhouette de bureaux vitrés située derrière le front de rue.
	var x := s * 26.0
	var depth := 13.0
	var width := 13.5
	var height := 25.0
	var blue := Color("#5d8799")
	if architecture != null:
		architecture.lot("tour_bureaux_vitree", s, 19.5, z, width, Color.WHITE, "bureaux", -1)
		_solid(Vector3(x, height * 0.5, z), Vector3(depth, height, width))
		return
	_box(Vector3(x, height * 0.5, z), Vector3(depth, height, width), blue, true)
	_box(Vector3(x, height + 0.23, z), Vector3(depth + 0.45, 0.46, width + 0.45), Color("#7d8f91"))
	_box(Vector3(x, height + 1.4, z), Vector3(6.5, 2.8, 6.0), Color("#adb6b1"))
	for i in 9:
		var y := 2.2 + i * 2.47
		_box(Vector3(s * (absf(x) - depth * 0.5 - 0.025), y, z), Vector3(0.07, 0.12, width), Color("#536366"))
		for j in 7:
			var zz := z - 5.85 + j * 1.95
			_box(Vector3(s * (absf(x) - depth * 0.5 - 0.03), y + 1.05, zz),
				Vector3(0.06, 1.98, 1.83), blue.lightened(0.055 * ((i * 3 + j) % 4)))
	for j in 8:
		_box(Vector3(s * (absf(x) - depth * 0.5 - 0.08), 12.6, z - 6.65 + j * 1.9),
			Vector3(0.12, 24.7, 0.15), Color("#65767b"))


func _street_details() -> void:
	for side in [-1, 1]:
		var s := float(side)
		for z in [-75.0, -53.0, -25.0, 3.5, 29.0, 56.0, 78.0]:
			_lamp(s, z)
		# Mobilier au bord extérieur. La bande centrale du trottoir reste libre.
		for z in [-69.0, -39.0, -2.0, 26.0, 68.0]:
			_tree(s * 8.5, z, _rng.randf_range(0.88, 1.15))
		for z in [-59.5, 36.0]:
			_bin(s * 8.6, z)
		for z in [-62.0, 53.0]:
			_bench(s, z)
		for z in [-33.0, 48.0]:
			_utility_pole(s, z)
	_palm(13.0, -27.0, 1.2)
	_palm(-12.0, 61.5, 1.08)


func _lamp(s: float, z: float) -> void:
	var x := s * 4.97
	_box(Vector3(x, 0.17, z), Vector3(0.48, 0.34, 0.48), CURB, true)
	_box(Vector3(x, 3.25, z), Vector3(0.16, 6.5, 0.16), METAL, true)
	_box(Vector3(x - s * 0.66, 6.43, z), Vector3(1.45, 0.12, 0.12), METAL)
	_box(Vector3(x - s * 1.38, 6.40, z), Vector3(0.48, 0.16, 0.24), DARK)
	_box(Vector3(x - s * 1.38, 6.28, z), Vector3(0.36, 0.08, 0.19), Color("#f1e2bb"))
	var light := OmniLight3D.new()
	light.position = Vector3(x-s*1.38,5.98,z)
	light.light_color = Color("#ffe4b4")
	light.light_energy = 1.2
	light.omni_range = 11.0
	light.shadow_enabled = false
	light.visible = false
	add_child(light)
	street_lights.append(light)


## Réglages F2 et qualité graphique, relus à chaque minute de jeu.
func regler_routes(etats: Array) -> void:
	if routes == null:
		return
	var rendu: Node = get_parent().get("rendu")
	var realiste: bool = rendu != null and rendu.actif
	routes.visible = realiste
	for ancienne in anciennes_routes:
		ancienne.visible = not realiste
	if realiste:
		routes.regler(etats, int(rendu.reglages.qualite) >= 1)


func update_street_lighting(night: bool, conditions, minute: int) -> void:
	regler_routes(conditions.chaussees)
	for light in street_lights:
		var local: Dictionary = conditions.conditions(conditions.sector(light.position),minute)
		light.visible = night and bool(local.get("power",false))
	if architecture != null:
		architecture.eclairer(night,conditions,minute)


func lit_at(position_world: Vector3) -> bool:
	for light in street_lights:
		if light.visible and Vector2(light.global_position.x-position_world.x,light.global_position.z-position_world.z).length()<8.0:
			return true
	return false



func _utility_pole(s: float, z: float) -> void:
	var x := s * 5.05
	_box(Vector3(x, 4.17, z), Vector3(0.24, 8.34, 0.24), Color("#8e8d81"), true)
	for i in 3:
		_box(Vector3(x, 7.12 + 0.35 * i, z), Vector3(0.85, 0.055, 0.14), DARK)
	# Câbles reliant les deux poteaux. Profil légèrement creux par segments.
	if z < 0:
		for i in 2:
			var xx := x - 0.34 + i * 0.68
			for segment in 9:
				var a := segment / 9.0
				var b := (segment + 1) / 9.0
				var p := Vector3(xx, 7.16 - sin(a * PI) * 0.57, z + a * 81.0)
				var q := Vector3(xx, 7.16 - sin(b * PI) * 0.57, z + b * 81.0)
				var tilt := atan2(q.y - p.y, q.z - p.z)
				_box((p + q) * 0.5, Vector3(0.035, 0.035, p.distance_to(q)), DARK,
					false, Basis(Vector3.RIGHT, -tilt))


func _tree(x: float, z: float, height_factor: float) -> void:
	if architecture != null:
		_box(Vector3(x, 0.13, z), Vector3(1.15, 0.26, 1.15), Color("#9a9485"), true)
		_solid(Vector3(x, 1.6, z), Vector3(0.32, 3.2, 0.32))
		var kinds := ["manguier_a", "badamier", "manguier_b"]
		architecture.poser(kinds[absi(int(z)) % 3], Vector3(x - signf(x) * 0.25, 0.2, z), z,
			Color.WHITE, "commerces", Vector3.ONE * 0.60 * height_factor)
		return
	_box(Vector3(x, 0.13, z), Vector3(1.15, 0.26, 1.15), Color("#9a9485"), true)
	_box(Vector3(x, 0.28, z), Vector3(0.91, 0.05, 0.91), Color("#6e6146"))
	_box(Vector3(x, 1.59 * height_factor, z), Vector3(0.3, 3.1 * height_factor, 0.32), TRUNK, true)
	for i in 32:
		var arg := i * 2.39996
		var radius := .30+1.40*sqrt(float(i%11)/10.0)
		var yy := (3.15+.72*float(i%7)/6.0+.45*(1-radius/1.8))*height_factor
		var leaf_size := .55+.24*(i%4)
		_round(Vector3(x+cos(arg)*radius,yy,z+sin(arg)*radius),Vector3(leaf_size*1.35,leaf_size,leaf_size*1.15)*height_factor,LEAF.lerp(LEAF_LIGHT,(i%5)*.18),Basis(Vector3.UP,arg))
	for i in 9:
		var a := i*TAU/9.0
		_round(Vector3(x+cos(a)*.58,4.23*height_factor,z+sin(a)*.58),Vector3(.95,.86,1.1)*height_factor,LEAF_LIGHT.lerp(LEAF,.18*(i%4)))


func _palm(x: float, z: float, scale_factor: float) -> void:
	var top := 4.9 * scale_factor
	if architecture != null:
		_solid(Vector3(x, top * 0.5, z), Vector3(0.32, top, 0.33))
		architecture.poser("palmier_a" if x > 0.0 else "palmier_b", Vector3(x, 0, z), z * 1.7,
			Color.WHITE, "commerces", Vector3.ONE * 0.85 * scale_factor)
		return
	_box(Vector3(x, top * 0.5, z), Vector3(0.32, top, 0.33), TRUNK, true)
	for i in 6:
		_box(Vector3(x, 0.5 + (i + 1) * top / 8.0, z), Vector3(0.34, 0.055, 0.35), TRUNK.darkened(0.16))
	for i in 9:
		var angle := i * TAU / 9.0
		var dir := Vector3(cos(angle), 0, sin(angle))
		_round(Vector3(x, top + 0.2 * (i % 2), z) + dir * 0.9 * scale_factor,
			Vector3(2.15, 0.24, 0.56) * scale_factor, LEAF_LIGHT.lerp(LEAF, (i % 3) * 0.25),
			Basis(Vector3.UP, -angle) * Basis(Vector3.FORWARD, 0.22))
		_round(Vector3(x, top - 0.33, z) + dir * 1.9 * scale_factor,
			Vector3(1.2, 0.18, 0.42) * scale_factor, LEAF,
			Basis(Vector3.UP, -angle) * Basis(Vector3.FORWARD, 0.45))


func _bin(x: float, z: float) -> void:
	_box(Vector3(x, 0.46, z), Vector3(0.55, 0.92, 0.5), Color("#426b50"), true)
	_box(Vector3(x, 0.97, z), Vector3(0.64, 0.14, 0.58), LEAF.darkened(0.2))
	_box(Vector3(x - signf(x) * 0.281, 0.71, z), Vector3(0.02, 0.12, 0.26), DARK)


func _bench(s: float, z: float) -> void:
	var x := s * 8.30
	var wood := Color("#936b48")
	_box(Vector3(x, 0.48, z), Vector3(0.64, 0.12, 1.8), wood, true)
	_box(Vector3(x + s * 0.28, 0.90, z), Vector3(0.13, 0.6, 1.8), wood, true)
	for dz in [-0.67, 0.67]:
		_box(Vector3(x, 0.21, z + dz), Vector3(0.15, 0.42, 0.14), METAL, true)


func _background() -> void:
	# Des volumes en retrait enrichissent la silhouette. Aucun intérieur
	# n'est simulé et la géographie de Douala n'est pas revendiquée à l'échelle 1:1.
	for side in [-1.0, 1.0]:
		var s := float(side)
		for i in 7:
			var h := _rng.randf_range(5.5, 16.0)
			var zz := -72.0 + 24.0 * i
			var x := s * 29.0
			if s < 0 and absf(zz + 30.0) < 14:
				continue
			_box(Vector3(x, h * 0.5, zz), Vector3(6.5, h, 11.0), Color("#a6aaa2").lerp(Color("#bfac92"), i / 7.0), true)
			_box(Vector3(x, h + 0.18, zz), Vector3(7.0, 0.36, 11.4), Color("#88918b"))
			for j in int(h / 2.8):
				_box(Vector3(s * 25.65, 1.7 + 2.7 * j, zz), Vector3(0.13, 0.7, 9.0), GLASS)
		for zz in [-88.0, 88.0]:
			_box(Vector3(s * 19.0, 1.1, zz), Vector3(25.0, 2.2, 0.4), Color("#a39b85"), true)
			for i in 3:
				_palm(s * (12.5 + i * 6.3), zz - signf(zz) * 3.0, 0.85 + i * 0.09)
