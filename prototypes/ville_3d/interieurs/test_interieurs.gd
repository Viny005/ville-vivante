extends SceneTree
## Commerce accessible : règles, réglages, puis parcours à pied dans la scène réelle.
## godot --headless --path prototypes/ville_3d --script interieurs/test_interieurs.gd -- --verify
## Fonctionne avant et après le branchement dans world.gd (voir README.md).
const Commerce = preload("res://interieurs/commerce.gd")
const Reglages = preload("res://interieurs/reglages.gd")
const Regles = preload("res://interieurs/regles.gd")
const Schema = preload("res://reglages/schema.gd")
const Conditions = preload("res://city_conditions.gd")
var passed := 0
var failed := 0
var world
var commerce
var branche := false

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
		if not branche:
			commerce.tick(1.0/60.0,world.game_minute(),world.actor(),world.characters)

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
	branche = "commerce" in world and world.commerce!=null
	if branche:
		commerce = world.commerce
	else:
		commerce = Commerce.new()
		world.add_child(commerce)
		commerce.installer(world.conditions)
	# Coupures : seulement celles que ce test programme.
	world.conditions.events.clear()
	await parcours()
	await coupures()
	await fermeture()
	print("BILAN INTERIEURS ",passed," réussis / ",failed," échecs","" if branche else " (module non branché dans world.gd)")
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
	c.schedule_event("commerces","power",600,30)
	check(Regles.etat(r,c,610).ouvert and Regles.etat(r,c,610).lampe and not Regles.etat(r,c,640).lampe,"lampe de secours pendant la coupure seulement")
	r.coupure = "noir"
	check(Regles.etat(r,c,610).ouvert and not Regles.etat(r,c,610).lampe,"ouvert sans lumière au choix")
	r.coupure = "ferme"
	check(Regles.etat(r,c,610).motif=="coupure" and Regles.panneau(r,c,610).contains("10:30"),"fermé pendant la coupure au choix, avec l'heure de retour")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Reglages.coherence(r).is_empty(),"réglages par défaut valides")
	check(Schema.normaliser(Reglages.schema(),r,{})==r,"profil ancien complété par les valeurs par défaut")
	for faux: Array in [["enseigne",""],["coupure","autre"],["distance",5],["jours",[]],["lumiere",2.0]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))
	r.suivre_secteur = false
	r.ouverture = 1300
	check(not Reglages.coherence(r).is_empty(),"horaires propres inversés refusés")

func parcours() -> void:
	var scene: Node = world
	var personnes: int = world.characters.size()
	heure(600)
	await placer(Vector3(-.7,.12,2.2))
	await images(110)
	check(commerce.rideau==1.0 and commerce.seuil_avant.disabled,"rideau levé aux heures d'ouverture")
	world.heading = PI*.5
	await marcher(&"walk_forward",95)
	check(commerce.dans_boutique(ici()),"entrée à pied depuis le trottoir")
	check(scene.is_inside_tree() and world.characters.size()==personnes and not paused,"même scène, sans chargement ni pause")
	check(world.actor().is_on_floor() and absf(ici().y)<.2,"sol franchi sans marche")
	check(commerce.vendeuse.visible and commerce.lampe.visible,"vendeuse présente et lumière allumée")
	await placer(Vector3(-.3,.12,-5))
	var camera_locale: Vector3 = commerce.to_local(world.camera.global_position)
	check(camera_locale.y<3.1 and camera_locale.z<0.0 and absf(camera_locale.x)<2.2,"caméra gardée sous le toit et entre les murs")
	await placer(Vector3(-.3,.12,-3))
	check(commerce.indication(ici()).verbe.begins_with("Parler"),"aide affichée devant le comptoir")
	check(commerce.interagir(ici()).texte.contains(" : "),"réponse de la vendeuse")
	await marcher(&"walk_back",110)
	check(not commerce.dedans(ici()) and commerce.to_local(ici()).z>.2,"sortie à pied vers la rue")
	check(not commerce.interagir(Vector3(6.5,0,0)).fait,"aucune action loin du commerce")
	# Arrière-cour.
	await placer(Vector3(1.2,.12,-6.2))
	await marcher(&"walk_forward",50)
	check(commerce.dans_boutique(ici()),"porte de la cour fermée : on ne passe pas")
	check(commerce.interagir(ici()).fait and commerce.arriere_ouverte,"porte de la cour ouverte")
	await marcher(&"walk_forward",60)
	check(commerce.dans_cour(ici()),"arrière-cour atteinte à pied")
	await placer(ARRIERE_DANS_LA_PORTE)
	commerce.interagir(ici())
	check(commerce.arriere_ouverte,"porte non refermée sur quelqu'un")
	await placer(Vector3(1.2,.12,-8.2))
	check(commerce.abrite(ici()),"auvent abrité")
	commerce.interagir(ici())
	check(not commerce.arriere_ouverte and not commerce.seuil_arriere.disabled,"porte refermée depuis la cour")
	await placer(Vector3(1.2,.12,-9.6))
	check(commerce.interagir(ici()).texte.begins_with("L'eau coule"),"robinet utilisable")
	await marcher(&"walk_forward",150)
	check(commerce.dans_cour(ici()),"mur du fond de la cour infranchissable")

