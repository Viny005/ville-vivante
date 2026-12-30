extends SceneTree


func _initialize() -> void:
    call_deferred("tester")


func pixels() -> PackedByteArray:
    for i in 3:
        await RenderingServer.frame_post_draw
    return root.get_texture().get_image().get_data()


func verifier_vue(scene, camera: Camera3D, nom: String, avant: bool) -> bool:
    var face := "avant" if avant else "arriere"
    camera.position = Vector3(3, 2.4, 9 if avant else -9)
    camera.look_at(Vector3.UP * 1.15)
    var reference := await pixels()
    if not avant and root.get_texture().get_image().save_jpg("res://" + nom + "_arriere.jpg", .95) != OK:
        return false
    scene.regler_feux(avant, not avant)
    if await pixels() == reference:
        push_error(nom + " feux invisibles " + face)
        return false
    scene.regler_feux(true, true)
    var mat: StandardMaterial3D = scene.piece("plaque_" + face).get_surface_override_material(0)
    var inscription := mat.albedo_texture
    mat.albedo_texture = scene._texture_plaque("")
    if await pixels() == reference:
        push_error(nom + " inscription invisible " + face)
        return false
    mat.albedo_texture = inscription
    if avant:
        scene.conducteur.hide()
        if await pixels() == reference:
            push_error(nom + " conducteur invisible")
            return false
        scene.conducteur.show()
    return await pixels() == reference


func verifier_chocs(scene, camera: Camera3D, nom: String) -> bool:
    var vues := {&"front": Vector3.BACK, &"rear": Vector3.FORWARD,
                 &"left": Vector3.LEFT, &"right": Vector3.RIGHT}
    for zone: StringName in vues:
        camera.position = vues[zone] * 10.0 + Vector3.UP * 2.4
        camera.look_at(Vector3.UP * 1.15)
        var intact := await pixels()
        # Isoler la tôle en restant sous le seuil de bris de vitre.
        scene.appliquer_degats(zone, scene.seuil_vitre * .8)
        if await pixels() == intact:
            push_error("%s déformation invisible %s" % [nom, zone])
            return false
        scene.appliquer_degats(zone, .9)
        var brise := await pixels()
        if zone == &"front" and root.get_texture().get_image().save_jpg("res://" + nom + "_choc.jpg", .95) != OK:
            return false
        for piece in scene.VITRES[zone]:
            var vitre := scene.piece(piece) as MeshInstance3D
            var materiau := vitre.material_override
            vitre.material_override = null
            if await pixels() == brise:
                push_error("%s bris invisible %s" % [nom, piece])
                return false
            vitre.material_override = materiau
        scene.appliquer_degats(zone, 0)
        if await pixels() != intact:
            push_error("%s réparation incomplète %s" % [nom, zone])
            return false
        print(nom, " choc vérifié ", zone)
    return true


