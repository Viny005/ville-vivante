extends SceneTree
## Conduite : règles, réglages, puis essai dans la vraie scène d'Akwa avec de
## vrais événements de clavier et de manette.
## godot --headless --fixed-fps 60 --quit-after 9000 --path prototypes/ville_3d --script conduite/test_conduite.gd -- --verify
## Sans ligne « BILAN CONDUITE », le test n'est pas allé au bout : c'est un échec.
const Conduite = preload("res://conduite/conduite.gd")
const Reglages = preload("res://conduite/reglages.gd")
const Regles = preload("res://conduite/regles.gd")
const Schema = preload("res://reglages/schema.gd")
const Condition = preload("res://character_condition.gd")
const PAS := 1.0/60.0
var passed := 0
var failed := 0
var world
var conduite
var voiture: CharacterBody3D

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func frames(nombre: int) -> void:
	for _i in nombre:
		await physics_frame

func run() -> void:
	regles()
	reglages()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	# Déjà branchée dans le jeu, ou ajoutée ici si ce n'est pas encore fait.
	conduite = world.get_node_or_null("Conduite")
	print("CONDUITE BRANCHÉE DANS LE JEU : ","oui" if conduite!=null else "non, ajoutée par le test")
	if conduite==null:
		conduite = Conduite.new()
		world.add_child(conduite)
		conduite.installer(world)
	conduite.regler(Reglages.defaults())
	voiture = conduite.voiture
	await frames(12)
	stationnement()
	vider_la_rue()
	await clavier()
	await manette()
	await blocage()
	await passant()
	await menus()
	await changement()
	print("BILAN CONDUITE ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

# --- Sans la scène -----------------------------------------------------------

func regles() -> void:
	var r := Reglages.defaults()
	var v := 0.0
	for _i in 1800:
		v = Regles.vitesse(v,1,0,false,r,1.0,1.0,PAS)
	check(absf(v-float(r.vitesse)/3.6)<.1,"vitesse maximale atteinte et jamais dépassée")
	var pas := 0
	while v>0.0 and pas<600:
		v = Regles.vitesse(v,0,1,false,r,1.0,1.0,PAS)
		pas += 1
	check(absf(pas*PAS-float(r.vitesse)/3.6/float(r.freinage))<.1,"durée du freinage conforme au réglage")
	for _i in 600:
		v = Regles.vitesse(v,0,1,false,r,1.0,1.0,PAS)
	check(absf(v+float(r.marche_arriere)/3.6)<.01,"frein gardé à l'arrêt : marche arrière bornée")
	for _i in 600:
		v = Regles.vitesse(v,0,0,true,r,1.0,1.0,PAS)
	check(v==0.0,"frein à main : arrêt complet")
	check(Regles.angle_max(14,1)<Regles.angle_max(3,1) and Regles.angle_max(10,.5)<Regles.angle_max(10,1),"braquage réduit par la vitesse et la pluie")
	check(Regles.lacet(5,.3,PAS)>0.0 and Regles.lacet(-5,.3,PAS)<0.0 and Regles.lacet(0,.3,PAS)==0.0,"gauche en avant, inversé en arrière, rien à l'arrêt")
	var ici := Transform3D(Basis.IDENTITY,Vector3.ZERO)
	check(is_equal_approx(Regles.ecart_personnes(ici,1,[Vector3(0,0,10)]),10-2.18-.45),"écart jusqu'à une personne devant")
	check(Regles.ecart_personnes(ici,-1,[Vector3(0,0,10)])==INF and Regles.ecart_personnes(ici,1,[Vector3(3,0,10),Vector3(1.1,0,0)])==INF,"personne derrière, à côté ou contre le flanc : libre")
	check(Regles.vitesse_sure(0,7)==0.0 and Regles.stick(.1)==0.0 and is_equal_approx(Regles.stick(-1),-1.0),"arrêt devant quelqu'un, zone morte du stick")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Schema.normaliser(Reglages.schema(),r,{})==r and Reglages.coherence(r).is_empty(),"réglages F2 par défaut valides")
	for faux: Array in [["vitesse",300],["freinage",0.0],["bouton","select"],["couleur","rouge"],["actif",1],["adherence_pluie",2.0]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))
	r.plaque = "ÉÀ 12"
	check(not Reglages.coherence(r).is_empty(),"plaque avec accents refusée")

