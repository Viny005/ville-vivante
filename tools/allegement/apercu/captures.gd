extends SceneTree
## Capture Godot 4.8 avant/après pour l'outil d'allègement (T-158).
##
## Usage :
##   godot --path tools/allegement/apercu --script captures.gd --resolution 1024x768 --quit-after 300 -- \
##       --glb=chemin/modele.glb --sortie-pres=pres.png [--sortie-loin=loin.png] \
##       [--profil=passant|vehicule|auto] [--rapport-json=mesures.json]

const DISTANCE_LOIN_MULTIPLICATEUR := 4.2


func _initialize() -> void:
	call_deferred("_executer")


func _executer() -> void:
	var args := _parser_args(OS.get_cmdline_user_args())
	var glb_path := str(args.get("glb", ""))
	var out_pres := str(args.get("sortie-pres", ""))
	var out_loin := str(args.get("sortie-loin", ""))
	var out_json := str(args.get("rapport-json", ""))
	var profil := str(args.get("profil", "auto")).to_lower()
	var cacher_barbe_loin := str(args.get("cacher-barbe-loin", "0")) == "1"

	if glb_path.is_empty():
		push_error("Paramètre --glb=<chemin> manquant.")
		quit(2)
		return

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(glb_path, state)
	if err != OK:
		push_error("Impossible de charger le GLB (%d) : %s" % [err, glb_path])
		quit(1)
		return

	var model_root := doc.generate_scene(state)
	if model_root == null or not (model_root is Node3D):
		push_error("Scène générée invalide pour : %s" % glb_path)
		quit(1)
		return

	var model_node := model_root as Node3D
	var scene := Node3D.new()
	get_root().add_child(scene)
	scene.add_child(model_node)

	_configurer_environnement(scene)

	if cacher_barbe_loin:
		_masquer_par_suffixe(model_node, "_loin")

	await process_frame
	await process_frame

	var mesures := _mesurer_modele(model_node)
	mesures["glb"] = glb_path
	mesures["rendu_pilote"] = RenderingServer.get_current_rendering_driver_name()
	mesures["rendu_methode"] = RenderingServer.get_current_rendering_method()
	mesures["gpu"] = RenderingServer.get_video_adapter_name()

	var aabb := _calculer_aabb(model_node)
	if aabb.size.length() < 0.001:
		aabb = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.8, 1.0))

	if profil == "auto":
		profil = "passant" if aabb.size.y > maxf(aabb.size.x, aabb.size.z) * 1.15 else "vehicule"

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	cam.far = 200.0
	scene.add_child(cam)
	cam.current = true

	if not out_pres.is_empty():
		_placer_camera(cam, aabb, profil, false)
		await _attendre_trames(4)
		var ok_pres := _sauver_capture(out_pres)
		if not ok_pres:
			quit(1)
			return
		mesures["capture_pres"] = out_pres

	if not out_loin.is_empty():
		_placer_camera(cam, aabb, profil, true)
		await _attendre_trames(4)
		var ok_loin := _sauver_capture(out_loin)
		if not ok_loin:
			quit(1)
			return
		mesures["capture_loin"] = out_loin

	if not out_json.is_empty():
		var f := FileAccess.open(out_json, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(mesures, "  "))
			f.close()

	print("GODOT_ALLEGEMENT ", JSON.stringify(mesures))
	quit(0)


func _parser_args(raw: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for item in raw:
		if item.begins_with("--"):
			var eq := item.find("=")
			if eq > 2:
				var k := item.substr(2, eq - 2)
				var v := item.substr(eq + 1)
				out[k] = v
			else:
				out[item.substr(2)] = "1"
	return out


func _configurer_environnement(parent: Node3D) -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.74, 0.79, 0.85, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.81, 0.85, 1.0)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	parent.add_child(env_node)

	var soleil := DirectionalLight3D.new()
	soleil.light_energy = 1.25
	soleil.light_color = Color(1.0, 0.96, 0.90)
	soleil.shadow_enabled = true
	soleil.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	parent.add_child(soleil)

	var appoint := DirectionalLight3D.new()
	appoint.light_energy = 0.75
	appoint.light_color = Color(0.92, 0.95, 1.0)
	appoint.rotation_degrees = Vector3(-24.0, 152.0, 0.0)
	parent.add_child(appoint)

	var sol := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(40.0, 40.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.34, 0.36)
	mat.roughness = 0.95
	plan.material = mat
	sol.mesh = plan
	sol.position = Vector3(0.0, -0.002, 0.0)
	parent.add_child(sol)


