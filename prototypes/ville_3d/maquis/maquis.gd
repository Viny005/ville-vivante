extends Node3D
## Maquis du soir, dans le passage entre deux immeubles d'Akwa. Lieu fictif.
## Lit reglages/maquis.gd, l'heure, la météo, le courant et la simulation des
## habitants ; ne décide ni prix ni achat. Guide : docs/MAQUIS_DU_SOIR.md.
const Reglages = preload("res://reglages/maquis.gd")
const Personnage = preload("res://personnage_realiste.gd")
const Marche = preload("res://marche/marche.gd")
const MODELES := "res://maquis/modeles/%s.glb"
const CLIENTS := "res://maquis/clients/%s.res"
const MATIERE := "res://marche/etal.tres"
## Entrée du passage : la rue est vers +Z, le fond vers -Z, les murs à x = ±2,5.
const ENTREE := Vector3(-9.6,0,19.0)
## [modèle, place, tournée vers l'autre mur]
const TABLES := [["table_a",Vector3(1.42,0,-2.2),false],["table_b",Vector3(1.42,0,-4.5),false],["table_c",Vector3(1.42,0,-6.75),false],
	["table_b",Vector3(-1.42,0,-4.3),true],["table_a",Vector3(-1.42,0,-6.75),true]]
## Places autour d'une table : corps, angle. Le corps est 37 cm devant la chaise.
const PLACES := [[Vector3(0,0,-.38),180.0],[Vector3(0,0,.38),0.0],[Vector3(.37,0,0),90.0]]
const GRIL := Vector3(-1.12,0,-1.3)
const COMPTOIR := Vector3(0,0,-9.0)
## Adultes seulement. Aucun modèle d'enfant n'entre dans cette liste.
const ADULTES := ["passant_joel","passante_sandrine","passant_armand","passante_nadine","barthelemy_taximan","passante_estelle",
	"rodrigue_bendskineur","passante_claudine","tchoumi_affaires","ngo_vendeuse","eboa_notable"]
const AGE_MINIMUM := 21
const SORTIES := ["boire_un_verre","manger_poisson","regarder_match","discuter_dehors","manger_dehors","jouer_ludo"]
const DISCRETION := 24.0
const DETAIL := 9.0
const ANIMES_MAX := 6
const VISIBLE := 60.0
const PLUIE := .35
const LAMPES := [[Vector3(0,2.6,-1.9),"#ffd09a",1.25,5.0],[Vector3(0,2.6,-5.4),"#ffd09a",1.4,5.5],[Vector3(-.3,2.1,-8.75),"#e2f1ff",1.1,4.0],[Vector3(0,3.7,1.0),"#ffe6c4",2.2,3.4]]

var monde: Node3D
var ouvert := false
var courant := true
var places: Array[Dictionary] = []
var personnel: Array[Dictionary] = []
var sortis := {}                      ## habitants d'Akwa attablés ce soir : id -> activité
var _reglages: Dictionary = {}
var _salle: Node3D
var _ferme: Node3D
var _murs: StaticBody3D
var _lampes: Array[OmniLight3D] = []
var _braise: OmniLight3D
var _fumee: GPUParticles3D
var _ampoules: StandardMaterial3D
var _minute := -1
var _attente := 0.0
var _curseur := 0
var _temps := 0.0

func _ready() -> void:
	name = "Maquis"
	monde = get_parent()
	position = ENTREE
	rotation.y = PI*.5
	actualiser(monde.game_minute(),true)

## Heure, réglages F2, météo et courant. « tout_de_suite » ignore le regard du joueur.
func actualiser(minute: int, tout_de_suite := false) -> void:
	_minute = minute
	var voulus: Dictionary = monde.configuration.data.modules[Reglages.CLE]
	if voulus!=_reglages:
		_reglages = voulus.duplicate(true)
		_construire()
		tout_de_suite = true
	if _salle==null:
		return
	var part := Reglages.avancement(_reglages,minute)
	var voulu := part>=0.0
	if voulu!=ouvert and (tout_de_suite or _loin(DISCRETION)):
		_ouvrir(voulu)
	courant = monde.conditions.conditions("commerces",minute).power
	# À l'heure de fermeture les lampes s'éteignent, même devant le joueur.
	var allume: bool = ouvert and voulu and courant and _reglages.lumiere>0.0
	for lampe in _lampes:
		lampe.visible = allume
	_ampoules.emission_enabled = allume
	var feu := ouvert and voulu and not _forte_pluie()
	_braise.visible = feu
	_fumee.emitting = feu and _reglages.fumee>0.0
	_asseoir(part,tout_de_suite)

