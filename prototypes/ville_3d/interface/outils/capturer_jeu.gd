extends SceneTree
# Captures réelles du jeu et de l'atelier F2, situations déclenchées pour l'image.
# godot --path prototypes/ville_3d --script interface/outils/capturer_jeu.gd -- --verify --q jeu|menu|f2|gens|creer|sous-titres --sortie /tmp/captures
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
        "gens":
            var r = world.residents
            for cle in ["p:armand","p:nadine","p:sylvie","p:claudine"]:
                world.relations.noter(0,cle,"salut",0)
            world.relations.noter(0,"p:nadine","service",0,"L'objet égaré")
            for id in r.cast.keys().slice(0,3)+[40,120,260]:
                world.relations.noter(0,"h:%d" % id,"discussion",0)
            world.relations.noter(0,"h:%d" % r.cast.keys()[0],"cadeau",0,"petite radio")
            r.sim.remember(r.cast.keys()[0],"degradation",-10.0,0,"entendu",1,0)
            world.ouvrir_menu("Gens"); await fr(3); world.ui.ecran.choix = 1; await snap("j-gens")
            world.inventaire.recevoir(0,"enveloppe"); world.inventaire.recevoir(0,"colis")
            world.ouvrir_menu("Sac"); await fr(3); world.ui.ecran.choix = 6; await fr(3); await snap("j-sac")
        "creer":
            var m = world.missions.trouver("objet_egare")
            world.mission = m; m.accept(0); m.stage = "demander"
            world.actor().position = world.pedestrians.par_id.armand.position+Vector3(-.9,0,1.6)
            preload("res://interface/style.gd").manette = true
            await fr(3); await snap("j-parler")
            m.interact(0,m.target_position()); world.phone_open = true; await fr(25); await snap("j-choix")
            preload("res://interface/style.gd").manette = false
            world.toggle_config_editor(); await fr(3)
            var e = world.config_editor
            e.montrer("missions")
            for n in ["objet_egare","demander","lire"]:
                for b in e.pages.missions.find_children("*","VBoxContainer",true,false):
                    if b.get_meta("ligne","")==n:
                        b.get_child(0).get_child(0).button_pressed = true
            await fr(3); e.defilement.scroll_vertical = 760; await fr(2); await snap("f2-missions")
            e.montrer("passants"); await fr(3); await snap("f2-passants")
        "sous-titres":
            world.social_reply = "Béa : Huit costumes, dont deux pour ce soir. Et toi, la mère Odile veut ta réponse avant la nuit. On s'aide ?"
            world.social_time = 60.0
            await fr(3); await snap("st-seul")
            world.mission = world.missions.trouver("objet_egare"); world.mission.accept(0); world.mission.stage = "demander"
            world.mission.interact(0,world.mission.target_position())
            world.phone_open = true; await fr(25); await snap("st-telephone")
            world.phone_open = false; await fr(25)
            world._annoncer("Fin du chapitre d'Akwa","Tu as ta chambre. La ville reste ouverte.",true)
            await fr(3); await snap("st-annonce")
        "f2":
            world.toggle_config_editor(); await fr(3); await snap("f2-perso")
            var e = world.config_editor
            e.montrer("vehicules"); e.pages.vehicules.find_children("*","Button",true,false)[0].button_pressed=true; await fr(3); await snap("f2-vehicules")
            e.montrer("consequences"); await fr(3); await snap("f2-consequences")
            e.recherche.text="taxi"; e._filtrer("taxi"); await fr(3); await snap("f2-recherche")
            e.montrer("tarifs"); await fr(3); await snap("f2-tarifs")
    quit()
