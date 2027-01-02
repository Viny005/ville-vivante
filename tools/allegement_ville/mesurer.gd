extends SceneTree
## Mesure par groupe et banc d'allègement avant/après du décor d'Akwa (T-223).
## Fonctionne sans modifier aucun script du jeu : les optimisations sont
## appliquées en mémoire sur la scène chargée, puis vérifiées aux mêmes places
## (captures PNG + métriques GPU/CPU Godot 4.8 + parcours de 20 vues trottoir).

const VUES_PRINCIPALES: Array[Dictionary] = [
	{
		"id": "trottoir_droit_jour",
		"titre": "Trottoir droit vers le nord (10 h 00, jour clair)",
		"minute": 600,
		"pos": Vector3(6.6, 1.65, 36.0),
		"cible": Vector3(2.2, 2.3, -18.0),
	},
	{
		"id": "trottoir_gauche_jour",
		"titre": "Trottoir gauche vers le sud (10 h 00, jour clair)",
		"minute": 600,
		"pos": Vector3(-6.6, 1.65, -36.0),
		"cible": Vector3(-1.8, 2.2, 22.0),
	},
	{
		"id": "trottoir_droit_nuit",
		"titre": "Trottoir droit de nuit (21 h 00, lampadaires et vitrines)",
		"minute": 1260,
		"pos": Vector3(6.6, 1.65, 36.0),
		"cible": Vector3(2.2, 2.3, -18.0),
	},
]

const QUALITES_TESTEES: Array[int] = [0, 1] # 0 = Basse, 1 = Moyenne
const NOMS_QUALITE: Array[String] = ["Basse", "Moyenne", "Élevée", "Ultra"]
const UNTEXTURED_ARCH_MATS: Array[String] = [
	"produit_a", "produit_b", "produit_c", "produit_d",
	"linge_a", "linge_b", "linge_c",
	"alu", "fer", "clim", "porte", "reservoir", "panneau",
]

var _out_dir: String = ""
var _frames_mesure: int = 24
var _frames_chauffe: int = 10
var _frames_parcours: int = 6
var _world: Node3D
var _camera: Camera3D
var _groupes: Dictionary = {}
var _report: Dictionary = {}


func _init() -> void:
	_parse_args()
	call_deferred("_run")


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.substr(6)
		elif arg.begins_with("--frames="):
			_frames_mesure = maxi(4, int(arg.substr(9)))
		elif arg.begins_with("--warmup="):
			_frames_chauffe = maxi(2, int(arg.substr(9)))
		elif arg.begins_with("--parcours-frames="):
			_frames_parcours = maxi(2, int(arg.substr(18)))
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("res://../../tools/allegement_ville")


