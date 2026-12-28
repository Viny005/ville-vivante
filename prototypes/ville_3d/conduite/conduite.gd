extends Node3D
## Voiture conduite par le joueur : monter, conduire, freiner, descendre, et la
## remettre sur la route quand elle est coincée. Carrosserie, dégâts et modèle
## détaillé viennent de traffic_vehicle.gd ; les règles pures, de regles.gd.
## Le module lit ses propres touches et ne modifie pas les actions du jeu.
const Vehicle = preload("res://traffic_vehicle.gd")
const Reglages = preload("res://conduite/reglages.gd")
const Regles = preload("res://conduite/regles.gd")
const VV = preload("res://interface/style.gd")

const SOL := .035                      ## même hauteur que la circulation
const VOIE := 2.15                     ## milieu des deux voies de traffic.gd
const BOUT := 76.0
## Stationnement à cheval sur le bord, hors du passage de la circulation :
## position, puis cap. La première place libre est prise.
const PLACES := [[Vector3(4.4,SOL,-6),PI],[Vector3(4.4,SOL,-14),PI],[Vector3(4.4,SOL,12),PI],
	[Vector3(-4.4,SOL,12),0.0],[Vector3(-4.4,SOL,-8),0.0]]
## Où poser le conducteur, en repère de la voiture : son côté d'abord (+X).
const SORTIES := [Vector3(1.45,0,.1),Vector3(-1.45,0,.1),Vector3(1.45,0,-1.3),Vector3(-1.45,0,-1.3),
	Vector3(0,0,-2.8),Vector3(0,0,2.8)]
const PORTEE := 1.6                    ## mètres entre le joueur et la carrosserie
const VITESSE_SORTIE := 1.0
const DELAI_BLOCAGE := 2.0
const FORME_MIN := .35                 ## même très abîmée, la voiture roule encore
const CHOC_MAX := 8.5
## Le corps caché du conducteur est tenu ici : la caméra du jeu, qui part de sa
## tête, reste au-dessus du toit et ne bute pas sur la voiture elle-même.
const HAUTEUR_CONDUCTEUR := .3
const REPOS_REGARD := 1.2
const AVANT := [KEY_W,KEY_Z,KEY_UP]
const ARRIERE := [KEY_S,KEY_DOWN]
const GAUCHE := [KEY_A,KEY_Q,KEY_LEFT]
const DROITE := [KEY_D,KEY_RIGHT]
const BOUTONS := {"y":JOY_BUTTON_Y,"x":JOY_BUTTON_X,"b":JOY_BUTTON_B}
const RIEN := {"gaz":0.0,"frein":0.0,"volant":0.0,"main":false,"regard":Vector2.ZERO}

var reglages: Dictionary = Reglages.defaults()
var monde
var voiture: CharacterBody3D
var conducteur: CharacterBody3D
var au_volant := false
var vitesse := 0.0                     ## m/s, négative en marche arrière
var braquage := 0.0
var bloquee := false
var message := ""
var _message_reste := 0.0
var _aide_reste := 0.0
var _effort := 0.0                     ## secondes à pousser sans avancer
var _attente := 3                      ## pas physiques avant de garer : le décor doit exister
var _relache := 0
var _porte := false
var _reprise := false
var _manette := false
var _appareil := 0
var _angle_roues := 0.0
var _cap_vu := 0.0
var _regard_repos := 0.0
var _nuit := -1
var _reperes: Array[Node3D] = []
var _calque: CanvasLayer
var _cadre: Control
var _boite := BoxShape3D.new()
var _capsule := CapsuleShape3D.new()

func _init() -> void:
	name = "Conduite"
	# Avant le monde : le personnage est déjà tenu quand le jeu lit ses touches.
	process_physics_priority = -10
	_capsule.radius = .32
	_capsule.height = 1.76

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
	voiture = Vehicle.new()
	voiture.configure("VV CONDUITE",Color(reglages.couleur),false,VOIE,1.0)
	add_child(voiture)
	voiture.attendre(true)
	for x: float in [-.6,.6]:
		for z: float in [-1.7,0.0,1.7]:
			var repere := Node3D.new()
			repere.position = Vector3(x,0,z)
			voiture.add_child(repere)
			_reperes.append(repere)
	_habiller()

