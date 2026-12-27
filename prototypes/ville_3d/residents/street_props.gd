extends RefCounted
## Accessoires simples tenus ou posés par les habitants. Formes originales.
const CLOTHS := [Color("#2f5d8a"), Color("#8a3b2f"), Color("#2f6b4a"), Color("#3a3f45"), Color("#a07a2c")]
const GOODS := [Color("#8f2d1c"), Color("#a8641f"), Color("#4f6b2c"), Color("#7c2a20")]
const CANOPY := .98

static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var paint := StandardMaterial3D.new()
    paint.albedo_color = tint
    paint.roughness = .8
    paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    node.mesh = mesh
    node.material_override = paint
    node.position = at
    parent.add_child(node)
    return node

static func _box(size: Vector3) -> BoxMesh:
    var mesh := BoxMesh.new()
    mesh.size = size
    return mesh

## Origine à la main ; la toile est à CANOPY mètres le long du manche.
static func umbrella(id: int) -> Node3D:
    var root := Node3D.new()
    var shaft := CylinderMesh.new()
    shaft.top_radius = .008
    shaft.bottom_radius = .008
    shaft.height = 1.0
    _mesh(root, shaft, Vector3(0, .54, 0), Color("#3b3b3b"))
    root.get_child(0).name = "Manche"
    var cloth := CylinderMesh.new()
    cloth.top_radius = .02
    cloth.bottom_radius = .56
    cloth.height = .24
    cloth.radial_segments = 8
    cloth.rings = 1
    cloth.cap_bottom = false
    _mesh(root, cloth, Vector3(0, CANOPY, 0), CLOTHS[id%CLOTHS.size()])
    return root

## Le manche dépasse à peine sous la main, à reach mètres sous la toile. La main
## n'est pas à la même hauteur d'un modèle à l'autre.
static func fit_shaft(root: Node3D, reach: float) -> void:
    var bottom := CANOPY-reach-.08
    var shaft: Node3D = root.get_node("Manche")
    shaft.position.y = (bottom+CANOPY+.10)*.5
    shaft.scale.y = CANOPY+.10-bottom

## Bâche souple : bombée sur la marchandise, tombante et froissée au bord.
static func _tarp(id: int) -> ArrayMesh:
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    builder.set_smooth_group(0)
    for i in 13:
        for j in 25:
            var u := i/6.0-1.0
            var v := j/12.0-1.0
            var edge := maxf(absf(u), absf(v))
            var height := .225-.05*edge*edge-.30*smoothstep(.80, 1.0, edge)
            height += .012*sin(v*17.0+id)*cos(u*7.0)+.03*edge*sin((u+v)*9.0+id)
            builder.set_uv(Vector2(u, v))
            builder.add_vertex(Vector3(u*.31, height, v*.64))
    for i in 12:
        for j in 24:
            var a := i*25+j
            for index in [a, a+25, a+1, a+1, a+25, a+26]:
                builder.add_index(index)
    builder.generate_normals()
    return builder.commit()

## Réunit des pièces colorées en un seul maillage : un appel d'affichage au lieu de quinze.
static func _fuse(root: Node3D) -> MeshInstance3D:
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    for piece: MeshInstance3D in root.get_children():
        var arrays: Array = piece.mesh.surface_get_arrays(0)
        var tints := PackedColorArray()
        tints.resize(arrays[Mesh.ARRAY_VERTEX].size())
        tints.fill((piece.material_override as StandardMaterial3D).albedo_color)
        arrays[Mesh.ARRAY_COLOR] = tints
        var tinted := ArrayMesh.new()
        tinted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        builder.append_from(tinted, 0, piece.transform)
    root.free()
    var whole := MeshInstance3D.new()
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.roughness = .7
    whole.mesh = builder.commit()
    whole.material_override = paint
    return whole

## Fût retourné qui sert d'établi, avec un moteur de moto et deux clés.
static func workbench() -> Node3D:
    var root := Node3D.new()
    var drum := CylinderMesh.new()
    drum.top_radius = .27
    drum.bottom_radius = .27
    drum.height = .80
    drum.radial_segments = 24
    _mesh(root, drum, Vector3(0, .40, 0), Color("#3f5a63"))
    for y in [.02, .28, .53, .79]:
        var ring := TorusMesh.new()
        ring.inner_radius = .262
        ring.outer_radius = .282
        ring.rings = 24
        ring.ring_segments = 6
        _mesh(root, ring, Vector3(0, y, 0), Color("#5b3f30"))
    var metal := Color("#6d7072")
    var crankcase := CylinderMesh.new()
    crankcase.top_radius = .085
    crankcase.bottom_radius = .085
    crankcase.height = .16
    _mesh(root, crankcase, Vector3(0, .89, .04), metal).rotation.z = PI*.5
    _mesh(root, _box(Vector3(.15, .11, .20)), Vector3(0, .865, -.03), metal)
    for i in 6:
        _mesh(root, _box(Vector3(.125-.006*i, .007, .115)), Vector3(0, .955+i*.016, .05), Color("#4a4c4e"))
    for i in 2:
        _mesh(root, _box(Vector3(.018, .008, .17)), Vector3(.17-.33*i, .805, .06), Color("#8d9194")).rotation.y = .5-i
    return _fuse(root)

## Table basse et marchandise ; la bâche les couvre sous la pluie.
static func stall(id: int) -> Node3D:
    var root := Node3D.new()
    _mesh(root, _box(Vector3(.46, .04, 1.1)), Vector3(0, .62, 0), Color("#5c4630"))
    for x in [-.19, .19]:
        for z in [-.5, .5]:
            _mesh(root, _box(Vector3(.04, .62, .04)), Vector3(x, .31, z), Color("#46351f"))
    # Vendus au tas : quatre petites pyramides de fruits.
    var fruit := SphereMesh.new()
    fruit.radius = .034
    fruit.height = .062
    fruit.radial_segments = 10
    fruit.rings = 5
    for i in 4:
        var heap := MultiMesh.new()
        heap.transform_format = MultiMesh.TRANSFORM_3D
        heap.mesh = fruit
        heap.instance_count = 14
        var n := 0
        for layer in 3:
            var side := 3-layer
            for a in side:
                for b in side:
                    var jitter := .006*sin(float(id+n*7+i*3))
                    heap.set_instance_transform(n, Transform3D(Basis(), Vector3((a-(side-1)*.5)*.066+jitter, layer*.048, (b-(side-1)*.5)*.066-jitter)))
                    n += 1
        var node := MultiMeshInstance3D.new()
        node.multimesh = heap
        var paint := StandardMaterial3D.new()
        paint.albedo_color = GOODS[(id+i)%GOODS.size()]
        paint.roughness = .55
        node.material_override = paint
        node.position = Vector3(0, .67, -.39+i*.26)
        root.add_child(node)
    var cover := _mesh(root, _tarp(id), Vector3(0, .60, 0), CLOTHS[(id+1)%CLOTHS.size()])
    cover.name = "Bache"
    cover.visible = false
    return root