func _tri_count(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		if arr.is_empty():
			continue
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
			total += (idx as PackedInt32Array).size() / 3
		else:
			var verts: Variant = arr[Mesh.ARRAY_VERTEX]
			if verts is PackedVector3Array:
				total += (verts as PackedVector3Array).size() / 3
	return total


func _mm_bounds(mm: MultiMesh) -> Dictionary:
	var min_v := Vector3(1e9, 1e9, 1e9)
	var max_v := Vector3(-1e9, -1e9, -1e9)
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		var ext := Vector3(t.basis.x.length(), t.basis.y.length(), t.basis.z.length()) * 0.5
		min_v = min_v.min(t.origin - ext)
		max_v = max_v.max(t.origin + ext)
	return {"min": min_v, "max": max_v}


func _collect_meshes(root_node: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D or cur is MultiMeshInstance3D or cur is Label3D:
			out.append(cur)
		for ch in cur.get_children():
			stack.append(ch)
	return out


func _is_tree_node(node: Node) -> bool:
	var n := str(node.name).to_lower()
	if "manguier" in n or "badamier" in n or "palmier" in n:
		return true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and cur.mesh != null:
			for s in cur.mesh.get_surface_count():
				var sm: Material = cur.mesh.surface_get_material(s)
				if sm != null and sm.resource_name in ["feuille", "ecorce"]:
					return true
		for ch in cur.get_children():
			stack.append(ch)
	return false


func _is_market_node(node: Node) -> bool:
	var n := str(node.name).to_lower()
	return "marche" in n or "etal" in n or "maquis" in n or "vendeur" in n


func _classify_city_mm(mm_node: MultiMeshInstance3D) -> String:
	var mm: MultiMesh = mm_node.multimesh
	if mm == null or mm.mesh == null:
		return "cables"
	var mat: Material = mm.mesh.surface_get_material(0)
	var col := ""
	if mat is StandardMaterial3D:
		col = (mat as StandardMaterial3D).albedo_color.to_html(false)
	var surf := ""
	if _world.rendu != null and _world.rendu.surfaces.has(mat):
		surf = str(_world.rendu.surfaces[mat])
	var bounds := _mm_bounds(mm)
	var max_y: float = (bounds["max"] as Vector3).y
	var min_x: float = (bounds["min"] as Vector3).x
	var max_x: float = (bounds["max"] as Vector3).x
	if surf == "foliage":
		return "arbres"
	if surf in ["asphalt", "concrete"] and max_y <= 0.40:
		return "sol"
	if col in ["b4ad99", "908e83", "e6dfc7", "989185", "393d3f", "363b3d", "34383a", "807967", "8c8375", "8e836c", "9a9485"]:
		return "sol"
	if col in ["a6aaa2", "88918b", "546c73", "aaaaa0", "b1ab9b", "b4ab99", "b8ab97", "bbac94", "adab9d", "a39b85"]:
		return "facades"
	if max_y > 5.0 and (absf(min_x) > 20.0 or absf(max_x) > 20.0):
		return "facades"
	return "cables"


func _classify_scene() -> void:
	_groupes = {
		"facades": [],
		"sol": [],
		"etals": [],
		"arbres": [],
		"cables": [],
		"pietons": [],
		"vehicules": [],
	}
	var city: Node3D = _world.city
	for ch in city.get_children():
		if ch == city.architecture:
			continue
		if _is_market_node(ch):
			_groupes["etals"].append(ch)
		elif ch is MultiMeshInstance3D:
			var grp := _classify_city_mm(ch as MultiMeshInstance3D)
			_groupes[grp].append(ch)
		elif ch is MeshInstance3D:
			_groupes["sol"].append(ch)
		elif ch is Label3D:
			_groupes["facades"].append(ch)

	if city.architecture != null:
		for ch in city.architecture.get_children():
			if _is_market_node(ch):
				_groupes["etals"].append(ch)
			elif _is_tree_node(ch):
				_groupes["arbres"].append(ch)
			else:
				_groupes["facades"].append(ch)

	if _world.rendu != null:
		for ch in _world.rendu.get_children():
			if ch is MultiMeshInstance3D:
				_groupes["arbres"].append(ch)

	for ch in _world.get_children():
		if _is_market_node(ch):
			_groupes["etals"].append(ch)

	for p in _world.characters:
		_groupes["pietons"].append(p)
	for p in _world.pedestrians.people:
		_groupes["pietons"].append(p)
	for p in _world.residents.people:
		_groupes["pietons"].append(p)
	for v in _world.traffic.vehicles:
		_groupes["vehicules"].append(v)


func _inventory_group(nodes: Array) -> Dictionary:
	var vis_nodes := 0
	var vis_surfaces := 0
	var vis_tris := 0
	var shadow_surfaces := 0
	var shadow_tris := 0
	var instances := 0
	for root_n in nodes:
		if not is_instance_valid(root_n):
			continue
		var items := _collect_meshes(root_n as Node)
		for it in items:
			if not (it is Node3D) or not (it as Node3D).is_visible_in_tree():
				continue
			if it is MultiMeshInstance3D:
				var mmi := it as MultiMeshInstance3D
				var mm := mmi.multimesh
				if mm == null or mm.mesh == null:
					continue
				var cnt := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
				if cnt <= 0:
					continue
				var sc := mm.mesh.get_surface_count()
				var tc := _tri_count(mm.mesh) * cnt
				vis_nodes += 1
				instances += cnt
				if mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					vis_surfaces += sc
					vis_tris += tc
				if mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_surfaces += sc
					shadow_tris += tc
			elif it is MeshInstance3D:
				var mi := it as MeshInstance3D
				if mi.mesh == null:
					continue
				if (mi.layers & 1) == 0 and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					continue
				var sc := mi.mesh.get_surface_count()
				var tc := _tri_count(mi.mesh)
				vis_nodes += 1
				instances += 1
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					vis_surfaces += sc
					vis_tris += tc
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_surfaces += sc
					shadow_tris += tc
			elif it is Label3D:
				var lbl := it as Label3D
				vis_nodes += 1
				instances += 1
				vis_surfaces += 1
				vis_tris += 2
				if lbl.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadow_surfaces += 1
					shadow_tris += 2
	return {
		"noeuds_visibles": vis_nodes,
		"instances": instances,
		"surfaces_couleur": vis_surfaces,
		"triangles_couleur": vis_tris,
		"surfaces_ombre": shadow_surfaces,
		"triangles_ombre": shadow_tris,
	}


func _inventory_all() -> Dictionary:
	var res := {}
	var tot := {
		"noeuds_visibles": 0, "instances": 0,
		"surfaces_couleur": 0, "triangles_couleur": 0,
		"surfaces_ombre": 0, "triangles_ombre": 0,
	}
	for k: String in _groupes:
		var inv := _inventory_group(_groupes[k])
		res[k] = inv
		for f: String in tot:
			tot[f] = int(tot[f]) + int(inv[f])
	res["total"] = tot
	return res


func _set_group_visible(group_name: String, visible_state: bool) -> Dictionary:
	var saved := {}
	var arr: Array = _groupes.get(group_name, [])
	for n in arr:
		if is_instance_valid(n) and n is Node3D:
			var n3 := n as Node3D
			saved[n3] = n3.visible
			n3.visible = visible_state
	return saved


func _restore_visible(saved: Dictionary) -> void:
	for n in saved:
		if is_instance_valid(n) and n is Node3D:
			(n as Node3D).visible = bool(saved[n])


func _set_quality(niveau: int) -> void:
	var cfg: Dictionary = _world.configuration.data.graphics.duplicate(true)
	cfg["qualite"] = niveau
	cfg["synchro"] = false
	cfg["images_max"] = 0
	cfg["actif"] = true
	if _world.rendu != null:
		_world.rendu.regler(cfg)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func _set_time_and_camera(minute: int, pos: Vector3, cible: Vector3) -> void:
	_world.clock_anchor_minute = minute
	_world.clock_anchor_elapsed = _world.time_elapsed
	_world.lighting_minute = -1
	_world.configuration.data.weather["forced"] = "clear"
	_world.update_daylight()
	_world.update_rain(0.0)
	if _world.scene_environment != null and _world.scene_environment.sky != null:
		_world.scene_environment.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	if _world.rendu != null and _world.rendu.ciel != null:
		_world.rendu.ciel.set_shader_parameter("vent", Vector2.ZERO)
	_camera.global_position = pos
	_camera.look_at(cible, Vector3.UP)


func _measure_frames(warmup: int, count: int) -> Dictionary:
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for _i in warmup:
		await process_frame
	var draws: Array[float] = []
	var prims: Array[float] = []
	var objs: Array[float] = []
	var cpu_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	var frame_ms: Array[float] = []
	var prev_us := Time.get_ticks_usec()
	for _i in count:
		await process_frame
		var now_us := Time.get_ticks_usec()
		frame_ms.append(float(now_us - prev_us) / 1000.0)
		prev_us = now_us
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		var r_cpu := RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
		var r_gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu_ms.append(r_cpu)
		gpu_ms.append(r_gpu)
	var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	return {
		"appels": roundi(_median(draws)),
		"appels_moy": snappedf(_mean(draws), 0.1),
		"triangles": roundi(_median(prims)),
		"objets": roundi(_median(objs)),
		"rs_cpu_ms": snappedf(_median(cpu_ms), 0.02),
		"gpu_ms": snappedf(_median(gpu_ms), 0.02),
		"frame_ms": snappedf(_median(frame_ms), 0.02),
		"vram_mo": snappedf(vram, 0.1),
	}


func _mean(vals: Array[float]) -> float:
	if vals.is_empty():
		return 0.0
	var s := 0.0
	for v in vals:
		s += v
	return s / float(vals.size())


func _median(vals: Array[float]) -> float:
	if vals.is_empty():
		return 0.0
	var cp := vals.duplicate()
	cp.sort()
	var mid := cp.size() / 2
	if cp.size() % 2 == 1:
		return cp[mid]
	return (cp[mid - 1] + cp[mid]) * 0.5


func _save_capture(filename: String) -> String:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var full_path := _out_dir.path_join(filename)
	var err := img.save_png(full_path)
	if err != OK:
		push_error("Échec sauvegarde PNG %s : %d" % [full_path, err])
	return filename


func _parcours_vues() -> Array[Dictionary]:
	# 20 vues de trottoir le long d'Akwa (10 côté droit +X, 10 côté gauche -X).
	var vues: Array[Dictionary] = []
	var zs: Array[float] = [-68.0, -52.0, -36.0, -20.0, -4.0, 12.0, 28.0, 44.0, 60.0, 72.0]
	for idx in zs.size():
		var z := zs[idx]
		var look_z := z - 32.0 if z > 0.0 else z + 32.0
		vues.append({
			"id": "droit_%02d" % idx,
			"pos": Vector3(6.6, 1.65, z),
			"cible": Vector3(1.5, 2.1, look_z),
		})
		vues.append({
			"id": "gauche_%02d" % idx,
			"pos": Vector3(-6.6, 1.65, -z),
			"cible": Vector3(-1.5, 2.1, -look_z),
		})
	return vues


func _run_parcours(minute: int) -> Dictionary:
	var vues := _parcours_vues()
	var details: Array[Dictionary] = []
	var sum_draws := 0.0
	var sum_tris := 0.0
	var sum_cpu := 0.0
	var sum_gpu := 0.0
	var max_draws := 0
	var max_tris := 0
	var min_draws := 999999999
	for v in vues:
		_set_time_and_camera(minute, v["pos"] as Vector3, v["cible"] as Vector3)
		var m := await _measure_frames(2, _frames_parcours)
		m["id"] = v["id"]
		details.append(m)
		sum_draws += float(m["appels"])
		sum_tris += float(m["triangles"])
		sum_cpu += float(m["rs_cpu_ms"])
		sum_gpu += float(m["gpu_ms"])
		max_draws = maxi(max_draws, int(m["appels"]))
		min_draws = mini(min_draws, int(m["appels"]))
		max_tris = maxi(max_tris, int(m["triangles"]))
	var n := float(vues.size())
	return {
		"nombre_vues": vues.size(),
		"appels_moy": snappedf(sum_draws / n, 0.1),
		"appels_min": min_draws,
		"appels_max": max_draws,
		"triangles_moy": roundi(sum_tris / n),
		"triangles_max": max_tris,
		"rs_cpu_moy_ms": snappedf(sum_cpu / n, 0.02),
		"gpu_moy_ms": snappedf(sum_gpu / n, 0.02),
		"vues": details,
	}


# ==============================================================================
# OPTIMISATIONS DU DÉCOR EN MÉMOIRE (sans modifier aucun fichier du jeu)
# ==============================================================================

## Passe 1 : Couper les ombres sans effet visible (sol plat <= 0,10 m, ampoules,
## câbles fins de 3,5 cm, arrière-plan derrière les façades, palmiers à |z|>=80 m).
func _opt1_ombres_decor() -> Dictionary:
	var city: Node3D = _world.city
	var mod_mm := 0
	var mod_cables := 0
	var mod_palmes := 0
	for ch in city.get_children():
		if not (ch is MultiMeshInstance3D):
			continue
		var mmi := ch as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null:
			continue
		var mat: Material = mm.mesh.surface_get_material(0)
		var col := ""
		if mat is StandardMaterial3D:
			col = (mat as StandardMaterial3D).albedo_color.to_html(false)
		var bounds := _mm_bounds(mm)
		var max_y: float = (bounds["max"] as Vector3).y
		# 1. Sol plat (<= 0,10 m) : aucun volume capable de projeter une ombre utile.
		if max_y <= 0.10:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mod_mm += 1
		# 2. Ampoules lumineuses des lampadaires (lampe.gdshader).
		elif col == "f1e2bb":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mod_mm += 1
		# 3. Immeubles d'arrière-plan (|x| >= 22 m, derrière la rangée de façades).
		elif col in ["a6aaa2", "88918b", "546c73", "aaaaa0", "b1ab9b", "b4ab99", "b8ab97", "bbac94", "adab9d", "a39b85"]:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mod_mm += 1
		# 4. Séparer les 36 segments fins de câbles aériens (y > 6,5 m et épaisseur <= 0,05 m)
		#    du lot DARK afin qu'ils ne projettent plus d'ombres sous-pixel.
		elif col == "353d3c":
			var keep_shadow: Array[Transform3D] = []
			var no_shadow: Array[Transform3D] = []
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				var sx := t.basis.x.length()
				var sy := t.basis.y.length()
				var is_cable := t.origin.y > 6.45 and sx <= 0.06 and sy <= 0.06
				var is_flat_grate := t.origin.y < 0.12
				if is_cable or is_flat_grate:
					no_shadow.append(t)
				else:
					keep_shadow.append(t)
			if not no_shadow.is_empty():
				var new_keep := MultiMesh.new()
				new_keep.transform_format = MultiMesh.TRANSFORM_3D
				new_keep.mesh = mm.mesh
				new_keep.instance_count = keep_shadow.size()
				for i in keep_shadow.size():
					new_keep.set_instance_transform(i, keep_shadow[i])
				mmi.multimesh = new_keep
				var cable_mm := MultiMesh.new()
				cable_mm.transform_format = MultiMesh.TRANSFORM_3D
				cable_mm.mesh = mm.mesh
				cable_mm.instance_count = no_shadow.size()
				for i in no_shadow.size():
					cable_mm.set_instance_transform(i, no_shadow[i])
				var cable_node := MultiMeshInstance3D.new()
				cable_node.name = "CablesEtGrillesSansOmbre"
				cable_node.multimesh = cable_mm
				cable_node.material_override = mmi.material_override
				cable_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				city.add_child(cable_node)
				_groupes["cables"].append(cable_node)
				mod_cables = no_shadow.size()
	# 5. Palmiers d'arrière-plan derrière les murs de fond (|z| >= 80 m) : hors ombres de rue.
	if city.architecture != null:
		for ch in city.architecture.get_children():
			if ch is Node3D and _is_tree_node(ch):
				var pos := (ch as Node3D).global_position
				if absf(pos.z) >= 80.0:
					for m in _collect_meshes(ch):
						if m is GeometryInstance3D:
							(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							mod_palmes += 1
	return {
		"multimesh_sans_ombre": mod_mm,
		"segments_cables_grilles_sans_ombre": mod_cables,
		"palmiers_fond_sans_ombre": mod_palmes,
	}


## Passe 2 : Fusionner les petits MultiMeshInstance3D redondants du sol et du fond
## (3 lots usure bitume -> 1, 3 lots sable -> 1, 3 lots béton fin -> 1, 7 lots fond -> 1).
func _merge_multimeshes(nodes: Array[MultiMeshInstance3D], group_name: String, new_name: String, keep_shadow: bool) -> int:
	if nodes.size() <= 1:
		return 0
	var base := nodes[0]
	var all_t: Array[Transform3D] = []
	for mmi in nodes:
		var mm := mmi.multimesh
		for i in mm.instance_count:
			all_t.append(mm.get_instance_transform(i))
	var merged_mm := MultiMesh.new()
	merged_mm.transform_format = MultiMesh.TRANSFORM_3D
	merged_mm.mesh = base.multimesh.mesh
	merged_mm.instance_count = all_t.size()
	for i in all_t.size():
		merged_mm.set_instance_transform(i, all_t[i])
	var merged := MultiMeshInstance3D.new()
	merged.name = new_name
	merged.multimesh = merged_mm
	merged.material_override = base.material_override
	merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if keep_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.city.add_child(merged)
	_groupes[group_name].append(merged)
	var removed := 0
	for mmi in nodes:
		mmi.visible = false
		removed += 1
	return removed - 1


func _opt2_fusion_lots_city() -> Dictionary:
	var city: Node3D = _world.city
	var wear_group: Array[MultiMeshInstance3D] = []
	var sand_group: Array[MultiMeshInstance3D] = []
	var bg_group: Array[MultiMeshInstance3D] = []
	for ch in city.get_children():
		if not (ch is MultiMeshInstance3D) or not (ch as Node3D).visible:
			continue
		var mmi := ch as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null:
			continue
		var mat: Material = mm.mesh.surface_get_material(0)
		if not (mat is StandardMaterial3D):
			continue
		var col := (mat as StandardMaterial3D).albedo_color.to_html(false)
		if col in ["393d3f", "363b3d", "34383a"]:
			wear_group.append(mmi)
		elif col in ["807967", "8c8375", "8e836c"]:
			sand_group.append(mmi)
		elif col in ["a6aaa2", "aaaaa0", "b1ab9b", "b4ab99", "b8ab97", "bbac94", "adab9d"]:
			bg_group.append(mmi)
	var saved := 0
	saved += _merge_multimeshes(wear_group, "sol", "SolUsureFusionnee", false)
	saved += _merge_multimeshes(sand_group, "sol", "SolSableFusionne", false)
	saved += _merge_multimeshes(bg_group, "facades", "ArrierePlanFusionne", false)
	return {
		"lots_supprimes": saved,
		"usure_fusionnes": wear_group.size(),
		"sable_fusionnes": sand_group.size(),
		"fond_fusionnes": bg_group.size(),
	}


## Passe 3 : Façades d'Akwa :
## (a) Fusionner les 13 surfaces unies non texturées (produit_a..d, linge_a..c,
##     alu, fer, clim, porte, reservoir, panneau) en 2 surfaces colorées par sommet
##     (mat + métal, `vertex_color_is_srgb = true`), conservant les teintes exactes ;
## (b) Remplacer les 19-24 passes d'ombre de chaque immeuble par 1 seul maillage
##     SHADOWS_ONLY local (1 surface par immeuble, conservant le frustum culling).
func _opt3_facades_et_ombres() -> Dictionary:
	var arch: Node3D = _world.city.architecture
	if arch == null:
		return {}
	var solid_mat := StandardMaterial3D.new()
	solid_mat.vertex_color_use_as_albedo = true
	solid_mat.vertex_color_is_srgb = true
	solid_mat.roughness = 0.84
	solid_mat.metallic = 0.0
	var semi_mat := StandardMaterial3D.new()
	semi_mat.vertex_color_use_as_albedo = true
	semi_mat.vertex_color_is_srgb = true
	semi_mat.roughness = 0.50
	semi_mat.metallic = 0.0
	var metal_mat := StandardMaterial3D.new()
	metal_mat.vertex_color_use_as_albedo = true
	metal_mat.vertex_color_is_srgb = true
	metal_mat.roughness = 0.38
	metal_mat.metallic = 0.72

	var shadow_mat := StandardMaterial3D.new()
	var shadow_meshes_created := 0
	var surf_before := 0
	var surf_after := 0
	var buildings_processed := 0

	for ch in arch.get_children():
		if not (ch is Node3D) or _is_tree_node(ch) or ch is Label3D:
			continue
		var meshes := _collect_meshes(ch)
		for m in meshes:
			if not (m is MeshInstance3D):
				continue
			var mi := m as MeshInstance3D
			var src_mesh: Mesh = mi.mesh
			if src_mesh == null:
				continue
			buildings_processed += 1
			var sc := src_mesh.get_surface_count()
			surf_before += sc

			var shadow_st := SurfaceTool.new()
			shadow_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var has_shadow_tris := false

			var new_mesh := ArrayMesh.new()
			var new_overrides: Array[Material] = []
			var st_matte := SurfaceTool.new()
			st_matte.begin(Mesh.PRIMITIVE_TRIANGLES)
			var matte_has := false
			var st_semi := SurfaceTool.new()
			st_semi.begin(Mesh.PRIMITIVE_TRIANGLES)
			var semi_has := false
			var st_metal := SurfaceTool.new()
			st_metal.begin(Mesh.PRIMITIVE_TRIANGLES)
			var metal_has := false

			for s in sc:
				var src_mat: Material = src_mesh.surface_get_material(s)
				var ov_mat: Material = mi.get_surface_override_material(s)
				var active_mat: Material = ov_mat if ov_mat != null else src_mat
				var rname: String = src_mat.resource_name if src_mat != null else ""

				var arrays := src_mesh.surface_get_arrays(s)
				if arrays.is_empty():
					continue
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var idx: Variant = arrays[Mesh.ARRAY_INDEX]
				var has_idx := idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0

				# 1. Alimenter le maillage d'ombres local à cet immeuble (espace local =
				#    AABB compacte, préserve le frustum culling de chaque cascade).
				#    On exclut uniquement les intérieurs et petits produits en vitrine
				#    enfermés dans la coque opaque.
				if rname not in ["interieur", "produit_a", "produit_b", "produit_c", "produit_d"]:
					if has_idx:
						var iarr: PackedInt32Array = idx
						for k in iarr.size():
							shadow_st.add_vertex(verts[iarr[k]])
					else:
						for k in verts.size():
							shadow_st.add_vertex(verts[k])
					has_shadow_tris = true

				# 2. Fusionner les surfaces StandardMaterial3D unies sans texture.
				if rname in UNTEXTURED_ARCH_MATS and active_mat is StandardMaterial3D and (active_mat as StandardMaterial3D).albedo_texture == null:
					var sm := active_mat as StandardMaterial3D
					var is_met := sm.metallic >= 0.35
					var is_semi := (not is_met) and sm.roughness <= 0.62
					var st := st_metal if is_met else (st_semi if is_semi else st_matte)
					var col := sm.albedo_color
					var norms: Variant = arrays[Mesh.ARRAY_NORMAL]
					var has_n := norms is PackedVector3Array and (norms as PackedVector3Array).size() == verts.size()
					if has_idx:
						var iarr2: PackedInt32Array = idx
						for k in iarr2.size():
							var vi := iarr2[k]
							st.set_color(col)
							if has_n:
								st.set_normal((norms as PackedVector3Array)[vi])
							st.add_vertex(verts[vi])
					else:
						for vi in verts.size():
							st.set_color(col)
							if has_n:
								st.set_normal((norms as PackedVector3Array)[vi])
							st.add_vertex(verts[vi])
					if is_met:
						metal_has = true
					elif is_semi:
						semi_has = true
					else:
						matte_has = true
				else:
					new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
					new_overrides.append(active_mat)

			if matte_has:
				var m_arr := st_matte.commit_to_arrays()
				new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m_arr)
				new_overrides.append(solid_mat)
			if semi_has:
				var m_arr := st_semi.commit_to_arrays()
				new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m_arr)
				new_overrides.append(semi_mat)
			if metal_has:
				var m_arr := st_metal.commit_to_arrays()
				new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m_arr)
				new_overrides.append(metal_mat)

			mi.mesh = new_mesh
			for si in new_overrides.size():
				mi.set_surface_override_material(si, new_overrides[si])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			surf_after += new_mesh.get_surface_count()

			if has_shadow_tris:
				var smi := MeshInstance3D.new()
				smi.name = "OmbreUnifiee"
				var am := shadow_st.commit()
				am.surface_set_material(0, shadow_mat)
				smi.mesh = am
				smi.transform = mi.transform
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				mi.get_parent().add_child(smi)
				shadow_meshes_created += 1

	# Désactiver les ombres sur les Label3D d'enseignes (plaqués sur la façade).
	var labels_off := 0
	for ch in arch.get_children():
		if ch is Label3D:
			(ch as Label3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			labels_off += 1

	return {
		"immeubles_traites": buildings_processed,
		"surfaces_couleur_avant": surf_before,
		"surfaces_couleur_apres": surf_after,
		"maillages_ombre_crees": shadow_meshes_created,
		"enseignes_sans_ombre": labels_off,
	}


## Passe 4 : Regrouper les 25 arbres/palmiers de `architecture` par espèce en
## MultiMeshInstance3D (séparés par statut d'ombre : rue avec ombre, fond sans ombre).
func _opt4_arbres_multimesh() -> Dictionary:
	var arch: Node3D = _world.city.architecture
	if arch == null:
		return {}
	var buckets := {}
	var original_nodes := 0
	for ch in arch.get_children():
		if not (ch is Node3D) or not _is_tree_node(ch):
			continue
		for m in _collect_meshes(ch):
			if not (m is MeshInstance3D):
				continue
			var mi := m as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			original_nodes += 1
			var cast_s := mi.cast_shadow
			var key := "%d:%d" % [mi.mesh.get_instance_id(), cast_s]
			if not buckets.has(key):
				var cloned_mesh: Mesh = mi.mesh.duplicate()
				for s in cloned_mesh.get_surface_count():
					var ov := mi.get_surface_override_material(s)
					if ov != null:
						cloned_mesh.surface_set_material(s, ov)
				buckets[key] = {
					"mesh": cloned_mesh,
					"cast_shadow": cast_s,
					"transforms": [],
				}
			(buckets[key]["transforms"] as Array).append(mi.global_transform)
			mi.visible = false

	var created_mm := 0
	for key: String in buckets:
		var b: Dictionary = buckets[key]
		var tlist: Array = b["transforms"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b["mesh"] as Mesh
		mm.instance_count = tlist.size()
		for i in tlist.size():
			mm.set_instance_transform(i, tlist[i] as Transform3D)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "ArbresLot_%d" % created_mm
		mmi.multimesh = mm
		mmi.cast_shadow = int(b["cast_shadow"])
		arch.add_child(mmi)
		_groupes["arbres"].append(mmi)
		created_mm += 1
	return {
		"arbres_noeuds_avant": original_nodes,
		"multimesh_arbres_apres": created_mm,
	}


func _freeze_animations(node: Node) -> void:
	if node is AnimationPlayer:
		(node as AnimationPlayer).pause()
	if node != _world and node.get_script() != null:
		node.set_process(false)
		node.set_physics_process(false)
	for ch in node.get_children():
		_freeze_animations(ch)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var packed: PackedScene = load("res://main.tscn")
	_world = packed.instantiate() as Node3D
	root.add_child(_world)

	# Laisser world._ready() et une courte chauffe s'initialiser puis figer acteurs
	# et animations pour que les captures AVANT/APRES soient aux exactes memes poses.
	for _i in 6:
		await process_frame
	_world.set_physics_process(false)
	_world.set_process(false)
	_freeze_animations(_world)
	if _world.hud != null:
		_world.hud.visible = false
	_camera = _world.camera

	# Pré-chauffer SDFGI (qualité Moyenne) avant toute capture afin que l'éclairage
	# indirect soit déjà stabilisé sur AVANT comme sur APRÈS.
	_set_quality(1)
	var v_init := VUES_PRINCIPALES[0]
	_set_time_and_camera(int(v_init["minute"]), v_init["pos"] as Vector3, v_init["cible"] as Vector3)
	for _i in 24:
		await process_frame

	_classify_scene()

	_report["environnement"] = {
		"godot": Engine.get_version_info()["string"],
		"rendu": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"cpu": OS.get_processor_name(),
		"resolution": "%dx%d" % [root.size.x, root.size.y],
		"headless": DisplayServer.get_name() == "headless",
	}

	print("[T-223] Inventaire initial...")
	_report["inventaire_avant"] = _inventory_all()

	# 1. Mesures par groupe (qualité Basse et Moyenne, vue trottoir droit jour + nuit)
	var mesures_groupes := {}
	for q in QUALITES_TESTEES:
		var q_name := NOMS_QUALITE[q]
		_set_quality(q)
		mesures_groupes[q_name] = {}
		for vue_idx in [0, 2]: # jour + nuit sur trottoir droit
			var v := VUES_PRINCIPALES[vue_idx]
			_set_time_and_camera(int(v["minute"]), v["pos"] as Vector3, v["cible"] as Vector3)
			var base := await _measure_frames(_frames_chauffe, _frames_mesure)
			var ablations := {"reference": base}

			# Couper chaque groupe un par un
			for g_name: String in ["facades", "sol", "etals", "arbres", "cables", "pietons", "vehicules"]:
				var saved := _set_group_visible(g_name, false)
				var m := await _measure_frames(3, 8)
				_restore_visible(saved)
				ablations["sans_" + g_name] = m

			# Couper les ombres du soleil
			var prev_sh: bool = _world.sun.shadow_enabled
			_world.sun.shadow_enabled = false
			ablations["sans_ombres"] = await _measure_frames(3, 8)
			_world.sun.shadow_enabled = prev_sh

			# Décor seul (sans piétons ni véhicules) avec et sans ombres
			var sv_p := _set_group_visible("pietons", false)
			var sv_v := _set_group_visible("vehicules", false)
			ablations["decor_seul"] = await _measure_frames(3, 8)
			_world.sun.shadow_enabled = false
			ablations["decor_seul_sans_ombres"] = await _measure_frames(3, 8)
			_world.sun.shadow_enabled = prev_sh
			_restore_visible(sv_p)
			_restore_visible(sv_v)

			mesures_groupes[q_name][v["id"]] = ablations
			print("[T-223] Groupes %s / %s : ref=%d appels, %d tris, gpu=%.2f ms" % [
				q_name, v["id"], base["appels"], base["triangles"], base["gpu_ms"]])
	_report["mesures_par_groupe"] = mesures_groupes

	# 2. Captures et mesures AVANT aux 3 vues principales (Basse + Moyenne) + témoin inchangé
	var avant_vues := {}
	var temoins := {}
	for q in QUALITES_TESTEES:
		var q_name := NOMS_QUALITE[q]
		_set_quality(q)
		var q_warm := 16 if q >= 1 else _frames_chauffe
		avant_vues[q_name] = {}
		for v in VUES_PRINCIPALES:
			_set_time_and_camera(int(v["minute"]), v["pos"] as Vector3, v["cible"] as Vector3)
			var m := await _measure_frames(q_warm, _frames_mesure)
			var png_name := "avant_%s_%s.png" % [q_name.to_lower(), v["id"]]
			m["capture"] = await _save_capture(png_name)
			avant_vues[q_name][v["id"]] = m
			if v["id"] == "trottoir_droit_jour":
				for _k in 8:
					await process_frame
				var t_name := "temoin_%s_%s.png" % [q_name.to_lower(), v["id"]]
				temoins[q_name] = await _save_capture(t_name)
			print("[T-223] AVANT %s / %s : %d appels, %d tris, cpu=%.2f ms, gpu=%.2f ms" % [
				q_name, v["id"], m["appels"], m["triangles"], m["rs_cpu_ms"], m["gpu_ms"]])
	_report["temoins"] = temoins

	_set_quality(1)
	var parcours_avant_moy := await _run_parcours(600)
	_set_quality(0)
	var parcours_avant_bas := await _run_parcours(600)
	print("[T-223] Parcours 20 vues AVANT : Basse=%.1f appels, Moyenne=%.1f appels" % [
		parcours_avant_bas["appels_moy"], parcours_avant_moy["appels_moy"]])

	# 3. Appliquer les 4 passes d'allègement du décor et mesurer l'impact incrémental
	_set_quality(1)
	var v0 := VUES_PRINCIPALES[0]
	_set_time_and_camera(int(v0["minute"]), v0["pos"] as Vector3, v0["cible"] as Vector3)

	var etapes := {}
	var r1 := _opt1_ombres_decor()
	etapes["opt1_ombres_decor"] = {"details": r1, "moyenne_jour": await _measure_frames(4, 10)}
	var r2 := _opt2_fusion_lots_city()
	etapes["opt2_fusion_lots_city"] = {"details": r2, "moyenne_jour": await _measure_frames(4, 10)}
	var r3 := _opt3_facades_et_ombres()
	etapes["opt3_facades_et_ombres"] = {"details": r3, "moyenne_jour": await _measure_frames(4, 10)}
	var r4 := _opt4_arbres_multimesh()
	etapes["opt4_arbres_multimesh"] = {"details": r4, "moyenne_jour": await _measure_frames(4, 10)}
	_report["etapes_allegement"] = etapes
	_report["inventaire_apres"] = _inventory_all()

	# 4. Captures et mesures APRÈS aux EXACTES mêmes places + parcours 20 vues
	var apres_vues := {}
	for q in QUALITES_TESTEES:
		var q_name := NOMS_QUALITE[q]
		_set_quality(q)
		var q_warm := 18 if q >= 1 else _frames_chauffe
		apres_vues[q_name] = {}
		for v in VUES_PRINCIPALES:
			_set_time_and_camera(int(v["minute"]), v["pos"] as Vector3, v["cible"] as Vector3)
			var m := await _measure_frames(q_warm, _frames_mesure)
			var png_name := "apres_%s_%s.png" % [q_name.to_lower(), v["id"]]
			m["capture"] = await _save_capture(png_name)
			apres_vues[q_name][v["id"]] = m
			print("[T-223] APRES %s / %s : %d appels, %d tris, cpu=%.2f ms, gpu=%.2f ms" % [
				q_name, v["id"], m["appels"], m["triangles"], m["rs_cpu_ms"], m["gpu_ms"]])

	_set_quality(1)
	var parcours_apres_moy := await _run_parcours(600)
	_set_quality(0)
	var parcours_apres_bas := await _run_parcours(600)
	print("[T-223] Parcours 20 vues APRES : Basse=%.1f appels, Moyenne=%.1f appels" % [
		parcours_apres_bas["appels_moy"], parcours_apres_moy["appels_moy"]])

	# Mesure décor seul APRÈS pour isoler le gain exact sur la ville (hors piétons/trafic)
	var decor_seul_apres := {}
	var sv_p2 := _set_group_visible("pietons", false)
	var sv_v2 := _set_group_visible("vehicules", false)
	for q in QUALITES_TESTEES:
		var q_name := NOMS_QUALITE[q]
		_set_quality(q)
		_set_time_and_camera(int(v0["minute"]), v0["pos"] as Vector3, v0["cible"] as Vector3)
		decor_seul_apres[q_name] = await _measure_frames(6, 16)
	_restore_visible(sv_p2)
	_restore_visible(sv_v2)

	_report["comparaison_vues"] = {"avant": avant_vues, "apres": apres_vues}
	_report["decor_seul_apres"] = decor_seul_apres
	_report["parcours_20_vues"] = {
		"Basse": {"avant": parcours_avant_bas, "apres": parcours_apres_bas},
		"Moyenne": {"avant": parcours_avant_moy, "apres": parcours_apres_moy},
	}
	_report["duree_totale_s"] = snappedf(float(Time.get_ticks_msec() - t0) / 1000.0, 0.1)

	var json_path := _out_dir.path_join("mesures.json")
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(_report, "\t"))
	f.close()
	print("[T-223] Rapport écrit : %s (%.1f s)" % [json_path, _report["duree_totale_s"]])
	quit(0)
