extends SceneTree


func _initialize() -> void:
    call_deferred("tester")


func tester() -> void:
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.position = Vector3(6, 3.2, 6)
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
        var scene := preload("res://vehicule_realiste.gd").new()
        root.add_child(scene)
        if not scene.installer(nom, Color.WHITE, "LT 204 VV"):
            quit(1)
            return
        var silhouette := scene.piece("conducteur_loin")
        if nom == "car_loin" and (silhouette == null or silhouette.visible):
            quit(1)
            return
        if not scene.asseoir("barthelemy_taximan") or not scene.conducteur.is_visible_in_tree():
            quit(1)
            return
        if nom == "car_loin" and scene.conducteur != silhouette:
            quit(1)
            return
        scene.rouler(.355, .18)
        scene.regler_feux(true, true)
        if not scene.piece("roue_arriere_g").basis.is_equal_approx(Basis(Vector3.RIGHT, 1.0)) or scene._phare.emission_energy_multiplier <= 0 or scene._stop.emission_energy_multiplier <= 0:
            quit(1)
            return
        for plaque in ["plaque_avant", "plaque_arriere"]:
            if scene.piece(plaque).get_surface_override_material(0).albedo_texture == null:
                quit(1)
                return
        for i in 5:
            await RenderingServer.frame_post_draw
        var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        var appels := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
        print(nom, " triangles=", triangles, " appels=", appels)
        if nom == "car_loin" and (triangles > 1000 or appels > 16):
            quit(1)
            return
        var image := root.get_texture().get_image()
        if triangles <= 0 or appels <= 0 or (precedent > 0 and triangles >= precedent) or image.save_jpg("res://" + nom + ".jpg", 0.95) != OK:
            quit(1)
            return
        precedent = triangles
        var caisse := scene.piece("caisse") as MeshInstance3D
        for zone in scene.FORMES:
            scene.appliquer_degats(zone, .9)
            var indice := caisse.find_blend_shape_by_name(scene.FORMES[zone])
            if indice < 0 or not is_equal_approx(caisse.get_blend_shape_value(indice), .9):
                quit(1)
                return
            for vitre in scene.VITRES[zone]:
                if scene.piece(vitre).material_override == null:
                    quit(1)
                    return
        scene.regler_feux(true, true)
        if scene._phare.emission_energy_multiplier != 0 or scene._stop.emission_energy_multiplier != 0:
            quit(1)
            return
        scene.queue_free()
    print("CAR_OK")
    quit()
