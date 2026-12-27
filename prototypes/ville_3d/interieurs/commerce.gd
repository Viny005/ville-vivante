extends Node3D
## Petit commerce fictif d'Akwa où l'on entre sans chargement, avec une arrière-cour.
## Il occupe le passage libre entre « PIÈCES ET SERVICES » et « CHEZ LOUISE » :
## city.gd n'est pas modifié. Horaires et coupures viennent de city_conditions.gd.
## Aucun achat ici : l'argent appartient au module économique.
## Repère local : mètres, façade vers +Z, origine au sol, au milieu de la façade.

const Reglages = preload("res://interieurs/reglages.gd")
const Regles = preload("res://interieurs/regles.gd")
const Personne = preload("res://player.gd")

const PLACE := Vector3(-9.55,0,19)
const FOND := -7.2            ## fin de la boutique, début de la cour
const COUR := -15.5
const PORTE := Vector3(-.7,0,-.1)
const PORTE_LARGE := 2.2
const PORTE_HAUTE := 2.5
const ARRIERE := Vector3(1.2,0,-7.1)
const COMPTOIR := Vector3(.3,0,-3)
const ROBINET := Vector3(1.8,0,-9.6)
const DUREE_RIDEAU := 1.6     ## secondes
const DUREE_SORTIE := 5.0     ## rideau relevé pour laisser sortir quelqu'un
## Au-delà de cette ouverture, un adulte (1,76 m) passe debout sous le rideau.
const PASSAGE := .75
const ANGLE_BATTANT := 1.7
const MODELE_VENDEUSE := "ngo_vendeuse"
const TEXTURES := "res://architecture/textures/"

var reglages: Dictionary = Reglages.defaults()
var conditions
var etat: Dictionary = {}
var rideau := 0.0             ## 0 baissé, 1 levé
var arriere_ouverte := false
var vendeuse: CharacterBody3D
var lampe: OmniLight3D
var lampe_cour: OmniLight3D
var secours: OmniLight3D
var seuil_avant: CollisionShape3D
var seuil_arriere: CollisionShape3D

var _solides: StaticBody3D
var _decor: Node3D
var _rideau: MeshInstance3D
var _battant: Node3D
var _jet: MeshInstance3D
var _enseigne: Label3D
var _ardoise: Label3D
var _ampoule: StandardMaterial3D
var _frigo: StandardMaterial3D
var _lots: Dictionary = {}
var _matieres: Dictionary = {}
var _minute := 0
var _pret := false
var _sortie_reste := 0.0
var _jet_reste := 0.0
var _corps: Array = []

## À appeler une fois, après l'ajout à la scène.
func installer(les_conditions) -> void:
	conditions = les_conditions
	etat = Regles.etat(reglages,conditions,0)
	position = PLACE
	rotation.y = PI*.5
	_solides = StaticBody3D.new()
	_solides.name = "CollisionsCommerce"
	add_child(_solides)
	_decor = Node3D.new()
	_decor.name = "Interieur"
	add_child(_decor)
	_murs()
	_amenager()
	_amenager_cour()
	_portes()
	_lumieres()
	_poser_lots()
	_poser_vendeuse()
	regler(reglages)

func regler(donnees: Dictionary) -> void:
	reglages = donnees.duplicate(true)
	if _enseigne==null:
		return
	_enseigne.text = str(reglages.enseigne)
	var large := ThemeDB.fallback_font.get_string_size(_enseigne.text,HORIZONTAL_ALIGNMENT_CENTER,-1,_enseigne.font_size).x
	_enseigne.pixel_size = minf(.0052,4.2/maxf(large,1.0))
	vendeuse.identity = str(reglages.vendeuse)

func habiller(detaille: bool) -> void:
	vendeuse.habiller(MODELE_VENDEUSE if detaille else "")

# --- Lieux et interactions ----------------------------------------------------

func dans_boutique(point: Vector3) -> bool:
	var p := to_local(point)
	return absf(p.x)<2.4 and p.z<-.25 and p.z>FOND and p.y>-.5 and p.y<3.1

func dans_cour(point: Vector3) -> bool:
	var p := to_local(point)
	return absf(p.x)<2.4 and p.z<=FOND and p.z>COUR and p.y>-.5 and p.y<3.1

func dedans(point: Vector3) -> bool:
	return dans_boutique(point) or dans_cour(point)

