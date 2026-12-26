extends SceneTree
## Photographie des GLB avec la même caméra et la même lumière, et relève leur coût.
##   godot --path tools/allegement/apercu --script res://captures.gd --quit-after 3000 -- sortie original.glb pres.glb loin.glb
## Chemins absolus. Le premier modèle fixe le cadrage de tous les autres.
## Demande un affichage : --headless ne dessine rien.

## Nom de la vue : direction de la caméra, distance en mètres (0 : cadrage serré), gros plan sur le haut.
const VUES := {
	"face": [Vector3(0,.12,1),0.0,false],
	"dos": [Vector3(0,.12,-1),0.0,false],
	"trois_quarts": [Vector3(.8,.3,1),0.0,false],
	"detail": [Vector3(.35,.05,1),0.0,true],
	"loin": [Vector3(.8,.12,1),25.0,false],
}
const CHAMP := 35.0
var _camera: Camera3D

func _initialize() -> void:
	_photographier.call_deferred()

func _photographier() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size()<2 or DisplayServer.get_name()=="headless":
		_echouer("usage : -- dossier_sortie modele.glb [autres.glb], avec un affichage")
		return
	var sortie := arguments[0]
	if DirAccess.make_dir_recursive_absolute(sortie)!=OK:
		_echouer("dossier impossible à créer : "+sortie)
		return
	_preparer_scene()
	var cadre := AABB()
	var mesures := {}
	for k in range(1,arguments.size()):
		var chemin := arguments[k]
		var document := GLTFDocument.new()
		var etat := GLTFState.new()
		if document.append_from_file(chemin,etat)!=OK:
			_echouer("modèle illisible : "+chemin)
			return
		var modele := document.generate_scene(etat)
		if modele==null:
			_echouer("scène impossible à créer : "+chemin)
			return
		root.add_child(modele)
		if k==1:
			cadre = _boite(modele)
		var nom := chemin.get_file().get_basename()
		mesures[nom] = {}
		for vue: String in VUES:
			_cadrer(cadre,VUES[vue])
			for i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var fichier := sortie.path_join("%s_%s.png" % [nom,vue])
			if image.save_png(fichier)!=OK:
				_echouer("image impossible à écrire : "+fichier)
				return
			mesures[nom][vue] = {
				"appels_de_dessin": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			}
		root.remove_child(modele)
		modele.free()
	var releve := FileAccess.open(sortie.path_join("captures.json"),FileAccess.WRITE)
	if releve==null:
		_echouer("mesures impossibles à écrire")
		return
	releve.store_string(JSON.stringify(mesures,"  ")+"\n")
	releve.close()
	print(JSON.stringify(mesures,"  "))
	quit(0)

func _echouer(message: String) -> void:
	printerr("Erreur : ",message)
	quit(1)

func _preparer_scene() -> void:
	_camera = Camera3D.new()
	_camera.fov = CHAMP
	root.add_child(_camera)
	_camera.make_current()
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-42,35,0)
	soleil.shadow_enabled = true
	root.add_child(soleil)
	var reglage := Environment.new()
	reglage.background_mode = Environment.BG_COLOR
	reglage.background_color = Color("#8f9aa3")
	reglage.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	reglage.ambient_light_color = Color("#c9d3dc")
	reglage.ambient_light_energy = .6
	var monde := WorldEnvironment.new()
	monde.environment = reglage
	root.add_child(monde)

func _boite(modele: Node) -> AABB:
	var boite := AABB()
	var vide := true
	for maille: MeshInstance3D in modele.find_children("*","MeshInstance3D",true,false):
		var locale := maille.global_transform*maille.get_aabb()
		boite = locale if vide else boite.merge(locale)
		vide = false
	return boite

func _cadrer(cadre: AABB, vue: Array) -> void:
	var cible := cadre.get_center()
	var rayon := cadre.size.length()*.5
	if vue[2]:
		cible.y = cadre.position.y+cadre.size.y*.9
		rayon *= .22
	var distance: float = vue[1]
	if distance<=0.0:
		distance = rayon/sin(deg_to_rad(CHAMP*.5))
	_camera.near = .02
	_camera.look_at_from_position(cible+(vue[0] as Vector3).normalized()*distance,cible,Vector3.UP)
