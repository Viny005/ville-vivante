extends SceneTree


func _initialize() -> void:
    call_deferred("mesurer")


func mesurer() -> void:
    var args := OS.get_cmdline_user_args()
    var nombre := int(args[1])
    var camera := Camera3D.new()
    camera.fov = 42.0
    root.add_child(camera)
    camera.position = Vector3(7, 6, 12)
    if nombre == 7:
        camera.position = Vector3(4, 9, 20)
    camera.look_at(Vector3(0, 0.8, 0))
    var soleil := DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-50, 35, 0)
    var fond := Environment.new()
    fond.background_mode = Environment.BG_COLOR
    fond.background_color = Color("#515d69")
    fond.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    fond.ambient_light_color = Color.WHITE
    fond.ambient_light_energy = 0.45
    camera.environment = fond
    for i in nombre:
        var doc := GLTFDocument.new()
        var etat := GLTFState.new()
        if doc.append_from_file("res://%d.glb" % i, etat) != OK:
            quit(1)
            return
        var auto := doc.generate_scene(etat) as Node3D
        if auto == null:
            quit(1)
            return
        root.add_child(auto)
        auto.position.x = (i - (nombre - 1) * 0.5) * 3.2
    var mesures := []
    for i in 15:
        await RenderingServer.frame_post_draw
        if i >= 10:
            var appels := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
            var primitives := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
            mesures.append([appels, primitives])
    print("Appels et primitives visibles ", mesures)
    if mesures[0].min() <= 0 or mesures.count(mesures[0]) != 5:
        quit(1)
        return
    if mesures[0][1] != int(args[2]):
        push_error("Écart entre triangles GLB et primitives visibles")
        quit(1)
        return
    if root.get_texture().get_image().save_jpg(args[0], 0.94) != OK:
        quit(1)
        return
    print("MESURE_OK")
    quit()