## Sous le toit ou sous l'auvent : la pluie n'y tombe pas.
func abrite(point: Vector3) -> bool:
	return dans_boutique(point) or (dans_cour(point) and to_local(point).z>-8.8)

func _proche(point: Vector3, lieu: Vector3, rayon: float) -> float:
	var p := to_local(point)
	var ecart := Vector2(p.x-lieu.x,p.z-lieu.z).length()
	return ecart if ecart<=rayon and absf(p.y)<1.5 else INF

## Une seule action à la fois : la plus proche.
func _cible(point: Vector3) -> String:
	var distances := {}
	if not seuil_avant.disabled and _sortie_reste<=0.0:
		distances["sortir" if dans_boutique(point) else "horaires"] = _proche(point,PORTE,2.0)
	distances["arriere"] = _proche(point,ARRIERE,1.5)
	if dans_boutique(point) and vendeuse.visible:
		distances["parler"] = _proche(point,COMPTOIR,1.9)
	if dans_cour(point):
		distances["robinet"] = _proche(point,ROBINET,1.4)
	var choix := ""
	var meilleure := INF
	for cle: String in distances:
		var ecart: float = distances[cle]
		if ecart<meilleure:
			meilleure = ecart
			choix = cle
	return choix

## Aide à afficher : {} ou {"verbe","point"}, le point étant dans le monde.
func indication(point: Vector3) -> Dictionary:
	match _cible(point):
		"sortir": return {"verbe":"Sortir","point":to_global(PORTE+Vector3(0,1.4,0))}
		"horaires": return {"verbe":"Lire les horaires","point":to_global(PORTE+Vector3(0,1.4,.2))}
		"arriere": return {"verbe":"Fermer la porte" if arriere_ouverte else "Ouvrir la porte","point":to_global(ARRIERE+Vector3(0,1.3,0))}
		"parler": return {"verbe":"Parler à "+str(reglages.vendeuse),"point":to_global(Vector3(1.4,1.6,-3))}
		"robinet": return {"verbe":"Utiliser le robinet","point":to_global(ROBINET+Vector3(.2,1.2,0))}
	return {}

## « fait » : l'appui a servi ici, le jeu ne doit pas l'utiliser ailleurs.
func interagir(point: Vector3) -> Dictionary:
	var texte := ""
	match _cible(point):
		"sortir":
			_sortie_reste = DUREE_SORTIE
			texte = str(reglages.vendeuse)+" : Je te relève le rideau."
		"horaires":
			texte = Regles.panneau(reglages,conditions,_minute)
		"arriere":
			if not arriere_ouverte:
				arriere_ouverte = true
			elif _encombre(ARRIERE,Vector2(.9,.5)):
				texte = "Avance un peu pour fermer la porte."
			else:
				arriere_ouverte = false
			seuil_arriere.disabled = arriere_ouverte
		"parler":
			vendeuse.faire_geste(&"Salut",2.6)
			var phrase: String = reglages.accueil
			if not bool(etat.ouvert) or bool(etat.bientot_ferme):
				phrase = reglages.texte_fermeture
			elif not bool(etat.courant):
				phrase = reglages.texte_coupure
			texte = str(reglages.vendeuse)+" : "+phrase
		"robinet":
			if bool(etat.eau):
				_jet_reste = 3.0
				texte = "L'eau coule. Tu te rinces les mains."
			else:
				texte = "Rien ne coule, l'eau est coupée."
		_:
			return {"fait":false,"texte":""}
	return {"fait":true,"texte":texte}

# --- Chaque image physique ----------------------------------------------------