const ARRIERE_DANS_LA_PORTE := Vector3(1.2,.12,-7.1)

func coupures() -> void:
	var r: Dictionary = Reglages.defaults()
	commerce.regler(r)
	heure(660)
	world.conditions.events.clear()
	world.conditions.schedule_event("commerces","power",660,60)
	world.conditions.schedule_event("commerces","water",660,60)
	await placer(Vector3(1.2,.12,-9.6))
	check(commerce.interagir(ici()).texte.contains("coupée"),"robinet à sec pendant la coupure d'eau")
	await placer(Vector3(-.3,.12,-3))
	check(commerce.rideau==1.0 and not commerce.lampe.visible and commerce.secours.visible,"coupure : ouvert avec la lampe de secours")
	check(commerce.interagir(ici()).texte.contains(str(r.texte_coupure)),"la vendeuse parle de la coupure")
	r.coupure = "ferme"
	commerce.regler(r)
	await images(130)
	check(not commerce.seuil_avant.disabled,"coupure : rideau baissé si réglé ainsi")
	world.conditions.events.clear()
	await images(130)
	check(commerce.seuil_avant.disabled and commerce.lampe.visible and not commerce.secours.visible,"retour du courant")
	r.enseigne = "ALIMENTATION DU COIN"
	r.lumiere = 0.0
	commerce.regler(r)
	await images(2)
	check(commerce._enseigne.text=="ALIMENTATION DU COIN" and not commerce.lampe.visible,"enseigne et lumière réglées sans relancer")
	commerce.regler(Reglages.defaults())

func fermeture() -> void:
	heure(1000)
	await placer(Vector3(-.7,.12,-.1))
	await images(110)
	heure(1210)
	await images(130)
	check(commerce.rideau==1.0 and commerce.seuil_avant.disabled,"rideau retenu tant que quelqu'un est dans la porte")
	await placer(Vector3(-.7,.12,-2))
	await images(130)
	check(commerce.rideau==0.0 and not commerce.seuil_avant.disabled,"rideau baissé après la fermeture")
	check(commerce.lampe.visible,"lumière gardée pour la personne restée à l'intérieur")
	await marcher(&"walk_back",70)
	check(commerce.dans_boutique(ici()),"rideau baissé : on ne le traverse pas")
	check(commerce.indication(ici()).get("verbe","")=="Sortir" and commerce.interagir(ici()).fait,"sortie toujours proposée")
	await images(90)
	await marcher(&"walk_back",70)
	check(not commerce.dedans(ici()),"on ressort après la fermeture")
	await placer(Vector3(-.7,.12,1.4))
	await images(450)
	check(commerce.rideau==0.0 and not commerce.lampe.visible and not commerce.vendeuse.visible,"commerce vide fermé et éteint")
	check(commerce.interagir(ici()).texte.begins_with("Fermé. Ouvre"),"horaires lus devant le rideau")
	await marcher(&"walk_forward",90)
	check(not commerce.dedans(ici()),"pas d'entrée pendant la fermeture")
