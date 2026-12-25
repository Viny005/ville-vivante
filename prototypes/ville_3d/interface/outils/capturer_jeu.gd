extends SceneTree
# Captures réelles du jeu et de l'atelier F2, situations déclenchées pour l'image.
# godot --path prototypes/ville_3d --script interface/outils/capturer_jeu.gd -- --verify --q jeu|menu|f2 --sortie /tmp/captures
var world
var sortie := "/tmp/captures"
func _initialize(): call_deferred("run")
func fr(n): for i in n: await physics_frame
func snap(n):
    for i in 3: await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(sortie.path_join(n+".png")); print("cap ",n)
func key(c):
    var e := InputEventKey.new(); e.keycode=c; e.pressed=true; world._unhandled_input(e)
func run():
    var a := OS.get_cmdline_user_args()
    var quoi := a[a.find("--q")+1]
    if a.has("--sortie"): sortie = a[a.find("--sortie")+1]
    DirAccess.make_dir_recursive_absolute(sortie)
    world = load("res://main.tscn").instantiate(); root.add_child(world); await fr(8)
    match quoi:
        "jeu":
            world.mission.accept(0); world.update_hud(); await fr(4); await snap("j-mission")
            var m = world.game_minute()
            world.standing.population.stir("akwa",3,"degradation",m)
            world.standing.police.report("degradation",2,-1,m,10); await fr(3); await snap("j-alerte")
            world.standing.police.escalate(2,m,"degradation"); world.standing.police.pending.clear(); await fr(3); await snap("j-police")
            world.phone_open=true; await fr(20); await snap("j-tel")
        "menu":
            var m = world.game_minute()
            world.mission.accept(0); world.standing.population.stir("akwa",3,"degradation",m); world.standing.police.escalate(3,m,"vol"); await fr(3)
            key(KEY_B); await fr(4); await snap("j-carnet"); key(KEY_D); await fr(4); await snap("j-situation"); key(KEY_ESCAPE)
            key(KEY_M); await fr(4); await snap("j-carte"); key(KEY_A); await fr(4); await snap("j-reglages")
        "f2":
            world.toggle_config_editor(); await fr(3); await snap("f2-perso")
            var e = world.config_editor
            e.montrer("vehicules"); e.pages.vehicules.find_children("*","Button",true,false)[0].button_pressed=true; await fr(3); await snap("f2-vehicules")
            e.montrer("consequences"); await fr(3); await snap("f2-consequences")
            e.recherche.text="taxi"; e._filtrer("taxi"); await fr(3); await snap("f2-recherche")
            e.montrer("tarifs"); await fr(3); await snap("f2-tarifs")
    quit()
