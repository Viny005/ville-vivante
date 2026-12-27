extends SceneTree
## Mode photo : règles, réglages, puis essai dans la vraie scène d'Akwa.
## godot --headless --fixed-fps 60 --quit-after 10000 --path prototypes/ville_3d --script mode_photo/test_mode_photo.gd -- --verify
## La vraie capture demande une fenêtre : relancer la même commande sans --headless.
## Sans ligne « BILAN MODE PHOTO », le test n'est pas allé au bout : c'est un échec.
const ModePhoto = preload("res://mode_photo/mode_photo.gd")
const Reglages = preload("res://mode_photo/reglages.gd")
const Regles = preload("res://mode_photo/regles.gd")
const Schema = preload("res://reglages/schema.gd")
var passed := 0
var failed := 0
var world
var photo
var dossier := "user://vv_photos_essai_%d" % Time.get_ticks_usec()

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
	await frames(10)
	# Déjà branché dans le jeu, ou ajouté ici si ce n'est pas encore fait.
	photo = world.get_node_or_null("ModePhoto")
	if photo==null:
		photo = ModePhoto.new()
		world.add_child(photo)
		photo.installer(world)
	photo.regler(Reglages.defaults())
	photo.dossier_jeu = dossier
	await entrer_sortir()
	await bornes()
	await commandes()
	await ville_vivante()
	fichiers()
	await capture()
	menage()
	print("BILAN MODE PHOTO ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

func regles() -> void:
	var boite := AABB(Vector3(-10,0,-10),Vector3(20,50,20))
	var p := Regles.borner(Vector3(100,100,0),Vector3.ZERO,5,4,boite)
	check(p.is_equal_approx(Vector3(5,4,0)),"éloignement et hauteur bornés")
	check(Regles.borner(Vector3(0,-3,0),Vector3.ZERO,5,4,boite).y>0.0,"jamais sous le sol")
	check(Regles.borner(Vector3(30,2,0),Vector3(8,0,0),20,4,boite).x<=10.0,"jamais hors de la ville")
	check(Regles.borner(Vector3(1,2,1),Vector3.ZERO,5,4,boite).is_equal_approx(Vector3(1,2,1)),"libre à l'intérieur des bornes")
	check(Regles.stick(Vector2(.1,.1))==Vector2.ZERO and is_equal_approx(Regles.stick(Vector2(1,0)).x,1.0),"zone morte du stick")
	check(Regles.nom_fichier({"year":2026,"month":1,"day":2,"hour":3,"minute":4,"second":5})=="VilleVivante_2026-01-02_03-04-05","nom de fichier daté")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Schema.normaliser(Reglages.schema(),r,{})==r,"réglages F2 par défaut valides")
	for faux: Array in [["distance",100],["hauteur",0],["vitesse",0.0],["format","bmp"],["dossier","ailleurs"],["figer",1]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))