## Point d'accueil de la musique (T-201) : d'où vient le son, et s'il doit jouer.
func musique() -> Dictionary:
	return {"position":to_global(COMPTOIR+Vector3(1.02,1.2,-.5)),"joue":ouvert and courant and Reglages.avancement(_reglages,_minute)>=0.0}

func _forte_pluie() -> bool:
	return float(monde.weather_state.get("rain",0.0))>PLUIE

func _joueur() -> Node3D:
	return null if monde.characters.is_empty() else monde.actor()

func _loin(limite: float) -> bool:
	return _joueur()==null or _joueur().global_position.distance_to(to_global(Vector3(0,0,-4)))>limite

# --- Construction -------------------------------------------------------------

func _maille(nom: String, parent: Node3D, place := Vector3.ZERO, angle := 0.0, matiere: Material = null) -> MeshInstance3D:
	var scene: Node = load(MODELES % nom).instantiate()
	var maille := MeshInstance3D.new()
	maille.mesh = scene.find_children("*","MeshInstance3D",true,false)[0].mesh
	scene.free()
	maille.name = nom.capitalize().replace(" ","")
	maille.material_override = load(MATIERE) if matiere==null else matiere
	maille.position = place
	maille.rotation.y = angle
	maille.visibility_range_end = VISIBLE
	parent.add_child(maille,true)
	return maille

func _bloc(centre: Vector3, taille: Vector3, soir: bool) -> void:
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = taille
	forme.position = centre
	forme.set_meta("soir",soir)
	_murs.add_child(forme)

func _construire() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	places.clear()
	personnel.clear()
	_lampes.clear()
	_salle = null
	ouvert = false
	if not _reglages.actif:
		return
	_salle = Node3D.new()
	_salle.name = "Salle"
	add_child(_salle)
	_ferme = Node3D.new()
	_ferme.name = "Ferme"
	add_child(_ferme)
	_murs = StaticBody3D.new()
	add_child(_murs)
	_ampoules = StandardMaterial3D.new()
	_ampoules.albedo_color = Color("#e8e2d0")
	_ampoules.emission = Color("#ffca85")
	_ampoules.emission_energy_multiplier = 2.6*_reglages.lumiere
	_maille("comptoir",self,COMPTOIR)
	_maille("guirlande",self)
	_maille("ampoules",self,Vector3.ZERO,0.0,_ampoules).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_maille("tube",self,COMPTOIR,0.0,_ampoules).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_maille("enseigne",self).visibility_range_end = 0.0
	_peindre(_reglages.nom,Vector3(0,3.55,-.015),.50,Color("#f6e7c1"))
	_peindre(_reglages.annonce,Vector3(0,3.15,-.015),.20,Color("#f3b13c"))
	_maille("rangement",_ferme,Vector3(-2.12,0,-3.6))
	_maille("volet",_ferme,COMPTOIR)
	_maille("gril",_salle,GRIL)
	_bloc(COMPTOIR+Vector3(0,1.1,-.35),Vector3(3.6,2.2,1.55),false)
	for cote in [-1,1]:
		_bloc(Vector3(cote*2.3,1.9,-.12),Vector3(.1,3.8,.1),false)
	_bloc(GRIL+Vector3(-.25,.5,-.14),Vector3(2.0,1.0,.84),true)
	_bloc(Vector3(-2.1,.6,-4.7),Vector3(.75,1.2,2.9),false)
	_murs.get_child(-1).set_meta("ferme",true)
	for t in TABLES.size():
		var table := _maille(TABLES[t][0],_salle,TABLES[t][1],PI if TABLES[t][2] else 0.0)
		_bloc(TABLES[t][1]+Vector3(-.3 if TABLES[t][2] else .3,.45,0),Vector3(1.44,.9,2.08),true)
		for p in PLACES.size():
			var assis := Node3D.new()
			assis.position = PLACES[p][0]
			assis.rotation_degrees.y = PLACES[p][1]
			table.add_child(assis)
			places.append(_personne(assis,&"Assis",{"table":t,"place":p}))
	for poste in [["ngo_vendeuse",GRIL+Vector3(.05,0,-.62)],["passante_estelle",COMPTOIR+Vector3(-.45,0,-.38)]]:
		var debout := Node3D.new()
		debout.position = poste[1]
		debout.rotation.y = PI
		_salle.add_child(debout)
		var p := _personne(debout,&"Repos",{})
		_vetir(p,poste[0],personnel.size()+4)
		personnel.append(p)
	for l: Array in LAMPES:
		var lampe := OmniLight3D.new()
		lampe.position = l[0]
		lampe.light_color = Color(l[1])
		lampe.light_energy = l[2]*_reglages.lumiere
		lampe.omni_range = l[3]
		lampe.distance_fade_enabled = true
		lampe.distance_fade_begin = VISIBLE*.7
		_lampes.append(lampe)
		add_child(lampe)
	_braise = OmniLight3D.new()
	_braise.position = GRIL+Vector3(0,1.0,0)
	_braise.light_color = Color("#ff7a2e")
	_braise.omni_range = 2.4
	_salle.add_child(_braise)
	_enfumer()
	_ouvrir(false)

