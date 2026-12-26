extends SceneTree
## Kit de Douala, soleil et réglages F2 associés, dans la scène réelle.
const Config = preload("res://game_config.gd")
const Soleil = preload("res://soleil.gd")
const Weather = preload("res://weather.gd")
const Architecture = preload("res://architecture/architecture.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func passage(jour: int, debut: int, fin: int, lever: bool) -> int:
	# Bord supérieur du disque et réfraction : -0,833 degré.
	for m in range(debut,fin):
		if (float(Soleil.position(jour,m).hauteur)>-.833)==lever:
			return m
	return -1

func run() -> void:
	# Horaires de référence 2026 pour Douala : weatherspark.com.
	check(absi(passage(300,300,480,true)-365)<=3 and absi(passage(36,300,480,true)-396)<=3,"levers extrêmes, 06:05 et 06:36")
	check(absi(passage(313,1000,1200,false)-1083)<=3 and absi(passage(200,1000,1200,false)-1117)<=3,"couchers extrêmes, 18:03 et 18:37")
	check(Soleil.mois(1)==0 and Soleil.mois(32)==1 and Soleil.mois(365)==11,"mois du calendrier")
	check(Soleil.chance_par_episode(227,180)>Soleil.chance_par_episode(359,180)*4.0,"août bien plus pluvieux que décembre")
	var saison := Weather.defaults()
	saison.season = true
	var pluies := {15:0,227:0}
	for depart in pluies:
		saison.start_day = depart
		for episode in 160:
			if Weather.new().target(episode,saison)>0.0:
				pluies[depart] += 1
	check(pluies[227]>pluies[15]*3,"météo saisonnière reliée au jour de départ")

	var fichiers := DirAccess.get_files_at(Architecture.MODELES)
	var glb := 0
	var incorrects: Array[String] = []
	for fichier in fichiers:
		if not fichier.ends_with(".glb"):
			continue
		glb += 1
		var instance: Node = load(Architecture.MODELES+fichier).instantiate()
		var maillages := instance.find_children("*","MeshInstance3D",true,false)
		if instance is MeshInstance3D:
			maillages.append(instance)
		var triangles := 0
		for noeud in maillages:
			for i in noeud.mesh.get_surface_count():
				triangles += int(noeud.mesh.surface_get_array_index_len(i)/3.0)
				if noeud.mesh.surface_get_material(i)==null or noeud.mesh.surface_get_material(i).resource_name.is_empty():
					incorrects.append(fichier+" matière")
			if fichier.get_basename() in ["palmier_a","palmier_b","bananier","tour_bureaux_vitree"]:
				continue # Habillés sans ce rang : palmes continues, mur-rideau tramé.
			for i in noeud.mesh.get_surface_count():
				var matiere: Material = noeud.mesh.surface_get_material(i)
				if matiere==null or not (matiere.resource_name in Architecture.VITRES+["interieur","panneau","feuille"]):
					continue
				# Les shaders de fenêtre et de feuille lisent un rang tous les quatre sommets.
				var indices: PackedInt32Array = noeud.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
				for t in range(0,indices.size(),3):
					if indices[t]>>2!=indices[t+1]>>2 or indices[t]>>2!=indices[t+2]>>2:
						incorrects.append(fichier+" ordre des sommets "+matiere.resource_name)
						break
		if maillages.is_empty() or triangles<50 or triangles>30000:
			incorrects.append(fichier+" "+str(triangles))
		instance.free()
	check(glb==25 and incorrects.is_empty(),"25 modèles importés, matières nommées, 30 000 triangles au plus "+str(incorrects))

	var ancien := Config.defaults()
	ancien.erase("architecture")
	ancien.weather.erase("start_day")
	ancien.weather.erase("season")
	var config := Config.new()
	check(config.apply(ancien) and config.data.architecture.signs==Config.DEFAULT_SIGNS,"ancien profil v2 complété sans perte")
	var faux := config.data.duplicate(true)
	faux.architecture.signs[0] = ""
	check(not config.apply(faux),"enseigne vide refusée")
	faux = config.data.duplicate(true)
	faux.architecture.grime = 1.4
	check(not config.apply(faux),"usure hors limites refusée")

	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	for _i in 6:
		await physics_frame
	var archi = world.city.architecture
	check(archi!=null and archi.panneaux.size()==17,"17 immeubles et leurs enseignes en place")
	var surfaces_avant := 0
	var surfaces_apres := 0
	for source: Mesh in archi._maillages:
		var parts: Array = archi._maillages[source]
		if parts[1]!=null:
			surfaces_avant += source.get_surface_count()
			surfaces_apres += parts[0].get_surface_count()+parts[1].get_surface_count()
	check(surfaces_avant>0 and surfaces_apres<surfaces_avant*.75,"petites pièces réunies : %d surfaces au lieu de %d" % [surfaces_apres,surfaces_avant])
	var ordinaire: ShaderMaterial = archi._vitres.get("vitre_a:bureaux")
	var tour: Array = archi._vitres.keys().filter(func(c: String) -> bool: return c.ends_with(":bureaux:tour"))
	check(ordinaire!=null and ordinaire.get_shader_parameter("trame")==0.0 and not tour.is_empty() and tour.all(func(c: String) -> bool: return c.begins_with("interieur") or archi._vitres[c].get_shader_parameter("trame")==1.0),"trame de mur-rideau réservée à la tour")
	archi.regler_rendu(0,false,.2)
	var bas: bool = archi._petites.all(func(n: MeshInstance3D) -> bool: return n.visibility_range_end>0.0 and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	bas = bas and archi._vitres.values().all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter("detail")==0.0)
	archi.regler_rendu(3,true,.55)
	var haut: bool = archi._petites.all(func(n: MeshInstance3D) -> bool: return n.visibility_range_end==0.0 and n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	check(not archi._petites.is_empty() and bas and haut,"qualité basse allégée, qualité ultra complète")
	var textes: Array = archi.panneaux.map(func(p: Label3D) -> String: return p.text)
	textes.sort()
	var attendus := Config.DEFAULT_SIGNS.duplicate()
	attendus.sort()
	check(textes==attendus,"chaque enseigne configurée apparaît une fois")
	var tournees := true
	for panneau: Label3D in archi.panneaux:
		# Une enseigne regarde la chaussée (x = 0) et reste devant sa façade.
		if panneau.global_basis.z.x*signf(panneau.global_position.x)>-.9 or absf(panneau.global_position.x)>9.65 or absf(panneau.global_position.x)<8.9:
			tournees = false
	check(tournees,"enseignes tournées vers la rue, devant les façades")
	world.toggle_config_editor()
	world.config_editor.sign_fields[4].text = "PAPETERIE DU WOURI"
	world.config_editor.architecture_fields.grime.value = 20
	world.config_editor._submit()
	check(archi.panneaux.any(func(p: Label3D) -> bool: return p.text=="PAPETERIE DU WOURI"),"enseigne modifiée depuis F2 sans relancer")
	check(is_equal_approx(archi._facades.values()[0].get_shader_parameter("encrassement"),.2),"usure modifiée depuis F2")

	world.configuration.data.weather.mode = "clear"
	var regler_heure := func(minute: int) -> void:
		world.clock_anchor_minute = minute
		world.clock_anchor_elapsed = world.time_elapsed
		world.lighting_minute = -1
		world.update_daylight()
	regler_heure.call(8*60)
	check(world.sun.basis.z.x>.5,"soleil à l'est le matin")
	regler_heure.call(17*60)
	check(world.sun.basis.z.x<-.5 and world.sun.light_color.b<.8,"soleil à l'ouest et doré le soir")
	regler_heure.call(13*60)
	check(float(archi._vitres["vitre_a:commerces"].get_shader_parameter("allumage"))==0.0,"fenêtres éteintes le jour")
	regler_heure.call(20*60)
	check(float(archi._vitres["vitre_a:commerces"].get_shader_parameter("allumage"))>.3,"fenêtres allumées le soir")
	world.conditions.schedule_event("commerces","power",20*60,30)
	regler_heure.call(20*60+5)
	check(float(archi._vitres["vitre_a:commerces"].get_shader_parameter("allumage"))==0.0 and float(archi._vitres["vitre_a:bureaux"].get_shader_parameter("allumage"))>.3,"coupure limitée au secteur")
	world.configuration.data.weather.mode = "storm"
	regler_heure.call(12*60)
	check(float(archi._facades.values()[0].get_shader_parameter("humidite"))>.4,"façades mouillées par la pluie")
	world.queue_free()
	await process_frame

	var leger = load("res://city.gd").new()
	root.add_child(leger)
	leger.build()
	check(leger.architecture==null and leger.get_child_count()>20,"décor léger d'origine toujours disponible")
	leger.queue_free()
	await process_frame
	print("BILAN ARCHITECTURE ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)
