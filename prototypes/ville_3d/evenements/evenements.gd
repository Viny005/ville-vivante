extends Node3D
## Événements de quartier à Akwa : match de rue, soir de match, fête, marché du matin.
## Facultatifs : rien ici ne bloque une mission, ne met en pause ni ne touche à l'argent.
## regles.gd décide quand ; ce nœud met en scène ce qui est proche du joueur.
## À laisser à l'origine du monde : les lieux sont donnés en coordonnées du monde.
signal but_vu(lieu: String, camp: String)

const Reglages = preload("res://evenements/reglages.gd")
const Regles = preload("res://evenements/regles.gd")
const Sons = preload("res://evenements/sons.gd")
const Personne = preload("res://player.gd")

## Emplacements choisis d'après city.gd : passages, cours et bord extérieur des
## trottoirs. « chemin » part d'un point caché derrière les façades.
const LIEUX := [
	{"id":"terrain","evenement":"match_rue","centre":Vector3(-17,0,-42.25),"chemin":[Vector3(-22.5,.12,-62),Vector3(-22.5,.12,-46)]},
	{"id":"snack_du_coin","evenement":"soir_match","centre":Vector3(7.6,0,-56),"chemin":[Vector3(21,.12,-66.5),Vector3(6.6,.12,-66.5)]},
	{"id":"cafe","evenement":"soir_match","centre":Vector3(7.6,0,76),"chemin":[Vector3(21,.12,69.3),Vector3(6.6,.12,69.3)]},
	{"id":"cour_fete","evenement":"fete","centre":Vector3(-26.5,0,60),"chemin":[Vector3(-22.5,.12,40),Vector3(-22.5,.12,52)]},
	{"id":"marche","evenement":"marche","centre":Vector3(-8.2,0,31),"chemin":[Vector3(-21,.12,40),Vector3(-7.4,.12,40)]}]
const ETALS := [28.0,30.6,33.2]
const HOMMES := ["passant_joel","passant_armand","rodrigue_bendskineur","barthelemy_taximan"]
const FEMMES := ["passante_estelle","passante_sandrine","passante_claudine","passante_nadine"]
const HAUTS := [Color("#c0452f"),Color("#2f6f55"),Color("#d8a63c"),Color("#3f6d95"),Color("#ddd5c2"),Color("#7a4a78")]
const BAS := [Color("#333b47"),Color("#54433c"),Color("#233849")]
const PEAUX := [Color("#5d3928"),Color("#68432f"),Color("#794c36"),Color("#4d3022")]
const HORS_VUE := 24.0        ## au-delà, une personne peut apparaître sur place
const POSE_DECOR := 14.0      ## rien ne se monte ni ne se démonte sous les yeux du joueur
const LONG := 6.0             ## demi-terrain, en mètres
const LARGE := 3.3
const BUT := .9
const JOUEURS := 6
const PHRASES := {
	"terrain":["Ici ! Ici ! Passe !","Qui a vu ça ? Il était dedans !","Encore cinq minutes et on change."],
	"terrain_pause":["On attend que la pluie passe.","Le ballon ne roule plus, patience."],
	"match":["Il fallait tirer !","Le gardien dort ou quoi ?","Pousse-toi un peu, on ne voit pas."],
	"mi_temps":["Quinze minutes. Tu crois qu'ils vont tenir ?","Le milieu de terrain est fatigué."],
	"rien":["Le courant a choisi son moment !","Écoute les klaxons, tu sauras le score."],
	"telephone":["Le son est en retard, mais ça passe.","Monte le volume du téléphone !"],
	"joie":["BUUUT !","Je l'avais dit ! Je l'avais dit !"],
	"peine":["Non, non, non...","Qui le marquait, celui-là ?"],
	"cour_fete":["Entre, la famille ! Il y a de la place.","Celle-là, tu dois la danser."],
	"cour_fete_calme":["Sans courant, on va chanter nous-mêmes.","On patiente, la soirée est longue."],
	"marche":["Tout est frais de ce matin.","Regarde seulement, on va s'entendre."],
	"marche_pluie":["Viens sous la bâche.","La pluie vide le marché, mais pas mes paniers."]}

var reglages: Dictionary = Reglages.defaults()
var conditions
var scenes: Dictionary = {}       ## id du lieu -> état de la mise en scène
var klaxons_donnes := 0

var _pluie: Callable
var _sons: Dictionary = {}
var _voix: Array[AudioStreamPlayer3D] = []
var _file: Array = []             ## sons à venir : {"dans","son","ou","force"}
var _matieres: Dictionary = {}
var _detaille := false
var _limite_detail := 35.0
var _attente := 0.0
var _temps := 0.0
var _buts: Array = []
var _buts_jour := -1
var _klaxon_jour := -1
var _klaxon_connu := 0