func _peindre(texte: String, place: Vector3, hauteur: float, couleur: Color) -> void:
	var police := FontVariation.new()
	police.base_font = load("res://interface/polices/Ojuju.ttf")
	police.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):800}
	var mots := Label3D.new()
	mots.font = police
	mots.font_size = 96
	mots.text = texte
	mots.modulate = couleur
	# Trait de pinceau plus épais, lisible depuis le trottoir d'en face.
	mots.outline_size = 5
	mots.outline_modulate = couleur
	mots.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mots.shaded = true
	mots.double_sided = false
	var large := maxf(1.0,police.get_string_size(texte,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x)
	mots.pixel_size = minf(hauteur/96.0,3.9/large)
	mots.position = place
	add_child(mots)

func _enfumer() -> void:
	var flou := GradientTexture2D.new()
	flou.gradient = Gradient.new()
	flou.gradient.set_color(0,Color(1,1,1,1))
	flou.gradient.set_color(1,Color(1,1,1,0))
	flou.fill = GradientTexture2D.FILL_RADIAL
	flou.fill_from = Vector2(.5,.5)
	flou.fill_to = Vector2(1,.5)
	var matiere := StandardMaterial3D.new()
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matiere.vertex_color_use_as_albedo = true
	matiere.albedo_texture = flou
	matiere.albedo_color = Color(.80,.78,.74,.42*_reglages.fumee)
	matiere.roughness = 1.0
	matiere.backlight_enabled = true
	matiere.backlight = Color(.5,.5,.5)
	matiere.proximity_fade_enabled = true
	matiere.proximity_fade_distance = .4
	var plan := QuadMesh.new()
	plan.material = matiere
	var mouvement := ParticleProcessMaterial.new()
	mouvement.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mouvement.emission_box_extents = Vector3(.5,.02,.2)
	mouvement.direction = Vector3.UP
	mouvement.spread = 14.0
	mouvement.initial_velocity_min = .45
	mouvement.initial_velocity_max = .8
	mouvement.gravity = Vector3(.04,.03,.12)
	mouvement.angle_max = 360.0
	mouvement.scale_min = .5
	mouvement.scale_max = .9
	var taille := CurveTexture.new()
	taille.curve = Curve.new()
	taille.curve.max_value = 2.2
	taille.curve.add_point(Vector2(0,.35))
	taille.curve.add_point(Vector2(1,2.2))
	mouvement.scale_curve = taille
	var voile := GradientTexture1D.new()
	voile.gradient = Gradient.new()
	voile.gradient.set_color(0,Color(1,1,1,0))
	voile.gradient.set_color(1,Color(1,1,1,0))
	voile.gradient.add_point(.12,Color(1,1,1,1))
	mouvement.color_ramp = voile
	_fumee = GPUParticles3D.new()
	_fumee.amount = 30
	_fumee.lifetime = 4.6
	_fumee.preprocess = 4.0
	_fumee.process_material = mouvement
	_fumee.draw_pass_1 = plan
	_fumee.position = GRIL+Vector3(0,.82,0)
	_fumee.visibility_aabb = AABB(Vector3(-2,-.5,-2),Vector3(4,6,6))
	_fumee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fumee.visibility_range_end = VISIBLE
	add_child(_fumee)

func _ouvrir(oui: bool) -> void:
	ouvert = oui
	_salle.visible = oui
	_ferme.visible = not oui
	for forme: CollisionShape3D in _murs.get_children():
		var fermee: bool = forme.has_meta("ferme")
		forme.set_deferred("disabled",oui if fermee else forme.get_meta("soir") and not oui)

# --- Clients ------------------------------------------------------------------

func _personne(noeud: Node3D, geste: StringName, infos: Dictionary) -> Dictionary:
	var loin := MeshInstance3D.new()
	loin.name = "Loin"
	loin.visibility_range_end = VISIBLE
	noeud.add_child(loin)
	infos.merge({"noeud":noeud,"loin":loin,"geste":geste,"modele":"","pagne":-1,"habitant":-1,"occupe":false,"personne":null})
	return infos

func _vetir(p: Dictionary, modele: String, pagne: int) -> void:
	if p.personne!=null:
		p.personne.queue_free()
		p.personne = null
	p.modele = modele
	p.occupe = true
	p.pagne = -1
	p.loin.mesh = load(CLIENTS % modele if p.geste==&"Assis" else Marche.LOINTAINS % [modele,p.geste])
	p.loin.visible = true
	p.loin.set_surface_override_material(0,null)
	if p.loin.mesh.get_surface_count()>1:
		p.pagne = posmod(pagne,Marche.NOMBRE_PAGNES)
		p.loin.set_surface_override_material(1,monde.rendu.marche._tissu(p.loin.mesh.surface_get_material(1),p.pagne))

func _liberer(p: Dictionary) -> void:
	if p.personne!=null:
		p.personne.queue_free()
		p.personne = null
	p.occupe = false
	p.habitant = -1
	p.loin.visible = false

## Part des places prises : montée, plein vers le milieu de la soirée, puis départs.
func remplissage(part: float) -> float:
	if part<0.0:
		return 0.0
	var vague := smoothstep(-.12,.30,part)*(1.0-.75*smoothstep(.62,1.0,part))
	return _reglages.affluence*vague*(.25 if _forte_pluie() else 1.0)

func _nuit() -> int:
	return floori(float(_minute-720)/1440.0)

func _asseoir(part: float, tout_de_suite: bool) -> void:
	var nuit := _nuit()
	# Les tables se remplissent par groupes, dans un ordre propre à chaque soir.
	var ordre := range(places.size())
	ordre.sort_custom(func(a,b): return _rang(a,nuit)<_rang(b,nuit))
	var nombre := roundi(remplissage(part)*places.size())
	var attendus: Array = sortis.keys() if part>=0.0 and _reglages.habitants else []
	nombre = mini(places.size(),maxi(nombre,attendus.size()))
	for p in places:
		if p.habitant>=0 and p.habitant in attendus:
			attendus.erase(p.habitant)
	for rang in ordre.size():
		var p: Dictionary = places[ordre[rang]]
		var voulu: bool = rang<nombre
		if voulu==p.occupe and (attendus.is_empty() or not voulu or p.habitant>=0) and (p.habitant<0 or sortis.has(p.habitant)):
			continue
		if not tout_de_suite and not _hors_de_vue(p.noeud):
			continue
		_liberer(p)
		if voulu:
			var modele: String = ADULTES[absi(hash([ordre[rang],nuit,"client"]))%ADULTES.size()]
			if not attendus.is_empty():
				p.habitant = attendus.pop_front()
				modele = modele_habitant(p.habitant)
			_vetir(p,modele,ordre[rang]*3+nuit)

func _rang(i: int, nuit: int) -> int:
	return absi(hash([places[i].table,nuit]))%1000*10+places[i].place

func modele_habitant(id: int) -> String:
	var modele: String = monde.residents.modele_pour(monde.residents.sim.resident(id))
	return modele if modele in ADULTES else ADULTES[id%ADULTES.size()]

## Personne ne s'assoit ni ne disparaît sous les yeux du joueur.
func _hors_de_vue(noeud: Node3D) -> bool:
	var joueur := _joueur()
	if joueur==null:
		return true
	var ecart := joueur.global_position.distance_to(noeud.global_position)
	if ecart>DISCRETION+6.0:
		return true
	return ecart>5.0 and monde.camera!=null and not monde.camera.is_position_in_frustum(noeud.global_position+Vector3.UP)

## Interroge la simulation par petits lots : qui sort dans un bar ou un snack d'Akwa ?
func _recenser(nombre: int) -> void:
	var sim: RefCounted = monde.residents.sim
	for _i in mini(nombre,sim.size()):
		_curseur = (_curseur+1)%sim.size()
		var r: Dictionary = sim.resident(_curseur)
		if r.mineur or int(r.age)<AGE_MINIMUM or monde.residents.cast.has(_curseur):
			sortis.erase(_curseur)
			continue
		var etat: Dictionary = sim.state_at(_curseur,_minute)
		var lieu: String = etat.lieu
		if etat.activite in SORTIES and (lieu.begins_with("akwa/bar") or lieu.begins_with("akwa/snack")):
			sortis[_curseur] = etat.activite
		else:
			sortis.erase(_curseur)

func _process(delta: float) -> void:
	_temps += delta
	if _braise!=null and _braise.visible:
		_braise.light_energy = .55+.11*sin(_temps*7.3)+.06*sin(_temps*17.1)
	_attente -= delta
	if _attente>0.0:
		return
	_attente = .2
	var minute: int = monde.game_minute()
	if _salle!=null and Reglages.avancement(_reglages,minute)>=0.0:
		_recenser(24)
	elif not sortis.is_empty():
		sortis.clear()
	actualiser(minute)
	if _salle!=null:
		_animer()

## De près, les personnes s'animent ; de loin, une figure d'une seule pièce.
func _animer() -> void:
	var joueur := _joueur()
	if joueur==null:
		return
	var gens: Array = (places+personnel).filter(func(p): return p.occupe)
	var ecarts := {}
	for p in gens:
		ecarts[p.noeud] = joueur.global_position.distance_to(p.noeud.global_position)
	gens.sort_custom(func(a,b): return ecarts[a.noeud]<ecarts[b.noeud])
	for i in gens.size():
		var p: Dictionary = gens[i]
		var pres: bool = ouvert and i<ANIMES_MAX and ecarts[p.noeud]<DETAIL+(1.5 if p.personne!=null else 0.0)
		if pres and p.personne==null:
			var personne := Personnage.new()
			p.noeud.add_child(personne)
			if personne.installer(p.modele):
				personne.jouer(&"Braiser" if p==personnel[0] and personne.lecteur.has_animation(&"Braiser") else p.geste,0.0)
				if personne.tabouret!=null:
					personne.tabouret.visible = false
				if p.pagne>=0:
					monde.rendu.marche._habiller(personne,p.pagne)
				p.personne = personne
			else:
				personne.free()
		elif not pres and p.personne!=null:
			p.personne.queue_free()
			p.personne = null
		p.loin.visible = p.personne==null
	for p in gens:
		if p.personne==null:
			continue
		var vers: Variant = null
		if ecarts[p.noeud]<2.6 and joueur.realiste!=null:
			vers = joueur.realiste.hauteur_yeux()
		elif p.has("table"):
			# On se regarde entre voisins de table, par moments.
			for q in places:
				if q.table==p.table and q.place!=p.place and q.occupe and int(_temps*.22+p.place)%3!=0:
					vers = q.noeud.global_position+Vector3(0,1.18,0)
		p.personne.regarder(vers)
		p.personne.exprimer(&"sourire" if vers!=null else &"",.5 if vers!=null else 0.0)