func verifier_gabarit(scene, nom: String) -> bool:
    const Minibus = preload("res://vehicules_loin/minibus.gd")
    var limite := Minibus.GABARIT.grow(0.001)
    var fixe := AABB()
    var roues := 0
    for piece: MeshInstance3D in scene.racine.find_children("*", "MeshInstance3D", true, false):
        if piece.name == &"conducteur_loin":
            continue
        var repere: Transform3D = scene.global_transform.affine_inverse() * piece.global_transform
        if not String(piece.name).begins_with("roue_"):
            fixe = fixe.merge(repere * piece.get_aabb())
            continue
        roues += 1
        # La distance au moyeu borne toute rotation, même entre deux images.
        var rayon := 0.0
        var pneu := 0.0
        for sommet: Vector3 in piece.mesh.get_faces():
            rayon = maxf(rayon, (repere.basis * sommet).length())
            pneu = maxf(pneu, Vector2(sommet.y, sommet.z).length())
        var demi := Vector3(rayon, pneu, rayon)
        var balayage := AABB(repere.origin - demi, 2.0 * demi)
        print(nom, " ", piece.name, " rayon=", rayon, " sol=", balayage.position.y)
        if not limite.encloses(balayage) or absf(balayage.position.y) > 0.001:
            push_error(nom + " roue hors gabarit ou sans contact au sol")
            return false
    print(nom, " caisse avec accessoires ", fixe)
    if roues != 4 or not limite.encloses(fixe) or absf(fixe.size.z - 5.58) > 0.002:
        push_error(nom + " gabarit ou nombre de roues incorrect")
        return false
    return true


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
        if not scene.installer(nom, Color("#09877b"), "LT 204 VV"):
            quit(1)
            return
        if not verifier_gabarit(scene, nom):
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
        var cadrage := camera.transform
        scene.conducteur.process_mode = Node.PROCESS_MODE_DISABLED
        for avant in [true, false]:
            if not await verifier_vue(scene, camera, nom, avant):
                push_error(nom + " contrôle visuel incomplet")
                quit(1)
                return
        if not await verifier_chocs(scene, camera, nom):
            quit(1)
            return
        camera.transform = cadrage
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
    await process_frame
    var bus := preload("res://vehicules_loin/minibus.gd").new()
    root.add_child(bus)
    if not bus.installer(Color("#09877b"), "LT 204 VV", "barthelemy_taximan"):
        quit(1)
        return
    bus.actif.seuil_vitre = .4
    bus.actif.appliquer_degats(&"left", .45)
    bus.actif.regler_feux(true, true)
    var plaque = bus.actif.piece("plaque_avant").get_surface_override_material(0).albedo_texture.get_image().get_data()
    bus.position = Vector3(3, 0, -4)
    for distant in [true, false]:
        var ancien := bus.actif
        ancien.rouler(.71, .21 if distant else -.13)
        var distances := [6.0, 12.5, 13.0, 13.01] if distant else [25.0, 13.0, 12.5, 12.0]
        for distance in distances:
            camera.global_position = bus.global_position + Vector3.BACK * distance
            camera.look_at(bus.global_position + Vector3.UP * 1.15)
            await RenderingServer.frame_post_draw
            var attendu: bool = distant if distance == distances.back() else not distant
            if (bus.actif == bus.loin) != attendu:
                push_error("Niveau de détail incorrect à %s m" % distance)
                quit(1)
                return
        # Reprendre le cadrage de mesure sans franchir le seuil de retour.
        camera.position = bus.position + Vector3(6, 3.2, 6) * (2.0 if distant else 1.0)
        camera.look_at(bus.position + Vector3.UP * 1.15)
        var courant := bus.actif
        if ancien.is_visible_in_tree() or ancien.can_process() or not courant.conducteur.is_visible_in_tree():
            quit(1)
            return
        if not courant.piece("roue_avant_g").basis.is_equal_approx(ancien.piece("roue_avant_g").basis):
            quit(1)
            return
        if courant.piece("plaque_avant").get_surface_override_material(0).albedo_texture.get_image().get_data() != plaque:
            quit(1)
            return
        if courant.piece("porte_avant_d_vitre").material_override == null or courant.niveaux != ancien.niveaux:
            quit(1)
            return
        if courant._stop.emission_energy_multiplier != ancien._stop.emission_energy_multiplier or courant._phare.emission_energy_multiplier != ancien._phare.emission_energy_multiplier:
            quit(1)
            return
        for i in 5:
            await RenderingServer.frame_post_draw
        var total := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
        print("Transition loin=", distant, " triangles=", total)
        if total <= 0 or (distant and total > 1000) or (not distant and total < 50000):
            quit(1)
            return
        courant.appliquer_degats(&"front", .9)
        courant.freiner(false)
    if not await verifier_trajet(bus, camera):
        push_error("État du minibus incohérent en mouvement")
        quit(1)
        return
    print("CAR_OK")
    quit()


func verifier_trajet(bus: Node3D, camera: Camera3D) -> bool:
    camera.position = Vector3(3, 0, 5)
    bus.rotation.y = PI
    bus.actif.regler_feux(true, true)
    bus.actif.appliquer_degats(&"front", 0.0)
    bus.actif.rouler(-bus.actif._angle * .355)
    # Caméra fixe, marche avant puis recul. Choc avant la bascule,
    # réparation sur l'autre modèle, sans réémettre la commande des feux.
    for i in range(41):
        var pas := 0.0 if i == 0 else .5 if i <= 20 else -.5
        var braquage := .12 if i <= 20 else -.16
        bus.translate_object_local(Vector3.BACK * pas)
        bus.actif.rouler(pas, braquage)
        if i in [6, 24]:
            for zone in [&"front", &"rear"]:
                bus.actif.appliquer_degats(zone, .9 if i == 6 else 0.0)
        camera.look_at(bus.global_position + Vector3.UP)
        await RenderingServer.frame_post_draw
        var courant: Node3D = bus.actif
        if (courant == bus.loin) != (i >= 9 and i < 34):
            return false
        var casse := i >= 6 and i < 24
        if courant._phare.emission_energy_multiplier != (0.0 if casse else 5.0):
            return false
        if not is_equal_approx(courant._stop.emission_energy_multiplier, 0.0 if casse else 2.2):
            return false
        var angle := mini(i, 40 - i) * .5 / .355
        for nom: String in courant.ROUES:
            var direction := braquage if nom.begins_with("roue_avant") else 0.0
            var attendu := Basis(Vector3.UP, direction) * Basis(Vector3.RIGHT, angle)
            if not courant.piece(nom).basis.is_equal_approx(attendu):
                return false
    print("Trajet minibus OK, 41 positions")
    return true
