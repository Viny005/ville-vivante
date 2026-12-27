extends Node3D
## Marché de rue d'Akwa : étals, enseignes peintes, vendeuses et vendeurs.
## Lit reglages/marche.gd, l'heure et la météo ; ne décide ni prix ni achat.
## Branché par rendu.gd. Modèles : tools/marche. Guide : docs/MARCHE_AKWA.md.
const Reglages = preload("res://reglages/marche.gd")
const Personnage = preload("res://personnage_realiste.gd")
const Conditions = preload("res://city_conditions.gd")
const MODELES := "res://marche/modeles/%s.glb"
const LOINTAINS := "res://marche/vendeurs/%s_%s.res"
const PAGNES := "res://marche/pagnes/pagne_%d.webp"
const NOMBRE_PAGNES := 8
const CORSAGE := 3.0
const SOL := .055
const X_PLACE := {"facade":8.56,"chaussee":5.2}
const X_MUR := 9.41
## Mur de clôture du portail, à droite, en retrait des façades : début, fin, x.
const CLOTURE := [8.6,24.2,9.82]
## Un étal n'apparaît ni ne disparaît sous les yeux du joueur.
const DISCRETION := 24.0
## Au-delà, figure immobile d'une seule pièce.
const DETAIL := 11.0
const PLUIE := .35
## Repère d'un étal : client vers +Z, X le long de la rue.
## blocs : [centre, taille] ; vendeur : [place, angle, geste, modèles possibles].
const GENRES := {
	"charrette_fruits":{"blocs":[[Vector3(-.03,.5,0),Vector3(1.6,1.0,.92)]],"vendeur":[Vector3(1.32,0,-.05),165.0,"Repos",["passant_joel","passant_armand"]]},
	"table_fruits":{"blocs":[[Vector3(0,.45,0),Vector3(1.56,.9,.72)]],"vendeur":[Vector3(-1.12,0,.0),190.0,"Repos",["passante_nadine","passante_claudine"]]},
	"telephonie":{"blocs":[[Vector3(0,.6,0),Vector3(1.18,1.2,.62)]],"vendeur":[Vector3(.95,0,.12),180.0,"Assis",["rodrigue_bendskineur"]]},
	"kiosque_monisawa":{"blocs":[[Vector3(0,1.2,0),Vector3(1.16,2.4,.98)]],"vendeur":[Vector3(.1,.12,-.16),180.0,"Repos",["passante_estelle","passante_sandrine"]]},
	"bache_vivres":{"au_sol":true,"blocs":[[Vector3(0,.15,0),Vector3(2.1,.3,1.05)]],"vendeur":[Vector3(1.36,0,-.10),190.0,"Assis",["ngo_vendeuse","passante_nadine"]]},
	"paniers_tomates":{"blocs":[[Vector3(.04,.2,.02),Vector3(1.55,.4,.8)]],"vendeur":[Vector3(1.12,0,-.10),190.0,"Assis",["passante_claudine","ngo_vendeuse"]]},
	"arachides":{"blocs":[[Vector3(0,.25,.03),Vector3(1.5,.5,.75)]],"vendeur":[Vector3(1.05,0,-.05),190.0,"Assis",["ngo_vendeuse","passante_nadine"]]},
	"friperie":{"blocs":[[Vector3(-.2,.8,.02),Vector3(1.6,1.6,.95)]],"vendeur":[Vector3(1.32,0,-.15),180.0,"Repos",["passante_claudine","passante_nadine"]]},
	"livres_occasion":{"au_sol":true,"blocs":[[Vector3(.03,.1,0),Vector3(1.9,.2,.98)]],"vendeur":[Vector3(1.32,0,-.10),190.0,"Assis",["passant_armand"]]},
	"beignets":{"blocs":[[Vector3(-.02,.35,.05),Vector3(2.15,.7,.75)]],"vendeur":[Vector3(-.28,0,-.32),180.0,"Repos",["ngo_vendeuse"]]},
	"braise_plantain":{"blocs":[[Vector3(.12,.33,.05),Vector3(2.1,.66,.65)]],"vendeur":[Vector3(.05,0,-.52),180.0,"Repos",["ngo_vendeuse"]]}}

var monde: Node3D
var etals: Array[Dictionary] = []     ## {"id","noeud","murs","vendeur","ouvert",...}
var lampes_allumees := 0
var _reglages: Dictionary = {}
var _matiere: ShaderMaterial
var _minute := 0
var _robes := 0
var _tissus: Dictionary = {}
var _attente := 0.0

func installer(world: Node3D) -> void:
	monde = world
	name = "Marche"
	_matiere = load("res://marche/etal.tres")

## Appelé à chaque minute de jeu, et aussitôt après un changement dans F2.
func actualiser(minute: int) -> void:
	_minute = minute
	var page: Dictionary = monde.configuration.data.modules.affichage
	var voulus := {}
	for cle: String in page:
		if cle.begins_with("marche_"):
			voulus[cle] = page[cle]
	if voulus!=_reglages:
		_reglages = voulus.duplicate(true)
		_construire()
	_horaires(false)

