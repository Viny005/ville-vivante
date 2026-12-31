extends SceneTree
## Captures réelles du moteur, sans retouche :
## godot --path prototypes/banc_rendu --script capture.gd -- DOSSIER [largeur hauteur] [vue...]

## Position puis cible de la caméra : boulevard du Président Ahmadou Ahidjo, vers l'est.
const RUE := [-64.0, 1.7, 143.0, 20.0, 5.5, 172.0]
const VUES := {
	"jour": {"heure": 15.8, "couverture": 0.45, "pluie": 0.0, "sol": 0.0},
	"dore": {"heure": 17.6, "couverture": 0.38, "pluie": 0.0, "sol": 0.0},
	"pluie": {"heure": 14.0, "couverture": 1.0, "pluie": 0.8, "sol": 1.0},
	"nuit": {"heure": 20.5, "couverture": 0.3, "pluie": 0.0, "sol": 0.75},
	"aerien": {"heure": 16.2, "couverture": 0.35, "pluie": 0.0, "sol": 0.0, "camera": [-175, 46, 215, 20, 0, 150]},
}
# Le SDFGI et l'accumulation temporelle demandent plusieurs images pour converger.
const IMAGES := 40

func _initialize() -> void:
	_capturer.call_deferred()

func _capturer() -> void:
	var options := OS.get_cmdline_user_args()
	var dossier := options[0] if options.size() > 0 else "user://captures"
	if options.size() > 2:
		root.size = Vector2i(int(options[1]), int(options[2]))
	var choix := options.slice(3) if options.size() > 3 else PackedStringArray(VUES.keys())
	DirAccess.make_dir_recursive_absolute(dossier)
	var banc: Node3D = load("res://banc.tscn").instantiate()
	root.add_child(banc)
	banc.atmosphere.appliquer_qualite(AtmosphereDouala.Qualite.ELEVEE)
	# La texture de bruit est calculée dans un fil séparé, parfois déjà terminée.
	while banc.atmosphere.bruit.get_image() == null:
		await process_frame
	print("Îlot construit en ", Time.get_ticks_msec(), " ms")
	for nom in choix:
		var v: Dictionary = VUES[nom]
		var c: Array = v.get("camera", RUE)
		banc.camera.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
		banc.atmosphere.heure = v.heure
		banc.atmosphere.couverture = v.couverture
		banc.atmosphere.pluie = v.pluie
		banc.atmosphere.fixer_sol(v.sol, v.sol * 0.62)
		for i in int(OS.get_environment("VV_IMAGES")) if OS.has_environment("VV_IMAGES") else IMAGES:
			await process_frame
			banc.atmosphere.fixer_sol(v.sol, v.sol * 0.62)
		await RenderingServer.frame_post_draw
		var erreur := root.get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
		print(nom, " : ", "échec" if erreur != OK else "écrite",
			" | draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" | primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
