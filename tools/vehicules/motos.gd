extends SceneTree


func _initialize() -> void:
    call_deferred("mesurer")


func mesurer() -> void:
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.position = Vector3(3, 2, -4)
    camera.look_at(Vector3(0, 1, 0))
    camera.fov = 38
    var soleil := DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-50, 145, 0)
    for nom in ["base", "taxi", "route"]:
        var doc := GLTFDocument.new()
        var etat := GLTFState.new()
        if doc.append_from_file("res://%s.glb" % nom, etat) != OK:
            quit(1)
            return
        var proche := doc.generate_scene(etat) as Node3D
        var loin := MeshInstance3D.new()
        loin.mesh = load("res://%s.res" % nom) as Mesh
        if proche == null or loin.mesh == null:
            quit(1)
            return
        for modele: Node3D in [proche, loin]:
            root.add_child(modele)
            var vue := "%s-%s" % [nom, "loin" if modele == loin else "pres"]
            var mesures := []
            for i in 10:
                await RenderingServer.frame_post_draw
                if i >= 5:
                    mesures.append([
                        root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
                        root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
                    ])
            print(vue, " appels et primitives ", mesures)
            if mesures[0].min() <= 0 or mesures.count(mesures[0]) != 5:
                quit(1)
                return
            var image := root.get_texture().get_image()
            if image == null or image.save_jpg("res://%s.jpg" % vue, 0.94) != OK:
                quit(1)
                return
            modele.free()
    print("MOTOS_OK")
    quit()
