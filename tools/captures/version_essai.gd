extends SceneTree
## Cinq vues de la version d'essai, à hauteur du joueur. Le jeu tourne seul : seuls l'heure, le beau
## temps, la place du personnage et celle de la caméra sont choisis.
## xvfb-run -a godot --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --rendering-method gl_compatibility
##   --resolution 1600x900 --path prototypes/ville_3d --script <ce fichier> -- --verify --out=<dossier> --vues=rue,marche [--expo=.45]
const VUES := {
    "rue": [630,Vector3(6.6,1.65,-35),Vector3(-1.0,1.5,-60)],
    "marche": [600,Vector3(6.6,1.65,40),Vector3(8.0,1.2,30)],
    "boutique": [660],
    "maquis": [1260,Vector3(-7.4,1.65,17.7),Vector3(-15,1.25,19.5)],
    "mission": [702]}
var world
var camera: Camera3D

func option(nom: String, defaut: String) -> String:
    for a in OS.get_cmdline_user_args():
        if a.begins_with("--"+nom+"="):
            return a.get_slice("=",1)
    return defaut

func _initialize() -> void:
    call_deferred("run")

func attendre(images: int) -> void:
    for _i in images:
        await physics_frame

## Pendant l'attente, seule la 3D est coupée : arrêter toute la boucle de dessin bloque Forward+.
func dessiner(oui: bool) -> void:
    root.disable_3d = not oui

func run() -> void:
    dessiner(false)
    var dossier := option("out","/tmp/captures")
    DirAccess.make_dir_recursive_absolute(dossier)
    for nom in option("vues",",".join(VUES.keys())).split(","):
        world = load("res://main.tscn").instantiate()
        root.add_child(world)
        await attendre(10)
        world.configuration.data.weather.mode = "clear"
        camera = Camera3D.new()
        camera.fov = 62
        camera.far = 400
        root.add_child(camera)
        await cadrer(nom)
        for corps in world.everyone()+world.traffic.vehicles:
            if corps.realiste!=null and corps.global_position.distance_to(root.get_camera_3d().global_position)<14.0:
                corps.montrer_detail(true)
        dessiner(true)
        for _i in int(option("images","14")):
            await process_frame
        if option("expo","")!="" and nom not in ["maquis"]:
            world.scene_environment.tonemap_exposure = float(option("expo",""))
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(dossier.path_join(nom+".png"))
        print("vue %s : exposition %.2f, %d appels, %d triangles" % [nom,world.scene_environment.tonemap_exposure,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
        dessiner(false)
        camera.queue_free()
        world.queue_free()
        await attendre(3)
    quit()

func cadrer(nom: String) -> void:
    var vue: Array = VUES[nom]
    if nom!="mission":
        world.clock_anchor_minute = vue[0]
        world.clock_anchor_elapsed = world.time_elapsed
        world.lighting_minute = -1
    if nom=="mission":
        # Vraie première mission : l'appel est décroché, le personnage arrive au repère, l'aide reste affichée.
        world._annonce_reste = 0.0
        world.actualiser_missions()
        var m = world.mission
        m.accept(0)
        world.update_hud()
        var but: Vector3 = m.target_position()
        world.actor().position = Vector3(but.x-signf(but.x)*.9,world.actor().position.y,but.z+1.6)
        await attendre(90)
        world.camera.make_current()
        return
    var oeil: Vector3
    var cible: Vector3
    if nom=="boutique":
        var c = world.commerce
        world.actor().global_position = c.to_global(Vector3(0,.12,.9))
        await attendre(240)
        world.actor().global_position = c.to_global(Vector3(0,.12,-.9))
        await attendre(30)
        oeil = c.to_global(Vector3(-c.demi*.3,1.6,-.6))
        cible = c.to_global(c.COMPTOIR+Vector3(0,1.1,0))
    else:
        oeil = vue[1]
        cible = vue[2]
        # Le maquis ne s'installe que loin du personnage : on arrive donc de plus loin, comme en jouant.
        world.actor().position = Vector3(oeil.x,.12,oeil.z-70.0)
        await attendre(60)
        world.actor().position = Vector3(oeil.x,.12,oeil.z)
        await attendre(300)
        world.actor().position = Vector3(oeil.x,.12,oeil.z)
        await attendre(2)
    for couche in world.find_children("*","CanvasLayer",true,false):
        couche.visible = false
    world.actor().visible = false
    camera.position = oeil
    camera.look_at(cible)
    camera.make_current()
