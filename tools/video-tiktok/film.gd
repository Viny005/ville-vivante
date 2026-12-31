extends SceneTree
## Plans de la vidéo TikTok, rendus image par image par le moteur du jeu.
## -- --verify --plan=marche --out=/tmp/film [--apercu]
const FPS := 24
# minute, météo, place du joueur, caméra début/fin, cible début/fin, champ, durée, options
const P := {
 "avenue":[1020,"clear",Vector3(6.6,.12,40),Vector3(.2,6.0,50),Vector3(.0,2.3,45),Vector3(0,2.6,18),Vector3(0,2.6,18),50.0,4.5,{"flotte":true}],
 "marche":[600,"clear",Vector3(6.6,.12,41),Vector3(6.5,1.75,41),Vector3(6.75,1.6,34.5),Vector3(7.0,1.35,26),Vector3(7.3,1.25,22),52.0,4.0,{}],
 "vendeuse":[600,"clear",Vector3(6.2,.12,15.5),Vector3(6.0,1.6,14.2),Vector3(6.6,1.45,12.0),Vector3(8.8,1.15,8.4),Vector3(8.7,1.2,8.4),42.0,2.5,{}],
 "maya":[1040,"clear",Vector3(6.7,.12,38),Vector3(-1.15,1.45,-2.7),Vector3(.9,1.5,-2.2),Vector3(0,1.38,0),Vector3(0,1.42,0),40.0,4.5,{"suivre":true,"marche":true}],
 "jeu":[1035,"clear",Vector3(6.7,.12,30),Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,60.0,4.5,{"jeu":true,"marche":true,"flotte":true}],
 "taxi":[615,"clear",Vector3(6.4,.12,3),Vector3(4.75,.85,2),Vector3(4.75,.95,1.0),Vector3.ZERO,Vector3.ZERO,46.0,3.0,{"taxi":true,"flotte":true}],
 "boutique":[660,"clear",Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,58.0,2.5,{"boutique":true}],
 "appel":[702,"clear",Vector3(6.7,.12,20),Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,60.0,4.5,{"jeu":true,"appel":true}],
 "pluie":[1120,"storm",Vector3(6.7,.12,34),Vector3(-.5,1.75,3.4),Vector3(.5,1.55,2.7),Vector3(-.5,1.25,-3),Vector3(-.4,1.3,-3),50.0,4.5,{"suivre":true,"marche":true,"flotte":true}],
 "reflets":[1175,"rain",Vector3(6.4,.12,24),Vector3(3.9,.55,26),Vector3(3.9,.8,22),Vector3(-.6,1.7,0),Vector3(-.6,1.9,0),50.0,4.0,{"flotte":true}],
 "maquis":[1260,"clear",Vector3(-6.4,.12,17.0),Vector3(-5.6,1.85,17.0),Vector3(-9.6,1.6,18.7),Vector3(-15,1.35,19.4),Vector3(-16,1.25,19.3),56.0,4.5,{"maquis":true}],
 "braise":[1260,"clear",Vector3(-8.0,.12,17.6),Vector3(-9.0,1.5,18.6),Vector3(-9.5,1.35,18.9),Vector3(-11.2,1.05,20.4),Vector3(-11.3,1.1,20.4),44.0,2.5,{"maquis":true}]}
var w
var cam: Camera3D
var taxi

func opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+n+"="): return a.get_slice("=",1)
	return d
func ticks(n: int) -> void:
	for _i in n: await physics_frame
func _initialize() -> void: run.call_deferred()

func placer(p: Array, s: float) -> void:
	var o: Dictionary = p[9]
	if o.has("jeu"): return
	var e := s*s*(3.0-2.0*s)*.5+s*.5
	var t := s*float(p[8])
	var tremble := Vector3(sin(t*1.7),sin(t*2.3+1.0),0)*.008
	var a: Vector3 = p[3].lerp(p[4],e)
	var b: Vector3 = p[5].lerp(p[6],e)
	if o.has("suivre"):
		var c: Vector3 = w.actor().global_position
		a += c; b += c
	if o.has("taxi") and is_instance_valid(taxi): b = taxi.global_position+Vector3(0,.75,0)
	cam.global_position = a+tremble
	cam.look_at(b+tremble*.5)