func _masquer_par_suffixe(noeud: Node, suffixe: String) -> void:
	if noeud is MeshInstance3D and noeud.name.to_lower().ends_with(suffixe):
		(noeud as MeshInstance3D).visible = false
	for c in noeud.get_children():
		_masquer_par_suffixe(c, suffixe)


func _collecter_meshes(noeud: Node, acc: Array[MeshInstance3D]) -> void:
	if noeud is MeshInstance3D:
		var mi := noeud as MeshInstance3D
		if mi.visible and mi.mesh != null:
			acc.append(mi)
	for c in noeud.get_children():
		_collecter_meshes(c, acc)


func _mesurer_modele(racine: Node3D) -> Dictionary:
	var meshes: Array[MeshInstance3D] = []
	_collecter_meshes(racine, meshes)
	var surfaces := 0
	var triangles := 0
	var sommets := 0
	var materiaux_ids: Dictionary = {}
	var blend_shapes := 0

	for mi in meshes:
		var m := mi.mesh
		if m == null:
			continue
		blend_shapes += m.get_blend_shape_count()
		var sc := m.get_surface_count()
		surfaces += sc
		for s in range(sc):
			var arrays := m.surface_get_arrays(s)
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] != null:
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				sommets += verts.size()
				if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
					triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				else:
					triangles += verts.size() / 3
			var mat := mi.get_active_material(s)
			if mat != null:
				materiaux_ids[mat.get_instance_id()] = true

	var anim_count := 0
	var anim_player := _trouver_animation_player(racine)
	if anim_player != null:
		anim_count = anim_player.get_animation_list().size()

	return {
		"noeuds_mesh": meshes.size(),
		"surfaces_godot": surfaces,
		"materiaux_uniques": materiaux_ids.size(),
		"triangles_godot": triangles,
		"sommets_godot": sommets,
		"blend_shapes": blend_shapes,
		"animations": anim_count,
	}


func _trouver_animation_player(noeud: Node) -> AnimationPlayer:
	if noeud is AnimationPlayer:
		return noeud as AnimationPlayer
	for c in noeud.get_children():
		var res := _trouver_animation_player(c)
		if res != null:
			return res
	return null


func _calculer_aabb(racine: Node3D) -> AABB:
	var meshes: Array[MeshInstance3D] = []
	_collecter_meshes(racine, meshes)
	var first := true
	var total := AABB()
	for mi in meshes:
		var local_box := mi.get_aabb()
		if local_box.size.length() < 0.0001:
			continue
		var world_box := mi.global_transform * local_box
		if first:
			total = world_box
			first = false
		else:
			total = total.merge(world_box)
	return total


func _placer_camera(cam: Camera3D, aabb: AABB, profil: String, loin: bool) -> void:
	var center := aabb.position + aabb.size * 0.5
	var radius := maxf(0.25, aabb.size.length() * 0.5)
	var cible := center
	var direction := Vector3(0.42, 0.20, 0.88).normalized()
	var dist := radius * 2.55

	if profil == "passant":
		if loin:
			cible = Vector3(center.x, aabb.position.y + aabb.size.y * 0.52, center.z)
			direction = Vector3(0.26, 0.08, -0.96).normalized()
			dist = aabb.size.y * 4.8
		else:
			# Plan rapproché de face (visage, barbe, yeux, cheveux et haut du vêtement)
			cible = Vector3(center.x, aabb.position.y + aabb.size.y * 0.78, center.z)
			direction = Vector3(0.22, 0.04, -0.97).normalized()
			dist = aabb.size.y * 0.72
	else:
		# Véhicule : vue trois-quarts avant
		cible = Vector3(center.x, aabb.position.y + aabb.size.y * 0.45, center.z)
		direction = Vector3(0.62, 0.28, 0.73).normalized()
		dist = radius * (DISTANCE_LOIN_MULTIPLICATEUR if loin else 2.25)

	cam.look_at_from_position(cible + direction * dist, cible, Vector3.UP)


func _attendre_trames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _sauver_capture(chemin: String) -> bool:
	var vp := get_root().get_viewport()
	if vp == null:
		push_error("Viewport introuvable pour capture.")
		return false
	var tex := vp.get_texture()
	if tex == null:
		push_error("Texture de viewport indisponible (mode headless ?).")
		return false
	var img := tex.get_image()
	if img == null or img.is_empty():
		push_error("Image vide lors de la capture.")
		return false
	var err := img.save_png(chemin)
	if err != OK:
		push_error("Échec sauvegarde PNG (%d) : %s" % [err, chemin])
		return false
	return true
