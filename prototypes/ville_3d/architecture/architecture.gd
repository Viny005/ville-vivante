extends Node3D
## Pose les bâtiments et la végétation du kit de Douala, habille leurs matières
## et pilote enseignes, vitres allumées et humidité. Modèles originaux du projet.
## Repère des modèles : mètres, façade vers +Z, origine au pied gauche de la façade.
const MODELES := "res://architecture/modeles/"
const TEXTURES := "res://architecture/textures/"
const FACADE := preload("res://architecture/facade.gdshader")
const VITRE := preload("res://architecture/vitre_facade.gdshader")
const INTERIEUR := preload("res://architecture/interieur.gdshader")
const FEUILLE := preload("res://architecture/feuille.gdshader")
const ENSEIGNE := preload("res://architecture/enseigne.gdshader")
const MENU := preload("res://architecture/menu.gdshader")
const TEXTUREES := {"mur":"enduit","modenature":"enduit","beton":"beton","parpaing":"parpaing",
	"tole":"tole","rideau":"rideau","bois":"bois","carrelage":"carrelage","laterite":"laterite"}
const TEINTES := {"modenature":Color("#e3dccb"),"rideau":Color("#8fa39f"),"carrelage":Color("#d3dad3")}
## Couleur moyenne linéaire des textures peintes ou lissées.
const MOYENNES := {"enduit":Vector3(.686,.686,.684),"beton":Vector3(.234,.219,.181)}
const VITRES := ["vitre_a","vitre_b","vitre_c"]
## Largeur nominale des immeubles de rue, en mètres, et profondeur de collision.
const LARGEURS := {"immeuble_a_3t_r2":10.2,"immeuble_e_3t_r1":10.2,"immeuble_b_4t_r3":13.6,
	"immeuble_c_4t_r4_carrele":13.6,"immeuble_f_4t_chantier":13.6,"immeuble_d_5t_r5":17.0,
	"immeuble_g_5t_r3":17.0,"commerce_galerie_ancien":17.0,"tour_bureaux_vitree":15.3}
var encrassement := .55
var enseignes: Array = []
var panneaux: Array[Label3D] = []
var _facades: Dictionary = {}
var _simples: Dictionary = {}
var _vitres: Dictionary = {}
var _feuilles: Dictionary = {}
var _panneaux: Dictionary = {}
var _maillages: Dictionary = {}
var _petites: Array[MeshInstance3D] = []
var _matiere_menu: ShaderMaterial
var _niveau := 2
var _detail := 1.0
var _relief := .55

func regler(options: Dictionary) -> void:
	encrassement = float(options.grime)
	enseignes = options.signs.duplicate()
	for matiere: ShaderMaterial in _facades.values():
		matiere.set_shader_parameter("encrassement",encrassement)
	for panneau in panneaux:
		panneau.text = _texte(int(panneau.get_meta("rang")))
		_ajuster(panneau)

func _texte(rang: int) -> String:
	return str(enseignes[rang]) if rang>=0 and rang<enseignes.size() else ""

func _ajuster(panneau: Label3D) -> void:
	# Le texte tient toujours dans son panneau, quelle que soit sa longueur.
	var police := ThemeDB.fallback_font
	var large := police.get_string_size(panneau.text,HORIZONTAL_ALIGNMENT_CENTER,-1,panneau.font_size).x
	panneau.pixel_size = minf(.0062,float(panneau.get_meta("largeur"))/maxf(large,1.0))

func _facade(nom: String, teinte: Color) -> ShaderMaterial:
	var cle := nom+teinte.to_html()
	if not _facades.has(cle):
		var matiere := ShaderMaterial.new()
		var base: String = TEXTURES+TEXTUREES[nom]
		matiere.shader = FACADE
		matiere.set_shader_parameter("couleur",load(base+"_color.jpg"))
		matiere.set_shader_parameter("relief",load(base+"_normal.jpg"))
		matiere.set_shader_parameter("orm",load(base+"_orm.jpg"))
		matiere.set_shader_parameter("salissure",load(TEXTURES+"salissure.jpg"))
		matiere.set_shader_parameter("teinte",teinte)
		matiere.set_shader_parameter("encrassement",encrassement)
		matiere.set_shader_parameter("ecaillage",1.0 if nom in ["mur","modenature"] else 0.0)
		matiere.set_shader_parameter("grain_matiere",{"mur":.45,"modenature":.5,"beton":.6}.get(nom,1.0))
		matiere.set_shader_parameter("fond",MOYENNES.get(TEXTUREES[nom],Vector3.ONE*.5))
		matiere.set_shader_parameter("detail",_detail)
		matiere.set_shader_parameter("force_relief",_relief)
		_facades[cle] = matiere
	return _facades[cle]