## pluie : fonction (minute) -> 0 à 1, par exemple weather_model.rain_at.
func installer(les_conditions, pluie: Callable) -> void:
	conditions = les_conditions
	_pluie = pluie
	_sons = Sons.fabriquer()
	for i: int in 8:
		var voix := AudioStreamPlayer3D.new()
		voix.unit_size = 9.0
		voix.max_distance = 110.0
		add_child(voix)
		_voix.append(voix)
	for lieu: Dictionary in LIEUX:
		scenes[lieu.id] = {"lieu":lieu,"decor":null,"gens":[],"jour":-1,"connu":0,"image":"","panne":-1,
			"joie":0.0,"peine":0.0,"etat":"aucun","mi_temps":false,"courant":true,"pluie":0.0,"foot":{},"pieces":{}}

func regler(donnees: Dictionary) -> void:
	reglages = donnees.duplicate(true)
	_buts_jour = -1

func habiller(detaille: bool, distance: float = 35.0) -> void:
	_detaille = detaille
	_limite_detail = distance
	for scene: Dictionary in scenes.values():
		for f: Dictionary in scene.gens:
			f.corps.habiller(f.modele if detaille else "")

## Toutes les personnes présentes, pour que la circulation les évite.
func personnes() -> Array:
	var res: Array = []
	for scene: Dictionary in scenes.values():
		for f: Dictionary in scene.gens:
			res.append(f.corps)
	return res

## Phrase entendue près d'un événement, ou "". Rien à valider, rien à fermer.
func phrase(point: Vector3, rayon: float = 6.0) -> String:
	for id: String in scenes:
		var scene: Dictionary = scenes[id]
		if scene.gens.is_empty() or not scene.gens.any(func(f): return _ecart(f.corps.global_position,point)<rayon):
			continue
		if scene.etat not in ["actif","pause"]:
			continue
		var cle := id
		if scene.lieu.evenement=="soir_match":
			cle = "joie" if scene.joie>0.0 else "peine" if scene.peine>0.0 else str(scene.image) if scene.image in ["rien","telephone"] else "mi_temps" if scene.mi_temps else "match"
		elif id=="terrain" and scene.etat=="pause":
			cle = "terrain_pause"
		elif id=="cour_fete" and (scene.etat=="pause" or not scene.courant):
			cle = "cour_fete_calme"
		elif id=="marche" and (scene.etat=="pause" or scene.pluie>.15):
			cle = "marche_pluie"
		var lignes: Array = PHRASES[cle]
		return str(Regles.fiche(reglages,scene.lieu.evenement).nom)+" : "+str(lignes[int(_temps/8.0)%lignes.size()])
	return ""

# --- Chaque image physique ----------------------------------------------------

## vehicules : ceux de la circulation, pour les klaxons. Peut être vide.
func tick(delta: float, minute: int, joueur: Vector3, vehicules: Array = []) -> void:
	if delta<=0.0 or conditions==null:
		return
	_temps += delta
	_attente = maxf(0.0,_attente-delta)
	_jouer_file(delta)
	_klaxonner(minute,vehicules)
	var ordre: Array = scenes.values()
	ordre.sort_custom(func(a,b): return _ecart(a.lieu.centre,joueur)<_ecart(b.lieu.centre,joueur))
	var budget: int = reglages.personnes_max
	for scene: Dictionary in ordre:
		budget -= _mettre_en_scene(scene,minute,joueur,budget,delta)

## Retourne le nombre de personnes présentes, à retirer du budget commun.
func _mettre_en_scene(scene: Dictionary, minute: int, joueur: Vector3, budget: int, delta: float) -> int:
	var lieu: Dictionary = scene.lieu
	var e := Regles.etat(reglages,lieu.evenement,minute,_pluie)
	var ecart := _ecart(lieu.centre,joueur)
	var decor: Node3D = scene.decor
	var visible_ici: bool = decor!=null and decor.visible
	var en_cours: bool = e.etat in ["actif","pause"]
	var pres := ecart<float(reglages.distance)+(6.0 if visible_ici else 0.0)
	if not pres:
		if visible_ici:
			_vider(scene)
		scene.etat = e.etat
		scene.jour = -1
		return 0
	if en_cours and not visible_ici and ecart>POSE_DECOR:
		_montrer(scene,true)
		visible_ici = true
	elif not en_cours and visible_ici and scene.gens.is_empty() and ecart>POSE_DECOR:
		_montrer(scene,false)
		visible_ici = false
	scene.etat = e.etat
	scene.pluie = float(_pluie.call(minute))
	scene.courant = bool(conditions.conditions(conditions.sector(lieu.centre),minute).get("power",true))
	scene.joie = maxf(0.0,scene.joie-delta)
	scene.peine = maxf(0.0,scene.peine-delta)
	if visible_ici:
		_actualiser(scene,e,minute,en_cours)
	var voulu := 0
	if en_cours and visible_ici:
		voulu = mini(int(Regles.fiche(reglages,lieu.evenement).monde),maxi(0,budget))
		if lieu.id=="marche" and scene.pluie>.15:
			voulu = mini(voulu,3+int((voulu-3)*.5))   # les vendeuses restent, les clients partent
	_peupler(scene,voulu,ecart,joueur)
	for f: Dictionary in scene.gens.duplicate():
		if f.part and ((f.trajet as Array).is_empty() or ecart>HORS_VUE):
			_retirer(scene,f)
	if not scene.foot.is_empty() and scene.etat=="actif":
		_ballon(scene,joueur,delta)
	for f: Dictionary in scene.gens:
		_animer(scene,f,joueur,delta)
	return scene.gens.size()

