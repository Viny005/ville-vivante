extends Node
## Conseils de départ : le joueur apprend en jouant. Rien n'est mis en pause,
## aucune touche du jeu n'est prise ; le module regarde ce qui se passe et
## affiche un conseil en haut à gauche. L'avancement est dans regles.gd.
signal etape_apprise(id: String)
signal termine(tout_passe: bool)

const Reglages = preload("res://tutoriel/reglages.gd")
const Regles = preload("res://tutoriel/regles.gd")
const VV = preload("res://interface/style.gd")
const MEMOIRE := "user://tutoriel_vu"  ## sa présence suffit ; ce n'est pas une sauvegarde de partie
const DELAI := 1.5                     ## secondes de rue avant le premier conseil
const COURT := .4                      ## appui court : passer ce conseil
const MAINTIEN := 1.0                  ## appui long : tout passer, ou tout revoir
const SAUT := .5                       ## au-delà, en un pas, c'est un déplacement par le jeu
const PORTEE_SALUT := 2.2
const PORTEE_REPERE := 60.0
const CROIX := {"croix_bas":JOY_BUTTON_DPAD_DOWN,"croix_haut":JOY_BUTTON_DPAD_UP,"croix_gauche":JOY_BUTTON_DPAD_LEFT,"croix_droite":JOY_BUTTON_DPAD_RIGHT}
const NOMS_BOUTONS := {JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_BACK:"Select",JOY_BUTTON_START:"Start",
	JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",JOY_BUTTON_LEFT_STICK:"Stick gauche",JOY_BUTTON_RIGHT_STICK:"Stick droit",
	JOY_BUTTON_DPAD_UP:"Croix haut",JOY_BUTTON_DPAD_DOWN:"Croix bas",JOY_BUTTON_DPAD_LEFT:"Croix gauche",JOY_BUTTON_DPAD_RIGHT:"Croix droite"}

var reglages: Dictionary = Reglages.defaults()
var regles := Regles.new()
var memoire := ""                      ## vide : rien n'est lu ni écrit
var monde
var _attente := -1.0
var _appui := -1.0                     ## durée de l'appui sur « passer », -1 si relâché
var _manette := false
var _acteur: Node3D
var _place := Vector3.ZERO
var _reponses := 0
var _message := ""
var _message_reste := 0.0
var _calque: CanvasLayer
var _cadre: Control

func _init() -> void:
	name = "Tutoriel"
	# Après le monde : il a déjà traité les touches de ce pas.
	process_physics_priority = 10

func _ready() -> void:
	_calque = CanvasLayer.new()
	_calque.layer = 3
	add_child(_calque)
	_cadre = Control.new()
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calque.add_child(_cadre)
	_cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cadre.draw.connect(_dessiner)

## À appeler une fois le module ajouté à la scène.
func installer(hote: Node3D) -> void:
	monde = hote
	# Les essais automatiques n'écrivent rien chez le joueur et démarrent eux-mêmes.
	if not monde.test_mode:
		memoire = MEMOIRE
		_attente = DELAI

func regler(valeurs: Dictionary) -> void:
	reglages = valeurs.duplicate(true)
	_appliquer()

func _appliquer() -> void:
	regles.metres = float(reglages.metres)
	regles.actives = reglages.etapes.filter(func(e): return e.actif).map(func(e): return e.id)

# --- Démarrer, passer, finir -------------------------------------------------

## Au lancement du jeu : montrer les conseils, ou pas.
func decider() -> void:
	if reglages.lancement=="toujours" or (reglages.lancement=="une_fois" and not deja_vu()):
		commencer()

func deja_vu() -> bool:
	return not memoire.is_empty() and FileAccess.file_exists(memoire)

func commencer() -> void:
	_attente = -1.0
	_appliquer()
	if regles.actives.is_empty():
		return
	regles.commencer()
	_acteur = null
	_reponses = _compter_reponses()
	_message_reste = 0.0

