extends SceneTree

func _initialize():
    lancer.call_deferred()

func lancer():
    var camera = Camera3D.new()
    root.add_child(camera)
    camera.fov = 28
    var env = Environment.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color.WHITE
    env.ambient_light_energy = 0.65
    camera.environment = env
    var soleil = DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-35, 35, 0)
    for nom in ["passant_armand", "moto_taxi"]:
        var humain = nom == "passant_armand"
        var dossier = "personnages" if humain else "vehicules"
        var cible = Vector3(0,1.70,0) if humain else Vector3(0,0.6,0)
        camera.position = cible + (Vector3(0.22,0.04,-1.03) if humain else Vector3(3.2,1.2,2.9))
        camera.look_at(cible)
        for version in ["avant","proche","loin"]:
            var fichier = "essai/glb/"+nom+"_"+version+".glb"
            if version == "avant":
                fichier = "../../prototypes/ville_3d/modeles/"+dossier+"/"+nom+".glb"
            var doc = GLTFDocument.new()
            var state = GLTFState.new()
            if doc.append_from_file(ProjectSettings.globalize_path("res://"+fichier).simplify_path(),state) != OK:
                quit(1)
                return
            var modele = doc.generate_scene(state)
            root.add_child(modele)
            var surfaces = 0
            var triangles = 0
            for instance in modele.find_children("*","MeshInstance3D",true,false):
                surfaces += instance.mesh.get_surface_count()
                for i in instance.mesh.get_surface_count():
                    triangles += instance.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
            print(nom," ",version," ",surfaces," ",triangles)
            for frame in 5:
                await RenderingServer.frame_post_draw
            if root.get_texture().get_image().save_png("res://"+nom+"_"+version+".png") != OK:
                quit(2)
                return
            modele.free()
    quit()


