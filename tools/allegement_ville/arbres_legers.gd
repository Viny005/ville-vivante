extends SceneTree
## Fabrique en mémoire une version éloignée des arbres d'Akwa, la contrôle et la photographie (T-223).
##   godot --path prototypes/ville_3d --script <chemin absolu>/tools/allegement_ville/arbres_legers.gd --quit-after 3000 -- <dossier de sortie absolu>
## Sans affichage (--headless), seuls les contrôles chiffrés sont faits. Aucun fichier du jeu n'est modifié.
##
## Les feuilles sont de petites pièces détachées. On en garde une partie, tirée au
## sort de façon répétable, et on les agrandit pour conserver la masse du houppier.

const ARBRES := ["manguier_a","manguier_b","palmier_a","palmier_b"]
## Part des feuilles conservées au loin.
const PART := 0.18
## Au-delà, les feuilles agrandies se remarqueraient.
const AGRANDISSEMENT_MAX := 2.2
const DISTANCES := [25.0,45.0]
const GRAINE := 22307
var _reussis := 0
var _echecs := 0

func _initialize() -> void:
	_lancer.call_deferred()

func _verifier(ok: bool, message: String) -> void:
	if ok:
		_reussis += 1
		print("OK • ",message)
	else:
		_echecs += 1
		printerr("ECHEC • ",message)

## Rend un maillage neuf : surface « feuille » éclaircie, autres surfaces intactes, même ordre.
static func alleger(source: Mesh, part: float) -> ArrayMesh:
	var resultat := ArrayMesh.new()
	for s in source.get_surface_count():
		var matiere := source.surface_get_material(s)
		var tableaux := source.surface_get_arrays(s)
		if matiere!=null and matiere.resource_name=="feuille":
			tableaux = _eclaircir(tableaux,part)
		resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tableaux)
		resultat.surface_set_material(s,matiere)
	return resultat

static func _racine(parents: PackedInt32Array, sommet: int) -> int:
	while parents[sommet]!=sommet:
		sommet = parents[sommet]
	return sommet

## Regroupe les triangles qui partagent un sommet : une feuille = une pièce.
static func _pieces(indices: PackedInt32Array, sommets: int) -> Array:
	var parents := PackedInt32Array()
	parents.resize(sommets)
	for i in sommets:
		parents[i] = i
	for t in range(0,indices.size(),3):
		var a := _racine(parents,indices[t])
		for k in [1,2]:
			var b := _racine(parents,indices[t+k])
			if a!=b:
				parents[maxi(a,b)] = mini(a,b)
				a = mini(a,b)
	var par_racine := {}
	for t in range(0,indices.size(),3):
		var r := _racine(parents,indices[t])
		if not par_racine.has(r):
			par_racine[r] = []
		par_racine[r].append(t)
	return par_racine.values()