func passer_etape() -> void:
	if not regles.en_cours:
		return
	regles.passer()
	_message_reste = 0.0
	if regles.courante().is_empty():
		_finir(false)

func passer_tout() -> void:
	if regles.en_cours:
		_finir(true)

func _finir(tout_passe: bool) -> void:
	regles.arreter()
	_message = reglages.passe if tout_passe else reglages.fin
	_message_reste = 7.0
	if not memoire.is_empty():
		var fichier := FileAccess.open(memoire,FileAccess.WRITE)
		if fichier==null:
			push_warning("Tutoriel : impossible de noter qu'il a été vu, il reviendra au prochain lancement.")
		else:
			fichier.store_string("vu")
			fichier.close()
	termine.emit(tout_passe)

# --- Touches -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if monde==null:
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
		_manette = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_manette = false
	if not _est_passer(event):
		return
	if event.pressed:
		# Dans F2, T est une lettre comme une autre.
		if not _occupe():
			_appui = 0.0
	else:
		if _appui>=0.0 and _appui<COURT:
			passer_etape()
		_appui = -1.0

func _est_passer(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.keycode==KEY_T and not event.echo
	return event is InputEventJoypadButton and event.button_index==CROIX.get(reglages.bouton,-1)

## Menu, carte, atelier, volant ou mode photo : le conseil s'efface.
func _occupe() -> bool:
	return monde.menu_open or monde.config_editor.visible

func _interface() -> Node:
	return monde.ui if "ui" in monde else null

# --- Un pas physique ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if monde==null or monde.characters.is_empty():
		return
	if _attente>=0.0 and not _occupe():
		_attente -= delta
		if _attente<0.0:
			decider()
	if _occupe():
		_appui = -1.0
	elif _appui>=0.0:
		_appui += delta
		if _appui>=MAINTIEN:
			_appui = -1.0
			if regles.en_cours:
				passer_tout()
			else:
				commencer()
	if regles.en_cours:
		_observer()
	var ui := _interface()
	_calque.visible = not _occupe() and (ui==null or ui.visible)
	if _calque.visible:
		_message_reste = maxf(0.0,_message_reste-delta)
		_cadre.queue_redraw()

func _observer() -> void:
	var ui := _interface()
	var vues := regles.observer({"pas":_pas(),"telephone":monde.phone_open,
		"carte":ui!=null and ui.nom_ecran=="Carte","rencontre":_rencontre()})
	for id: String in vues:
		_message = reglages.reussi
		_message_reste = 1.4
		etape_apprise.emit(id)
	if regles.courante().is_empty():
		_finir(false)

## Mètres marchés pendant ce pas, par la volonté du joueur seulement.
func _pas() -> float:
	var acteur: Node3D = monde.actor()
	var ici := acteur.global_position
	var fait := 0.0
	if acteur==_acteur and not _occupe() and Input.get_vector("walk_left","walk_right","walk_forward","walk_back").length()>.1:
		fait = Vector2(ici.x-_place.x,ici.z-_place.z).length()
	_acteur = acteur
	_place = ici
	return fait if fait<SAUT else 0.0

## Issue du salut fait pendant ce pas, ou réponse donnée à quelqu'un qui aborde le joueur.
func _rencontre() -> String:
	var nombre := _compter_reponses()
	var repondu := nombre>_reponses
	_reponses = nombre
	if repondu:
		return "accepted"
	if _occupe() or not Input.is_action_just_pressed("greet"):
		return ""
	# Le monde interroge les habitants seulement quand aucun passant n'a répondu.
	var issue: String = monde.pedestrians.last_social_outcome
	return monde.residents.last_social_outcome if issue in ["none","cooldown"] else issue

func _compter_reponses() -> int:
	var nombre := 0
	for souvenir: Dictionary in monde.encounters.history.values():
		if souvenir.outcome in ["accepted","declined"]:
			nombre += 1
	return nombre

# --- Affichage ---------------------------------------------------------------

func fiche(id: String) -> Dictionary:
	for e: Dictionary in reglages.etapes:
		if e.id==id:
			return e
	return {}

## Nom de la touche, ou du bouton de manette si le jeu en associe un à l'action.
func touche(id: String) -> String:
	var ui := _interface()
	match id:
		"marche": return _bouton("walk_forward","WASD" if ui!=null and ui.etat.lire("reglages").clavier==1 else "ZQSD")
		"telephone": return _bouton("phone","TAB")
		"rencontre": return _bouton("greet","G")
		"passer": return NOMS_BOUTONS[CROIX[reglages.bouton]] if _manette and CROIX.has(reglages.bouton) else "T"
	return "M"

func _bouton(action: String, clavier: String) -> String:
	if _manette and InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion:
				return "Stick gauche" if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y] else "Stick droit"
			if event is InputEventJoypadButton:
				return NOMS_BOUTONS.get(event.button_index,"Bouton %d" % event.button_index)
	return clavier

