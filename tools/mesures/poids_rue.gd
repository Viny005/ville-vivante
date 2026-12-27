extends SceneTree
## Poids de chaque groupe de la rue d'Akwa : il est masqué seul, le reste ne bouge pas. Ne modifie pas le jeu.
## xvfb-run -a godot --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 --path prototypes/ville_3d --script $PWD/tools/mesures/poids_rue.gd -- <jour|nuit>
var world: Node3D
var cam := Camera3D.new()
var groupes := {}

func _initialize() -> void:
    call_deferred("run")

func info(genre: int, quoi: int) -> int:
    return RenderingServer.viewport_get_render_info(root.get_viewport_rid(),genre,quoi)

## [triangles de l'image, triangles des ombres, appels, ombres comprises]
func dessiner() -> Array:
    RenderingServer.render_loop_enabled = true
    for i in 3:
        await process_frame
    await RenderingServer.frame_post_draw
    RenderingServer.render_loop_enabled = false   # à retirer si le jeu utilise des particules GPU
    # En mode Compatibility, les appels des ombres sont comptés avec ceux de l'image.
    return [info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
        info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
        info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]

func ranger(nom: String, noeud: Node) -> void:
    if not groupes.has(nom):
        groupes[nom] = []
    groupes[nom].append(noeud)

func run() -> void:
    var nuit := "nuit" in OS.get_cmdline_user_args()
    RenderingServer.render_loop_enabled = false
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for i in 5:
        await physics_frame
    var graphiques: Dictionary = world.configuration.data.graphics.duplicate(true)
    graphiques.qualite = 0
    world.rendu.regler(graphiques)
    world.clock_anchor_minute = 21*60 if nuit else 702
    world.clock_anchor_elapsed = world.time_elapsed
    world.lighting_minute = -1
    for i in 75:
        await physics_frame
    paused = true
    placer()
    for i in 20:
        await process_frame
    recenser()
    await dessiner()
    var tout: Array = await dessiner()
    var poids := {}
    for nom: String in groupes:
        poids[nom] = await sans(nom,tout)
    world.sun.shadow_enabled = false
    var sans_ombres: Array = await dessiner()
    print("groupe | triangles image | triangles ombres | appels image | appels ombres")
    print("TOTAL | %d | %d | %d | %d" % [tout[0],tout[1],sans_ombres[2],tout[2]-sans_ombres[2]])
    for nom: String in groupes:
        var image: int = (await sans(nom,sans_ombres))[2]
        print("%s | %d | %d | %d | %d" % [nom,poids[nom][0],poids[nom][1],image,poids[nom][2]-image])
    quit()

## Les véhicules se suivent tous les six mètres, motos devant ; vue du trottoir.
func placer() -> void:
    var z: float = world.actor().global_position.z
    var file: Array = world.traffic.vehicles.filter(func(v): return v.genre=="moto_taxi")
    file += world.traffic.vehicles.filter(func(v): return v.genre!="moto_taxi")
    for i in file.size():
        var v: Node3D = file[i]
        v.attendre(false)
        v.global_position = Vector3(v.lane,.035,z-7.0-i*6.0)
        v.process_mode = Node.PROCESS_MODE_ALWAYS
        v.montrer_detail(7.0+i*6.0<40.0)
        v.animate(.02,false)
    cam.fov = 50
    root.add_child(cam)
    cam.make_current()
    cam.position = Vector3(5.2,1.7,z+3.0)
    cam.look_at(Vector3(0,1,z-25.0))

func recenser() -> void:
    for noeud in world.city.get_children():
        if noeud is MultiMeshInstance3D:
            ranger("Sol, trottoirs, poteaux, câbles, mobilier",noeud)
        elif noeud is Label3D:
            ranger("Enseignes",noeud)
    for noeud in world.city.architecture.get_children():
        var modele: String = noeud.scene_file_path.get_file()
        ranger("Enseignes" if noeud is Label3D else "Arbres" if modele.begins_with("manguier") or modele.begins_with("palmier") else "Façades et boutiques",noeud)
    for qui: Node3D in world.pedestrians.people+world.residents.people:
        var distance := qui.global_position.distance_to(cam.position)
        ranger("Piétons à moins de 13 m" if distance<13.0 else "Piétons de 13 à 40 m" if distance<40.0 else "Piétons au-delà de 40 m",qui)
    for qui in world.characters:
        ranger("Protagonistes",qui)
    ranger("Circulation",world.traffic)
    ranger("Pluie",world.rain_visual)

func sans(nom: String, tout: Array) -> Array:
    var visibles: Array = groupes[nom].map(func(n): return n.visible)
    for noeud in groupes[nom]:
        noeud.visible = false
    var reste: Array = await dessiner()
    for i in visibles.size():
        groupes[nom][i].visible = visibles[i]
    return [tout[0]-reste[0],tout[1]-reste[1],tout[2]-reste[2]]