func _vitre(nom: String, zone: String, modele: String) -> ShaderMaterial:
	# Le secteur règle l'éclairage, le modèle règle l'aspect : le secteur des
	# bureaux compte aussi des immeubles ordinaires et des boutiques.
	var special := "tour" if modele=="tour_bureaux_vitree" else "villa" if modele.begins_with("villa") else ""
	var cle := nom+":"+zone+("" if special.is_empty() else ":"+special)
	if not _vitres.has(cle):
		var matiere := ShaderMaterial.new()
		matiere.shader = INTERIEUR if nom=="interieur" else VITRE
		if nom=="interieur":
			matiere.set_shader_parameter("boutique",1.0 if special.is_empty() else 0.0)
		elif nom=="vitre_c":
			matiere.set_shader_parameter("lumiere",Color("#dfe8ff"))
		if nom!="interieur":
			# La tour de bureaux est vitrée d'un seul tenant, sans fenêtre par logement.
			matiere.set_shader_parameter("trame",1.0 if special=="tour" else 0.0)
		matiere.set_shader_parameter("allumage",0.0)
		matiere.set_shader_parameter("detail",_detail)
		_vitres[cle] = matiere
	return _vitres[cle]

func _feuille(source: StandardMaterial3D, modele: String, boite: AABB) -> ShaderMaterial:
	if not _feuilles.has(modele):
		var matiere := ShaderMaterial.new()
		matiere.shader = FEUILLE
		matiere.set_shader_parameter("teinte",source.albedo_color)
		matiere.set_shader_parameter("centre",boite.get_center())
		matiere.set_shader_parameter("rayon",boite.size*.5)
		# Palmes et feuilles de bananier gardent leur forme ; un houppier fait volume.
		var palme := modele.begins_with("palmier") or modele=="bananier"
		matiere.set_shader_parameter("gonflement",.25 if palme else .7)
		matiere.set_shader_parameter("separees",0.0 if palme else 1.0)
		matiere.set_shader_parameter("detail",_detail)
		_feuilles[modele] = matiere
	return _feuilles[modele]

func _panneau(teinte: Color) -> ShaderMaterial:
	# Une couleur d'enseigne par immeuble, choisie d'après celle des murs.
	var fonds := [Color("#1f4f86"),Color("#a8322a"),Color("#2e6b4a"),Color("#7a2f6b"),Color("#b8651d"),Color("#27566f")]
	var rang := absi(hash(teinte.to_html()))%fonds.size()
	if not _panneaux.has(rang):
		var matiere := ShaderMaterial.new()
		matiere.shader = ENSEIGNE
		matiere.set_shader_parameter("teinte",fonds[rang])
		matiere.set_shader_parameter("salissure",load(TEXTURES+"salissure.jpg"))
		matiere.set_shader_parameter("detail",_detail)
		_panneaux[rang] = matiere
	return _panneaux[rang]

func _simple(source: Material) -> Material:
	# Une seule instance par nom, partagée entre tous les modèles importés.
	if not _simples.has(source.resource_name):
		var matiere: Material = source.duplicate()
		if matiere is StandardMaterial3D:
			# La couleur des sommets code la position sous les dalles, pas une teinte.
			matiere.vertex_color_use_as_albedo = false
		_simples[source.resource_name] = matiere
	return _simples[source.resource_name]

static func _est_menu(nom: String) -> bool:
	return not (TEXTUREES.has(nom) or nom in VITRES or nom in ["interieur","feuille","panneau","ecorce","tige"])