func regler(valeurs: Dictionary) -> void:
	reglages = valeurs.duplicate(true)
	if voiture==null:
		return
	if not reglages.actif:
		descendre(true)
		voiture.attendre(true)
	_habiller()

## Points que la circulation doit éviter, à ajouter aux personnes qu'elle reçoit.
func obstacles() -> Array:
	return [] if voiture==null or voiture.en_attente else _reperes

func _habiller() -> void:
	var visuels: Dictionary = monde.configuration.data.visuals
	voiture.solidite = float(reglages.solidite)/100.0
	voiture.habiller("berline",Color(reglages.couleur),reglages.plaque,"",visuels.vehicles)
	if voiture.realiste!=null:
		voiture.realiste.seuil_vitre = visuels.glass_threshold
		voiture.refresh_damage()
	_nuit = -1
	_asseoir()

func _asseoir() -> void:
	if au_volant and voiture.realiste!=null and voiture.realiste.conducteur==null:
		voiture.realiste.asseoir(conducteur.modele)

# --- Monter et descendre -----------------------------------------------------

func proche(point: Vector3) -> bool:
	var local := voiture.to_local(point)
	var ecart := Vector2(maxf(0.0,absf(local.x)-Regles.DEMI_LARGEUR),maxf(0.0,absf(local.z)-Regles.DEMI_LONGUEUR))
	return absf(local.y)<1.5 and ecart.length()<=PORTEE

func peut_monter() -> bool:
	if au_volant or voiture==null or voiture.en_attente or _relache>0 or not reglages.actif or monde.menu_open:
		return false
	return monde.actor().condition.mobility()>0.0 and proche(monde.actor().global_position)

func monter() -> bool:
	if not peut_monter():
		return false
	conducteur = monde.actor()
	au_volant = true
	vitesse = 0.0
	braquage = 0.0
	_effort = 0.0
	bloquee = false
	_aide_reste = 10.0 if reglages.aide else 0.0
	_message_reste = 0.0
	monde.phone_open = false
	monde.heading = voiture.rotation.y+PI
	monde.pitch = -.12
	_cap_vu = monde.heading
	_regard_repos = 0.0
	_tenir()
	_asseoir()
	return true

## force : quitter la voiture quoi qu'il arrive, par exemple si un autre
## protagoniste prend la main.
func descendre(force: bool = false) -> bool:
	if not au_volant:
		return false
	if not force and absf(vitesse)>VITESSE_SORTIE:
		_dire("Arrête-toi avant de descendre")
		return false
	var place := _place_sortie()
	if not place.is_finite():
		if not force:
			_dire("Pas la place de sortir ici. Avance un peu, ou remets la voiture sur la route")
			return false
		place = voiture.to_global(SORTIES[0])
		place.y = .12
	au_volant = false
	vitesse = 0.0
	braquage = 0.0
	bloquee = false
	_rouler(0.0,false)
	if voiture.realiste!=null and voiture.realiste.conducteur!=null:
		voiture.realiste.conducteur.queue_free()
		voiture.realiste.conducteur = null
	conducteur.global_position = place
	conducteur.velocity = Vector3.ZERO
	conducteur.collision_layer = 2
	conducteur.collision_mask = 1
	conducteur.visible = true
	conducteur.direction = voiture.rotation.y+PI
	conducteur.figure.rotation.y = conducteur.direction
	conducteur = null
	var joueur: Dictionary = monde.configuration.data.modules.joueur
	monde.camera_offset = Vector3(joueur.camera_epaule,joueur.camera_hauteur,joueur.camera_distance)
	monde.pitch = -.18
	# Le bouton qui fait descendre ne doit pas agir aussi dans la rue.
	_relache = 2
	return true