# --- Outils ------------------------------------------------------------------

func touche(code: int, presse: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = presse
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func taper(code: int) -> void:
	touche(code,true)
	await frames(2)
	touche(code,false)
	await frames(4)

func bouton(indice: int) -> void:
	for presse: bool in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index = indice
		e.pressed = presse
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(3)

func axe(indice: int, valeur: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = indice
	e.axis_value = valeur
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func placer(point: Vector3, cap: float) -> void:
	voiture.global_transform = Transform3D(Basis(Vector3.UP,cap),point)
	conduite.vitesse = 0.0
	conduite.braquage = 0.0
	conduite._effort = 0.0

func arreter() -> void:
	touche(KEY_SPACE,true)
	await frames(180)
	touche(KEY_SPACE,false)
	await frames(2)

## La rue vide rend les distances répétables d'un lancement à l'autre.
func vider_la_rue() -> void:
	for car in world.traffic.vehicles:
		car.queue_free()
	world.traffic.vehicles.clear()
	world.residents.limit = 0
	for id in world.residents.cast.keys():
		world.residents._release(id)

# --- Dans la scène -----------------------------------------------------------

func stationnement() -> void:
	check(not voiture.en_attente and voiture.visible,"voiture garée dans la rue")
	check(conduite._libre(voiture.global_transform,.2),"place libre autour d'elle")
	var genee := false
	for car in world.traffic.vehicles:
		genee = genee or (not car.en_attente and absf(car.position.x-voiture.position.x)<1.84)
	check(not genee,"garée hors du passage de la circulation")
	# La circulation voit la voiture arrêtée devant elle, une fois le lien fait.
	var car: CharacterBody3D = world.traffic.vehicles[0]
	var avant := [car.position,voiture.global_transform]
	car.position = Vector3(car.lane,.035,0)
	voiture.global_transform = Transform3D(Basis.IDENTITY,Vector3(car.lane,.035,12.0*car.direction))
	check(world.traffic.gap_ahead(car,conduite.obstacles())<world.traffic.gap_ahead(car,[])-1.0,"obstacles() fait freiner la circulation")
	car.position = avant[0]
	voiture.global_transform = avant[1]

func clavier() -> void:
	var acteur: CharacterBody3D = world.actor()
	acteur.global_position = Vector3(6.5,.12,30)
	await frames(3)
	await taper(KEY_F)
	check(not conduite.au_volant,"trop loin : F ne fait rien")
	placer(Vector3(2.15,.035,60),PI)
	acteur.global_position = voiture.to_global(Vector3(1.6,0,0))+Vector3(0,.1,0)
	await frames(5)
	await taper(KEY_F)
	check(conduite.au_volant and not acteur.visible and acteur.collision_layer==0,"F : le personnage monte")
	var depart: float = voiture.global_position.z
	touche(KEY_Z,true)
	await frames(150)
	touche(KEY_Z,false)
	check(conduite.vitesse>4.0 and voiture.global_position.z<depart-4.0,"Z : la voiture avance (%.1f m/s)" % conduite.vitesse)
	check(absf(voiture.global_position.x-2.15)<.05,"tout droit sans toucher le volant")
	check(acteur.global_position.distance_to(voiture.global_position)<.6,"le conducteur suit la voiture")
	var recul: float = world.camera.global_position.distance_to(voiture.global_position)
	check(recul>3.0 and recul<9.0 and world.camera.global_position.z>voiture.global_position.z,"caméra derrière la voiture (%.1f m)" % recul)
	await taper(KEY_F)
	check(conduite.au_volant,"on ne descend pas en roulant")
	var cap: float = voiture.rotation.y
	var rapide: float = conduite.vitesse
	touche(KEY_Q,true)
	await frames(20)
	touche(KEY_Q,false)
	check(angle_difference(cap,voiture.rotation.y)>.03,"Q : à gauche")
	touche(KEY_S,true)
	await frames(20)
	touche(KEY_S,false)
	check(conduite.vitesse<rapide-1.5,"S : freinage")
	await arreter()
	check(absf(conduite.vitesse)<.01,"Espace : arrêt complet")
	var arret: Vector3 = voiture.global_position
	var sens := Regles.direction(voiture.rotation.y)
	touche(KEY_S,true)
	await frames(60)
	touche(KEY_S,false)
	check((voiture.global_position-arret).dot(sens)<-.4,"S gardé à l'arrêt : marche arrière")
	await arreter()
	await taper(KEY_F)
	check(not conduite.au_volant and acteur.visible and acteur.collision_layer==2 and acteur.collision_mask==1,"F : le personnage descend")
	check(not world.menu_open and conduite.proche(acteur.global_position),"rendu au joueur, à côté de la voiture")
	var j: Dictionary = world.configuration.data.modules.joueur
	check(world.camera_offset.is_equal_approx(Vector3(j.camera_epaule,j.camera_hauteur,j.camera_distance)),"caméra à pied remise")
	var pied: Vector3 = acteur.global_position
	Input.action_press("walk_back")
	await frames(40)
	Input.action_release("walk_back")
	await frames(3)
	check(acteur.global_position.distance_to(pied)>.8 and acteur.global_position.y<.2,"il marche de nouveau, sur le sol")

func manette() -> void:
	var acteur: CharacterBody3D = world.actor()
	placer(Vector3(2.15,.035,60),PI)
	acteur.global_position = voiture.to_global(Vector3(1.6,0,0))+Vector3(0,.1,0)
	await frames(5)
	await bouton(JOY_BUTTON_Y)
	check(conduite.au_volant and conduite._manette,"Y : le personnage monte")
	axe(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await frames(120)
	axe(JOY_AXIS_TRIGGER_RIGHT,0.0)
	var rapide: float = conduite.vitesse
	check(rapide>3.0,"RT : la voiture avance (%.1f m/s)" % rapide)
	var cap: float = voiture.rotation.y
	axe(JOY_AXIS_LEFT_X,1.0)
	await frames(20)
	axe(JOY_AXIS_LEFT_X,0.0)
	check(angle_difference(cap,voiture.rotation.y)<-.03,"stick à droite : la voiture tourne à droite")
	axe(JOY_AXIS_TRIGGER_LEFT,1.0)
	await frames(15)
	axe(JOY_AXIS_TRIGGER_LEFT,0.0)
	check(conduite.vitesse<rapide-1.0,"LT : freinage")
	await arreter()
	await bouton(JOY_BUTTON_Y)
	check(not conduite.au_volant and acteur.visible,"Y : le personnage descend")
	await frames(5)

## cote : 1 pour attendre du côté du conducteur, -1 de l'autre.
func monter_en(point: Vector3, cap: float, cote: float = 1.0) -> void:
	if conduite.au_volant:
		conduite.descendre(true)
		await frames(5)
	placer(point,cap)
	world.actor().global_position = voiture.to_global(Vector3(1.45*cote,0,0))+Vector3(0,.1,0)
	await frames(2)
	conduite.monter()

func blocage() -> void:
	# Face à l'immeuble de droite, dont la façade est à x = 9,55.
	await monter_en(Vector3(5,.035,1),PI*.5)
	check(conduite.au_volant,"au volant devant la façade")
	touche(KEY_Z,true)
	await frames(330)
	check(voiture.global_position.x<7.6,"la façade n'est pas traversée (x = %.2f)" % voiture.global_position.x)
	check(voiture.damage.level(&"front")>0.0 and voiture.damage.level(&"rear")==0.0,"choc : l'avant est abîmé, pas l'arrière")
	var etat: Dictionary = voiture.damage.snapshot()
	check(conduite.bloquee,"blocage reconnu")
	await frames(60)
	check(voiture.damage.snapshot()==etat,"pousser le mur n'ajoute pas de dégâts")
	touche(KEY_Z,false)
	await taper(KEY_R)
	check(absf(absf(voiture.global_position.x)-2.15)<.05 and not conduite.bloquee,"R : la voiture revient sur sa voie")
	check(conduite._libre(voiture.global_transform,.2) and absf(voiture.global_position.z-1)<10.0,"place libre et proche")
	var ici: Vector3 = voiture.global_position
	touche(KEY_Z,true)
	await frames(90)
	touche(KEY_Z,false)
	check(voiture.global_position.distance_to(ici)>1.5,"elle repart")
	await arreter()
	# Avant détruit : la circulation s'arrêterait, la voiture du joueur roule encore.
	voiture.apply_impact(Vector3(0,.7,2.18),1.0)
	voiture.apply_impact(Vector3(0,.7,2.18),1.0)
	voiture.apply_impact(Vector3(0,.7,2.18),1.0)
	ici = voiture.global_position
	touche(KEY_Z,true)
	await frames(150)
	touche(KEY_Z,false)
	check(voiture.damage.speed_factor()==0.0 and voiture.global_position.distance_to(ici)>1.0,"très abîmée, elle avance encore")
	voiture.repair_damage()
	await arreter()
	# Flanc gauche contre la façade : le personnage sort de l'autre côté.
	await monter_en(Vector3(8.5,.035,1),0.0,-1.0)
	check(conduite.descendre(),"descente le long d'un mur")
	check(world.actor().global_position.x<8.0,"sortie du côté libre, jamais dans le mur")
	await frames(5)

func passant() -> void:
	var autre: CharacterBody3D = world.characters[1]
	var retour := autre.global_position
	await monter_en(Vector3(2.15,.035,60),PI)
	autre.global_position = Vector3(2.15,.12,42)
	touche(KEY_Z,true)
	await frames(480)
	touche(KEY_Z,false)
	var ecart: float = voiture.global_position.z-autre.global_position.z
	check(ecart>2.18+.3 and ecart<6.0,"la voiture s'arrête devant quelqu'un (%.2f m du centre)" % ecart)
	check(autre.condition.state()==Condition.State.WELL,"personne n'est blessé")
	autre.global_position = retour
	await arreter()

func menus() -> void:
	await monter_en(Vector3(2.15,.035,60),PI)
	touche(KEY_Z,true)
	await frames(90)
	await taper(KEY_M)
	check(world.ui.ecran!=null,"M ouvre la carte depuis la voiture")
	await frames(120)
	check(absf(conduite.vitesse)<.05 and conduite.au_volant,"carte ouverte : la voiture s'arrête d'elle-même")
	await taper(KEY_ESCAPE)
	await frames(30)
	check(conduite.vitesse>.5 and not world.actor().visible,"carte fermée : on reprend le volant")
	Input.action_press("configure_game")
	await frames(3)
	Input.action_release("configure_game")
	check(world.config_editor.visible,"F2 s'ouvre depuis la voiture")
	var ici: Vector3 = voiture.global_position
	await frames(30)
	check(voiture.global_position.is_equal_approx(ici),"voiture figée pendant F2, comme la ville")
	world.apply_configuration(world.configuration.data.duplicate(true))
	await frames(5)
	check(conduite.au_volant and not world.actor().visible and world.actor().collision_layer==0,"F2 enregistré : toujours au volant")
	touche(KEY_Z,false)
	await arreter()

func changement() -> void:
	var premier: CharacterBody3D = conduite.conducteur
	world.switch_person()
	await frames(5)
	check(not conduite.au_volant and premier.visible and premier.collision_layer==2,"changer de personnage libère le conducteur")
	check(not world.menu_open,"le nouveau personnage répond aux touches")
	var r := Reglages.defaults()
	r.actif = false
	conduite.regler(r)
	check(voiture.en_attente and not voiture.visible and conduite.obstacles().is_empty(),"désactivée dans F2 : la voiture disparaît")
	conduite.regler(Reglages.defaults())
	await frames(4)
	check(not voiture.en_attente and voiture.visible,"réactivée : elle est de nouveau garée")
