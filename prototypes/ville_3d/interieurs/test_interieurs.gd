extends SceneTree
## Commerce accessible : règles, réglages, puis parcours à pied dans la scène réelle.
## godot --headless --path prototypes/ville_3d --script interieurs/test_interieurs.gd -- --verify
const Reglages = preload("res://interieurs/reglages.gd")
const Regles = preload("res://interieurs/regles.gd")
const Schema = preload("res://reglages/schema.gd")
const Conditions = preload("res://city_conditions.gd")
var passed := 0
var failed := 0
var world
var commerce

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func images(nombre: int) -> void:
	for _i in nombre:
		await physics_frame

func heure(minute: int) -> void:
	world.clock_anchor_minute = minute
	world.clock_anchor_elapsed = world.time_elapsed

func placer(local: Vector3) -> void:
	world.actor().global_position = commerce.to_global(local)
	world.actor().velocity = Vector3.ZERO
	await images(10)

func marcher(action: StringName, nombre: int) -> void:
	Input.action_press(action)
	await images(nombre)
	Input.action_release(action)
	await images(8)

func ici() -> Vector3:
	return world.actor().global_position

func run() -> void:
	regles()
	reglages()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	commerce = world.commerce
	check(commerce!=null,"commerce présent dans la ville")
	if commerce==null:
		quit(1)
		return
	# Coupures : seulement celles que ce test programme.
	world.conditions.events.clear()
	await parcours()
	await coupures()
	await fermeture()
	print("BILAN INTERIEURS ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

func regles() -> void:
	var c := Conditions.new()
	var r := Reglages.defaults()
	check(not Regles.etat(r,c,479).ouvert and Regles.etat(r,c,480).ouvert,"ouverture à l'heure du secteur")
	check(Regles.etat(r,c,1199).ouvert and not Regles.etat(r,c,1200).ouvert,"fermeture à l'heure du secteur")
	check(Regles.etat(r,c,1175).bientot_ferme and not Regles.etat(r,c,1100).bientot_ferme,"fermeture annoncée une demi-heure avant")
	r.suivre_secteur = false
	r.ouverture = 600
	check(not Regles.etat(r,c,540).ouvert and Regles.etat(r,c,1210).ouvert,"horaires propres")
	r = Reglages.defaults()
	r.jours = [0,1,2,3,4,5]
	check(Regles.etat(r,c,6*1440+600).motif=="jour","jour de repos respecté")
	check(Regles.panneau(r,c,5*1440+1300)=="Fermé. Ouvre lundi à 08:00.","prochaine ouverture après le jour de repos")
	check(Regles.panneau(r,c,300)=="Fermé. Ouvre à 08:00." and Regles.panneau(r,c,1300)=="Fermé. Ouvre demain à 08:00.","prochaine ouverture du jour et du lendemain")
	c.schedule_event("cour","power",600,30)
	check(Regles.etat(r,c,610).ouvert and Regles.etat(r,c,610).lampe and not Regles.etat(r,c,640).lampe,"lampe de secours pendant la coupure seulement")
	r.coupure = "noir"
	check(Regles.etat(r,c,610).ouvert and not Regles.etat(r,c,610).lampe,"ouvert sans lumière au choix")
	r.coupure = "ferme"
	check(Regles.etat(r,c,610).motif=="coupure" and Regles.panneau(r,c,610).contains("10:30"),"fermé pendant la coupure au choix, avec l'heure de retour")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Reglages.coherence(r).is_empty(),"réglages par défaut valides")
	check(Schema.normaliser(Reglages.schema(),r,{})==r,"profil ancien complété par les valeurs par défaut")
	for faux: Array in [["vendeuse",""],["coupure","autre"],["distance",5],["jours",[]],["lumiere",2.0],["stock",-1.0]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))
	r.suivre_secteur = false
	r.ouverture = 1300
	check(not Reglages.coherence(r).is_empty(),"horaires propres inversés refusés")

