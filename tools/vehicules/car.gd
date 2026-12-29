extends SceneTree


func _initialize() -> void:
    call_deferred("tester")


func tester() -> void:
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.position = Vector3(6, 3.2, -6)
    camera.look_at(Vector3.UP * 1.15)
    camera.fov = 24
    var fond := Environment.new()
    fond.background_mode = Environment.BG_COLOR
    fond.background_color = Color("#515d69")
    fond.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    fond.ambient_light_color = Color.WHITE
    fond.ambient_light_energy = 0.65
    camera.environment = fond
    var soleil := DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-45, -35, 0)
    var precedent := 0
    for nom: String in ["car", "car_loin"]:
        var document := GLTFDocument.new()
        var etat := GLTFState.new()
        if document.append_from_file("res://" + nom + ".glb", etat) != OK:
            quit(1)
            return
        var scene := document.generate_scene(etat)
        root.add_child(scene)
        for i in 5:
            await RenderingServer.frame_post_draw
        var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        var appels := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        print(nom, " triangles=", triangles, " appels=", appels)
        var image := root.get_texture().get_image()
        if triangles <= 0 or appels <= 0 or (precedent > 0 and triangles >= precedent) or image.save_jpg("res://" + nom + ".jpg", 0.95) != OK:
            quit(1)
            return
        precedent = triangles
        scene.queue_free()
    print("CAR_OK")
    quit()
