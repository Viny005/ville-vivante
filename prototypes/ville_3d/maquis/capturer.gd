extends SceneTree
## Captures du maquis, à lancer avec un affichage (xvfb-run et Vulkan dans le conteneur).
## -- --verify --out=/tmp/maquis --vues=0,1 --q=1 [--cout]
## La première vue d'une série est sombre : la lumière indirecte n'est pas encore stable.
## Vues : minute, œil, point regardé.
const V := [[1260,Vector3(1.5,1.7,20.5),Vector3(-12,1.7,19)],[1260,Vector3(-7.4,1.65,17.7),Vector3(-15,1.25,19.5)],
	[1260,Vector3(-12.3,1.6,19.1),Vector3(-19,1.15,19.0)],[1260,Vector3(-14.6,1.5,18.9),Vector3(-16.4,.95,20.7)],
	[1260,Vector3(-5.6,1.7,28),Vector3(-9.6,2.0,19)],[600,Vector3(-7.0,1.65,17.7),Vector3(-15,1.25,19.3)],
	[1260,Vector3(-9.2,1.55,18.3),Vector3(-11.2,.95,20.2)],[1125,Vector3(-5.2,1.7,17.0),Vector3(-12,1.7,19.3)]]

func arg(nom: String, defaut: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+nom+"="):
			return a.get_slice("=",1)
	return defaut

func _initialize() -> void:
	photographier.call_deferred()

func mesures() -> String:
	return "appels %d, triangles %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]

func photographier() -> void:
	var dossier := arg("out","/tmp/maquis")
	if DirAccess.make_dir_recursive_absolute(dossier)!=OK:
		printerr("Dossier impossible à créer : ",dossier)
		quit(1)
		return
	var ratees := 0
	var monde = load("res://main.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	var g: Dictionary = load("res://rendu.gd").defaults()
	g.qualite = int(arg("q","1"))
	monde.rendu.regler(g)
	monde.config_editor.hide()
	monde.configuration.data.weather.mode = arg("meteo","clear")
	var maquis: Node3D = monde.get_node("Maquis")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 62
	camera.far = 260
	for c in monde.find_children("*","CanvasLayer",true,false):
		c.visible = false
	for s in arg("vues","0").split(","):
		var v: Array = V[int(s)]
		monde.clock_anchor_minute = v[0]
		monde.clock_anchor_elapsed = monde.time_elapsed
		monde.lighting_minute = -1
		monde.actor().position = Vector3(v[1].x,.12,v[1].z)
		monde.update_daylight()
		monde.rendu.marche._horaires(true)
		maquis._minute = v[0]
		maquis._recenser(600)
		maquis.actualiser(v[0],true)
		maquis._animer()
		for i in 5:
			await process_frame
		monde.set_physics_process(false)
		monde.actor().visible = false
		camera.position = v[1]
		camera.look_at(v[2])
		camera.current = true
		for i in int(arg("n","14")):
			await process_frame
		await RenderingServer.frame_post_draw
		print("vue ",s," : ",mesures(),", ",maquis.places.filter(func(p): return p.occupe).size()," clients dont ",maquis.sortis.size()," habitants")
		if root.get_texture().get_image().save_png("%s/v%s.png" % [dossier,s])!=OK:
			printerr("Image non enregistrée : vue ",s)
			ratees += 1
		if "--cout" in OS.get_cmdline_user_args():
			# Même image, rue figée, sans le maquis : l'écart est son coût.
			maquis.visible = false
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			print("  sans maquis : ",mesures())
			maquis.visible = true
		monde.set_physics_process(true)
		monde.actor().visible = true
	quit(1 if ratees>0 else 0)
