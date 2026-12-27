extends "res://vehicules_loin/assembler.gd"
## Version éloignée de chaque moto, faite par l'assembleur commun, rangée à côté de son modèle.
## godot --headless --path prototypes/ville_3d --script <ce fichier>
## L'assembleur ne connaît que le genre « moto_taxi » : la moto prend ce nom pendant l'opération,
## puis le fichier du jeu est remis tel qu'il était.
const MOTOS := ["moto_taxi_125","moto_route_125"]
const PANNEAUX := 4

## De loin, l'assembleur ne garde pas les images : chaque panneau de la toile reçoit sa couleur moyenne.
func _toile_en_aplats(source: PackedScene) -> PackedScene:
    var racine := source.instantiate()
    var toile := racine.find_child("parasol_toile",true,false) as MeshInstance3D
    if toile==null:
        racine.free()
        return source
    var tableaux := toile.mesh.surface_get_arrays(0)
    var origine := toile.mesh.surface_get_material(0) as StandardMaterial3D
    var image := origine.albedo_texture.get_image()
    image.decompress()
    image.clear_mipmaps()
    image.resize(PANNEAUX,1,Image.INTERPOLATE_TRILINEAR)
    var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    for n in PANNEAUX:
        var choisis := PackedInt32Array()
        for t in range(0,indices.size(),3):
            var u := 0.0
            for k in 3:
                u += tableaux[Mesh.ARRAY_TEX_UV][indices[t+k]].x/3.0
            if clampi(int(u*PANNEAUX),0,PANNEAUX-1)==n:
                choisis.append_array(indices.slice(t,t+3))
        var part: Array = tableaux.duplicate()
        part[Mesh.ARRAY_INDEX] = choisis
        var matiere := StandardMaterial3D.new()
        matiere.resource_name = "bache"
        matiere.albedo_color = image.get_pixel(n,0)
        matiere.roughness = origine.roughness
        var maille := ArrayMesh.new()
        maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part)
        maille.surface_set_material(0,matiere)
        var panneau := MeshInstance3D.new()
        panneau.name = "parasol_panneau_%d" % n
        panneau.mesh = maille
        panneau.transform = toile.transform
        toile.get_parent().add_child(panneau)
        panneau.owner = racine
    toile.free()
    var scene := PackedScene.new()
    scene.pack(racine)
    racine.free()
    return scene

func tout() -> void:
    var sortie: String = Figure.CHEMIN % "moto_taxi"
    var origine := FileAccess.get_file_as_bytes(sortie)
    if origine.is_empty():
        push_error("version éloignée d'origine introuvable")
        quit(1)
        return
    for nom: String in MOTOS:
        var scene := _toile_en_aplats(load("res://modeles/motos/%s.glb" % nom))
        scene.take_over_path(Realiste.DOSSIER % "moto_taxi")
        print(nom)
        reunir("moto_taxi")
        DirAccess.copy_absolute(ProjectSettings.globalize_path(sortie),ProjectSettings.globalize_path("res://modeles/motos/%s.res" % nom))
    var fichier := FileAccess.open(sortie,FileAccess.WRITE)
    fichier.store_buffer(origine)
    fichier.close()
    quit()
