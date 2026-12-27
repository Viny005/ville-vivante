extends SceneTree
## Circulation du jeu telle qu'elle roule, sans rien placer : attend qu'une moto passe près du personnage.
## Mêmes options que capture_motos.gd ; après « -- » : <préfixe>
func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    RenderingServer.render_loop_enabled = false   # à retirer si le jeu utilise des particules GPU
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    var cam := Camera3D.new()
    cam.fov = 46
    root.add_child(cam)
    var prises := 0
    for i in 3600:
        await physics_frame
        var ici: Vector3 = world.actor().global_position
        var proches = world.traffic.vehicles.filter(func(v): return v.genre=="moto_taxi" and v.speed>3.0 and absf(v.global_position.z-ici.z+7.0)<.12)
        if proches.is_empty():
            continue
        cam.position = Vector3(ici.x-1.2,1.7,ici.z+1.0)
        cam.look_at(Vector3(proches[0].global_position.x*.6,1.1,ici.z-9.0))
        cam.make_current()
        for couche in world.find_children("*","CanvasLayer",true,false):
            couche.visible = false
        RenderingServer.render_loop_enabled = true
        for k in 3:
            await process_frame
        world.scene_environment.tonemap_exposure = .45
        await RenderingServer.frame_post_draw
        prises += 1
        root.get_texture().get_image().save_png("%s_%d.png" % [OS.get_cmdline_user_args()[0],prises])
        print("image %d après %.0f s, %s à %.0f km/h" % [prises,i/60.0,proches[0].aspect.modele,proches[0].speed*3.6])
        RenderingServer.render_loop_enabled = false
        if prises==3:
            break
        for k in 60:
            await physics_frame
    quit()
