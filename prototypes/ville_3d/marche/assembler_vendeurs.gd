extends SceneTree
## Fabrique les figures lointaines des vendeurs : pose figée, couleur prise
## dans les textures. Robe et foulard forment une seconde surface, pour changer de pagne. À relancer si un personnage change :
## xvfb-run -a godot --path prototypes/ville_3d --script res://marche/assembler_vendeurs.gd
const Personnage = preload("res://personnage_realiste.gd")
const TRIANGLES_MIN := [2200,1100]
var sans_tabouret := false

func _initialize() -> void:
	fabriquer.call_deferred()

func fabriquer() -> void:
	var marche: GDScript = load("res://marche/marche.gd")
	DirAccess.make_dir_recursive_absolute("res://marche/vendeurs")
	var faits := {}
	for genre: Dictionary in marche.GENRES.values():
		for modele: String in genre.vendeur[3]:
			var cle := [modele,genre.vendeur[2]]
			if not faits.has(cle):
				faits[cle] = true
				await _figer(modele,genre.vendeur[2],marche.LOINTAINS % cle)
	quit()

func _figer(modele: String, geste: String, sortie: String) -> void:
	var personne := Personnage.new()
	root.add_child(personne)
	personne.installer(modele)
	personne.jouer(StringName(geste),0.0)
	# Toujours la même pose : le jeu peut varier les gestes d'une personne à l'autre.
	personne.lecteur.play(StringName(geste),0.0)
	personne.lecteur.seek(.6,true)
	personne.lecteur.pause()
	if sans_tabouret:
		personne.tabouret.visible = false
	for _i in 3:
		await process_frame
	var final := ImporterMesh.new()
	for tissu in 2:
		_ajouter_surface(final,personne,modele,tissu)
	final.generate_lods(60.0,60.0,[])
	var fini := final.get_mesh()
	ResourceSaver.save(fini,sortie,ResourceSaver.FLAG_COMPRESS)
	var total := 0
	for i in fini.get_surface_count():
		total += fini.surface_get_array_index_len(i)/3
	print("%s : %d triangles, %d surface(s), hauteur %.2f" % [sortie,total,fini.get_surface_count(),fini.get_aabb().end.y])
	personne.free()

## Matière du modèle, avant tout shader d'apparence : c'est elle qui porte la texture.
func _matiere(maille: MeshInstance3D, s: int) -> Material:
	var matiere := maille.mesh.surface_get_material(s)
	return matiere if matiere!=null else maille.get_active_material(s)

func _ajouter_surface(final: ImporterMesh, personne: Node3D, modele: String, tissu: int) -> void:
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var reperes := PackedVector2Array()
	var indices := PackedInt32Array()
	for maille: MeshInstance3D in personne.find_children("*","MeshInstance3D",true,false):
		if not maille.is_visible_in_tree() or maille.name.contains("teeth") or maille.name.contains("tongue") or maille.name.contains("lashes"):
			continue
		# La figure éloignée du personnage double son corps ; la barbe allégée suffit de loin.
		if maille.name=="Figure_eloignee" or (maille.name.ends_with("_barbe") and personne.find_child(maille.name+"_loin",true,false)!=null):
			continue
		var origine := _matiere(maille,0)
		var nom := origine.resource_name
		var corsage := nom.ends_with("_tunic")
		if int(load("res://marche/marche.gd").en_pagne(origine))!=tissu:
			continue
		var pose: Mesh = maille.bake_mesh_from_current_skeleton_pose() if maille.skin!=null else maille.mesh
		var place := personne.global_transform.affine_inverse()*maille.global_transform
		for s in pose.get_surface_count():
			var d := pose.surface_get_arrays(s)
			var matiere := _matiere(maille,s) as BaseMaterial3D
			var image: Image = null
			if matiere!=null and matiere.albedo_texture!=null:
				image = matiere.albedo_texture.get_image()
				if image.is_compressed():
					image.decompress()
			var debut := points.size()
			for i: int in d[Mesh.ARRAY_VERTEX].size():
				points.append(place*d[Mesh.ARRAY_VERTEX][i])
				normales.append((place.basis*d[Mesh.ARRAY_NORMAL][i]).normalized())
				var c := matiere.albedo_color if matiere!=null else Color.GRAY
				if image!=null and d[Mesh.ARRAY_TEX_UV]!=null:
					var uv: Vector2 = d[Mesh.ARRAY_TEX_UV][i]
					var lu := image.get_pixel(int(fposmod(uv.x,1.0)*(image.get_width()-1)),int(fposmod(uv.y,1.0)*(image.get_height()-1)))
					c = Color(c.r*lu.r,c.g*lu.g,c.b*lu.b)
				couleurs.append(Color(c.r,c.g,c.b,1))
				reperes.append(d[Mesh.ARRAY_TEX_UV][i]*(load("res://marche/marche.gd").CORSAGE if corsage else 1.0) if d[Mesh.ARRAY_TEX_UV]!=null else Vector2.ZERO)
			if d[Mesh.ARRAY_INDEX]!=null:
				for i: int in d[Mesh.ARRAY_INDEX]:
					indices.append(debut+i)
			else:
				for i in range(debut,points.size()):
					indices.append(i)
	if points.is_empty():
		return
	var donnees := []
	donnees.resize(Mesh.ARRAY_MAX)
	donnees[Mesh.ARRAY_VERTEX] = points
	donnees[Mesh.ARRAY_NORMAL] = normales
	donnees[Mesh.ARRAY_COLOR] = couleurs
	donnees[Mesh.ARRAY_INDEX] = indices
	if tissu==1:
		# Sans ces repères, les deux bords d'une couture seraient soudés et le motif s'étirerait.
		donnees[Mesh.ARRAY_TEX_UV] = reperes
	var brut := ImporterMesh.new()
	brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,donnees)
	brut.generate_lods(60.0,60.0,[])
	var choisi := indices
	for l in brut.get_surface_lod_count(0):
		var niveau := brut.get_surface_lod_indices(0,l)
		if niveau.size()/3<TRIANGLES_MIN[tissu]:
			break
		choisi = niveau
	# Ne garder que les sommets utilisés par le niveau choisi.
	var rang := {}
	var fin := []
	fin.resize(Mesh.ARRAY_MAX)
	var p2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	var u2 := PackedVector2Array()
	var i2 := PackedInt32Array()
	for i in choisi:
		if not rang.has(i):
			rang[i] = p2.size()
			p2.append(points[i])
			n2.append(normales[i])
			c2.append(couleurs[i])
			u2.append(reperes[i])
		i2.append(rang[i])
	fin[Mesh.ARRAY_VERTEX] = p2
	fin[Mesh.ARRAY_NORMAL] = n2
	fin[Mesh.ARRAY_INDEX] = i2
	var matiere := StandardMaterial3D.new()
	matiere.roughness = .85
	matiere.resource_name = modele+("_tissu" if tissu==1 else "_figure")
	if tissu==1:
		fin[Mesh.ARRAY_TEX_UV] = u2
	else:
		fin[Mesh.ARRAY_COLOR] = c2
		matiere.vertex_color_use_as_albedo = true
		matiere.vertex_color_is_srgb = true
	final.add_surface(Mesh.PRIMITIVE_TRIANGLES,fin,[],{},matiere)
