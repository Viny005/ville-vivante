extends SceneTree
## Range les boucles calculées par tools/modeles/coiffure.py dans modeles/coiffures.
## godot --headless --path prototypes/ville_3d --script res://apparence/assembler_coiffures.gd -- dossier_brut
func _init() -> void:
    var dossier := OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute("res://modeles/coiffures")
    for fichier in DirAccess.get_files_at(dossier):
        if fichier.get_extension()!="cartes":
            continue
        var donnees := FileAccess.get_file_as_bytes(dossier.path_join(fichier)).to_float32_array()
        var carte := QuadMesh.new()
        carte.size = Vector2.ONE
        carte.center_offset = Vector3(0,.5,0)
        var touffes := MultiMesh.new()
        touffes.transform_format = MultiMesh.TRANSFORM_3D
        touffes.use_custom_data = true
        touffes.mesh = carte
        touffes.instance_count = donnees.size()/16
        touffes.buffer = donnees
        var erreur := ResourceSaver.save(touffes,"res://modeles/coiffures/%s.res" % fichier.get_basename(),ResourceSaver.FLAG_COMPRESS)
        print(fichier.get_basename()," ",touffes.instance_count," ",error_string(erreur))
    quit()
