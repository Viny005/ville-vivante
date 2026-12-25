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

func color_of(mesh: Mesh, override_material: Material = null) -> Array:
    var mat = override_material if override_material != null else mesh.surface_get_material(0)
    var color: Color = mat.albedo_color if mat is StandardMaterial3D else Color.WHITE
    return [color.r,color.g,color.b]

func add_mesh(mesh: Mesh, t: Transform3D, material: Material = null) -> void:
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
        for index in arrays[Mesh.ARRAY_INDEX]:
            inds.append(index)
        objects.append({"kind":"mesh","transform":transform(t),"color":color_of(mesh,material),"vertices":verts,"indices":inds})
        return
    else:
        return
    objects.append({"kind":"sphere" if mesh is SphereMesh else "box","transform":transform(t),"color":color_of(mesh,material)})

func gather(node: Node) -> void:
    if node.get_script() != null and node.get_script().resource_path == "res://city.gd":
        for batch in node._batches.values():
            var tint: Color = batch.color
            for t in batch.transforms:
                objects.append({"kind":"sphere" if batch.kind=="round" else "box",
                    "transform":transform(node.global_transform*t),"color":[tint.r,tint.g,tint.b],"surface":batch.surface})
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
    for i in range(12):
        await physics_frame
    world.heading = .10
    world.update_camera(0)
    gather(world)
    var camera: Camera3D = world.camera
    var path := OS.get_cmdline_user_args()[-1]
    var f := FileAccess.open(path,FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    f.store_string(JSON.stringify({"objects":objects,"camera":transform(camera.global_transform),"fov":camera.fov}))
    print("Géométrie exportée : ",objects.size()," objets")
    quit()