## Sépare un modèle en deux maillages partagés par toutes ses copies : le gros
## œuvre, et les petites pièces unies réunies en une seule surface. Un immeuble
## passe ainsi d'une vingtaine de matières à dessiner à une dizaine.
func _separer(source: Mesh) -> Array:
	if _maillages.has(source):
		return _maillages[source]
	var gros := ImporterMesh.new()
	var points := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var aspects := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in source.get_surface_count():
		var matiere: Material = source.surface_get_material(i)
		var donnees: Array = source.surface_get_arrays(i)
		if not (matiere is StandardMaterial3D) or not _est_menu(matiere.resource_name):
			gros.add_surface(Mesh.PRIMITIVE_TRIANGLES,donnees,[],{},matiere)
			continue
		var debut := points.size()
		var nombre: int = donnees[Mesh.ARRAY_VERTEX].size()
		points.append_array(donnees[Mesh.ARRAY_VERTEX])
		normales.append_array(donnees[Mesh.ARRAY_NORMAL])
		var lineaire: Color = matiere.albedo_color.srgb_to_linear()
		var couleur := PackedColorArray()
		couleur.resize(nombre)
		couleur.fill(Color(sqrt(lineaire.r),sqrt(lineaire.g),sqrt(lineaire.b)))
		couleurs.append_array(couleur)
		var aspect := PackedVector2Array()
		aspect.resize(nombre)
		aspect.fill(Vector2(matiere.roughness,matiere.metallic))
		aspects.append_array(aspect)
		for indice: int in donnees[Mesh.ARRAY_INDEX]:
			indices.append(debut+indice)
	var menu: ArrayMesh = null
	if not points.is_empty() and gros.get_surface_count()>0:
		var donnees := []
		donnees.resize(Mesh.ARRAY_MAX)
		donnees[Mesh.ARRAY_VERTEX] = points
		donnees[Mesh.ARRAY_NORMAL] = normales
		donnees[Mesh.ARRAY_COLOR] = couleurs
		donnees[Mesh.ARRAY_TEX_UV] = aspects
		donnees[Mesh.ARRAY_INDEX] = indices
		if _matiere_menu==null:
			_matiere_menu = ShaderMaterial.new()
			_matiere_menu.shader = MENU
		var petites := ImporterMesh.new()
		petites.add_surface(Mesh.PRIMITIVE_TRIANGLES,donnees,[],{},_matiere_menu)
		petites.generate_lods(25.0,60.0,[])
		menu = petites.get_mesh()
		gros.generate_lods(25.0,60.0,[])
		_maillages[source] = [gros.get_mesh(),menu]
	else:
		_maillages[source] = [source,null]
	return _maillages[source]

func _habiller(noeud: Node, teinte: Color, zone: String, modele: String) -> void:
	if noeud is MeshInstance3D:
		var parts := _separer(noeud.mesh)
		noeud.mesh = parts[0]
		for i: int in noeud.mesh.get_surface_count():
			var source: Material = noeud.mesh.surface_get_material(i)
			var nom := source.resource_name
			var matiere: Material = source
			if TEXTUREES.has(nom):
				matiere = _facade(nom,teinte if nom=="mur" else TEINTES.get(nom,Color.WHITE))
			elif nom in VITRES or nom=="interieur":
				matiere = _vitre(nom,zone,modele)
			elif nom=="feuille":
				matiere = _feuille(source,modele,noeud.mesh.get_aabb())
			elif nom=="panneau":
				matiere = _panneau(teinte)
			elif _est_menu(nom):
				matiere = _simple(source)
			noeud.set_surface_override_material(i,matiere)
		if parts[1]!=null:
			var petites := MeshInstance3D.new()
			petites.name = "PetitesPieces"
			petites.mesh = parts[1]
			noeud.add_child(petites)
			_petites.append(petites)
			_regler_petites(petites)
			return
	for enfant in noeud.get_children():
		_habiller(enfant,teinte,zone,modele)

func _regler_petites(noeud: MeshInstance3D) -> void:
	# Garde-corps, linge et articles : ni ombre ni dessin lointain en qualité basse.
	noeud.visibility_range_end = [70.0,130.0,0.0,0.0][_niveau]
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _niveau==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## Appelé par rendu.gd : niveau 0 à 3, aspect détaillé ou simple, relief des murs.
func regler_rendu(niveau: int, detaille: bool, relief: float) -> void:
	_niveau = clampi(niveau,0,3)
	_detail = 1.0 if detaille else 0.0
	_relief = relief
	for groupe: Dictionary in [_facades,_vitres,_feuilles,_panneaux]:
		for matiere: ShaderMaterial in groupe.values():
			matiere.set_shader_parameter("detail",_detail)
	for matiere: ShaderMaterial in _facades.values():
		matiere.set_shader_parameter("force_relief",_relief)
	for noeud in _petites:
		_regler_petites(noeud)

func poser(modele: String, position_monde: Vector3, angle: float, teinte := Color("#d9c49a"), zone := "commerces", echelle := Vector3.ONE) -> Node3D:
	var scene: PackedScene = load(MODELES+modele+".glb")
	if scene==null:
		push_error("Modèle d'architecture introuvable : "+modele)
		return null
	var instance: Node3D = scene.instantiate()
	instance.transform = Transform3D(Basis(Vector3.UP,angle).scaled_local(echelle),position_monde)
	add_child(instance)
	_habiller(instance,teinte,zone,modele)
	return instance

