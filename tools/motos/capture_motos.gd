extends SceneTree
## Vraies captures des motos dans la rue du jeu, à la place d'une moto-taxi, pour la photo seulement.
## xvfb-run -a godot --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --path prototypes/ville_3d --script <ce fichier> -- <préfixe> <moto> <couleur> [occupee]
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var args := OS.get_cmdline_user_args()
    RenderingServer.render_loop_enabled = false   # à retirer si le jeu utilise des particules GPU
    # Gardés en mémoire : sans référence, Godot relirait la moto d'origine.
    var pres: PackedScene = load("res://modeles/motos/%s.glb" % args[1])
    var loin: Mesh = load("res://modeles/motos/%s.res" % args[1])
    pres.take_over_path("res://modeles/vehicules/moto_taxi.glb")
    loin.take_over_path("res://vehicules_loin/figures/moto_taxi.res")
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for i in 40:
        await physics_frame
    for couche in world.find_children("*","CanvasLayer",true,false):
        couche.visible = false
    paused = true
    var taxi = world.traffic.vehicles.filter(func(v): return v.is_taxi)[0]
    var occupee := args.size()>3
    var moto = load("res://traffic_vehicle.gd").new()
    moto.configure("VV 0219",Color(args[2]),false,taxi.global_position.x,1.0,"moto_taxi")
    world.traffic.add_child(moto)
    moto.global_position = taxi.global_position
    taxi.visible = false
    moto.habiller("moto_taxi",Color(args[2]),"VV 0219","rodrigue_bendskineur" if occupee else "",true)
    moto.process_mode = Node.PROCESS_MODE_ALWAYS   # les occupants prennent leur pose malgré la pause
    moto.animate(.02,false)
    for i in 40:
        await process_frame
    if not occupee:
        moto.realiste.piece("bequille").rotation.x = -1.15   # garée
    var cam := Camera3D.new()
    cam.fov = 40
    root.add_child(cam)
    cam.make_current()
    var c: Vector3 = moto.global_position
    var vues := {"avant":Vector3(2.7,1.45,2.9),"arriere":Vector3(2.9,1.5,-2.7),"loin":Vector3(6.5,1.7,13.5)}
    for nom in vues:
        cam.position = c+vues[nom]
        cam.look_at(c+Vector3(0,.95,0))
        moto.montrer_detail(true)   # le joueur est loin : sans cela, c'est la version éloignée qui serait photographiée
        moto.realiste.figure.actualiser()
        RenderingServer.render_loop_enabled = true
        for i in 3:
            await process_frame
        world.scene_environment.tonemap_exposure = .45
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(args[0]+"_"+nom+".png")
        RenderingServer.render_loop_enabled = false
        print(nom," figure seule : ",moto.realiste.figure.entiere)
    quit()