static func _eclaircir(source: Array, part: float) -> Array:
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var pieces := _pieces(indices,points.size())
	var tailles := pieces.map(func(p: Array) -> int: return p.size())
	tailles.sort()
	var limite: int = int(tailles[int(tailles.size()/2.0)])*3
	# Une grande pièce (nervure) porte la silhouette : toujours gardée, jamais agrandie.
	var grandes := pieces.filter(func(p: Array) -> bool: return p.size()>limite)
	var petites := pieces.filter(func(p: Array) -> bool: return p.size()<=limite)
	var rng := RandomNumberGenerator.new()
	rng.seed = GRAINE
	for i in range(petites.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var echange: Array = petites[i]
		petites[i] = petites[j]
		petites[j] = echange
	var gardees := clampi(ceili(petites.size()*part),1,petites.size())
	var facteur := minf(sqrt(float(petites.size())/gardees),AGRANDISSEMENT_MAX)

	var origines := PackedInt32Array()
	var places := PackedVector3Array()
	var nouveaux := PackedInt32Array()
	for rang in grandes.size()+gardees:
		var grande: bool = rang<grandes.size()
		var piece: Array = grandes[rang] if grande else petites[rang-grandes.size()]
		var table := {}
		var centre := Vector3.ZERO
		for t: int in piece:
			for k in 3:
				var ancien := indices[t+k]
				if not table.has(ancien):
					table[ancien] = origines.size()
					origines.append(ancien)
					centre += points[ancien]
				nouveaux.append(table[ancien])
		centre /= table.size()
		for ancien: int in table:
			places.append(points[ancien] if grande else centre+(points[ancien]-centre)*facteur)

	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = places
	tableaux[Mesh.ARRAY_INDEX] = nouveaux
	if source[Mesh.ARRAY_NORMAL]!=null:
		var normales := PackedVector3Array()
		for o in origines:
			normales.append(source[Mesh.ARRAY_NORMAL][o])
		tableaux[Mesh.ARRAY_NORMAL] = normales
	if source[Mesh.ARRAY_TEX_UV]!=null:
		var uv := PackedVector2Array()
		for o in origines:
			uv.append(source[Mesh.ARRAY_TEX_UV][o])
		tableaux[Mesh.ARRAY_TEX_UV] = uv
	if source[Mesh.ARRAY_TANGENT]!=null:
		var tangentes := PackedFloat32Array()
		for o in origines:
			for k in 4:
				tangentes.append(source[Mesh.ARRAY_TANGENT][o*4+k])
		tableaux[Mesh.ARRAY_TANGENT] = tangentes
	return tableaux

static func triangles(maillage: Mesh) -> int:
	var total := 0
	for s in maillage.get_surface_count():
		total += int(maillage.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3.0)
	return total

func _maille(noeud: Node) -> MeshInstance3D:
	if noeud is MeshInstance3D:
		return noeud
	var trouvees := noeud.find_children("*","MeshInstance3D",true,false)
	return trouvees[0] if not trouvees.is_empty() else null

func _lancer() -> void:
	var arguments := OS.get_cmdline_user_args()
	var affichage := DisplayServer.get_name()!="headless"
	if affichage and (arguments.is_empty() or DirAccess.make_dir_recursive_absolute(arguments[0])!=OK):
		printerr("Erreur : donner un dossier de sortie absolu après --")
		quit(1)
		return
	# Même habillage que dans le jeu.
	var kit: Node3D = load("res://architecture/architecture.gd").new()
	root.add_child(kit)
	var camera := Camera3D.new()
	camera.fov = 70
	root.add_child(camera)
	camera.make_current()
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-48,-34,0)
	soleil.shadow_enabled = true
	root.add_child(soleil)
	var reglage := Environment.new()
	reglage.background_mode = Environment.BG_COLOR
	reglage.background_color = Color("#98aeba")
	reglage.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	reglage.ambient_light_color = Color("#d5d9d3")
	reglage.ambient_light_energy = .66
	var monde := WorldEnvironment.new()
	monde.environment = reglage
	root.add_child(monde)

	var releve := {}
	for nom: String in ARBRES:
		var complet: Node3D = kit.poser(nom,Vector3.ZERO,0.0,Color.WHITE)
		var leger: Node3D = kit.poser(nom,Vector3.ZERO,0.0,Color.WHITE)
		if complet==null or leger==null or _maille(complet)==null:
			_verifier(false,nom+" : modèle lisible")
			continue
		var original := _maille(complet).mesh
		var maille := _maille(leger)
		var habits: Array[Material] = []
		for s in original.get_surface_count():
			habits.append(maille.get_surface_override_material(s))
		maille.mesh = alleger(original,PART)
		for s in habits.size():
			maille.set_surface_override_material(s,habits[s])
		var avant := triangles(original)
		var apres := triangles(maille.mesh)
		_verifier(apres<avant*.35,"%s : %d triangles, puis %d" % [nom,avant,apres])
		_verifier(maille.mesh.get_surface_count()==original.get_surface_count(),nom+" : mêmes surfaces, dans le même ordre")
		var ecart := (maille.mesh.get_aabb().size-original.get_aabb().size).abs()
		_verifier(maxf(ecart.x,maxf(ecart.y,ecart.z))<.6,"%s : silhouette conservée, écart %s m" % [nom,ecart])
		_verifier(triangles(alleger(original,PART))==apres,nom+" : résultat répétable")
		releve[nom] = {"triangles_avant":avant,"triangles_apres":apres}
		if affichage:
			await _photographier(nom,complet,leger,camera,original.get_aabb(),arguments[0],releve[nom])
		complet.free()
		leger.free()
	if affichage:
		var fichier := FileAccess.open(arguments[0].path_join("arbres_legers.json"),FileAccess.WRITE)
		_verifier(fichier!=null,"relevé écrit")
		if fichier!=null:
			fichier.store_string(JSON.stringify(releve,"  ")+"\n")
			fichier.close()
	else:
		print("NON VERIFIE • images : demande un affichage")
	print("BILAN ARBRES LEGERS ",_reussis," réussis / ",_echecs," échecs")
	quit(1 if _echecs>0 else 0)

func _photographier(nom: String, complet: Node3D, leger: Node3D, camera: Camera3D, boite: AABB, sortie: String, releve: Dictionary) -> void:
	var cible := boite.get_center()
	for distance: float in DISTANCES:
		camera.look_at_from_position(Vector3(cible.x,1.7,cible.z+distance),cible,Vector3.UP)
		for version: String in ["complet","leger"]:
			complet.visible = version=="complet"
			leger.visible = version=="leger"
			for _i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			var cle := "%s_%dm" % [version,int(distance)]
			var image := root.get_texture().get_image()
			_verifier(image.save_png(sortie.path_join("%s_%s.png" % [nom,cle]))==OK,"image %s %s" % [nom,cle])
			# Primitives réellement dessinées, ombres comprises, après la simplification automatique.
			releve[cle] = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