# --- Soir de match --------------------------------------------------------------

func _liste_buts(jour: int) -> Array:
	if _buts_jour!=jour:
		_buts_jour = jour
		_buts = Regles.buts(reglages,jour)
	return _buts

func _suivre_match(scene: Dictionary, e: Dictionary, minute: int) -> void:
	if scene.courant:
		scene.panne = -1
	elif int(scene.panne)<0:
		scene.panne = minute
	var avant: String = scene.image
	scene.image = Regles.image(reglages,scene.courant,0 if scene.courant else minute-int(scene.panne))
	scene.mi_temps = Regles.mi_temps(reglages,e.ecoule)
	var liste := _liste_buts(e.jour)
	var marques := Regles.marques(liste,e.ecoule)
	if int(scene.jour)!=int(e.jour):
		# Le joueur arrive en cours de match : les spectateurs connaissent déjà le score.
		scene.jour = e.jour
		scene.connu = marques
		avant = scene.image
	if avant in ["tele","groupe"] and scene.image in ["rien","telephone"]:
		scene.peine = 4.0
		_programmer(0.0,"deception",scene.lieu.centre+Vector3(0,1.6,0),.7)
	elif avant=="rien" and scene.image!="rien" and marques<=int(scene.connu):
		_programmer(0.0,"clameur",scene.lieu.centre+Vector3(0,1.6,0),.35)
	# Sans image, personne ne réagit : le but est découvert au retour du courant.
	if scene.image!="rien" and marques>int(scene.connu):
		scene.connu = marques
		_reagir(scene,str(liste[marques-1].camp),.6 if scene.image=="telephone" else 1.0)

func _reagir(scene: Dictionary, camp: String, force: float) -> void:
	var bouche: Vector3 = scene.lieu.centre+Vector3(0,1.6,0)
	if camp=="nous":
		scene.joie = 8.0*force
		scene.peine = 0.0
		_programmer(0.0,"clameur",bouche,force)
		if bool(reglages.vuvuzelas):
			for i: int in 3:
				_programmer(.7+i*1.3,"vuvuzela",bouche+Vector3(-.6,0,(i-1)*1.4),.55*force)
	else:
		scene.peine = 5.0
		scene.joie = 0.0
		_programmer(0.0,"deception",bouche,.8*force)
	for f: Dictionary in scene.gens:
		if camp=="nous" and not f.part:
			f.corps.faire_geste(&"Danse" if int(f.rang)%2==0 else &"Salut",scene.joie)
	but_vu.emit(str(scene.lieu.id),camp)

## Les automobilistes suivent à la radio : on les entend même pendant une coupure.
func _klaxonner(minute: int, vehicules: Array) -> void:
	var e := Regles.etat(reglages,"soir_match",minute,_pluie)
	if e.etat!="actif":
		return
	var liste := _liste_buts(e.jour)
	var marques := Regles.marques(liste,e.ecoule)
	if _klaxon_jour!=int(e.jour):
		_klaxon_jour = e.jour
		_klaxon_connu = marques
	if marques<=_klaxon_connu:
		_klaxon_connu = marques
		return
	_klaxon_connu = marques
	if liste[marques-1].camp!="nous":
		return
	for i: int in vehicules.size():
		if Regles.Population.roll(int(reglages.graine),int(e.jour),marques,60+i)>=float(reglages.klaxons):
			continue
		for coup: int in 2+i%2:
			_programmer(.5+i*.37+coup*.55,"klaxon",vehicules[i],.6)
			klaxons_donnes += 1

# --- Sons -----------------------------------------------------------------------

func _programmer(dans: float, son: String, ou: Variant, force: float) -> void:
	if float(reglages.volume)>0.0:
		_file.append({"dans":dans,"son":son,"ou":ou,"force":force})