## Première place où un adulte tient debout, sans mur entre elle et la voiture.
func _place_sortie() -> Vector3:
	var espace := get_world_3d().direct_space_state
	var ignores: Array[RID] = [voiture.get_rid(),conducteur.get_rid()]
	var demande := PhysicsShapeQueryParameters3D.new()
	demande.shape = _capsule
	demande.collision_mask = 3
	demande.exclude = ignores
	var centre := voiture.global_position+Vector3(0,1.0,0)
	for local: Vector3 in SORTIES:
		var point := voiture.to_global(local)
		point.y = .12
		demande.transform = Transform3D(Basis.IDENTITY,point+Vector3(0,.9,0))
		if not espace.intersect_shape(demande,1).is_empty():
			continue
		var rayon := PhysicsRayQueryParameters3D.create(centre,Vector3(point.x,centre.y,point.z),1,ignores)
		if espace.intersect_ray(rayon).is_empty():
			return point
	return Vector3.INF

## Repris à chaque pas : une page F2 ou un changement de tenue peut avoir remis
## les collisions, la caméra ou les touches du personnage.
func _tenir() -> void:
	conducteur.visible = false
	conducteur.collision_layer = 0
	conducteur.collision_mask = 0
	conducteur.velocity = Vector3.ZERO
	conducteur.global_position = voiture.global_position+Vector3(0,HAUTEUR_CONDUCTEUR,0)
	monde.menu_open = true
	monde.camera_offset = Vector3(0,reglages.camera_hauteur,reglages.camera_distance)
	# Une apostrophe de passant attendrait une réponse impossible depuis la voiture.
	if not monde.encounters.pending.is_empty():
		monde.encounters.settle("ignored")
		monde.end_encounter()

# --- Touches -----------------------------------------------------------------

func _ecran_ouvert() -> bool:
	return "ui" in monde and monde.ui!=null and monde.ui.ecran!=null

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
		_manette = true
		_appareil = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		_manette = false
	if monde==null or voiture==null or monde.config_editor.visible or _ecran_ouvert():
		return
	var pris := false
	if _appui(event,KEY_F,BOUTONS[reglages.bouton]) and (au_volant or peut_monter()):
		_porte = true
		pris = true
	elif au_volant and _appui(event,KEY_R,JOY_BUTTON_BACK):
		_reprise = true
		pris = true
	elif au_volant and event is InputEventJoypadButton and event.button_index==JOY_BUTTON_A:
		pris = true   # frein à main, lu plus bas
	if pris:
		get_viewport().set_input_as_handled()

func _appui(event: InputEvent, touche: int, bouton: int) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode==touche
	return event is InputEventJoypadButton and event.pressed and event.button_index==bouton

func _touche(codes: Array) -> float:
	for code: int in codes:
		if Input.is_key_pressed(code):
			return 1.0
	return 0.0

func _axe(axe: int) -> float:
	return Regles.stick(Input.get_joy_axis(_appareil,axe))

func lire_commandes() -> Dictionary:
	return {"gaz":maxf(_touche(AVANT),_axe(JOY_AXIS_TRIGGER_RIGHT)),
		"frein":maxf(_touche(ARRIERE),_axe(JOY_AXIS_TRIGGER_LEFT)),
		"volant":clampf(_touche(GAUCHE)-_touche(DROITE)-_axe(JOY_AXIS_LEFT_X),-1.0,1.0),
		"main":Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(_appareil,JOY_BUTTON_A),
		"regard":Vector2(_touche([KEY_L])-_touche([KEY_J])+_axe(JOY_AXIS_RIGHT_X),
			_touche([KEY_K])-_touche([KEY_I])+_axe(JOY_AXIS_RIGHT_Y))}