func _dessiner() -> void:
	if monde==null or (not regles.en_cours and _message_reste<=0.0):
		return
	var e := VV.echelle_texte
	VV.voile(_cadre,Vector2.ZERO,Vector2(1050,330)*e,.74)
	if _message_reste>0.0:
		VV.texte(_cadre,Vector2(64,84),_message,"enseigne",38,VV.WOURI,0,true)
		if not regles.en_cours:
			_ligne_passer(84+24*e,"Maintenir : revoir les conseils")
		return
	var id := regles.courante()
	var f := fiche(id)
	if f.is_empty():
		return
	var titre := VV.texte(_cadre,Vector2(64,84),f.titre,"enseigne",38,VV.CRAIE,0,true)
	VV.texte(_cadre,Vector2(64+titre+20,84),"%d / %d" % [regles.rang(),regles.actives.size()],"texte",24,VV.GRIS,0,true)
	var y := 84+24*e
	var x := 64+VV.touche(_cadre,Vector2(64,y),touche(id))+16
	var phrase: String = f.suite if regles.suite() and not f.suite.is_empty() else f.texte
	var haut := VV.paragraphe(_cadre,Vector2(x,y+29*e),phrase,"texte",28,620*e,VV.CRAIE,0,true)
	_ligne_passer(y+maxf(38*e,haut)+18*e,"Passer.  Maintenir : tout passer")
	if id=="rencontre" and reglages.montrer_personne and not monde.phone_open:
		_montrer_personne()

func _ligne_passer(y: float, texte: String) -> void:
	var tenu := _appui/MAINTIEN if _appui>=COURT else 0.0
	var l := VV.touche(_cadre,Vector2(64,y),touche("passer"),30,tenu)
	VV.texte(_cadre,Vector2(64+l+12,y+23*VV.echelle_texte),texte,"texte",24,VV.GRIS,0,true)

## Nom et distance au-dessus de la personne la plus proche. À portée de salut,
## l'interface du jeu montre déjà la touche.
func _montrer_personne() -> void:
	var ici: Vector3 = monde.actor().global_position
	var proche: Node3D
	var distance := INF
	for corps: Node3D in [monde.pedestrians.nearest(ici,PORTEE_REPERE),monde.residents.nearest(ici,PORTEE_REPERE)]:
		if corps==null:
			continue
		var d := Vector2(corps.global_position.x-ici.x,corps.global_position.z-ici.z).length()
		if d<distance:
			distance = d
			proche = corps
	if proche==null or distance<=PORTEE_SALUT:
		return
	var tete := proche.global_position+Vector3(0,2.0,0)
	if monde.camera.is_position_behind(tete):
		return
	var p: Vector2 = monde.camera.unproject_position(tete)
	if Rect2(Vector2.ZERO,_cadre.size).has_point(p):
		VV.texte(_cadre,p,"%s, %d m" % [proche.identity,roundi(distance)],"gras",26,VV.CRAIE,1,true)
