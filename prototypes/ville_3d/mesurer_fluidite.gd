extends SceneTree
## Mesure la fluidité des quatre qualités graphiques sur l'ordinateur du joueur.
## godot --path prototypes/ville_3d --script res://mesurer_fluidite.gd -- --verify
## Options après « -- » : --images=120 (images mesurées par qualité), --attente=60,
## --qualites=0,2 (seulement ces niveaux).
## --postes : compte plutôt les appels de dessin de chaque poste (passants,
## habitants, circulation, protagonistes), en qualité moyenne, rue de jour.
## Les réglages enregistrés ne sont ni lus ni modifiés grâce à --verify.
const Rendu = preload("res://rendu.gd")
const RAPPORT := "user://fluidite.txt"
## Nom, minute, météo, orientation, inclinaison, position au sol.
const VUES := [["rue de jour",600,"clear",0.0,-.08,Vector2(6.2,35)],["pluie de nuit",1200,"storm",.5,-.05,Vector2(6.2,20)]]
var images := 120
var attente := 60
var niveaux: Array = [0,1,2,3]

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--images="):
			images = maxi(1,int(argument.get_slice("=",1)))
		if argument.begins_with("--attente="):
			attente = maxi(1,int(argument.get_slice("=",1)))
		if argument.begins_with("--qualites="):
			niveaux = Array(argument.get_slice("=",1).split(",")).map(func(n: String) -> int: return clampi(int(n),0,3))
	if "--postes" in OS.get_cmdline_user_args():
		compter_postes.call_deferred()
	else:
		mesurer.call_deferred()

func mesurer() -> void:
	var lignes: Array[String] = []
	var logiciel := RenderingServer.get_video_adapter_type()==RenderingDevice.DEVICE_TYPE_CPU
	lignes.append("Carte : %s, fenêtre %s, %s" % [RenderingServer.get_video_adapter_name(),root.size,Time.get_datetime_string_from_system()])
	if logiciel:
		lignes.append("Rendu par le processeur : ces durées ne disent rien de la fluidité réelle, seul l'écart entre qualités compte.")
	lignes.append("vue ; qualité ; images/s ; pire image (ms) ; processeur (ms) ; carte graphique (ms) ; appels ; triangles ; mémoire vidéo (Mo)")
	var monde = load("res://main.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	var vue := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vue,true)
	for reglage: Array in VUES:
		for niveau: int in niveaux:
			# Même départ pour chaque qualité ; circulation, passants et pluie continuent.
			_placer(monde,reglage)
			var valeurs := Rendu.defaults()
			valeurs.qualite = niveau
			monde.rendu.regler(valeurs)
			monde.rendu.actualiser(reglage[1])
			# Sans ces deux lignes, on mesurerait l'écran et non le jeu.
			Engine.max_fps = 0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			for _i in attente:
				await process_frame
			var total := 0
			var pire := 0
			var processeur := 0.0
			var graphique := 0.0
			for _i in images:
				var debut := Time.get_ticks_usec()
				await process_frame
				var duree := Time.get_ticks_usec()-debut
				total += duree
				pire = maxi(pire,duree)
				processeur += RenderingServer.viewport_get_measured_render_time_cpu(vue)+RenderingServer.get_frame_setup_time_cpu()
				graphique += RenderingServer.viewport_get_measured_render_time_gpu(vue)
			lignes.append("%s ; %s ; %.1f ; %.1f ; %.1f ; %.1f ; %d ; %d ; %d" % [reglage[0],Rendu.QUALITES[niveau],
				images*1e6/total,pire/1000.0,processeur/images,graphique/images,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
			print(lignes[-1])
	var texte := "\n".join(lignes)+"\n"
	print(texte)
	var fichier := FileAccess.open(RAPPORT,FileAccess.WRITE)
	if fichier!=null:
		fichier.store_string(texte)
		fichier.close()
		print("Rapport : ",ProjectSettings.globalize_path(RAPPORT))
	quit()

## Laisse la rue s'animer cinq images, la fige, puis masque les postes un à un.
func compter_postes() -> void:
	var monde = load("res://main.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	var valeurs := Rendu.defaults()
	valeurs.qualite = 1
	monde.rendu.regler(valeurs)
	_placer(monde,VUES[0])
	for _i in 5:
		await process_frame
	monde.set_physics_process(false)
	var reste := await _appels()
	print("Total : ",reste)
	var postes := {"Passants":monde.pedestrians.people,"Habitants":monde.residents.people,
		"Circulation":[monde.traffic],"Protagonistes":monde.characters}
	for nom: String in postes:
		for noeud: Node3D in postes[nom]:
			noeud.visible = false
		var suite := await _appels()
		print(nom," : ",reste-suite)
		reste = suite
	print("Ville seule : ",reste)
	quit()

func _appels() -> int:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _placer(monde: Node3D, reglage: Array) -> void:
	monde.configuration.data.weather.mode = reglage[2]
	monde.clock_anchor_minute = reglage[1]
	monde.clock_anchor_elapsed = monde.time_elapsed
	monde.actor().position = Vector3(reglage[5].x,.12,reglage[5].y)
	monde.heading = reglage[3]
	monde.pitch = reglage[4]
	monde.lighting_minute = -1
	monde.update_daylight()
	monde.update_rain(.1)
	monde.update_camera(0)
