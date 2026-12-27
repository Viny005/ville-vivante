extends Node
## Mode photo : caméra libre bornée autour du personnage, interface masquée,
## image enregistrée sur l'ordinateur du joueur. Rien n'est envoyé en ligne.
## Le module lit ses propres touches : il ne modifie pas les actions du jeu.
signal photo_prise(chemin: String)

const Reglages = preload("res://mode_photo/reglages.gd")
const Regles = preload("res://mode_photo/regles.gd")
const VV = preload("res://interface/style.gd")
## Intérieur des quatre murs invisibles de city.gd.
const LIMITES := AABB(Vector3(-33.9,0,-88.9),Vector3(67.8,60,177.8))
const RAYON := .18                     ## la caméra garde cette distance avec les murs
const RAPIDE := 2.5                    ## Maj
const PAS_ZOOM := 3.0
const AVANT := [KEY_W,KEY_Z,KEY_UP]
const ARRIERE := [KEY_S,KEY_DOWN]
const GAUCHE := [KEY_A,KEY_Q,KEY_LEFT]
const DROITE := [KEY_D,KEY_RIGHT]
const AIDES_CLAVIER := [
	[["ZQSD","Bouger"],["Espace","Monter"],["X","Descendre"],["Maj","Plus vite"],["Molette","Zoom"]],
	[["Entrée","Photographier"],["H","Cacher l'aide"],["Échap","Quitter"]]]
const AIDES_MANETTE := [
	[["Sticks","Bouger, regarder"],["RT","Monter"],["LT","Descendre"],["LB RB","Zoom"]],
	[["A","Photographier"],["Y","Cacher l'aide"],["B","Quitter"]]]

var reglages: Dictionary = Reglages.defaults()
var limites := LIMITES
var dossier_jeu := "user://photos"
var ouvert := false
var camera: Camera3D
var derniere_erreur := ""
var monde
var _avant: Dictionary = {}            ## état du jeu à remettre en sortant
var _pieds := Vector3.ZERO
var _lacet := 0.0
var _tangage := 0.0
var _prise := false                    ## photo en cours : la vue ne bouge plus
var _relache := 0
var _axes: Dictionary = {}
var _boutons: Dictionary = {}
var _manette := false
var _aide := true
var _message := ""
var _message_reste := 0.0
var _calque: CanvasLayer
var _cadre: Control
var _sphere := SphereShape3D.new()

func _init() -> void:
	name = "ModePhoto"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sphere.radius = RAYON

func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	_calque = CanvasLayer.new()
	_calque.layer = 20
	_calque.visible = false
	add_child(_calque)
	_cadre = Control.new()
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calque.add_child(_cadre)
	_cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cadre.draw.connect(_dessiner)
	Input.joy_connection_changed.connect(func(_appareil,_present):
		_axes.clear()
		_boutons.clear())

func _exit_tree() -> void:
	# Ne jamais laisser le jeu figé si la scène est retirée pendant une photo.
	if ouvert:
		get_tree().paused = _avant.pause

## Le monde fournit camera, config_editor, menu_open, marker et actor().
func installer(hote: Node3D) -> void:
	monde = hote

func regler(valeurs: Dictionary) -> void:
	reglages = valeurs.duplicate(true)

# --- Entrer et sortir --------------------------------------------------------

func ouvrir() -> bool:
	if ouvert or _relache>0 or monde==null or not reglages.actif:
		return false
	if monde.menu_open or monde.config_editor.visible:
		return false
	var origine: Camera3D = monde.camera
	var acteur: Node3D = monde.actor()
	_pieds = acteur.global_position
	var calques: Array = monde.find_children("*","CanvasLayer",true,false).filter(func(c): return c.visible and c!=_calque)
	_avant = {"pause":get_tree().paused,"souris":Input.mouse_mode,"calques":calques,
		"repere":monde.marker.layers,"acteur":acteur,"acteur_visible":acteur.visible}
	for calque in calques:
		calque.visible = false
	# Le jeu remet le repère visible à chaque image : on le retire du rendu.
	monde.marker.layers = 0
	acteur.visible = acteur.visible and reglages.personnage
	monde.menu_open = true
	camera.fov = clampf(origine.fov,Regles.CHAMP_MIN,Regles.CHAMP_MAX)
	camera.near = origine.near
	camera.far = origine.far
	camera.attributes = origine.attributes
	camera.environment = origine.environment
	var angles := origine.global_transform.basis.get_euler()
	_lacet = angles.y
	_tangage = clampf(angles.x,-Regles.INCLINAISON_MAX,Regles.INCLINAISON_MAX)
	# Départ depuis la tête, toujours dégagée, vers la vue du jeu.
	var tete := _pieds+Vector3(0,1.53,0)
	camera.global_position = _balayer(tete,_borner(origine.global_position)-tete)
	camera.rotation = Vector3(_tangage,_lacet,0)
	camera.current = true
	_calque.visible = true
	_message_reste = 0.0
	ouvert = true
	if not monde.test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = reglages.figer or _avant.pause
	_cadre.queue_redraw()
	return true