## corps : tous ceux qui peuvent se trouver dans une porte (les protagonistes).
func tick(delta: float, minute: int, joueur: Node3D, corps: Array) -> void:
	_minute = minute
	_corps = corps
	_sortie_reste = maxf(0.0,_sortie_reste-delta)
	_jet_reste = maxf(0.0,_jet_reste-delta)
	etat = Regles.etat(reglages,conditions,minute)
	var occupe := false
	for personne: Node3D in corps:
		occupe = occupe or dedans(personne.global_position)
	# Le rideau ne descend jamais sur quelqu'un : il remonte et attend.
	var lever := bool(etat.ouvert) or _sortie_reste>0.0 or (rideau>0.0 and _encombre(PORTE,Vector2(PORTE_LARGE*.5+.35,.55)))
	var but := 1.0 if lever else 0.0
	rideau = move_toward(rideau,but,delta/DUREE_RIDEAU) if _pret else but
	_pret = true
	seuil_avant.disabled = rideau>=PASSAGE
	_rideau.scale.y = lerpf(1.0,.05,rideau)
	_battant.rotation.y = move_toward(_battant.rotation.y,ANGLE_BATTANT if arriere_ouverte else 0.0,delta*4.0)
	_jet.visible = _jet_reste>0.0 and bool(etat.eau)
	_ardoise.text = "OUVERT" if bool(etat.ouvert) else "FERMÉ"
	_ardoise.modulate = Color("#d9f0c8") if bool(etat.ouvert) else Color("#f0c0a8")
	var pres := joueur.global_position.distance_to(to_global(Vector3(0,0,-4)))<float(reglages.distance)
	_decor.visible = pres
	_eclairer(bool(etat.ouvert) or occupe)
	vendeuse.visible = pres and (bool(etat.ouvert) or occupe)
	if vendeuse.visible:
		vendeuse.drive(Vector2.ZERO,0.0,false,delta,false)

func _encombre(centre: Vector3, demi: Vector2) -> bool:
	for personne: Node3D in _corps:
		var p := to_local(personne.global_position)
		if absf(p.x-centre.x)<demi.x and absf(p.z-centre.z)<demi.y and absf(p.y)<2.5:
			return true
	return false

func _eclairer(actif: bool) -> void:
	var courant := bool(etat.courant)
	var force: float = reglages.lumiere
	lampe.visible = actif and courant and force>0.0
	lampe_cour.visible = lampe.visible
	secours.visible = actif and bool(etat.lampe)
	lampe.light_energy = 1.8*force
	lampe_cour.light_energy = 1.1*force
	_ampoule.emission_energy_multiplier = 2.0*force if lampe.visible else 0.0
	_frigo.emission_energy_multiplier = .5 if courant else 0.0

# --- Construction -------------------------------------------------------------

func _matiere(genre: String, couleur: Color) -> StandardMaterial3D:
	var cle := genre+couleur.to_html()
	if not _matieres.has(cle):
		var matiere := StandardMaterial3D.new()
		matiere.albedo_color = couleur
		matiere.roughness = .85
		if genre!="uni":
			matiere.albedo_texture = load(TEXTURES+genre+"_color.jpg")
			matiere.normal_enabled = true
			matiere.normal_texture = load(TEXTURES+genre+"_normal.jpg")
			matiere.uv1_triplanar = true
			matiere.uv1_world_triplanar = true
			matiere.uv1_scale = Vector3.ONE*.5
		_matieres[cle] = matiere
	return _matieres[cle]

