extends Node3D
## Pose les bâtiments et la végétation du kit de Douala, habille leurs matières
## et pilote enseignes, vitres allumées et humidité. Modèles originaux du projet.
## Repère des modèles : mètres, façade vers +Z, origine au pied gauche de la façade.
const MODELES := "res://architecture/modeles/"
const TEXTURES := "res://architecture/textures/"
const FACADE := preload("res://architecture/facade.gdshader")
const TEXTUREES := {"mur":"enduit","modenature":"enduit","beton":"beton","parpaing":"parpaing",
	"tole":"tole","rideau":"rideau","bois":"bois","carrelage":"carrelage","laterite":"laterite"}
const TEINTES := {"modenature":Color("#e3dccb"),"rideau":Color("#8fa39f"),"carrelage":Color("#d3dad3")}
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

func _facade(nom: String, teinte: Color, relief := false) -> ShaderMaterial:
	var cle := nom+teinte.to_html()+("r" if relief else "")
	if not _facades.has(cle):
		var matiere := ShaderMaterial.new()
		var base: String = TEXTURES+TEXTUREES[nom]
		matiere.shader = FACADE
		matiere.set_shader_parameter("couleur",load(base+"_color.jpg"))
		matiere.set_shader_parameter("relief",load(base+"_normal.jpg"))
		matiere.set_shader_parameter("orm",load(base+"_orm.jpg"))
		matiere.set_shader_parameter("salissure",load(TEXTURES+"salissure.jpg"))
		matiere.set_shader_parameter("teinte",teinte)
		matiere.set_shader_parameter("sol_en_relief",1.0 if relief else 0.0)
		matiere.set_shader_parameter("encrassement",encrassement)
		matiere.set_shader_parameter("ecaillage",1.0 if nom in ["mur","modenature"] else 0.0)
		_facades[cle] = matiere
	return _facades[cle]

func _vitre(nom: String, zone: String) -> StandardMaterial3D:
	var cle := nom+":"+zone
	if not _vitres.has(cle):
		var matiere := StandardMaterial3D.new()
		var interieur := nom=="interieur"
		matiere.albedo_color = Color("#4a4035") if interieur else Color("#17242a")
		matiere.roughness = .9 if interieur else .07
		matiere.metallic_specular = .3 if interieur else .8
		matiere.emission = Color("#ffc584") if nom!="vitre_c" else Color("#dfe8ff")
		matiere.emission_enabled = true
		matiere.emission_energy_multiplier = 0.0
		_vitres[cle] = matiere
	return _vitres[cle]

func _feuille(source: StandardMaterial3D) -> StandardMaterial3D:
	var cle := source.albedo_color.to_html()
	if not _feuilles.has(cle):
		var matiere: StandardMaterial3D = source.duplicate()
		matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
		matiere.roughness = .55
		matiere.backlight_enabled = true
		matiere.backlight = source.albedo_color*.55
		_feuilles[cle] = matiere
	return _feuilles[cle]

func _panneau(teinte: Color) -> StandardMaterial3D:
	# Une couleur d'enseigne par immeuble, choisie d'après celle des murs.
	var fonds := [Color("#1f4f86"),Color("#a8322a"),Color("#2e6b4a"),Color("#7a2f6b"),Color("#b8651d"),Color("#27566f")]
	var rang := absi(hash(teinte.to_html()))%fonds.size()
	if not _panneaux.has(rang):
		var matiere := StandardMaterial3D.new()
		matiere.albedo_color = fonds[rang]
		matiere.roughness = .5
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

func _habiller(noeud: Node, teinte: Color, zone: String) -> void:
	if noeud is MeshInstance3D:
		for i: int in noeud.mesh.get_surface_count():
			var source: Material = noeud.mesh.surface_get_material(i)
			var nom := source.resource_name
			var matiere: Material
			if TEXTUREES.has(nom):
				matiere = _facade(nom,teinte if nom=="mur" else TEINTES.get(nom,Color.WHITE))
			elif nom in VITRES or nom=="interieur":
				matiere = _vitre(nom,zone)
			elif nom=="feuille":
				matiere = _feuille(source)
			elif nom=="panneau":
				matiere = _panneau(teinte)
			else:
				matiere = _simple(source) if nom not in ["ecorce","tige"] else source
			noeud.set_surface_override_material(i,matiere)
	for enfant in noeud.get_children():
		_habiller(enfant,teinte,zone)

func poser(modele: String, position_monde: Vector3, angle: float, teinte := Color("#d9c49a"), zone := "commerces", echelle := Vector3.ONE) -> Node3D:
	var scene: PackedScene = load(MODELES+modele+".glb")
	if scene==null:
		push_error("Modèle d'architecture introuvable : "+modele)
		return null
	var instance: Node3D = scene.instantiate()
	instance.transform = Transform3D(Basis(Vector3.UP,angle).scaled_local(echelle),position_monde)
	add_child(instance)
	_habiller(instance,teinte,zone)
	return instance

## Immeuble de rue ajusté à la largeur d'un lot. cote : 1 à droite, -1 à gauche.
func lot(modele: String, cote: float, front: float, z: float, largeur: float, teinte: Color, zone: String, rang: int) -> Node3D:
	var facteur: float = largeur/LARGEURS[modele]
	var origine := Vector3(cote*front,0,z-cote*largeur*.5)
	var immeuble := poser(modele,origine,-cote*PI*.5,teinte,zone,Vector3(facteur,1,1))
	if immeuble==null:
		return null
	var reperes := immeuble.find_children("enseigne_*","Node3D",true,false)
	reperes.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name)<str(b.name))
	if not reperes.is_empty() and rang>=0:
		var choisi: Node3D = reperes[int(reperes.size()/2.0)]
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
		var force := .55 if nom!="interieur" else (.34 if nuit else .08)
		_vitres[cle].emission_energy_multiplier = force if actif and bool(etat.get("power",false)) else 0.0