# --- Un pas physique ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	if monde==null or voiture==null:
		return
	# Le monde s'arrête aussi quand l'atelier F2 est ouvert.
	if monde.config_editor.visible:
		_porte = false
		_reprise = false
		_cadre.queue_redraw()
		return
	if voiture.en_attente and reglages.actif:
		_attente -= 1
		if _attente<0:
			_garer()
	if _relache>0:
		_relache -= 1
		if _relache==0:
			monde.menu_open = _ecran_ouvert()
	if au_volant and monde.actor()!=conducteur:
		descendre(true)
	if _porte:
		_porte = false
		if au_volant:
			descendre()
		else:
			monter()
	if au_volant:
		if _reprise:
			remettre_sur_la_route()
		# Carte ou carnet ouvert : la voiture s'arrête doucement.
		var commandes := lire_commandes() if not _ecran_ouvert() else RIEN.merged({"main":true},true)
		_regarder(delta,commandes.regard)
		avancer(delta,commandes)
		_tenir()
	_reprise = false
	_message_reste = maxf(0.0,_message_reste-delta)
	_aide_reste = maxf(0.0,_aide_reste-delta)
	_apparence()
	_cadre.queue_redraw()

func avancer(delta: float, commandes: Dictionary) -> void:
	var pluie := clampf(float(monde.weather_state.get("wetness",0.0)),0.0,1.0)
	var adherence := lerpf(1.0,maxf(.3,float(reglages.adherence_pluie)),pluie)
	var forme := maxf(FORME_MIN,voiture.damage.speed_factor())
	var ancienne := vitesse
	vitesse = Regles.vitesse(vitesse,commandes.gaz,commandes.frein,commandes.main,reglages,forme,adherence,delta)
	if vitesse!=0.0:
		# Les passants n'ont pas de collision : la voiture freine d'elle-même.
		var points := _personnes().map(func(personne): return personne.global_position)
		var ecart := Regles.ecart_personnes(voiture.global_transform,signf(vitesse),points)
		vitesse = signf(vitesse)*minf(absf(vitesse),Regles.vitesse_sure(ecart,float(reglages.freinage)))
	braquage = Regles.braquage(braquage,commandes.volant,vitesse,adherence,float(reglages.maniabilite)/100.0,delta)
	var cap := voiture.rotation.y
	var tourne := Regles.lacet(vitesse,braquage,delta)
	var trajet := Regles.deplacement(cap,vitesse,tourne,delta)
	# move_and_collide ne contrôle pas la rotation : l'arrière entrerait dans un mur.
	if tourne!=0.0 and not _libre(Transform3D(Basis(Vector3.UP,cap+tourne),voiture.global_position+trajet),-.08) and _libre(voiture.global_transform,-.08):
		tourne = 0.0
		trajet = Regles.deplacement(cap,vitesse,0.0,delta)
	voiture.rotation.y = wrapf(cap+tourne,-PI,PI)
	monde.heading = wrapf(monde.heading+tourne,-PI,PI)
	_cap_vu = monde.heading
	var depart := voiture.global_position
	_deplacer(trajet)
	var fait := voiture.global_position-depart
	_rouler(fait.dot(Regles.direction(voiture.rotation.y)),commandes.main or absf(vitesse)<absf(ancienne)-ROULEMENT*delta)
	_surveiller(delta,commandes,fait.length())

## Au-delà de ce ralentissement (m/s²), les feux de freinage s'allument.
const ROULEMENT := 1.5

func _deplacer(trajet: Vector3) -> void:
	var reste := trajet
	for essai in 2:
		var choc := voiture.move_and_collide(reste)
		if choc==null:
			if essai==0 and trajet.length()>.04:
				voiture.contact_latched = false
			break
		var normale := choc.get_normal()
		normale.y = 0.0
		if normale.length()<.1:
			break
		normale = normale.normalized()
		if essai==0:
			_heurter(choc,normale)
		# Le reste du trajet glisse le long de l'obstacle.
		reste = choc.get_remainder().slide(normale)
		reste.y = 0.0
	voiture.position.y = SOL