func _lumineuse(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.emission_enabled = true
	matiere.emission = couleur
	matiere.emission_energy_multiplier = 0.0
	return matiere

func _solide(centre: Vector3, taille: Vector3) -> CollisionShape3D:
	var forme := BoxShape3D.new()
	forme.size = taille
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = centre
	_solides.add_child(noeud)
	return noeud

func _ranger(centre: Vector3, taille: Vector3, matiere: Material, rond: bool, interieur: bool) -> void:
	var cle := [matiere,rond,interieur]
	if not _lots.has(cle):
		_lots[cle] = []
	_lots[cle].append(Transform3D(Basis.from_scale(taille),centre))

func _boite(centre: Vector3, taille: Vector3, genre: String, couleur: Color, solide := false, interieur := false) -> void:
	_ranger(centre,taille,_matiere(genre,couleur),false,interieur)
	if solide:
		_solide(centre,taille)

func _cylindre(centre: Vector3, taille: Vector3, couleur: Color) -> void:
	_ranger(centre,taille,_matiere("uni",couleur),true,true)

## Un seul appel de dessin par matière et par forme.
func _poser_lots() -> void:
	for cle: Array in _lots:
		var maille: PrimitiveMesh
		if cle[1]:
			var cylindre := CylinderMesh.new()
			cylindre.top_radius = .5
			cylindre.bottom_radius = .5
			cylindre.height = 1.0
			cylindre.radial_segments = 12
			cylindre.rings = 1
			maille = cylindre
		else:
			maille = BoxMesh.new()
		maille.material = cle[0]
		var places: Array = _lots[cle]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = maille
		multi.instance_count = places.size()
		for i: int in places.size():
			multi.set_instance_transform(i,places[i])
		var noeud := MultiMeshInstance3D.new()
		noeud.multimesh = multi
		if cle[2]:
			_decor.add_child(noeud)
		else:
			add_child(noeud)
	_lots.clear()

func _piece(parent: Node3D, centre: Vector3, taille: Vector3, matiere: Material) -> MeshInstance3D:
	var maille := BoxMesh.new()
	maille.size = taille
	maille.material = matiere
	var noeud := MeshInstance3D.new()
	noeud.mesh = maille
	noeud.position = centre
	parent.add_child(noeud)
	return noeud

func _murs() -> void:
	var mur := Color("#c9a86a")
	var bas := Color("#7f4a35")
	for s: float in [-1.0,1.0]:
		_boite(Vector3(s*2.3,1.55,-3.6),Vector3(.2,3.1,7.2),"enduit",mur,true)
		_boite(Vector3(s*2.3,1.15,-11.35),Vector3(.2,2.3,8.3),"parpaing",Color("#c4beb2"),true)
	_boite(Vector3(0,1.15,-15.4),Vector3(4.4,2.3,.2),"parpaing",Color("#c4beb2"),true)
	# Façade : porte large à gauche, fenêtre de comptoir à barreaux à droite.
	_boite(Vector3(-2,1.25,-.1),Vector3(.4,2.5,.2),"enduit",mur,true)
	_boite(Vector3(.6,1.25,-.1),Vector3(.4,2.5,.2),"enduit",mur)
	_boite(Vector3(1.35,.5,-.1),Vector3(1.1,1,.2),"enduit",bas)
	_boite(Vector3(2.05,1.25,-.1),Vector3(.3,2.5,.2),"enduit",mur)
	_solide(Vector3(1.3,1.25,-.1),Vector3(1.8,2.5,.2))
	for i: int in 7:
		_boite(Vector3(.88+i*.157,1.75,-.1),Vector3(.022,1.5,.022),"uni",Color("#2f3a3a"))
	_boite(Vector3(0,2.8,-.1),Vector3(4.4,.6,.2),"enduit",mur,true)
	_boite(Vector3(0,2.82,.05),Vector3(4.5,.46,.1),"uni",Color("#1f5b4c"))
	_boite(Vector3(0,3.45,-.1),Vector3(4.8,.4,.2),"enduit",mur)
	# Mur du fond, percé de la porte de la cour.
	_boite(Vector3(-.775,1.55,-7.1),Vector3(2.85,3.1,.2),"enduit",mur,true)
	_boite(Vector3(1.975,1.55,-7.1),Vector3(.45,3.1,.2),"enduit",mur,true)
	_boite(Vector3(1.2,2.6,-7.1),Vector3(1.1,1,.2),"enduit",mur,true)
	# Le toit et l'auvent ont une collision pour que la caméra reste dessous.
	_boite(Vector3(0,3.18,-3.6),Vector3(4.8,.16,7.2),"beton",Color("#b8b2a4"),true)
	_boite(Vector3(0,2.55,-8),Vector3(4.4,.06,1.6),"tole",Color("#a9aaa4"),true)
	# Sols presque affleurants et sans collision : aucune marche à franchir.
	_boite(Vector3(0,.015,-3.55),Vector3(4.4,.03,7.1),"carrelage",Color("#d3cbb8"))
	_boite(Vector3(0,.01,-11.25),Vector3(4.4,.02,8.1),"beton",Color("#a39b8b"))
	_enseigne = Label3D.new()
	_enseigne.font_size = 72
	_enseigne.modulate = Color("#f4ecd8")
	_enseigne.position = Vector3(0,2.82,.115)
	add_child(_enseigne)
	_ardoise = Label3D.new()
	_ardoise.font_size = 40
	_ardoise.pixel_size = .0018
	_ardoise.position = Vector3(.6,1.6,.03)
	add_child(_ardoise)
	_boite(Vector3(.6,1.6,.012),Vector3(.36,.16,.02),"uni",Color("#22302d"))

func _amenager() -> void:
	var bois := Color("#a9794f")
	# Comptoir jusqu'à la façade : on ne passe pas derrière.
	_boite(Vector3(.8,.5,-2.275),Vector3(.5,1,4.15),"bois",bois,true,true)
	_boite(Vector3(.8,1.02,-2.275),Vector3(.58,.05,4.15),"bois",bois.darkened(.2),false,true)
	_boite(Vector3(1.625,.5,-4.3),Vector3(1.15,1,.1),"bois",bois,true,true)
	# Rayonnages : le grand à gauche, un petit derrière la vendeuse.
	_solide(Vector3(-2.02,1.05,-4),Vector3(.36,2.1,5))
	_solide(Vector3(2.1,1.05,-2.8),Vector3(.2,2.1,2.8))
	for niveau: int in 5:
		_boite(Vector3(-2.02,.12+niveau*.48,-4),Vector3(.36,.03,5),"bois",bois,false,true)
	for niveau: int in 3:
		_boite(Vector3(2.1,1.05+niveau*.42,-2.8),Vector3(.2,.03,2.8),"bois",bois,false,true)
	for i: int in 6:
		_boite(Vector3(-2.02,1.07,-1.52-i*.992),Vector3(.36,2.1,.03),"bois",bois,false,true)
	# Emballages sans marque, toujours les mêmes d'une partie à l'autre.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 1280
	var teintes: Array[Color] = [Color("#b8402f"),Color("#d9a33a"),Color("#3c6e9a"),Color("#4f8a54"),Color("#e3dcc8"),Color("#7b4a86")]
	for niveau: int in 4:
		for i: int in 24:
			var teinte := teintes[(niveau*2+int(i/4.0))%teintes.size()]
			var haut := hasard.randf_range(.14,.34)
			var lieu := Vector3(-1.96,.135+niveau*.48+haut*.5,-1.68-i*.2)
			if (niveau+int(i/4.0))%2==0:
				_boite(lieu,Vector3(.2,haut,.16),"uni",teinte,false,true)
			else:
				_cylindre(lieu,Vector3(.13,haut,.13),teinte)
	for niveau: int in 2:
		for i: int in 13:
			_cylindre(Vector3(2.1,1.165+niveau*.42,-1.56-i*.2),Vector3(.09,.2,.09),teintes[(i+niveau*3)%teintes.size()])
	# Bocaux de bonbons et cahier de comptes sur le comptoir.
	for i: int in 3:
		_cylindre(Vector3(.86,1.15,-1.1-i*.22),Vector3(.15,.21,.15),teintes[i])
	_boite(Vector3(.8,1.06,-3.6),Vector3(.2,.03,.28),"uni",Color("#2c4a6b"),false,true)
	# Vitrine de boissons, éclairée tant qu'il y a du courant.
	_boite(Vector3(1.9,.95,-5.3),Vector3(.6,1.9,.7),"uni",Color("#d9ddd8"),true,true)
	_frigo = _lumineuse(Color("#bcd8e0"))
	_piece(_decor,Vector3(1.59,1.05,-5.3),Vector3(.02,1.45,.58),_frigo)
	for niveau: int in 4:
		for i: int in 5:
			_cylindre(Vector3(1.57,.5+niveau*.34,-5.08-i*.11),Vector3(.06,.2,.06),teintes[(niveau+i)%4])
	# Sacs de riz et cartons, hors du passage vers la cour.
	for i: int in 3:
		_boite(Vector3(-1.85,.12+i*.2,-6.72),Vector3(.62,.19,.42),"uni",Color("#d8cfb4").darkened(.05*i),false,true)
	_solide(Vector3(-1.85,.32,-6.72),Vector3(.62,.62,.42))

func _amenager_cour() -> void:
	_boite(Vector3(2.02,.35,-9.6),Vector3(.36,.7,.5),"beton",Color("#b3ab9c"),true,true)
	_boite(Vector3(2.17,.85,-9.6),Vector3(.04,.6,.04),"uni",Color("#8a8f8c"),false,true)
	_boite(Vector3(2.1,1.13,-9.6),Vector3(.18,.04,.04),"uni",Color("#8a8f8c"),false,true)
	var eau := StandardMaterial3D.new()
	eau.albedo_color = Color(.75,.87,.92,.6)
	eau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eau.roughness = .1
	_jet = _piece(_decor,Vector3(2.02,.91,-9.6),Vector3(.018,.42,.018),eau)
	_jet.visible = false
	# Réserve d'eau, casiers, banc et linge.
	for z: float in [-10.6,-11.3]:
		_cylindre(Vector3(-1.85,.45,z),Vector3(.58,.9,.58),Color("#2f6797"))
		_solide(Vector3(-1.85,.45,z),Vector3(.56,.9,.56))
	for i: int in 3:
		_boite(Vector3(-1.9,.16+i*.3,-13),Vector3(.42,.28,.6),"uni",[Color("#a83a2c"),Color("#2f7350"),Color("#c98f2d")][i],false,true)
	_solide(Vector3(-1.9,.46,-13),Vector3(.42,.92,.6))
	_boite(Vector3(.7,.44,-14.9),Vector3(1.8,.07,.36),"bois",Color("#93694a"),false,true)
	for x: float in [0.0,1.4]:
		_boite(Vector3(x,.2,-14.9),Vector3(.08,.4,.3),"bois",Color("#93694a"),false,true)
	_solide(Vector3(.7,.24,-14.9),Vector3(1.8,.48,.36))
	_boite(Vector3(0,2.12,-12.4),Vector3(4.4,.012,.012),"uni",Color("#d8d4c6"),false,true)
	var linge: Array[Color] = [Color("#3f79a8"),Color("#ded8c9"),Color("#c65a3a"),Color("#d9b548")]
	for i: int in 4:
		_boite(Vector3(-.9+i*.75,1.83,-12.4),Vector3(.52,.56,.015),"uni",linge[i],false,true)

func _portes() -> void:
	# Texture calée sur le monde : les lames gardent leur taille quand le rideau monte.
	var tole := _matiere("rideau",Color("#8fa39f"))
	_rideau = _piece(self,Vector3(PORTE.x,PORTE_HAUTE,PORTE.z),Vector3(PORTE_LARGE,PORTE_HAUTE,.05),tole)
	# Pivot en haut : le rideau s'enroule vers le linteau.
	var pivot := ArrayMesh.new()
	var donnees := (_rideau.mesh as BoxMesh).get_mesh_arrays()
	var points: PackedVector3Array = donnees[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].y -= PORTE_HAUTE*.5
	donnees[Mesh.ARRAY_VERTEX] = points
	pivot.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,donnees)
	pivot.surface_set_material(0,tole)
	_rideau.mesh = pivot
	seuil_avant = _solide(PORTE+Vector3(0,PORTE_HAUTE*.5,0),Vector3(PORTE_LARGE,PORTE_HAUTE,.2))
	_battant = Node3D.new()
	_battant.position = ARRIERE-Vector3(.55,0,0)
	add_child(_battant)
	_piece(_battant,Vector3(.55,1.05,0),Vector3(1.06,2.06,.05),_matiere("bois",Color("#6f8f86")))
	_piece(_battant,Vector3(.98,1,0),Vector3(.05,.14,.13),_matiere("uni",Color("#4a4a45")))
	seuil_arriere = _solide(ARRIERE+Vector3(0,1.05,0),Vector3(1.1,2.1,.2))