func _jouer_file(delta: float) -> void:
	for i: int in range(_file.size()-1,-1,-1):
		var s: Dictionary = _file[i]
		s.dans -= delta
		if s.dans>0.0:
			continue
		_file.remove_at(i)
		if not s.ou is Vector3 and not is_instance_valid(s.ou):
			continue
		var point: Vector3 = s.ou if s.ou is Vector3 else s.ou.global_position+Vector3(0,.8,0)
		for voix: AudioStreamPlayer3D in _voix:
			if voix.playing:
				continue
			voix.stream = _sons[s.son]
			voix.global_position = point
			voix.volume_db = linear_to_db(maxf(.001,float(reglages.volume)*float(s.force)))
			voix.play()
			break

# --- Personnes --------------------------------------------------------------------

func _peupler(scene: Dictionary, voulu: int, ecart: float, joueur: Vector3) -> void:
	var restent: Array = scene.gens.filter(func(f): return not f.part)
	if restent.size()>voulu:
		restent.sort_custom(func(a,b): return a.rang<b.rang)
		for f: Dictionary in restent.slice(voulu):
			_faire_partir(scene,f)
		return
	if restent.size()==voulu or _attente>0.0:
		return
	var chemin: Array = scene.lieu.chemin
	var direct := ecart>HORS_VUE
	if not direct and _ecart(chemin[0],joueur)<12.0:
		return   # le joueur regarde l'endroit d'où les gens arrivent
	_attente = .25   # un seul corps créé à la fois
	var pris: Array = restent.map(func(f): return int(f.rang))
	var rang := 0
	while rang in pris:
		rang += 1
	_ajouter(scene,rang,direct)

func _ajouter(scene: Dictionary, rang: int, direct: bool) -> void:
	var lieu: Dictionary = scene.lieu
	var place := _place(scene,rang)
	var tirage := int(Regles.Population.roll(int(reglages.graine),str(lieu.id).hash(),rang,71)*1000.0)
	var femme: bool = lieu.id!="terrain" and tirage%2==0
	var modele: String = FEMMES[(rang+tirage)%FEMMES.size()] if femme else HOMMES[(rang+tirage)%HOMMES.size()]
	if lieu.id=="marche" and rang<ETALS.size():
		modele = ["ngo_vendeuse","passante_claudine","passante_nadine"][rang]
	# Au match de rue, une couleur par équipe (silhouettes simples seulement).
	var haut: Color = HAUTS[tirage%HAUTS.size()]
	if lieu.id=="terrain" and rang<JOUEURS:
		haut = HAUTS[rang%2]
	var corps: CharacterBody3D = Personne.new()
	corps.configure("Participant",haut,BAS[tirage%BAS.size()],PEAUX[tirage%PEAUX.size()])
	corps.collision_layer = 0   # comme les passants : personne ne bloque le joueur
	corps.active = true
	add_child(corps)
	var trajet: Array = []
	if direct:
		corps.position = place
	else:
		var chemin: Array = lieu.chemin
		corps.position = chemin[0]
		trajet = chemin.slice(1)
		trajet.append(Vector3(chemin[-1].x,.12,place.z))
	if _detaille:
		corps.habiller(modele)
	scene.gens.append({"corps":corps,"rang":rang,"modele":modele,"trajet":trajet,"place":place,
		"part":false,"bloque":0.0,"frappe":0.0,"change":8.0+rang})

func _faire_partir(scene: Dictionary, f: Dictionary) -> void:
	var chemin: Array = scene.lieu.chemin
	var trajet: Array = []
	if (f.trajet as Array).is_empty():
		trajet.append(Vector3(chemin[-1].x,.12,f.corps.position.z))
	for i: int in range(chemin.size()-1,-1,-1):
		trajet.append(chemin[i])
	f.trajet = trajet
	f.part = true

func _retirer(scene: Dictionary, f: Dictionary) -> void:
	scene.gens.erase(f)
	f.corps.queue_free()

func _vider(scene: Dictionary) -> void:
	for f: Dictionary in scene.gens.duplicate():
		_retirer(scene,f)
	_montrer(scene,false)

func _place(scene: Dictionary, rang: int) -> Vector3:
	var centre: Vector3 = scene.lieu.centre
	match str(scene.lieu.id):
		"terrain":
			if rang>=JOUEURS:
				return centre+Vector3(-3.0+(rang-JOUEURS)*1.1,.12,LARGE+.35)
			return centre+Vector3((-1.0 if rang%2==0 else 1.0)*(1.5+rang*.5),.12,-2.0+rang*.8)
		"cour_fete":
			var rayon := 1.1+.28*rang
			return centre+Vector3(cos(rang*2.4)*rayon,.12,sin(rang*2.4)*rayon)
		"marche":
			if rang<ETALS.size():
				return Vector3(-8.8,.12,ETALS[rang]+1.25)
			return Vector3(-7.75,.12,ETALS[rang%ETALS.size()]+(-.35 if rang%2==0 else .35))
	# Devant l'écran : rangs de quatre, en laissant le passage côté chaussée.
	var ligne := int(rang/4.0)
	return Vector3(7.7-.7*ligne,.12,centre.z+(rang%4-1.5)*.9+(ligne%2)*.4)