func _heurter(choc: KinematicCollision3D, normale: Vector3) -> void:
	var sens := Regles.direction(voiture.rotation.y)
	var allure := sens*vitesse
	var autre := choc.get_collider()
	var relative := allure
	if autre is Vehicle:
		relative -= Vector3(0,0,autre.direction*autre.speed)
	var force := clampf(-relative.dot(normale)/CHOC_MAX,0.0,1.0)
	if reglages.degats and voiture.register_contact(voiture.to_local(choc.get_position()),force) and autre is Vehicle:
		autre.register_contact(autre.to_local(choc.get_position()),force)
	if allure.dot(normale)<0.0:
		vitesse *= 1.0-pow(normale.dot(sens),2.0)

func _rouler(distance: float, freine: bool) -> void:
	voiture.animate(distance,freine)
	_angle_roues = fmod(_angle_roues+distance/Vehicle.WHEEL_RADIUS,TAU)
	for i: int in voiture.wheels.size():
		# Ordre de traffic_vehicle.gd : arrière puis avant, de chaque côté.
		voiture.wheels[i].basis = Basis(Vector3.UP,braquage if i%2==1 else 0.0)*Basis(Vector3.RIGHT,_angle_roues)
	if voiture.realiste!=null:
		voiture.realiste.rouler(0.0,braquage)

## Tout le monde sauf le conducteur.
func _personnes() -> Array:
	var gens: Array = []
	gens.append_array(monde.characters)
	gens.append_array(monde.pedestrians.people)
	gens.append_array(monde.residents.people)
	return gens.filter(func(personne): return is_instance_valid(personne) and personne!=conducteur)

## La souris est lue par le monde ; ici, le stick, les touches et le retour
## derrière la voiture quand le joueur ne regarde plus ailleurs.
func _regarder(delta: float, regard: Vector2) -> void:
	var bouge := absf(angle_difference(_cap_vu,monde.heading))>.0005 or not regard.is_zero_approx()
	monde.heading -= regard.x*1.8*delta
	monde.pitch -= regard.y*delta*(-1.0 if monde.look_invert else 1.0)
	_regard_repos = 0.0 if bouge else _regard_repos+delta
	if _regard_repos>REPOS_REGARD and absf(vitesse)>1.5:
		monde.heading = lerp_angle(monde.heading,voiture.rotation.y+PI,1.0-exp(-3.0*delta))
	# Jamais sous l'horizontale : le rayon de la caméra toucherait le toit.
	monde.pitch = clampf(monde.pitch,-.88,0.0)

# --- Reprise après blocage ---------------------------------------------------

func _surveiller(delta: float, commandes: Dictionary, parcouru: float) -> void:
	if parcouru>.3*delta:
		_effort = 0.0
	elif not commandes.main and maxf(commandes.gaz,commandes.frein)>.5:
		_effort += delta
	bloquee = _effort>=DELAI_BLOCAGE

## Pose la voiture sur la place libre la plus proche, dans le sens de sa voie.
func remettre_sur_la_route() -> bool:
	if not au_volant:
		return false
	if not bloquee and absf(vitesse)>VITESSE_SORTIE:
		_dire("Arrête-toi avant de remettre la voiture sur la route")
		return false
	var place := _place_sur_route(voiture.global_position.z,1.0 if cos(voiture.rotation.y)>=0.0 else -1.0)
	if place.is_empty():
		_dire("La rue est pleine. Réessaie dans un instant")
		return false
	voiture.global_transform = place[0]
	voiture.contact_latched = false
	vitesse = 0.0
	braquage = 0.0
	_effort = 0.0
	bloquee = false
	monde.heading = voiture.rotation.y+PI
	_cap_vu = monde.heading
	_dire("Voiture remise sur la route")
	return true

