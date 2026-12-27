extends SceneTree
## Range les fichiers de fabrique/fabriquer.py en une scène par espèce : squelette, trois finesses, gestes.
## godot --headless --path prototypes/ville_3d --script res://animaux/assembler.gd -- /tmp/animaux [chien ...]
const SHADER = preload("res://animaux/animal.gdshader")
const SORTIE := "res://animaux/modeles/%s.scn"

func _init() -> void:
    DirAccess.make_dir_recursive_absolute("res://animaux/modeles")
    var voulus := OS.get_cmdline_user_args()
    var dossier := voulus[0]
    voulus.remove_at(0)
    for fichier in DirAccess.get_files_at(dossier):
        if fichier.get_extension()=="json" and (voulus.is_empty() or fichier.get_basename() in voulus):
            ranger(dossier.path_join(fichier.get_basename()))
    quit()

func ranger(chemin: String) -> void:
    var fiche: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chemin+".json"))
    var octets := FileAccess.get_file_as_bytes(chemin+".bin")
    var racine := Node3D.new()
    racine.name = fiche.nom
    var os := Skeleton3D.new()
    os.name = "squelette"
    racine.add_child(os)
    var peau := Skin.new()
    for i in fiche.os.size():
        os.add_bone(fiche.os[i])
        var ici := vecteur(fiche.points[i])
        var parent := int(fiche.parents[i])
        if parent>=0:
            os.set_bone_parent(i,parent)
        os.set_bone_rest(i,Transform3D(Basis.IDENTITY,ici-(vecteur(fiche.points[parent]) if parent>=0 else Vector3.ZERO)))
        peau.add_named_bind(fiche.os[i],Transform3D(Basis.IDENTITY,-ici))
    os.reset_bone_poses()
    var total := []
    for n in fiche.mailles.size():
        var maille := MeshInstance3D.new()
        maille.name = "finesse%d" % n
        maille.mesh = surface(fiche.mailles[n],octets)
        maille.skin = peau
        os.add_child(maille)
        maille.skeleton = NodePath("..")
        total.append(maille.mesh.surface_get_array_index_len(0)/3)
    var lecteur := AnimationPlayer.new()
    lecteur.name = "gestes"
    racine.add_child(lecteur)
    var gestes := AnimationLibrary.new()
    for nom: String in fiche.gestes:
        gestes.add_animation(nom,geste(fiche,fiche.gestes[nom]))
    lecteur.add_animation_library("",gestes)
    for noeud in racine.find_children("*","",true,false):
        noeud.owner = racine
    var scene := PackedScene.new()
    scene.pack(racine)
    var erreur := ResourceSaver.save(scene,SORTIE % fiche.nom,ResourceSaver.FLAG_COMPRESS)
    print("%s : %d os, triangles %s, gestes %s, %s" % [fiche.nom,fiche.os.size(),total,fiche.gestes.keys(),error_string(erreur)])
    racine.free()

func vecteur(a: Array) -> Vector3:
    return Vector3(a[0],a[1],a[2])

func surface(m: Dictionary, octets: PackedByteArray) -> ArrayMesh:
    var lire := func(cle: String) -> PackedByteArray: return octets.slice(int(m[cle][0]),int(m[cle][0])+int(m[cle][1]))
    var t := []
    t.resize(Mesh.ARRAY_MAX)
    t[Mesh.ARRAY_VERTEX] = lire.call("v").to_vector3_array()
    t[Mesh.ARRAY_NORMAL] = lire.call("n").to_vector3_array()
    t[Mesh.ARRAY_TANGENT] = lire.call("s").to_float32_array()
    t[Mesh.ARRAY_COLOR] = lire.call("c").to_color_array()
    t[Mesh.ARRAY_TEX_UV] = lire.call("uv").to_vector2_array()
    t[Mesh.ARRAY_TEX_UV2] = lire.call("uv2").to_vector2_array()
    t[Mesh.ARRAY_CUSTOM0] = lire.call("r").to_float32_array()
    t[Mesh.ARRAY_BONES] = lire.call("b").to_int32_array()
    t[Mesh.ARRAY_WEIGHTS] = lire.call("w").to_float32_array()
    t[Mesh.ARRAY_INDEX] = lire.call("t").to_int32_array()
    var maille := ArrayMesh.new()
    maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,t,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    return maille

func geste(fiche: Dictionary, g: Dictionary) -> Animation:
    var a := Animation.new()
    a.length = g.duree
    a.loop_mode = Animation.LOOP_LINEAR if g.boucle else Animation.LOOP_NONE
    a.set_meta("vitesse",g.vitesse)
    for nom: String in g.images:
        var images: Array = g.images[nom]
        if images.all(func(e): return vecteur(e)==Vector3.ZERO):
            images = [images[0]]
        var piste := a.add_track(Animation.TYPE_ROTATION_3D)
        a.track_set_path(piste,NodePath("squelette:"+nom))
        for i in images.size():
            a.rotation_track_insert_key(piste,g.duree*i/images.size(),Quaternion.from_euler(vecteur(images[i])))
    var bassin: Vector3 = vecteur(fiche.points[0])
    var piste := a.add_track(Animation.TYPE_POSITION_3D)
    a.track_set_path(piste,NodePath("squelette:"+str(fiche.os[0])))
    for i in g.racine.size():
        a.position_track_insert_key(piste,g.duree*i/g.racine.size(),bassin+vecteur(g.racine[i]))
    return a