func run() -> void:
	root.disable_3d = true
	w = load("res://main.tscn").instantiate()
	root.add_child(w)
	await ticks(10)
	w.configuration.data.visuals.distance = 30.0
	w.configuration.data.weather.max_drops = 900
	var g: Dictionary = w.rendu.get_script().defaults()
	g.merge({"qualite":3,"echelle":float(opt("echelle",".62")),"exposition":1.3,"saturation":1.1,"halo":.35},true)
	w.rendu.regler(g)
	# Allègement pour le rendu logiciel : FSR 2 lisse déjà les bords.
	root.msaa_3d = Viewport.MSAA_DISABLED
	w.scene_environment.ssil_enabled = false
	var d: Dictionary = w.traffic.reglages.duplicate(true)
	d.pannes_jour = 0.0
	var sens := ["nord","sud"]; var couleurs := ["#d6b43b","#8c2f28","#d6b43b","#c9c6bb","#39557a"]
	for i in 5:
		var f: Dictionary = d.flotte[0].duplicate()
		f.merge({"id":"vehicule_%d"%(20+i),"plaque":"VV %04d"%(120+i),"couleur":couleurs[i],"taxi":i in [0,2],"sens":sens[i%2]},true)
		d.flotte.append(f)
	w.traffic.regler(d,w.everyone())
	w.traffic.configurer(w.traffic._visuels)
	cam = Camera3D.new(); cam.near = .08; cam.far = 400
	root.add_child(cam)
	for c in w.find_children("*","CanvasLayer",true,false): calques[c] = c.visible
	for plan in opt("plans","marche").split(","): await tourner(plan)
	quit()

var calques := {}
func tourner(plan: String) -> void:
	root.disable_3d = true
	var p: Array = P[plan].duplicate()
	var o: Dictionary = p[9]
	var dossier := opt("out","/tmp/film")+"/"+plan
	DirAccess.make_dir_recursive_absolute(dossier)
	Input.action_release("walk_forward")
	taxi = null; w.phone_open = false
	w.configuration.data.weather.mode = p[1]
	for f in w.traffic.reglages.flotte: f.vitesse = 13.0 if plan in ["avenue","reflets"] else 30.6
	w.clock_anchor_minute = p[0]; w.clock_anchor_elapsed = w.time_elapsed; w.lighting_minute = -1
	cam.fov = p[7]
	w.actor().visible = true
	if o.has("boutique"):
		var c = w.commerce
		w.actor().global_position = c.to_global(Vector3(0,.12,.9)); await ticks(240)
		w.actor().global_position = c.to_global(Vector3(0,.12,-.9)); await ticks(4)
		p[3]=c.to_global(Vector3(-c.demi*.35,1.62,-.35)); p[4]=c.to_global(Vector3(c.demi*.1,1.55,-.75))
		p[5]=c.to_global(c.COMPTOIR+Vector3(0,1.15,0)); p[6]=p[5]
	else:
		w.actor().position = p[2]-Vector3(0,0,70 if p[2].z>0 else -70); await ticks(60)
		w.actor().position = p[2]; await ticks(420)
		w.actor().position = p[2]
	w.heading = 0.0; w.pitch = -.12
	if o.has("maquis"):
		var m = w.get_node("Maquis")
		w.update_daylight(); w.rendu.marche._horaires(true); m._minute=p[0]; m._recenser(600); m.actualiser(p[0],true); m._animer()
	if o.has("jeu"):
		w.camera.fov = 58; w.camera.make_current(); root.content_scale_factor = 1.55
		for c in calques: c.visible = calques[c]
	else:
		for c in w.find_children("*","CanvasLayer",true,false): c.visible = false
		if not o.has("suivre"): w.actor().visible = false
		cam.make_current()
	if o.has("marche"): Input.action_press("walk_forward"); await ticks(40)
	if o.has("taxi"):
		for _i in 3000:
			await physics_frame
			for n in w.traffic.vehicles.size():
				var v = w.traffic.vehicles[n]
				if w.traffic.reglages.flotte[n].taxi and v.direction<0.0 and v.position.z>14.0 and v.position.z<17.0 and v.speed>4.0: taxi=v
			if taxi!=null: break
		print("taxi ",taxi)
	if plan=="avenue":
		# Heure de pointe : les véhicules se suivent de près.
		var z := {1.0:36.0,-1.0:33.0}
		for v in w.traffic.vehicles:
			if v.en_attente: continue
			v.position.z = z[v.direction]; z[v.direction] -= 8.5
		await ticks(50)
	placer(p,0.0)
	w.update_daylight()
	root.disable_3d = false
	# Remise à zéro de la lumière indirecte du plan précédent.
	w.scene_environment.sdfgi_enabled = false
	await process_frame
	await process_frame
	w.scene_environment.sdfgi_enabled = true
	var total := int(float(p[8])*FPS)
	if "--apercu" in OS.get_cmdline_user_args():
		for k in 2:
			for _i in [14,7][k]:
				await process_frame
				placer(p,[0.0,1.0][k])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/a%d.jpg"%[dossier,k],.9)
			await ticks(4)
		print("fini ",plan," ",Time.get_ticks_msec()/1000); return
	# Chauffe : lumière indirecte stable avant la première image gardée, monde figé pour ne pas perdre l'action.
	w.set_physics_process(false)
	for _i in 22:
		await process_frame
		placer(p,0.0)
	w.set_physics_process(true)
	for i in total:
		await process_frame
		if o.has("appel"):
			if i==10: w.phone_open = true
			if i==58: w.mission.accept(0)
		placer(p,float(i)/(total-1))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg"%[dossier,i],.96)
	print("fini ",plan," ",total," ",Time.get_ticks_msec()/1000)