func _omni(lieu: Vector3, couleur: Color, energie: float, portee: float) -> OmniLight3D:
	var lumiere := OmniLight3D.new()
	lumiere.position = lieu
	lumiere.light_color = couleur
	lumiere.light_energy = energie
	lumiere.omni_range = portee
	lumiere.shadow_enabled = false
	lumiere.visible = false
	_decor.add_child(lumiere)
	return lumiere

func _lumieres() -> void:
	_ampoule = _lumineuse(Color("#ffe9c4"))
	lampe = _omni(Vector3(-.5,2.75,-3.4),Color("#ffe3b8"),1.8,6.5)
	lampe_cour = _omni(Vector3(0,2.3,-8.4),Color("#ffe3b8"),1.1,5.0)
	secours = _omni(Vector3(.8,1.4,-2.4),Color("#e8f1ff"),.7,4.5)
	_piece(_decor,Vector3(-.5,3.05,-3.4),Vector3(.09,.06,1.2),_ampoule)
	_piece(_decor,Vector3(0,2.48,-8.4),Vector3(.09,.09,.09),_ampoule)
	_boite(Vector3(.8,1.14,-2.4),Vector3(.12,.2,.12),"uni",Color("#e8ece8"),false,true)

func _poser_vendeuse() -> void:
	vendeuse = Personne.new()
	vendeuse.configure("Vendeuse",Color("#b9603a"),Color("#4a3a52"),Color("#5d3928"))
	# Comme les passants : elle tient au sol sans pousser personne.
	vendeuse.collision_layer = 0
	vendeuse.position = Vector3(1.55,.02,-3)
	add_child(vendeuse)
	vendeuse.figure.rotation.y = PI*.5   # vers le comptoir
