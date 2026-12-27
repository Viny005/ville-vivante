extends SceneTree
## Captures du marché, à lancer avec un affichage (xvfb-run et Vulkan dans le conteneur).
## -- --verify --out=/tmp/cap --vues=0,1 --q=1
## Vues : minute, œil, point regardé.
const V=[[600,Vector3(6.6,1.65,40),Vector3(8.0,1.2,30)],[600,Vector3(5.9,1.65,8.5),Vector3(8.2,1.1,-2)],[600,Vector3(-5.8,1.65,20),Vector3(-8.2,1.1,10)],
	[600,Vector3(2.0,2.4,34),Vector3(6.5,1.2,4)],[1130,Vector3(-6.3,1.65,14.5),Vector3(-8.2,1.0,8)],[600,Vector3(6.6,1.65,-1.5),Vector3(7.6,.8,-9)],
	[600,Vector3(-6.6,1.65,1.5),Vector3(-7.0,.9,-8)],[600,Vector3(7.0,1.6,12.6),Vector3(5.4,1.0,7.2)],
	[600,Vector3(-6.0,1.65,15.8),Vector3(-8.6,1.0,20.5)],[600,Vector3(6.2,1.65,14.6),Vector3(8.8,1.2,8.4)],[1130,Vector3(-6.2,1.65,13.4),Vector3(-8.4,.9,9.6)]]
func arg(n,d):
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+n+"="): return a.get_slice("=",1)
	return d
func _initialize(): go.call_deferred()
func go():
	var dossier: String=arg("out","/tmp/cap")
	if DirAccess.make_dir_recursive_absolute(dossier)!=OK:
		printerr("Dossier impossible à créer : ",dossier); quit(1); return
	var ratees:=0
	var w=load("res://main.tscn").instantiate(); root.add_child(w); await process_frame
	var g=load("res://rendu.gd").defaults(); g.qualite=int(arg("q","1")); w.rendu.regler(g)
	w.config_editor.hide(); 
	var cam=Camera3D.new(); root.add_child(cam); cam.fov=62; cam.far=260
	for c in w.find_children("*","CanvasLayer",true,false): c.visible=false
	for s in arg("vues","0").split(","):
		var v=V[int(s)]
		w.configuration.data.weather.mode="clear"; w.clock_anchor_minute=v[0]; w.clock_anchor_elapsed=w.time_elapsed; w.lighting_minute=-1
		w.actor().position=Vector3(v[1].x,.12,v[1].z)
		w.update_daylight()
		w.rendu.marche._horaires(true)
		for i in 5: await process_frame
		w.set_physics_process(false); w.actor().visible=false
		cam.position=v[1]; cam.look_at(v[2]); cam.current=true
		for i in int(arg("n","14")): await process_frame
		await RenderingServer.frame_post_draw
		print("vue ",s," appels ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var fichier: String=dossier+"/v"+s+arg("suf","")+".png"
		if root.get_texture().get_image().save_png(fichier)!=OK:
			printerr("Image non enregistrée : ",fichier); ratees+=1
		if "--cout" in OS.get_cmdline_user_args():
			# Même image, rue figée, sans le marché : l'écart est son coût.
			w.rendu.marche.visible=false
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			print("  sans marché : appels ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			w.rendu.marche.visible=true
		w.set_physics_process(true); w.actor().visible=true
	quit(1 if ratees>0 else 0)
