extends CanvasLayer
## Contrôleur du tutoriel de départ sans menu bloquant (T-133).
## Prêt à être instancié dans world.gd / monde_interface.gd lors de T-229.
## Ne met jamais la scène en pause, n'ouvre aucun menu bloquant et n'absorbe
## aucune commande de marche, téléphone, carte ou dialogue.

const Parcours = preload("res://tutoriel/parcours.gd")
const Affichage = preload("res://tutoriel/affichage.gd")
const Reglages = preload("res://tutoriel/reglages.gd")

const ACTION_PASSER := &"tutoriel_passer"
const ACTION_REJOUER := &"tutoriel_rejouer"
const SEUIL_SOCIAL_INTERACTION := 3.5   ## greet = 4.0 s, answer_encounter = 5.0 s, bruit de rue <= 0.5 s

var parcours: Parcours = Parcours.new()
var affichage: Affichage
var mode_manette: bool = false
var clavier_qwerty: bool = false
var _f2_ouvert: bool = false
var _menu_ouvert: bool = false
var _dernier_social_time: float = 0.0
var _dernier_social_reply: String = ""
var _rencontre_en_attente: bool = false

func _init(reglages_initiaux: Dictionary = {}) -> void:
	layer = 3
	if not reglages_initiaux.is_empty():
		parcours.regler(reglages_initiaux)

func _ready() -> void:
	installer_commandes()
	affichage = Affichage.new()
	add_child(affichage)
	parcours.etat_change.connect(func(_e): _rafraichir())
	parcours.etape_terminee.connect(func(_id): _rafraichir())
	_rafraichir()

## Enregistre les raccourcis clavier et manette sans conflit avec world.gd ni conduite/.
static func installer_commandes() -> void:
	_ajouter_action(ACTION_PASSER, [KEY_F8], [JOY_BUTTON_DPAD_LEFT])
	_ajouter_action(ACTION_REJOUER, [KEY_F9], [JOY_BUTTON_DPAD_DOWN])

static func _ajouter_action(action: StringName, touches: Array, boutons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if InputMap.action_get_events(action).is_empty():
		for code in touches:
			var ev := InputEventKey.new()
			ev.keycode = int(code)
			InputMap.action_add_event(action, ev)
		for btn in boutons:
			var jb := InputEventJoypadButton.new()
			jb.button_index = int(btn) as JoyButton
			InputMap.action_add_event(action, jb)

func _unhandled_input(event: InputEvent) -> void:
	traiter_entree(event)

## Détecte le périphérique utilisé (clavier/manette) et traite passer/rejouer
## sans jamais bloquer ni consommer les commandes de jeu.
func traiter_entree(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		if not mode_manette:
			mode_manette = true
			_rafraichir()
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= 0.35:
		if not mode_manette:
			mode_manette = true
			_rafraichir()
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		if mode_manette:
			mode_manette = false
			_rafraichir()

	if _f2_ouvert or _menu_ouvert:
		return false
	if event.is_action_pressed(ACTION_PASSER, false, false):
		return passer()
	if event.is_action_pressed(ACTION_REJOUER, false, false):
		rejouer()
		return true
	return false

## Applique les réglages F2 à chaud.
func regler(valeurs: Dictionary) -> void:
	parcours.regler(valeurs)
	_rafraichir()

## Point d'observation unique depuis _physics_process de world.gd (T-229).
func observer_monde(world: Node, delta: float) -> void:
	if world == null:
		return
	var ed: Variant = world.get("config_editor")
	_f2_ouvert = is_instance_valid(ed) and bool(ed.visible)
	var ui: Variant = world.get("ui")
	var nom_ecran := ""
	if is_instance_valid(ui):
		nom_ecran = str(ui.get("nom_ecran"))
		var etat_ui: Variant = ui.get("etat")
		if etat_ui != null and etat_ui.has_method("lire"):
			var reg: Variant = etat_ui.lire("reglages")
			if reg is Dictionary:
				clavier_qwerty = int(reg.get("clavier", 0)) == 1
	_menu_ouvert = bool(world.get("menu_open")) or not nom_ecran.is_empty()

	# L'ouverture de la carte valide l'étape « carte » même pendant que l'écran Carte est affiché.
	if nom_ecran == "Carte":
		parcours.signaler_carte()

	if not _f2_ouvert:
		if world.has_method("actor"):
			var perso: Variant = world.call("actor")
			if is_instance_valid(perso):
				parcours.observer_position(perso.global_position, int(world.get("player_index")))
		if bool(world.get("phone_open")):
			parcours.signaler_telephone()
		_observer_rencontre(world)
		parcours.tick(delta)
	_rafraichir()

func _observer_rencontre(world: Node) -> void:
	var social_time: float = float(world.get("social_time"))
	var social_reply: String = str(world.get("social_reply"))
	var enc: Variant = world.get("encounters")
	var en_attente := false
	if enc != null:
		var pend: Variant = enc.get("pending")
		en_attente = pend is Dictionary and not pend.is_empty()

	var reponse_nouvelle := social_time >= SEUIL_SOCIAL_INTERACTION and not social_reply.is_empty() and (
		_dernier_social_time < SEUIL_SOCIAL_INTERACTION or social_reply != _dernier_social_reply
	)
	var rencontre_reglee := _rencontre_en_attente and not en_attente and social_time > 1.0 and not social_reply.is_empty()
	if reponse_nouvelle or rencontre_reglee:
		parcours.signaler_rencontre()

	_dernier_social_time = social_time
	_dernier_social_reply = social_reply
	_rencontre_en_attente = en_attente

func signaler_marche(metres: float) -> void:
	parcours.signaler_marche(metres)
	_rafraichir()

func signaler_telephone() -> void:
	parcours.signaler_telephone()
	_rafraichir()

func signaler_carte() -> void:
	parcours.signaler_carte()
	_rafraichir()

func signaler_rencontre() -> void:
	parcours.signaler_rencontre()
	_rafraichir()

func passer() -> bool:
	var ok := parcours.passer()
	_rafraichir()
	return ok

func rejouer() -> void:
	parcours.rejouer()
	_rafraichir()

func est_visible() -> bool:
	return affichage != null and affichage.visible

func etat_courant() -> String:
	return parcours.etat

func etape_courante() -> Dictionary:
	return parcours.etape_courante()

func instantane() -> Dictionary:
	return parcours.instantane()

func restaurer(donnees: Variant) -> bool:
	var ok := parcours.restaurer(donnees)
	_rafraichir()
	return ok

func _rafraichir() -> void:
	if affichage == null:
		return
	var d := parcours.donnees_affichage(mode_manette, clavier_qwerty)
	affichage.actualiser(d, _f2_ouvert or _menu_ouvert)