func touche(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	photo._input(e)

func bouton(indice: int, presse: bool = true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = indice
	e.pressed = presse
	photo._input(e)

func stick(axe: int, valeur: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axe
	e.axis_value = valeur
	photo._input(e)

func entrer_sortir() -> void:
	world.menu_open = true
	check(not photo.ouvrir(),"refusé quand un menu est ouvert")
	world.menu_open = false
	photo.reglages.actif = false
	check(not photo.ouvrir(),"refusé si désactivé dans F2")
	photo.reglages.actif = true
	var repere: int = world.marker.layers
	var temps: float = world.time_elapsed
	touche(KEY_P)
	check(photo.ouvert and paused and photo.camera.current,"P ouvre le mode et fige la ville")
	check(not world.hud.visible and not world.ui.visible and world.marker.layers==0,"interface et repère masqués")
	await frames(20)
	check(is_equal_approx(world.time_elapsed,temps),"l'heure du jeu n'avance pas")
	touche(KEY_H)
	check(not photo._aide,"H cache l'aide")
	touche(KEY_H)
	touche(KEY_ESCAPE)
	check(not photo.ouvert and not paused and world.camera.current,"Échap rend la caméra et relance la ville")
	check(world.hud.visible and world.ui.visible and world.marker.layers==repere,"interface et repère remis")
	check(world.menu_open,"la touche qui ferme n'agit pas dans la rue")
	await frames(5)
	check(not world.menu_open and world.time_elapsed>temps,"le personnage est rendu au joueur")
	photo.reglages.personnage = false
	photo.ouvrir()
	check(not world.actor().visible,"personnage masqué au choix")
	photo.fermer()
	check(world.actor().visible,"personnage remis en sortant")
	photo.reglages.personnage = true
	await frames(5)

## Vrai si la caméra se trouve dans un mur ou un objet du décor.
func dans_un_mur() -> bool:
	var sphere := SphereShape3D.new()
	sphere.radius = .1
	var demande := PhysicsShapeQueryParameters3D.new()
	demande.shape = sphere
	demande.collision_mask = 1
	demande.transform = Transform3D(Basis.IDENTITY,photo.camera.global_position)
	return not world.get_world_3d().direct_space_state.intersect_shape(demande).is_empty()

func bornes() -> void:
	photo.reglages.distance = 30
	photo.reglages.hauteur = 15
	photo.ouvrir()
	await frames(2)
	var pieds: Vector3 = world.actor().global_position
	var dedans := true
	var libre := true
	var parcours := 0.0
	for cap: int in 8:
		photo._lacet = cap*TAU/8.0
		photo._tangage = 0.0
		photo.camera.rotation = Vector3(0,photo._lacet,0)
		for i: int in 400:
			var avant: Vector3 = photo.camera.global_position
			photo.deplacer(Vector3(0,.5 if i<200 else -.8,-1),.05)
			var p: Vector3 = photo.camera.global_position
			parcours += p.distance_to(avant)
			dedans = dedans and Vector2(p.x-pieds.x,p.z-pieds.z).length()<=30.05 and p.y>=.2 and p.y<=pieds.y+15.05
			dedans = dedans and absf(p.x)<=33.95 and absf(p.z)<=88.95
			libre = libre and not dans_un_mur()
	check(parcours>40.0,"la caméra se déplace vraiment (%.0f m)" % parcours)
	check(dedans,"jamais hors des bornes")
	check(libre,"jamais dans un mur")
	photo._zoomer(-500)
	check(is_equal_approx(photo.camera.fov,Regles.CHAMP_MIN),"zoom borné")
	photo._tourner(Vector2(0,-50))
	check(absf(photo._tangage)<=Regles.INCLINAISON_MAX+.001,"regard borné à la verticale")
	photo.fermer()
	photo.regler(Reglages.defaults())
	await frames(5)

func commandes() -> void:
	bouton(JOY_BUTTON_LEFT_STICK)
	check(not photo.ouvert,"un seul stick enfoncé ne fait rien")
	bouton(JOY_BUTTON_RIGHT_STICK)
	check(photo.ouvert and photo._manette,"les deux sticks ouvrent le mode")
	bouton(JOY_BUTTON_LEFT_STICK,false)
	bouton(JOY_BUTTON_RIGHT_STICK,false)
	var avant: Vector3 = photo.camera.global_position
	stick(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await frames(30)
	stick(JOY_AXIS_TRIGGER_RIGHT,0.0)
	check(photo.camera.global_position.y>avant.y+.3,"gâchette droite : la caméra monte")
	var lacet: float = photo._lacet
	stick(JOY_AXIS_RIGHT_X,1.0)
	await frames(20)
	stick(JOY_AXIS_RIGHT_X,0.0)
	check(absf(angle_difference(lacet,photo._lacet))>.1,"stick droit : la caméra tourne")
	var champ: float = photo.camera.fov
	bouton(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(20)
	bouton(JOY_BUTTON_RIGHT_SHOULDER,false)
	check(photo.camera.fov<champ,"RB : zoom avant")
	bouton(JOY_BUTTON_B)
	check(not photo.ouvert,"B quitte le mode")
	bouton(JOY_BUTTON_B,false)
	await frames(5)
	# Une vraie touche passe par Input, comme au clavier.
	photo.ouvrir()
	avant = photo.camera.global_position
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	Input.parse_input_event(e)
	await frames(30)
	var fin := InputEventKey.new()
	fin.keycode = KEY_SPACE
	Input.parse_input_event(fin)
	await frames(3)
	check(photo.camera.global_position.y>avant.y+.3 and not photo._manette,"Espace : la caméra monte")
	photo.fermer()
	await frames(5)

func ville_vivante() -> void:
	photo.reglages.figer = false
	var place: Vector3 = world.actor().global_position
	photo.ouvrir()
	var temps: float = world.time_elapsed
	Input.action_press("walk_forward")
	await frames(30)
	Input.action_release("walk_forward")
	check(not paused and world.time_elapsed>temps,"ville non figée : elle continue")
	check(world.actor().global_position.distance_to(place)<.3,"le personnage attend")
	check(world.marker.layers==0 and photo.camera.current,"le repère et la caméra du jeu restent à l'écart")
	Input.action_press("configure_game")
	await frames(3)
	Input.action_release("configure_game")
	check(world.config_editor.is_visible_in_tree() and not photo.ouvert and not world.ui.visible,"F2 quitte le mode et ouvre l'atelier")
	world.close_config_editor()
	await frames(5)
	check(world.ui.visible and not world.menu_open and world.camera.current,"retour à la rue après F2")
	photo.regler(Reglages.defaults())

func fichiers() -> void:
	var image := Image.create(32,18,false,Image.FORMAT_RGBA8)
	image.fill(Color(.8,.2,.1))
	var un: String = photo.enregistrer(image)
	var deux: String = photo.enregistrer(image)
	check(FileAccess.file_exists(un) and FileAccess.file_exists(deux) and un!=deux,"deux photos de suite, deux fichiers")
	var relue := Image.load_from_file(un)
	check(relue!=null and relue.get_size()==Vector2i(32,18) and relue.get_pixel(5,5).r>.7,"PNG relu à l'identique")
	photo.reglages.format = "jpg"
	var jpg: String = photo.enregistrer(image)
	check(jpg.ends_with(".jpg") and Image.load_from_file(jpg)!=null,"JPEG relu")
	photo.reglages.format = "png"
	check(photo.enregistrer(null).is_empty() and not photo.derniere_erreur.is_empty(),"image absente : erreur dite, aucun fichier")

func capture() -> void:
	photo.ouvrir()
	var chemin: String = await photo.photographier()
	if DisplayServer.get_name()=="headless":
		check(chemin.is_empty() and photo.ouvert,"sans affichage : refus propre, sans blocage")
		print("NON VERIFIE • vraie capture : relancer sans --headless")
	else:
		var image := Image.load_from_file(chemin) if FileAccess.file_exists(chemin) else null
		check(image!=null and image.get_size()==Vector2i(root.get_texture().get_size()),"vraie capture à la taille de la fenêtre")
		check(photo._calque.visible and not photo._prise,"aide remise après la photo")
	photo.fermer()
	await frames(5)

## N'efface que le dossier créé par ce test.
func menage() -> void:
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute(dossier.path_join(fichier))
	DirAccess.remove_absolute(dossier)
