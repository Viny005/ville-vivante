extends SceneTree
## Trois vues du taxi, ou d un autre genre, dans la rue. Attente sans dessin : lancer avec --fixed-fps 60.
## xvfb-run -a godot --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --path prototypes/ville_3d --script <ce fichier> -- <préfixe de sortie> [genre]
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    RenderingServer.render_loop_enabled = false   # à retirer si le jeu utilise des particules GPU
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for i in 40:
        await physics_frame
    for couche in world.find_children("*","CanvasLayer",true,false):
        couche.visible = false
    paused = true
    var taxi = world.traffic.vehicles.filter(func(v): return v.is_taxi)[0]
    print(taxi.position," ",taxi.direction," perso ",world.actor().position)
    var cam := Camera3D.new()
    cam.fov = 42
    root.add_child(cam)
    cam.make_current()
    world.scene_environment.tonemap_exposure = .45
    var c: Vector3 = taxi.global_position
    var d: float = taxi.direction
    var genre: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else ""
    if not genre.is_empty():   # autre genre : posé à la place du taxi, pour la photo seulement
        var autre = load("res://traffic_vehicle.gd").new()
        autre.configure("VV 0214",Color("#b9c0c2"),false,c.x,d,genre)
        world.traffic.add_child(autre)
        autre.global_position = c
        autre.habiller(load("res://gabarits.gd").modele(genre,false),Color("#b9c0c2"),"VV 0214","passante_estelle",true)
        taxi.visible = false
        taxi = autre
    var vues := {"avant":Vector3(3.6*d,1.5,5.0*d),"arriere":Vector3(3.8*d,1.6,-5.0*d),"hayon":Vector3(3.4*d,1.7,-5.4*d)}
    for nom in vues:
        cam.position = c+vues[nom]
        cam.look_at(c+Vector3(0,.75,0))
        taxi.montrer_detail(true)   # le joueur est loin : sans cela, c'est la version éloignée qui serait photographiée
        if taxi.realiste.figure!=null:
            taxi.realiste.figure.actualiser()
        if nom=="hayon":
            taxi.realiste.ouvrir("coffre",1.0)
        RenderingServer.render_loop_enabled = true
        for i in 3:
            await process_frame
        world.scene_environment.tonemap_exposure = .45
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out+"_"+nom+".png")
        RenderingServer.render_loop_enabled = false
    quit()