static func position_etal(e: Dictionary) -> Transform3D:
	var cote := 1.0 if e.cote=="droite" else -1.0
	var vers := -cote if e.place=="facade" else cote
	return Transform3D(Basis(Vector3.UP,vers*PI*.5),Vector3(cote*X_PLACE[e.place],SOL,e.z))

func _construire() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	etals.clear()
	_robes = 0
	var vus := {}
	if not _reglages.marche_actif:
		return
	for i: int in _reglages.marche_etals.size():
		# Chaque genre alterne ses modèles, puis chaque robe change de pagne.
		var genre: String = _reglages.marche_etals[i].genre
		_poser(_reglages.marche_etals[i],vus.get(genre,0))
		vus[genre] = vus.get(genre,0)+1
	for p: Dictionary in _reglages.marche_panneaux:
		_afficher(p)
	_horaires(true)

func _maille(nom: String) -> MeshInstance3D:
	var scene: Node = load(MODELES % nom).instantiate()
	var source: MeshInstance3D = scene.find_children("*","MeshInstance3D",true,false)[0]
	var maille := MeshInstance3D.new()
	maille.mesh = source.mesh
	maille.material_override = _matiere
	scene.free()
	return maille

func _poser(e: Dictionary, rang: int) -> void:
	var genre: Dictionary = GENRES[e.genre]
	var noeud := Node3D.new()
	noeud.name = "Etal_"+e.id
	noeud.transform = position_etal(e)
	add_child(noeud)
	noeud.add_child(_maille(e.genre))
	var murs := StaticBody3D.new()
	noeud.add_child(murs)
	for bloc: Array in genre.blocs:
		var forme := CollisionShape3D.new()
		forme.shape = BoxShape3D.new()
		forme.shape.size = bloc[1]
		forme.position = bloc[0]
		murs.add_child(forme)
	var v: Array = genre.vendeur
	var vendeur := Node3D.new()
	vendeur.position = v[0]
	vendeur.rotation_degrees.y = v[1]
	noeud.add_child(vendeur)
	var pagne := -1
	var modele: String = v[3][rang%v[3].size()]
	if _reglages.marche_vendeurs:
		var corps := CollisionShape3D.new()
		corps.shape = CapsuleShape3D.new()
		corps.shape.radius = .24
		corps.shape.height = 1.5
		corps.position = v[0]+Vector3(0,.76,0)
		murs.add_child(corps)
		var loin := MeshInstance3D.new()
		loin.name = "Loin"
		loin.mesh = load(LOINTAINS % [modele,v[2]])
		vendeur.add_child(loin)
		if loin.mesh.get_surface_count()>1:
			pagne = _robes*3%NOMBRE_PAGNES
			_robes += 1
			loin.set_surface_override_material(1,_tissu(loin.mesh.surface_get_material(1),pagne))
	var lampe := OmniLight3D.new()
	lampe.position = Vector3(0,1.75,.15)
	lampe.light_color = Color("#ffe9c8")
	lampe.light_energy = .9
	lampe.omni_range = 4.5
	lampe.visible = false
	noeud.add_child(lampe)
	etals.append({"id":e.id,"genre":e.genre,"cote":e.cote,"place":e.place,"z":e.z,"modele":modele,"pagne":pagne,"geste":StringName(v[2]),"ouverture":e.ouverture,"fermeture":e.fermeture,
		"noeud":noeud,"murs":murs,"vendeur":vendeur,"lampe":lampe,"ouvert":true,"personne":null})

func _tissu(source: BaseMaterial3D, pagne: int) -> BaseMaterial3D:
	var cle := [source.resource_name,pagne]
	if not _tissus.has(cle):
		var matiere: BaseMaterial3D = source.duplicate()
		matiere.albedo_texture = load(PAGNES % pagne)
		# Jupe et foulard sont de simples nappes : visibles des deux côtés.
		matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
		if source.resource_name.ends_with("_tunic"):
			# Le corsage a ses propres coordonnées, dépliées une seule fois.
			matiere.uv1_scale = Vector3.ONE*CORSAGE
			matiere.normal_enabled = false
		_tissus[cle] = matiere
	return _tissus[cle]

## Pièces taillées dans le pagne de la personne. Celui du notable reste le sien.
static func en_pagne(matiere: Material) -> bool:
	if matiere==null:
		return false
	var nom := matiere.resource_name
	return nom.ends_with("_kaba") or nom.ends_with("_tunic") or nom.ends_with("_foulard") or (nom.ends_with("_pagne") and not nom.begins_with("eboa_notable"))