func _regard(scene: Dictionary, f: Dictionary) -> Vector3:
	var centre: Vector3 = scene.lieu.centre
	match str(scene.lieu.id):
		"terrain": return centre+scene.foot.pos if not scene.foot.is_empty() else centre
		"cour_fete": return centre
		"marche": return Vector3(-6.0,0,f.corps.position.z) if int(f.rang)<ETALS.size() else Vector3(-9.0,0,f.corps.position.z)
	return Vector3(9.0,0,centre.z)

func _animer(scene: Dictionary, f: Dictionary, joueur: Vector3, delta: float) -> void:
	var corps: CharacterBody3D = f.corps
	corps.montrer_detail(_ecart(corps.global_position,joueur)<_limite_detail)
	var trajet: Array = f.trajet
	if not trajet.is_empty():
		_poser_saut(corps,0.0)
		corps.geste_continu = &"Repos"
		if _aller(f,trajet[0],.45,delta):
			trajet.pop_front()
		return
	if scene.lieu.id=="terrain" and int(f.rang)<JOUEURS and scene.etat=="actif" and not scene.foot.is_empty():
		_jouer(scene,f,delta)
		return
	var place: Vector3 = f.place
	if scene.lieu.id=="terrain" and scene.etat=="pause":
		place = scene.lieu.centre+Vector3(-4.0+int(f.rang)*.9,.12,LARGE+.35)   # au pied du mur
	elif scene.lieu.id=="marche" and int(f.rang)>=ETALS.size():
		f.change -= delta
		if f.change<=0.0:   # le client passe à l'étal suivant
			f.change = 10.0+float(int(f.rang)%4)*3.0
			f.place = Vector3(-7.75,.12,ETALS[int(_temps+f.rang)%ETALS.size()]+(-.35 if int(f.rang)%2==0 else .35))
	if not _aller(f,place,.38,delta):
		_poser_saut(corps,0.0)
		return
	var vers := _regard(scene,f)-corps.global_position
	if Vector2(vers.x,vers.z).length_squared()>.0025:
		corps.direction = atan2(-vers.x,-vers.z)
	corps.geste_continu = _geste(scene,f)
	var saut := 0.0
	corps.hips.rotation.y = 0.0
	if scene.joie>0.0:
		saut = absf(sin(_temps*7.0+int(f.rang)*.8))*.16
		corps.right_arm.rotation.x = 2.7
		corps.left_arm.rotation.x = 2.6
	elif scene.peine>0.0:
		corps.head.rotation.x = -.3
		if corps.realiste!=null and corps.realiste.visible:
			corps.realiste.exprimer(&"tristesse",.7)
	elif corps.geste_continu==&"Danse":
		corps.hips.rotation.y = sin(_temps*6.0+int(f.rang))*.25
	_poser_saut(corps,saut)

func _geste(scene: Dictionary, f: Dictionary) -> StringName:
	var rang := int(f.rang)
	match str(scene.lieu.id):
		"cour_fete":
			if scene.courant and scene.etat=="actif":
				return &"Danse" if rang%4!=3 else &"Conversation"
			return &"Conversation" if rang%2==0 else &"Repos"
		"marche": return &"Conversation" if rang%2==0 else &"Repos"
		"snack_du_coin","cafe":
			if scene.image=="telephone" and rang%2==0:
				return &"Telephone_main_droite"
			if (scene.image=="rien" or scene.mi_temps) and rang%2==0:
				return &"Conversation"
	return &"Repos"

func _poser_saut(corps: CharacterBody3D, hauteur: float) -> void:
	corps.figure.position.y = hauteur
	if corps.realiste!=null:
		corps.realiste.position.y = hauteur

## Marche vers un point. Vrai une fois arrivé.
func _aller(f: Dictionary, but: Vector3, allure: float, delta: float) -> bool:
	var corps: CharacterBody3D = f.corps
	var reste := Vector2(but.x-corps.position.x,but.z-corps.position.z)
	if reste.length()<.28:
		f.bloque = 0.0
		corps.drive(Vector2.ZERO,0.0,false,delta,false)
		return true
	corps.drive(reste.normalized()*allure,0.0,false,delta,false)
	# Coincé quatre secondes : passer au point suivant plutôt que pousser un mur.
	f.bloque = f.bloque+delta if corps.velocity.length()<.15 else 0.0
	if f.bloque>4.0:
		f.bloque = 0.0
		return true
	return false

# --- Match de rue -------------------------------------------------------------------