func parcours() -> void:
	var personnes: int = world.characters.size()
	check(world.conditions.sector(commerce.global_position)==Regles.RESEAU,"courant pris dans le secteur de la rue")
	check(world.city.architecture.panneaux.any(func(e: Label3D) -> bool: return e.text=="ALIMENTATION" and Vector2(e.global_position.x-commerce.global_position.x,e.global_position.z-commerce.global_position.z).length()<.4),"enseigne au-dessus de l'entrée")
	heure(600)
	await placer(Vector3(-.4,.12,2.2))
	await images(110)
	check(commerce.rideau==1.0 and commerce.seuil_avant.disabled,"rideau levé aux heures d'ouverture")
	world.heading = PI*.5
	await marcher(&"walk_forward",95)
	check(commerce.dedans(ici()),"entrée à pied depuis le trottoir")
	check(world.is_inside_tree() and world.characters.size()==personnes and not paused,"même scène, sans chargement ni pause")
	check(world.actor().is_on_floor() and absf(ici().y-commerce.SOL)<.05,"seuil franchi sans sauter")
	check(commerce.vendeuse.visible and commerce.lampe.visible,"vendeuse présente et lumière allumée")
	check(commerce._articles.nombre()+commerce._articles_fond.nombre()>800,"rayons garnis")
	for lieu: Vector3 in [Vector3(-.4,.2,-1),Vector3(-.4,.2,-3),Vector3(-.4,.2,-5)]:
		await placer(lieu)
		var camera_locale: Vector3 = commerce.to_local(world.camera.global_position)
		# Près de l'entrée, elle reste dans la rue, face à l'ouverture.
		check(camera_locale.z>0.0 or (camera_locale.y<commerce.PLAFOND and absf(camera_locale.x)<commerce.demi),"caméra gardée entre les murs à %d m du seuil" % int(-lieu.z))
	# Un tour complet : ni le comptoir ni les rayons ne se traversent.
	await placer(Vector3(-.4,.2,-1.9))
	await marcher(&"walk_right",90)
	check(commerce.to_local(ici()).x<.24,"comptoir infranchissable")
	await marcher(&"walk_left",120)
	check(commerce.to_local(ici()).x>-1.25,"rayonnage infranchissable")
	await placer(Vector3(-.5,.2,-1.9))
	await marcher(&"walk_forward",200)
	check(commerce.dedans(ici()) and commerce.to_local(ici()).z<-4.5,"on va jusqu'au fond, pas au-delà")
	# La vraie touche E, telle que le joueur l'emploie.
	await placer(Vector3(-.15,.2,-1.9))
	check(commerce.indication(ici()).verbe.begins_with("Parler"),"aide affichée devant le comptoir")
	world.social_reply = ""
	world.phone_open = false
	var etape: String = world.mission.stage
	world.action_use()
	check(world.social_reply.contains(str(Reglages.defaults().accueil)) and world.mission.stage==etape,"touche E : réponse de la vendeuse, mission inchangée")
	await placer(Vector3(-.5,.2,-3.4))
	await marcher(&"walk_back",160)
	check(not commerce.dedans(ici()) and commerce.to_local(ici()).z>.2,"sortie à pied vers la rue")
	check(not commerce.interagir(Vector3(6.5,0,0)).fait,"aucune action loin du commerce")
	pluie()

## La pluie reste visible dans la rue et ne tombe jamais dans le local.
func pluie() -> void:
	var gouttes = world.rain_visual
	var local: AABB = commerce.volume()
	var dehors := 0
	var dans := 0
	for _i in 20:
		gouttes.update_rain(.05,commerce.to_global(Vector3(-.4,0,-2)),1.0,.3,800,true)
		for t: Transform3D in gouttes.last_transforms:
			var p: Vector3 = gouttes.global_position+t.origin
			if local.has_point(p):
				dans += 1
			elif p.y>-1.0:
				dehors += 1
	check(dans==0 and dehors>5000,"pluie visible dehors, absente du local")

func coupures() -> void:
	var r: Dictionary = Reglages.defaults()
	commerce.regler(r)
	heure(660)
	world.conditions.events.clear()
	world.conditions.schedule_event("cour","power",660,60)
	await placer(Vector3(-.15,.2,-1.9))
	check(commerce.rideau==1.0 and not commerce.lampe.visible and commerce.secours.visible,"coupure : ouvert avec la lampe de secours")
	check(commerce.interagir(ici()).texte.contains(str(r.texte_coupure)),"la vendeuse parle de la coupure")
	r.coupure = "ferme"
	commerce.regler(r)
	await images(130)
	check(not commerce.seuil_avant.disabled,"coupure : rideau baissé si réglé ainsi")
	world.conditions.events.clear()
	await images(130)
	check(commerce.seuil_avant.disabled and commerce.lampe.visible and not commerce.secours.visible,"retour du courant")
	var plein: int = commerce._articles.nombre()
	r.stock = .4
	r.lumiere = 0.0
	commerce.regler(r)
	await images(2)
	check(commerce._articles.nombre()<plein*.6 and not commerce.lampe.visible,"rayons et lumière réglés sans relancer")
	commerce.regler(Reglages.defaults())

func fermeture() -> void:
	heure(1000)
	await placer(Vector3(-.4,.2,-.17))
	await images(110)
	heure(1210)
	await images(130)
	check(commerce.rideau==1.0 and commerce.seuil_avant.disabled,"rideau retenu tant que quelqu'un est dans la porte")
	await placer(Vector3(-.4,.2,-1.9))
	await images(130)
	check(commerce.rideau==0.0 and not commerce.seuil_avant.disabled,"rideau baissé après la fermeture")
	check(commerce.lampe.visible,"lumière gardée pour la personne restée à l'intérieur")
	await marcher(&"walk_back",70)
	check(commerce.dedans(ici()),"rideau baissé : on ne le traverse pas")
	check(commerce.indication(ici()).get("verbe","")=="Sortir" and commerce.interagir(ici()).fait,"sortie toujours proposée")
	await images(90)
	await marcher(&"walk_back",70)
	check(not commerce.dedans(ici()),"on ressort après la fermeture")
	await placer(Vector3(-.4,.12,1.4))
	await images(450)
	check(commerce.rideau==0.0 and not commerce.lampe.visible and not commerce.vendeuse.visible,"commerce vide fermé et éteint")
	check(commerce.interagir(ici()).texte.begins_with("Fermé. Ouvre"),"horaires lus devant le rideau")
	await marcher(&"walk_forward",90)
	check(not commerce.dedans(ici()),"pas d'entrée pendant la fermeture")
