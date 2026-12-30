extends SceneTree


func charger(path: String) -> Node3D:
    var doc := GLTFDocument.new()
    var etat := GLTFState.new()
    if doc.append_from_file(path + ".glb", etat) != OK:
        return null
    return doc.generate_scene(etat) as Node3D


func mesurer(scene: Node3D) -> AABB:
    var boite := AABB()
    var premier := true
    root.add_child(scene)
    for piece in scene.find_children("*", "MeshInstance3D", true, false):
        var mesh: Mesh = piece.mesh
        for i in mesh.get_surface_count():
            var points: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
            for point in points:
                var p: Vector3 = piece.global_transform * point
                if premier:
                    boite.position = p
                    premier = false
                boite = boite.expand(p)
    scene.free()
    return boite


func _initialize() -> void:
    call_deferred("tester")


func tester() -> void:
    var ok := true
    for nom in ["taxi", "berline", "citadine", "monospace", "moto_taxi_125", "moto_route_125", "car"]:
        var moto: bool = nom.begins_with("moto")
        var dossier := "res://modeles/motos/" if moto else "res://modeles/vehicules/"
        var pres := mesurer(charger("res://car" if nom == "car" else dossier + nom))
        var loin: AABB
        if nom == "car":
            loin = mesurer(charger("res://car_loin"))
        else:
            var support := Node3D.new()
            var figure := MeshInstance3D.new()
            figure.mesh = load((dossier if moto else "res://vehicules_loin/figures/") + nom + ".res")
            support.add_child(figure)
            loin = mesurer(support)
        var ecart := (pres.position - loin.position).abs().max((pres.end - loin.end).abs())
        print("MESURE ", nom, " ", pres.size, " ", loin.size, " ", ecart)
        # Tolérances du banc en mètres, par face de la boîte englobante.
        var limite_x := 0.003
        if nom == "car":
            limite_x = 0.128
        elif nom == "moto_route_125":
            limite_x = 0.018
        if ecart.x > limite_x or ecart.y > 0.003 or ecart.z > 0.003:
            push_error("Écart de silhouette excessif pour " + nom)
            ok = false
        if pres.size[pres.size.min_axis_index()] <= 0 or loin.size[loin.size.min_axis_index()] <= 0:
            ok = false
    quit(0 if ok else 1)

