extends SceneTree
## Banc autonome de la rue, sans interface ni circulation.
const Config = preload("res://game_config.gd")
const VUES := [Vector3(6.5,1.72,0), Vector3(-6.5,1.72,-35)]
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Conserver les lots originaux, y compris les lots mixtes.
class Ville extends "res://city.gd":
	var section := "mobilier"
	var etiquettes := {}

	func _road() -> void:
		section = "sol"
		super._road()
		section = "mobilier"

	func _blocks() -> void:
		section = "facades"
		super._blocks()
		section = "mobilier"

	func _instance(at: Vector3, size: Vector3, color: Color, basis: Basis, kind: String) -> void:
		super._instance(at,size,color,basis,kind)
		var key := kind + ":" + color.to_html() + ":" + _surface(color,size,kind)
		var tag := section
		if is_equal_approx(size.x,.035) and is_equal_approx(size.y,.035) and size.z >= 9:
			tag = "cables"
		if not etiquettes.has(key):
			etiquettes[key] = {}
		var compte: Dictionary = etiquettes[key]
		compte[tag] = compte.get(tag,0)+1

	func _finish_batches() -> void:
		var debut := get_child_count()
		var cles := _batches.keys()
		super._finish_batches()
		for i in cles.size():
			get_child(debut+i).set_meta("groupes",etiquettes[cles[i]])
			get_child(debut+i).set_meta("lot",cles[i])

var ville := Ville.new()
var pietons := preload("res://pedestrians.gd").new()
var soleil := DirectionalLight3D.new()
var camera := Camera3D.new()
var groupes := {}
var ombres := {}

func _initialize() -> void:
	call_deferred("mesurer")

func groupe(n: Node) -> String:
	if pietons.is_ancestor_of(n):
		return "pietons"
	if n.has_meta("groupes"):
		var tags: Dictionary = n.get_meta("groupes")
		return tags.keys()[0] if tags.size()==1 else "mixtes"
	var p := n
	while p != ville:
		var modele := p.scene_file_path.get_file().get_basename()
		if modele.begins_with("palmier") or modele.begins_with("manguier") or modele in ["badamier","bananier"]:
			return "arbres"
		if modele.begins_with("kiosque"):
			return "etals"
		p = p.get_parent()
	return "facades" if ville.architecture.is_ancestor_of(n) else "sol"