## Robe et foulard dans le même pagne, comme sur la figure simple. On part de la matière
## du modèle : celle qui est affichée peut être un shader d'apparence, que F2 repose à volonté.
func _habiller(personne: Node3D, pagne: int) -> void:
	_garder_de_pres(personne)
	for maille: MeshInstance3D in personne.find_children("*","MeshInstance3D",true,false):
		var matiere := maille.mesh.surface_get_material(0) as BaseMaterial3D
		if en_pagne(matiere):
			maille.material_override = _tissu(matiere,pagne)

## La figure éloignée du personnage porte sa tenue d'origine : ici, « Loin » la remplace.
func _garder_de_pres(personne: Node3D) -> void:
	var figure := personne.find_child("Figure_eloignee",true,false) as MeshInstance3D
	if figure==null:
		return
	var fin := figure.visibility_range_begin
	figure.free()
	personne.set("allegee",false)
	for maille: MeshInstance3D in personne.find_children("*","MeshInstance3D",true,false):
		if maille.visibility_range_end==fin:
			maille.visibility_range_end = 0.0
			maille.visibility_range_end_margin = 0.0

func _afficher(p: Dictionary) -> void:
	var cote := 1.0 if p.cote=="droite" else -1.0
	var maille := _maille(p.pose+"_"+p.modele)
	if p.pose=="mural":
		var x: float = CLOTURE[2] if cote>0.0 and p.z>CLOTURE[0] and p.z<CLOTURE[1] else X_MUR
		maille.transform = Transform3D(Basis(Vector3.UP,-cote*PI*.5),Vector3(cote*x,1.55,p.z))
	else:
		# Chevalet tourné vers les passants des deux sens, près de la façade.
		maille.transform = Transform3D(Basis(Vector3.UP,-cote*.22),Vector3(cote*8.7,SOL,p.z))
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		forme.shape = BoxShape3D.new()
		forme.shape.size = Vector3(.8,.9,.4)
		forme.position.y = .45
		corps.add_child(forme)
		maille.add_child(corps)
	maille.name = "Enseigne_"+p.id
	add_child(maille)

func doit_ouvrir(e: Dictionary) -> bool:
	var t := _minute%1440
	if t<int(e.ouverture) or t>=int(e.fermeture):
		return false
	# Sous une forte pluie, ce qui est posé par terre est remballé.
	return not (GENRES[e.genre].get("au_sol",false) and float(monde.weather_state.get("rain",0.0))>PLUIE)

func _horaires(tout_de_suite: bool) -> void:
	var t := _minute%1440
	var nuit := t>=1080 or t<390
	lampes_allumees = 0
	# Les départs d'abord : une place partagée se libère avant d'être reprise.
	for e in etals:
		if e.ouvert and not doit_ouvrir(e) and (tout_de_suite or _distance(e)>DISCRETION):
			_ouvrir(e,false)
	for e in etals:
		if not e.ouvert and doit_ouvrir(e) and (tout_de_suite or _distance(e)>DISCRETION) and _place_libre(e):
			_ouvrir(e,true)
		e.lampe.visible = e.ouvert and nuit and _reglages.marche_lampes
		lampes_allumees += int(e.lampe.visible)

func _place_libre(e: Dictionary) -> bool:
	return not etals.any(func(a): return a.ouvert and a.id!=e.id and Reglages.se_touchent(a,e))

func _ouvrir(e: Dictionary, oui: bool) -> void:
	e.ouvert = oui
	# Un kiosque reste en place, fermé : seule la personne s'en va.
	var reste: bool = e.genre=="kiosque_monisawa"
	e.noeud.visible = oui or reste
	e.vendeur.visible = oui
	for forme: CollisionShape3D in e.murs.get_children():
		forme.set_deferred("disabled",not (oui or reste))

func _distance(e: Dictionary) -> float:
	return INF if monde.characters.is_empty() else e.vendeur.global_position.distance_to(monde.actor().global_position)

## De près, la personne s'anime et regarde le joueur ; de loin, une seule pièce.
func _process(delta: float) -> void:
	_attente -= delta
	if _attente>0.0 or _reglages.is_empty() or not _reglages.marche_vendeurs:
		return
	_attente = .2
	for e in etals:
		var ecart := _distance(e)
		var pres: bool = e.ouvert and ecart<DETAIL+(1.5 if e.personne!=null else 0.0)
		if pres and e.personne==null:
			var personne := Personnage.new()
			e.vendeur.add_child(personne)
			if personne.installer(e.modele):
				personne.jouer(e.geste,0.0)
				if e.pagne>=0:
					_habiller(personne,e.pagne)
				e.personne = personne
			else:
				personne.free()
		elif not pres and e.personne!=null:
			e.personne.queue_free()
			e.personne = null
		var loin: Node3D = e.vendeur.get_node("Loin")
		loin.visible = e.personne==null
		if e.personne!=null:
			var joueur: Node3D = monde.actor()
			var proche: bool = ecart<4.0 and joueur.realiste!=null
			e.personne.regarder(joueur.realiste.hauteur_yeux() if proche else null)
			e.personne.exprimer(&"sourire" if proche else &"",.45 if proche else 0.0)