## Vide un volume d'un seul immeuble pour y construire un vrai intérieur : retire les
## triangles entièrement compris dans « boite », sauf ceux des matières gardées.
## Les autres copies du même modèle ne changent pas.
func percer(immeuble: Node3D, boite: AABB, gardees: Array) -> int:
	var retires := 0
	for noeud: MeshInstance3D in immeuble.find_children("*","MeshInstance3D",true,false):
		var vers := noeud.global_transform.affine_inverse()*immeuble.global_transform
		var volume := vers*boite
		var ouvert := ImporterMesh.new()
		var matieres: Array[Material] = []
		for i: int in noeud.mesh.get_surface_count():
			var donnees: Array = noeud.mesh.surface_get_arrays(i)
			var source: Material = noeud.mesh.surface_get_material(i)
			if source==null or not source.resource_name in gardees:
				var points: PackedVector3Array = donnees[Mesh.ARRAY_VERTEX]
				var restants := PackedInt32Array()
				var indices: PackedInt32Array = donnees[Mesh.ARRAY_INDEX]
				for t: int in range(0,indices.size(),3):
					if volume.has_point(points[indices[t]]) and volume.has_point(points[indices[t+1]]) and volume.has_point(points[indices[t+2]]):
						retires += 1
					else:
						restants.append_array(indices.slice(t,t+3))
				donnees[Mesh.ARRAY_INDEX] = restants
			if donnees[Mesh.ARRAY_INDEX].is_empty():
				continue
			ouvert.add_surface(Mesh.PRIMITIVE_TRIANGLES,donnees,[],{},source)
			matieres.append(noeud.get_surface_override_material(i))
		ouvert.generate_lods(25.0,60.0,[])
		noeud.mesh = ouvert.get_mesh()
		for i: int in matieres.size():
			noeud.set_surface_override_material(i,matieres[i])
	return retires

## Immeuble de rue ajusté à la largeur d'un lot. travee : place de l'enseigne. cote : 1 à droite, -1 à gauche.
func lot(modele: String, cote: float, front: float, z: float, largeur: float, teinte: Color, zone: String, rang: int, travee := -1) -> Node3D:
	var facteur: float = largeur/LARGEURS[modele]
	var origine := Vector3(cote*front,0,z-cote*largeur*.5)
	var immeuble := poser(modele,origine,-cote*PI*.5,teinte,zone,Vector3(facteur,1,1))
	if immeuble==null:
		return null
	var reperes := immeuble.find_children("enseigne_*","Node3D",true,false)
	reperes.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name)<str(b.name))
	if not reperes.is_empty() and rang>=0:
		var choisi: Node3D = reperes[travee if travee>=0 and travee<reperes.size() else int(reperes.size()/2.0)]
		var panneau := Label3D.new()
		panneau.font_size = 72
		panneau.modulate = Color("#f4ecd8")
		panneau.set_meta("rang",rang)
		panneau.set_meta("largeur",(2.6 if reperes.size()>1 else 6.0)*facteur)
		panneau.text = _texte(rang)
		_ajuster(panneau)
		add_child(panneau)
		var place := immeuble.transform*(choisi.position if choisi.get_parent()==immeuble else (choisi.get_parent() as Node3D).transform*choisi.position)
		panneau.position = place+Vector3(-cote*.03,0,0)
		panneau.rotation.y = -cote*PI*.5
		panneaux.append(panneau)
	return immeuble

func mouiller(valeur: float) -> void:
	for matiere: ShaderMaterial in _facades.values():
		matiere.set_shader_parameter("humidite",clampf(valeur,0,1)*.8)

## Les trois vitrages s'allument à des heures différentes ; une coupure éteint le secteur.
func eclairer(nuit: bool, conditions, minute: int) -> void:
	var t := minute%1440
	for cle: String in _vitres:
		var nom := cle.get_slice(":",0)
		var etat: Dictionary = conditions.conditions(cle.get_slice(":",1),minute)
		var actif := false
		match nom:
			"vitre_a": actif = nuit and (t>=1080 and t<1380)
			"vitre_b": actif = nuit and (t>=1110 or t<60 or t>=315)
			"vitre_c": actif = nuit and (t>=1080 and t<1290)
			"interieur": actif = bool(etat.get("open",false)) or (nuit and t>=1080 and t<1290)
		var force := .55 if nom!="interieur" else (.5 if nuit else .12)
		_vitres[cle].set_shader_parameter("allumage",force if actif and bool(etat.get("power",false)) else 0.0)