func triangles(mesh: Mesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var indices: int = a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else 0
		total += int((indices if indices>0 else a[Mesh.ARRAY_VERTEX].size())/3.0)
	return total

func inventorier() -> void:
	var stats := {}
	for n in root.find_children("*","GeometryInstance3D",true,false):
		if not n.is_visible_in_tree():
			continue
		var nom := groupe(n)
		if not groupes.has(nom):
			groupes[nom] = []
		groupes[nom].append(n)
		ombres[n] = n.cast_shadow
		var mesh: Mesh
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
		elif n is MeshInstance3D:
			mesh = n.mesh
		if mesh == null:
			continue
		var compte: Dictionary = n.get_meta("groupes") if n.has_meta("groupes") else {nom:1}
		var t := triangles(mesh)
		for tag in compte:
			stats[tag] = stats.get(tag,0)+t*compte[tag]
	print("triangles ",JSON.stringify(stats))

func alleger(arbres := true) -> void:
	var retires := 0
	for n in ombres:
		var nom := groupe(n)
		var loin: bool = nom=="arbres" and n.global_position.distance_to(camera.global_position)>65.0
		if ombres[n]!=OFF and ((arbres and loin) or nom=="sol"):
			n.cast_shadow = OFF
			retires += 1
	print("emetteurs retires ",retires)

func relever(nom: String, capture := false, fichier_png := "") -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	var appels := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var ombre := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var primitives := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	print(nom," ",appels," ",ombre," ",primitives)
	if capture:
		var base := nom if fichier_png.is_empty() else fichier_png
		var fichier: String = get_script().resource_path.get_base_dir().path_join(base+".png")
		if root.get_texture().get_image().save_png(fichier)!=OK:
			push_error(fichier)
			quit(1)

func restaurer() -> void:
	for n in ombres:
		n.cast_shadow = ombres[n]

func comparer(reference: Image) -> void:
	var image := root.get_texture().get_image()
	var maximum := 0
	var pixels := 0
	for y in image.get_height():
		for x in image.get_width():
			var a := reference.get_pixel(x,y)
			var b := image.get_pixel(x,y)
			var ecart := maxi(absi(a.r8-b.r8),maxi(absi(a.g8-b.g8),absi(a.b8-b.b8)))
			maximum = maxi(maximum,ecart)
			if ecart > 10:
				pixels += 1
	print("pixels ",pixels," max ",maximum)

func fusionner_sol() -> Array:
	var sources := []
	var total := 0
	for n in groupes["sol"]:
		var cle: String = n.get_meta("lot","")
		if cle.begins_with("cube:") and cle.ends_with(":solid"):
			sources.append(n)
			total += n.multimesh.instance_count
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.instance_count = total
	var materiau := StandardMaterial3D.new()
	materiau.roughness = 0.88
	materiau.vertex_color_use_as_albedo = true
	var cube := BoxMesh.new()
	cube.material = materiau
	multi.mesh = cube
	var index := 0
	for n in sources:
		var original: MultiMesh = n.multimesh
		var couleur: Color = original.mesh.material.albedo_color.srgb_to_linear()
		for i in original.instance_count:
			multi.set_instance_transform(index,original.get_instance_transform(i))
			multi.set_instance_color(index,couleur)
			index += 1
		n.hide()
	var lot := MultiMeshInstance3D.new()
	lot.multimesh = multi
	lot.cast_shadow = OFF
	ville.add_child(lot)
	return [lot,sources]

func parcours(lots: bool) -> void:
	for angle in [-48,-12]:
		soleil.rotation_degrees.x = angle
		for i in VUES.size():
			camera.rotation.y = PI*i
			for pas in range(-2,3):
				camera.position = VUES[i] - camera.basis.z * pas * 2.0
				print("vue ",i," angle ",angle," avance ",pas*2)
				var suffixe := str(i)+"_"+str(-angle)
				var capture := lots and pas == 0
				await relever("reference",capture,"origine_"+suffixe)
				var reference := root.get_texture().get_image()
				await relever("temoin")
				comparer(reference)
				for arbres in ([false] if lots else [false,true]):
					alleger(arbres)
					await relever("sol_arbres" if arbres else "sol")
					comparer(reference)
					restaurer()
				if lots:
					alleger(false)
					var fusion := fusionner_sol()
					await relever("lots",capture,"lots_"+suffixe)
					comparer(reference)
					fusion[0].free()
					for n in fusion[1]:
						n.show()
					restaurer()

func mesurer() -> void:
	var options := Config.defaults()
	ville.decor = options.architecture
	ville.decor["default_signs"] = Config.DEFAULT_SIGNS
	root.add_child(ville)
	ville.build()
	root.add_child(pietons)
	pietons.setup()
	pietons.habiller(options.visuals.people)
	soleil.rotation_degrees = Vector3(-48,-34,0)
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90
	root.add_child(soleil)
	root.add_child(camera)
	camera.fov = 70
	camera.far = 260
	paused = true
	await process_frame
	inventorier()
	var rendu := DisplayServer.get_name()!="headless"
	if OS.get_cmdline_user_args().has("--parcours"):
		if not rendu:
			push_error("Le parcours exige un affichage.")
			quit(1)
			return
		await parcours(OS.get_cmdline_user_args().has("--lots"))
		print("FIN")
		quit()
		return
	for i in VUES.size():
		camera.position = VUES[i]
		camera.rotation.y = PI*i
		if rendu:
			await relever("avant_"+str(i),true)
			for tag in groupes:
				for n in groupes[tag]:
					n.hide()
				await relever("sans_"+tag)
				for n in groupes[tag]:
					n.show()
			soleil.shadow_enabled = false
			await relever("sans_ombres")
			soleil.shadow_enabled = true
		alleger()
		if rendu:
			await relever("apres_"+str(i),true)
		restaurer()
	print("FIN")
	quit()