func _debut_foot(scene: Dictionary, jour: int) -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = int(reglages.graine)*8191+jour
	scene.foot = {"pos":Vector3(0,.13,0),"vit":Vector3.ZERO,"score":[0,0],"arret":1.0,"hasard":hasard,"proches":[null,null]}

func _ballon(scene: Dictionary, joueur: Vector3, delta: float) -> void:
	var foot: Dictionary = scene.foot
	var centre: Vector3 = scene.lieu.centre
	foot.arret = maxf(0.0,foot.arret-delta)
	var pos: Vector3 = foot.pos
	var vit: Vector3 = foot.vit
	# Le joueur peut taper dans le ballon en marchant dessus, sans s'inscrire à rien.
	var du_joueur := centre+pos-joueur
	du_joueur.y = 0.0
	if du_joueur.length()<.6 and foot.arret<=0.0:
		vit = (du_joueur.normalized() if du_joueur.length()>.01 else Vector3.RIGHT)*6.0
	pos += vit*delta
	vit *= exp(-1.1*delta)
	if absf(pos.z)>LARGE:
		pos.z = signf(pos.z)*LARGE
		vit.z = -vit.z*.6
	if absf(pos.x)>LONG:
		if absf(pos.z)<BUT:
			foot.score[0 if pos.x>0.0 else 1] += 1
			foot.arret = 2.5
			_programmer(0.0,"clameur",centre+Vector3(0,1.4,0),.3)
			pos = Vector3(0,.13,0)
			vit = Vector3.ZERO
		else:
			pos.x = signf(pos.x)*LONG
			vit.x = -vit.x*.6
	foot.pos = pos
	foot.vit = vit
	var noeud: MeshInstance3D = scene.pieces.ballon
	noeud.position = pos
	if vit.length()>.05:
		noeud.rotate(Vector3.UP.cross(vit).normalized(),vit.length()*delta/.11)
	# Un seul joueur par équipe va au ballon.
	var proches: Array = [null,null]
	var ecarts: Array[float] = [INF,INF]
	for f: Dictionary in scene.gens:
		if int(f.rang)>=JOUEURS or f.part or not (f.trajet as Array).is_empty():
			continue
		var equipe := int(f.rang)%2
		var ecart := _ecart(f.corps.global_position,centre+pos)
		if ecart<ecarts[equipe]:
			ecarts[equipe] = ecart
			proches[equipe] = f.corps
	foot.proches = proches

## L'équipe 0 attaque vers +x, l'équipe 1 vers -x.
func _jouer(scene: Dictionary, f: Dictionary, delta: float) -> void:
	var foot: Dictionary = scene.foot
	var corps: CharacterBody3D = f.corps
	var centre: Vector3 = scene.lieu.centre
	var rang := int(f.rang)
	var sens := 1.0 if rang%2==0 else -1.0
	var pos: Vector3 = foot.pos
	f.frappe = maxf(0.0,f.frappe-delta)
	corps.geste_continu = &"Repos"
	_poser_saut(corps,0.0)
	if foot.arret>0.0:
		_aller(f,f.place,.7,delta)
		return
	if foot.proches[rang%2]!=corps:
		# Les autres gardent un poste, en arrière ou en avant du ballon.
		var recul := -2.2 if rang<2 or rang>3 else 1.8
		var poste := Vector3(clampf(pos.x*.5+sens*recul,-LONG+.5,LONG-.5),0,(-1.7 if rang<3 else 1.7))
		_aller(f,centre+poste,.65,delta)
		return
	_aller(f,centre+pos,1.0,delta)
	var vit: Vector3 = foot.vit
	if f.frappe<=0.0 and vit.length()<4.0 and _ecart(corps.global_position,centre+pos)<.6:
		var hasard: RandomNumberGenerator = foot.hasard
		var cible := Vector3(sens*(LONG+.3),.13,hasard.randf_range(-1.5,1.5))
		foot.vit = (cible-pos).normalized()*hasard.randf_range(4.0,7.5)
		f.frappe = .7

# --- Décor ------------------------------------------------------------------------------

func _montrer(scene: Dictionary, oui: bool) -> void:
	if scene.decor==null:
		var decor := Node3D.new()
		decor.name = "Decor_"+str(scene.lieu.id)
		add_child(decor)
		scene.decor = decor
		match str(scene.lieu.id):
			"terrain": _decor_terrain(scene)
			"cour_fete": _decor_fete(scene)
			"marche": _decor_marche(scene)
			_: _decor_snack(scene)
	scene.decor.visible = oui
	for forme: CollisionShape3D in scene.pieces.get("solides",[]):
		forme.set_deferred("disabled",not oui)
	if not oui:
		scene.foot = {}
		scene.joie = 0.0
		scene.peine = 0.0
		scene.image = ""
		if scene.pieces.has("musique"):
			scene.pieces.musique.stop()

