extends SceneTree
# Dump meshes, transforms and materials from the real running prototype for an
# offline illustration. No synthetic gameplay or UI screenshot.
var objects := []
var world

func _initialize() -> void:
    call_deferred("collect")

func vector(v: Vector3) -> Array:
    return [v.x,v.y,v.z]

func transform(t: Transform3D) -> Array:
    return [vector(t.basis.x),vector(t.basis.y),vector(t.basis.z),vector(t.origin)]

func material_data(mat: Material) -> Dictionary:
    if mat is StandardMaterial3D:
        return {"color":[mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b],
            "alpha":mat.albedo_color.a if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED else 1.0,
            "roughness":mat.roughness,"metallic":mat.metallic}
    return {"color":[1.0,1.0,1.0]}

func add_mesh(mesh: Mesh, t: Transform3D, material: Material = null) -> void:
    if mesh==null or mesh.get_surface_count()==0:
        return
    var props := material_data(material if material!=null else mesh.surface_get_material(0))
    if mesh is BoxMesh:
        t.basis = t.basis.scaled_local(mesh.size)
    elif mesh is SphereMesh:
        t.basis = t.basis.scaled_local(Vector3(mesh.radius*2,mesh.height,mesh.radius*2))
    elif mesh is ArrayMesh or mesh is CylinderMesh:
        var arrays := mesh.surface_get_arrays(0)
        var verts: Array = []
        for v in arrays[Mesh.ARRAY_VERTEX]:
            verts.append(vector(v))
        var inds: Array = []
        if arrays[Mesh.ARRAY_INDEX]!=null:
            for index in arrays[Mesh.ARRAY_INDEX]:
                inds.append(index)
        if inds.is_empty():
            inds = range(verts.size())
        props.merge({"kind":"mesh","transform":transform(t),"vertices":verts,"indices":inds})
        objects.append(props)
        return
    else:
        return
    props.merge({"kind":"sphere" if mesh is SphereMesh else "box","transform":transform(t)})
    objects.append(props)

func gather(node: Node) -> void:
    if node is SubViewport:
        return   # objets 3D de l'interface (téléphone), pas du décor
    if node.get_script() != null and node.get_script().resource_path == "res://city.gd":
        for batch in node._batches.values():
            var props := material_data(node._material(batch.color,batch.surface))
            for t in batch.transforms:
                var entry := props.duplicate()
                entry.merge({"kind":"sphere" if batch.kind=="round" else "box",
                    "transform":transform(node.global_transform*t),"surface":batch.surface})
                objects.append(entry)
    if node.get_script()!=null and node.get_script().resource_path=="res://rain_visual.gd" and node.visible:
        for i in node.current_count:
            add_mesh(node.multimesh.mesh,node.global_transform*node.last_transforms[i])
    if node is MeshInstance3D and node.visible:
        add_mesh(node.mesh,node.global_transform,node.material_override)
    elif node is Label3D and node.visible:
        objects.append({"kind":"label","text":node.text,"scale":node.pixel_size*node.font_size,
            "transform":transform(node.global_transform),"color":[node.modulate.r,node.modulate.g,node.modulate.b]})
    for child in node.get_children():
        gather(child)

func collect() -> void:
    if not "--export-geometry" in OS.get_cmdline_user_args():
        push_error("Use -- --verify --export-geometry path.json")
        quit(1)
        return
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    # Cet export illustre la géométrie procédurale ; les modèles GLB, articulés
    # et très denses, se rendent directement depuis leurs fichiers.
    world.configuration.data.visuals.people = false
    world.configuration.data.visuals.vehicles = false
    world.apply_visuals()
    for i in range(12):
        await physics_frame
    var override_weather := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--preview-weather="):
            override_weather = arg.trim_prefix("--preview-weather=")
        elif arg.begins_with("--preview-minute="):
            var minute_text := arg.trim_prefix("--preview-minute=")
            if minute_text.is_valid_int() and int(minute_text)>=702:
                world.time_elapsed = (int(minute_text)-702)*2.5
    if override_weather in ["clear","rain","storm"]:
        world.configuration.data.weather.mode = override_weather
        world.configuration.data.weather.intensity = 1.0
    world.lighting_minute = -1
    world.update_daylight()
    world.update_rain(.1)
    world.heading = .10
    world.update_camera(0)
    gather(world)
    var camera: Camera3D = world.camera
    var path := OS.get_cmdline_user_args()[-1]
    var f := FileAccess.open(path,FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    var lights: Array = []
    for light in world.city.street_lights:
        if light.visible:
            lights.append({"position":vector(light.global_position),"energy":light.light_energy,
                "color":[light.light_color.r,light.light_color.g,light.light_color.b],"range":light.omni_range})
    f.store_string(JSON.stringify({"objects":objects,"camera":transform(camera.global_transform),"fov":camera.fov,
        "minute":world.game_minute(),"weather":world.weather_state,"sun_energy":world.sun.light_energy,
        "ambient_energy":world.scene_environment.ambient_light_energy,"lights":lights,"preview_weather":override_weather}))
    print("Géométrie exportée : ",objects.size()," objets")
    quit()
