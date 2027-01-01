extends SceneTree
## Range les pièces portées par-dessus les tenues (tools/modeles/accessoires.py) :
## un maillage par modèle et par pièce, avec ses attaches au squelette.
## godot --headless --path . --script res://apparence/assembler_accessoires.gd -- dossier id…
const SORTIE := "res://apparence/accessoires/%s_%s.res"

func _init() -> void:
    var demande := OS.get_cmdline_user_args()
    DirAccess.make_dir_recursive_absolute("res://apparence/accessoires")
    var echecs := 0
    for id in demande.slice(1):
        var document := GLTFDocument.new()
        var etat := GLTFState.new()
        if document.append_from_file("%s/%s.glb" % [demande[0],id],etat)!=OK:
            push_error("pièces illisibles : "+id)
            echecs += 1
            continue
        var scene := document.generate_scene(etat)
        for piece: Node in scene.find_children("piece_*","",true,false):
            var maille: ArrayMesh = piece.mesh.get_mesh() if piece is ImporterMeshInstance3D else piece.mesh
            maille = maille.duplicate()
            for i in maille.get_surface_count():
                # Seul le nom reste : la matière est posée par accessoires.gd.
                maille.surface_set_name(i,maille.surface_get_material(i).resource_name.trim_prefix(id+"_"))
                maille.surface_set_material(i,null)
            maille.set_meta("attaches",piece.skin)
            ResourceSaver.save(maille,SORTIE % [id,String(piece.name).trim_prefix("piece_")],ResourceSaver.FLAG_COMPRESS)
        scene.free()
    quit(1 if echecs>0 else 0)