## Une liste vide, ou un seul Transform3D.
func _place_sur_route(depuis: float, prefere: float) -> Array:
	for i in 52:   # pas de 3 m : toute la rue, d'un bout à l'autre
		for cote: float in [1.0,-1.0]:
			var z := clampf(depuis+cote*i*3.0,-BOUT,BOUT)
			for sens: float in [prefere,-prefere]:
				var point := Vector3(-sens*VOIE,SOL,z)
				var repere := Transform3D(Basis(Vector3.UP,0.0 if sens>0.0 else PI),point)
				if _libre(repere,.3) and monde.traffic.entry_clear(point,voiture,_personnes()):
					return [repere]
	return []

func _garer() -> void:
	var trouve: Array = []
	for place: Array in PLACES:
		var repere := Transform3D(Basis(Vector3.UP,place[1]),place[0])
		if _libre(repere,.3):
			trouve = [repere]
			break
	if trouve.is_empty():
		trouve = _place_sur_route(0.0,1.0)
	if not trouve.is_empty():
		voiture.global_transform = trouve[0]
		voiture.attendre(false)

## Vrai si la voiture, élargie de marge mètres, ne touche rien à cet endroit.
func _libre(repere: Transform3D, marge: float) -> bool:
	_boite.size = Vector3(1.84+2.0*marge,1.42,4.36+2.0*marge)
	var demande := PhysicsShapeQueryParameters3D.new()
	demande.shape = _boite
	demande.collision_mask = 3
	var ignores: Array[RID] = [voiture.get_rid()]
	demande.exclude = ignores
	demande.transform = repere*Transform3D(Basis.IDENTITY,Vector3(0,.84,0))
	return get_world_3d().direct_space_state.intersect_shape(demande,1).is_empty()

# --- Affichage ---------------------------------------------------------------

func _apparence() -> void:
	if voiture.realiste==null:
		return
	var distance := voiture.global_position.distance_to(monde.actor().global_position)
	var limite: float = monde.configuration.data.visuals.distance
	voiture.montrer_detail(distance<limite+(3.0 if voiture.realiste.visible else 0.0))
	var minute: int = monde.game_minute()%1440
	var nuit := 1 if minute>=1080 or minute<420 else 0
	if nuit!=_nuit:
		_nuit = nuit
		voiture.realiste.regler_feux(false,nuit==1)

func _dire(texte: String) -> void:
	message = texte
	_message_reste = 3.5

func _dessiner() -> void:
	if monde==null or voiture==null or monde.config_editor.visible or _ecran_ouvert():
		return
	var taille := _cadre.size
	var porte: String = Reglages.BOUTONS[reglages.bouton] if _manette else "F"
	var reprise := "Select" if _manette else "R"
	if not au_volant:
		if peut_monter():
			VV.aides(_cadre,Vector2(taille.x*.5+150,taille.y-150),[[porte,"Monter dans la voiture"]])
		return
	VV.texte(_cadre,Vector2(taille.x*.5,taille.y-56),"%d km/h" % roundi(absf(vitesse)*3.6),"gras",40,VV.CRAIE,1,true)
	if bloquee:
		VV.aides(_cadre,Vector2(taille.x*.5+230,taille.y-150),[[reprise,"Remettre la voiture sur la route"]])
	if _message_reste>0.0:
		VV.texte(_cadre,Vector2(taille.x*.5,taille.y*.22),message,"gras",28,VV.CRAIE,1,true)
	if _aide_reste>0.0:
		var lignes := [[["RT","Accélérer"],["LT","Freiner, reculer"],["Stick","Tourner"]],[["A","Frein à main"],[reprise,"Remettre sur la route"],[porte,"Descendre"]]] if _manette \
			else [[["Z","Accélérer"],["S","Freiner, reculer"],["Q D","Tourner"]],[["Espace","Frein à main"],[reprise,"Remettre sur la route"],[porte,"Descendre"]]]
		for i: int in lignes.size():
			VV.aides(_cadre,Vector2(taille.x-48,taille.y-44-(1-i)*58*VV.echelle_texte),lignes[i])