func _actualiser(scene: Dictionary, e: Dictionary, minute: int, en_cours: bool) -> void:
	var pieces: Dictionary = scene.pieces
	match str(scene.lieu.id):
		"terrain":
			if en_cours and scene.foot.is_empty():
				_debut_foot(scene,e.jour)
		"cour_fete":
			var ambiance: bool = en_cours and scene.courant
			pieces.lampe.visible = ambiance
			pieces.ampoules.emission_energy_multiplier = 2.0 if ambiance else 0.0
			var musique: AudioStreamPlayer3D = pieces.musique
			var joue: bool = ambiance and e.etat=="actif" and float(reglages.volume)>0.0
			if joue:
				musique.volume_db = linear_to_db(maxf(.001,float(reglages.volume)*.6))
			if joue and not musique.playing:
				musique.play()
			elif not joue and musique.playing:
				musique.stop()
		"marche":
			pieces.baches.visible = scene.pluie>.05
		_:
			if en_cours:
				_suivre_match(scene,e,minute)
			var allume: bool = en_cours and scene.image in ["tele","groupe"]
			var ecran: StandardMaterial3D = pieces.ecran
			ecran.emission_energy_multiplier = 1.5 if allume else 0.0
			ecran.emission = Color("#3f8f4d").lerp(Color("#a9c6d8"),.5+.5*sin(_temps*1.7)*sin(_temps*.63))
			pieces.lampe.visible = allume
			pieces.score.visible = en_cours
			if not en_cours:
				return
			var s := Regles.score(_liste_buts(e.jour),int(scene.connu))
			pieces.score.text = "%s  %d - %d  %s" % [str(reglages.equipe),s[0],s[1],str(reglages.visiteurs)]

func _matiere(couleur: Color) -> StandardMaterial3D:
	var cle := couleur.to_html()
	if not _matieres.has(cle):
		var matiere := StandardMaterial3D.new()
		matiere.albedo_color = couleur
		matiere.roughness = .85
		_matieres[cle] = matiere
	return _matieres[cle]