func fermer() -> void:
	if not ouvert or _prise:
		return
	ouvert = false
	var atelier: bool = monde.config_editor.visible
	_calque.visible = false
	for calque in _avant.calques:
		if is_instance_valid(calque):
			calque.visible = true
	# F2 a pris la main : l'interface de la rue reste masquée, la souris visible.
	if atelier and "ui" in monde:
		monde.ui.visible = false
	elif not atelier and not monde.test_mode:
		Input.mouse_mode = _avant.souris
	monde.marker.layers = _avant.repere
	if is_instance_valid(_avant.acteur):
		_avant.acteur.visible = _avant.acteur_visible
	monde.camera.current = true
	get_tree().paused = _avant.pause
	# Le bouton qui ferme ne doit pas agir aussi dans la rue : le personnage
	# attend encore deux pas physiques.
	_relache = 2

# --- Touches -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_axes[event.axis] = event.axis_value
	elif event is InputEventJoypadButton:
		_boutons[event.button_index] = event.pressed
	if not ouvert:
		if _veut_ouvrir(event) and ouvrir():
			_manette = event is InputEventJoypadButton
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if not _prise:
		_noter_appareil(event)
		_commander(event)

func _veut_ouvrir(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode==KEY_P
	return event is InputEventJoypadButton and event.pressed and _appuye(JOY_BUTTON_LEFT_STICK) and _appuye(JOY_BUTTON_RIGHT_STICK)

func _noter_appareil(event: InputEvent) -> void:
	var avant := _manette
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
		_manette = true
	elif event is InputEventKey or event is InputEventMouse:
		_manette = false
	if avant!=_manette:
		_cadre.queue_redraw()

func _commander(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_tourner(event.relative*Vector2(.003,.0025)*float(monde.look_speed))
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: photographier()
			MOUSE_BUTTON_WHEEL_UP: _zoomer(-PAS_ZOOM)
			MOUSE_BUTTON_WHEEL_DOWN: _zoomer(PAS_ZOOM)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_P, KEY_ESCAPE: fermer()
			KEY_ENTER, KEY_KP_ENTER: photographier()
			KEY_H: _basculer_aide()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A: photographier()
			JOY_BUTTON_B: fermer()
			JOY_BUTTON_Y: _basculer_aide()

func _basculer_aide() -> void:
	_aide = not _aide
	_cadre.queue_redraw()

func _appuye(bouton: int) -> bool:
	return _boutons.get(bouton,false)

func _touche(codes: Array) -> float:
	return 1.0 if codes.any(func(code): return Input.is_key_pressed(code)) else 0.0

func _axe(axe: int) -> float:
	return _axes.get(axe,0.0)

# --- Caméra ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _relache>0:
		_relache -= 1
		if _relache==0:
			monde.menu_open = false
	if not ouvert:
		return
	if _message_reste>0.0:
		_message_reste -= delta
		if _message_reste<=0.0:
			_cadre.queue_redraw()
	if _prise:
		return
	# Ville non figée : le jeu lit encore F2 et peut ouvrir l'atelier.
	if monde.config_editor.visible:
		fermer()
		return
	var gauche := Regles.stick(Vector2(_axe(JOY_AXIS_LEFT_X),_axe(JOY_AXIS_LEFT_Y)))
	var droite := Regles.stick(Vector2(_axe(JOY_AXIS_RIGHT_X),_axe(JOY_AXIS_RIGHT_Y)))
	var monte := _touche([KEY_SPACE])-_touche([KEY_X])+maxf(0.0,_axe(JOY_AXIS_TRIGGER_RIGHT))-maxf(0.0,_axe(JOY_AXIS_TRIGGER_LEFT))
	var pousse := Vector3(_touche(DROITE)-_touche(GAUCHE)+gauche.x,monte,_touche(ARRIERE)-_touche(AVANT)+gauche.y)
	var regard := droite+Vector2(_touche([KEY_L])-_touche([KEY_J]),_touche([KEY_K])-_touche([KEY_I]))
	_tourner(regard*1.8*delta)
	var zoom := _touche([KEY_PAGEDOWN])-_touche([KEY_PAGEUP])
	zoom += (1.0 if _appuye(JOY_BUTTON_LEFT_SHOULDER) else 0.0)-(1.0 if _appuye(JOY_BUTTON_RIGHT_SHOULDER) else 0.0)
	_zoomer(zoom*30.0*delta)
	deplacer(pousse,delta*(RAPIDE if Input.is_key_pressed(KEY_SHIFT) else 1.0))

## x : droite, y : haut, z : arrière. Avant et côté suivent le regard, le haut
## reste vertical.
func deplacer(pousse: Vector3, delta: float) -> void:
	if pousse.is_zero_approx():
		return
	var sens := camera.basis*Vector3(pousse.x,0,pousse.z)+Vector3(0,pousse.y,0)
	var trajet := _borner(camera.global_position+sens.limit_length(1.0)*float(reglages.vitesse)*delta)-camera.global_position
	# Un axe après l'autre : la caméra glisse le long des murs.
	var point := camera.global_position
	for part: Vector3 in [Vector3(trajet.x,0,0),Vector3(0,0,trajet.z),Vector3(0,trajet.y,0)]:
		point = _balayer(point,part)
	camera.global_position = _balayer(point,_borner(point)-point)

func _tourner(angle: Vector2) -> void:
	# Plus on zoome, plus le regard est lent.
	angle *= float(reglages.regard)/100.0*camera.fov/70.0
	_lacet = wrapf(_lacet-angle.x,-PI,PI)
	_tangage = clampf(_tangage-angle.y*(-1.0 if monde.look_invert else 1.0),-Regles.INCLINAISON_MAX,Regles.INCLINAISON_MAX)
	camera.rotation = Vector3(_tangage,_lacet,0)

func _zoomer(degres: float) -> void:
	camera.fov = clampf(camera.fov+degres,Regles.CHAMP_MIN,Regles.CHAMP_MAX)

func _borner(point: Vector3) -> Vector3:
	return Regles.borner(point,_pieds,float(reglages.distance),float(reglages.hauteur),limites)

## Avance une petite sphère jusqu'au premier obstacle et retourne son arrivée.
func _balayer(depart: Vector3, trajet: Vector3) -> Vector3:
	var longueur := trajet.length()
	if longueur<.0001:
		return depart
	var espace: PhysicsDirectSpaceState3D = monde.get_world_3d().direct_space_state
	var demande := PhysicsShapeQueryParameters3D.new()
	demande.shape = _sphere
	demande.collision_mask = 1
	demande.transform = Transform3D(Basis.IDENTITY,depart)
	# Une voiture qui roule jusqu'à la caméra ne doit pas la bloquer.
	var ignores: Array[RID] = []
	for contact in espace.intersect_shape(demande):
		if contact.collider is CharacterBody3D or contact.collider is AnimatableBody3D or contact.collider is RigidBody3D:
			ignores.append(contact.rid)
	demande.exclude = ignores
	demande.motion = trajet
	var parts := espace.cast_motion(demande)
	if parts.is_empty():
		return depart
	# Un centimètre de marge : sans lui, la sphère resterait collée au mur.
	return depart+trajet if parts[0]>=1.0 else depart+trajet*maxf(0.0,parts[0]-.01/longueur)

# --- Image -------------------------------------------------------------------

## Retourne le chemin de l'image, ou "" si rien n'a été enregistré.
func photographier() -> String:
	if not ouvert or _prise:
		return ""
	# Sans affichage, le moteur ne dessine jamais : attendre bloquerait.
	if DisplayServer.get_name()=="headless":
		derniere_erreur = "Pas d'affichage, pas d'image."
		_dire(derniere_erreur)
		return ""
	_prise = true
	_calque.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_calque.visible = true
	_prise = false
	var chemin := enregistrer(image)
	if chemin.is_empty():
		_dire(derniere_erreur)
	else:
		_dire("Photo enregistrée dans %s : %s" % ["le dossier du jeu" if chemin.begins_with(dossier_jeu) else "tes images",chemin.get_file()])
		photo_prise.emit(chemin)
	return chemin

func enregistrer(image: Image) -> String:
	derniere_erreur = "La photo n'a pas pu être enregistrée."
	if image==null or image.is_empty():
		return ""
	image.convert(Image.FORMAT_RGB8)
	var nom := Regles.nom_fichier(Time.get_datetime_dict_from_system())
	for dossier: String in _dossiers():
		if not DirAccess.dir_exists_absolute(dossier) and DirAccess.make_dir_recursive_absolute(dossier)!=OK:
			continue
		var chemin := Regles.chemin_libre(dossier,nom,reglages.format)
		var erreur := image.save_png(chemin) if reglages.format=="png" else image.save_jpg(chemin,float(reglages.qualite)/100.0)
		if erreur==OK and FileAccess.file_exists(chemin):
			derniere_erreur = ""
			return chemin
		# Le nom était libre : ce reste incomplet vient de cet essai.
		if FileAccess.file_exists(chemin):
			DirAccess.remove_absolute(chemin)
	return ""

## Si « Mes images » est absent ou refusé, la photo va dans le dossier du jeu.
func _dossiers() -> Array:
	var images := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if reglages.dossier=="images" else ""
	return [dossier_jeu] if images.is_empty() else [images.path_join("Ville Vivante"),dossier_jeu]

# --- Aide à l'écran, jamais présente sur la photo ----------------------------

func _dire(texte: String) -> void:
	_message = texte
	_message_reste = 4.0
	_cadre.queue_redraw()

func _dessiner() -> void:
	var taille := _cadre.size
	if _message_reste>0.0:
		VV.texte(_cadre,Vector2(taille.x*.5,72),_message,"gras",28,VV.CRAIE,1,true)
	if _aide:
		var lignes: Array = AIDES_MANETTE if _manette else AIDES_CLAVIER
		for i in lignes.size():
			VV.aides(_cadre,Vector2(taille.x-48,taille.y-44-(lignes.size()-1-i)*58*VV.echelle_texte),lignes[i])