func _lumineuse(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur.darkened(.6)
	matiere.emission_enabled = true
	matiere.emission = couleur
	matiere.emission_energy_multiplier = 0.0
	return matiere

func _boite(parent: Node3D, centre: Vector3, taille: Vector3, matiere: Material) -> MeshInstance3D:
	var maille := BoxMesh.new()
	maille.size = taille
	maille.material = matiere
	var noeud := MeshInstance3D.new()
	noeud.mesh = maille
	noeud.position = centre
	parent.add_child(noeud)
	return noeud

func _boule(parent: Node3D, centre: Vector3, rayon: float, matiere: Material) -> MeshInstance3D:
	var maille := SphereMesh.new()
	maille.radius = rayon
	maille.height = rayon*2.0
	maille.radial_segments = 12
	maille.rings = 6
	maille.material = matiere
	var noeud := MeshInstance3D.new()
	noeud.mesh = maille
	noeud.position = centre
	parent.add_child(noeud)
	return noeud

func _solide(scene: Dictionary, centre: Vector3, taille: Vector3) -> void:
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = taille
	forme.shape = boite
	forme.disabled = true
	corps.position = centre
	corps.add_child(forme)
	scene.decor.add_child(corps)
	var solides: Array = scene.pieces.get("solides",[])
	solides.append(forme)
	scene.pieces["solides"] = solides

func _omni(parent: Node3D, lieu: Vector3, couleur: Color, energie: float, portee: float) -> OmniLight3D:
	var lampe := OmniLight3D.new()
	lampe.position = lieu
	lampe.light_color = couleur
	lampe.light_energy = energie
	lampe.omni_range = portee
	lampe.shadow_enabled = false
	lampe.visible = false
	parent.add_child(lampe)
	return lampe

## Deux pierres par but et un ballon : rien d'autre.
func _decor_terrain(scene: Dictionary) -> void:
	var decor: Node3D = scene.decor
	decor.position = scene.lieu.centre
	for x: float in [-LONG,LONG]:
		for z: float in [-BUT,BUT]:
			_boite(decor,Vector3(x,.1,z),Vector3(.32,.2,.2),_matiere(Color("#b4aea1")))
	scene.pieces["ballon"] = _boule(decor,Vector3(0,.13,0),.11,_matiere(Color("#e6dfcd")))

func _decor_snack(scene: Dictionary) -> void:
	var decor: Node3D = scene.decor
	var z: float = scene.lieu.centre.z
	_boite(decor,Vector3(9.1,.5,z),Vector3(.5,1.0,.8),_matiere(Color("#7d5a3c")))
	_boite(decor,Vector3(9.05,1.36,z),Vector3(.12,.72,1.16),_matiere(Color("#1c1f20")))
	var ecran := _lumineuse(Color("#3f8f4d"))
	_boite(decor,Vector3(8.98,1.36,z),Vector3(.02,.62,1.05),ecran)
	for i: int in 3:
		_boite(decor,Vector3(8.95,.15+i*.29,z+1.35),Vector3(.42,.27,.6),_matiere([Color("#a83a2c"),Color("#2f7350"),Color("#c98f2d")][i]))
	var score := Label3D.new()
	score.font_size = 48
	score.pixel_size = .0032
	score.modulate = Color("#f4ecd8")
	score.outline_size = 10
	score.position = Vector3(8.95,1.92,z)
	score.rotation.y = -PI*.5
	decor.add_child(score)
	scene.pieces["ecran"] = ecran
	scene.pieces["score"] = score
	scene.pieces["lampe"] = _omni(decor,Vector3(8.4,1.7,z),Color("#bcd8d0"),1.1,5.5)

func _decor_fete(scene: Dictionary) -> void:
	var decor: Node3D = scene.decor
	decor.position = scene.lieu.centre
	var ampoules := _lumineuse(Color("#ffd58a"))
	for cote: float in [-1.0,1.0]:
		# Une tente de chaque côté, chaises dessous, piste au milieu.
		var toile := _matiere(Color("#2e6a8a") if cote<0.0 else Color("#d9d2bf"))
		_boite(decor,Vector3(cote*5.0,2.5,0),Vector3(3.0,.06,6.0),toile)
		for x: float in [-1.4,1.4]:
			for z: float in [-2.9,2.9]:
				_boite(decor,Vector3(cote*5.0+x,1.25,z),Vector3(.05,2.5,.05),_matiere(Color("#8a8f8c")))
		for i: int in 5:
			var lieu := Vector3(cote*5.2,0,-2.2+i*1.1)
			_boite(decor,lieu+Vector3(0,.42,0),Vector3(.42,.05,.42),_matiere(Color("#e8e4da")))
			_boite(decor,lieu+Vector3(cote*.2,.68,0),Vector3(.04,.5,.42),_matiere(Color("#e8e4da")))
			_boite(decor,lieu+Vector3(0,.2,0),Vector3(.34,.4,.34),_matiere(Color("#d5d0c4")))
		_boite(decor,Vector3(cote*2.4,.65,-5.0),Vector3(.6,1.3,.5),_matiere(Color("#23282a")))
		_solide(scene,Vector3(cote*2.4,.65,-5.0),Vector3(.6,1.3,.5))
	for i: int in 9:
		var x := -3.5+i*.875
		_boule(decor,Vector3(x,2.45-.25*sin(float(i)/8.0*PI),0),.05,ampoules)
	var musique := AudioStreamPlayer3D.new()
	musique.stream = _sons.musique
	musique.unit_size = 8.0
	musique.max_distance = 70.0
	musique.position = Vector3(0,1.2,-5.0)
	decor.add_child(musique)
	scene.pieces["musique"] = musique
	scene.pieces["ampoules"] = ampoules
	scene.pieces["lampe"] = _omni(decor,Vector3(0,2.6,0),Color("#ffd9a0"),1.7,9.0)

func _decor_marche(scene: Dictionary) -> void:
	var decor: Node3D = scene.decor
	var baches := Node3D.new()
	decor.add_child(baches)
	var produits: Array[Color] = [Color("#b8322a"),Color("#d9a92f"),Color("#4d8a3e"),Color("#7a4a2c"),Color("#d9702c"),Color("#8fae46")]
	for i: int in ETALS.size():
		var z: float = ETALS[i]
		_boite(decor,Vector3(-8.75,.6,z),Vector3(.7,.06,1.3),_matiere(Color("#9a7448")))
		for dx: float in [-.28,.28]:
			for dz: float in [-.55,.55]:
				_boite(decor,Vector3(-8.75+dx,.29,z+dz),Vector3(.05,.58,.05),_matiere(Color("#7d5a3c")))
		for tas: int in 6:
			var base := Vector3(-8.92+.32*(tas%2),.69,z-.42+.42*int(tas/2.0))
			var matiere := _matiere(produits[(tas+i*2)%produits.size()])
			for p: int in 3:
				_boule(decor,base+Vector3(cos(p*2.1)*.055,0,sin(p*2.1)*.055),.055,matiere)
			_boule(decor,base+Vector3(0,.075,0),.055,matiere)
		_boite(baches,Vector3(-8.7,2.15,z),Vector3(1.3,.03,1.9),_matiere([Color("#2f6797"),Color("#3a7d5a"),Color("#2f6797")][i]))
		_boite(baches,Vector3(-8.15,1.07,z-.9),Vector3(.04,2.15,.04),_matiere(Color("#7d5a3c")))
		_solide(scene,Vector3(-8.75,.45,z),Vector3(.7,.9,1.3))
	scene.pieces["baches"] = baches

static func _ecart(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()
