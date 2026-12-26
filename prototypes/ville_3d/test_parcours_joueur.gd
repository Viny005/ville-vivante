extends SceneTree
## Parcours complet d'un joueur dans la rue d'Akwa, comme au clavier : aucune
## position n'est imposée, chaque trajet est marché et chaque action passe par
## sa vraie touche. Seule l'heure est avancée pour atteindre la nuit.
## Mode d'emploi : docs/PARCOURS_JOUEUR_TESTS.md
const Config = preload("res://game_config.gd")
const LIMITE_MS := 240000   ## un parcours bloqué échoue au lieu d'attendre

## Compte les erreurs du moteur et des scripts, y compris celles qui
## n'interrompent pas le jeu. Appelé depuis plusieurs fils d'exécution.
class Temoin extends Logger:
    var erreurs: Array[String] = []
    var verrou := Mutex.new()
    func _log_error(_fonction: String, fichier: String, ligne: int, code: String, raison: String, _editeur: bool, genre: int, _piles: Array[ScriptBacktrace]) -> void:
        if genre==ERROR_TYPE_WARNING:
            return
        verrou.lock()
        erreurs.append("%s:%d %s" % [fichier,ligne,raison if not raison.is_empty() else code])
        verrou.unlock()

var world
var temoin := Temoin.new()
var passed := 0
var failed := 0
var fini := false
var clock_minute := 0   ## heure du jeu et image au départ des longs trajets
var clock_frame := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        # Pas de push_error : le témoin ne doit compter que les erreurs du jeu.
        printerr("ERROR: ",message)

func _initialize() -> void:
    # Sans cette option, la scène lirait puis écraserait le profil du joueur.
    if not "--verify" in OS.get_cmdline_user_args():
        printerr("ERROR: lancer avec « -- --verify », pour protéger le profil enregistré")
        fini = true
        quit(1)
        return
    OS.add_logger(temoin)
    call_deferred("run")

func _process(_delta: float) -> bool:
    if fini:
        return false
    # Une erreur de script interrompt le parcours sans fermer Godot.
    if not temoin.erreurs.is_empty() or Time.get_ticks_msec()>LIMITE_MS:
        fini = true
        check(false,"parcours interrompu : "+(temoin.erreurs[0] if not temoin.erreurs.is_empty() else "temps dépassé"))
        bilan()
    return false

func bilan() -> void:
    print("BILAN PARCOURS ",passed," réussis / ",failed," échecs")
    OS.remove_logger(temoin)
    quit(1 if failed>0 else 0)

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

func key(code: Key, down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.physical_keycode = code
    e.pressed = down
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func press(code: Key) -> void:
    key(code,true)
    await frames(2)
    key(code,false)
    await frames(2)

func hold(code: Key, ticks: int) -> void:
    key(code,true)
    await frames(ticks)
    key(code,false)
    await frames(8)

## Une voiture arrive-t-elle sur la bande que le joueur va traverser ?
func car_coming(at: Vector3) -> bool:
    for car in world.traffic.vehicles:
        var gap: Vector3 = car.global_position-at
        if absf(gap.z)<11.0 and car.velocity.length()>.4:
            return true
    return false

## Marche jusqu'au but avec Z, J, L et Maj. Contourne un obstacle d'un pas de
## côté et attend au bord de la chaussée. `goal` peut suivre une personne.
func go(goal: Callable, near: float, seconds := 60.0) -> bool:
    var held := {}
    var turn := func(code: Key, down: bool) -> void:
        if held.get(code,false)!=down:
            held[code] = down
            key(code,down)
    var last: Vector3 = world.actor().global_position
    var side := KEY_D
    var arrived := false
    var waited := 0
    for tick in int(seconds*60.0):
        var here: Vector3 = world.actor().global_position
        var to: Vector3 = goal.call()-here
        if Vector2(to.x,to.z).length()<=near:
            arrived = true
            break
        var error := wrapf(atan2(-to.x,-to.z)-world.heading,-PI,PI)
        turn.call(KEY_J,error>.04)
        turn.call(KEY_L,error<-.04)
        # Au bord de la rue, laisser passer, dix secondes au plus.
        var ahead: Vector3 = here+to.normalized()*1.2
        var kerb: bool = absf(here.x)>4.3 and absf(ahead.x)<=4.9 and signf(to.x)!=signf(here.x)
        var wait: bool = kerb and waited<600 and car_coming(here)
        waited = waited+1 if wait else waited
        turn.call(KEY_W,absf(error)<.5 and not wait)
        turn.call(KEY_SHIFT,absf(error)<.5 and not wait)
        await physics_frame
        if tick%45==44:
            if not wait and absf(error)<.3 and here.distance_to(last)<.4:
                await hold(side,30)
                side = KEY_A if side==KEY_D else KEY_D
            last = world.actor().global_position
    for code in held:
        if held[code]:
            key(code,false)
    await frames(6)
    return arrived

func place(stage: String) -> Vector3:
    return Vector3(world.mission.lieux[stage].x,0,world.mission.lieux[stage].z)

## Avance l'horloge jusqu'à la prochaine fois qu'il est cette heure.
func at_hour(minute: int) -> void:
    var wait := posmod(minute-world.game_minute(),1440)
    world.time_elapsed += wait*float(world.configuration.data.day_minutes)*60.0/1440.0
    await frames(3)

## Ouvre l'atelier avec F2, modifie le brouillon et l'enregistre.
func edit(change: Callable) -> void:
    await press(KEY_F2)
    var draft: Dictionary = world.config_editor.collect()
    change.call(draft)
    world.config_editor._remplir(draft)
    world.config_editor._submit()
    await frames(3)

func profile() -> String:
    return FileAccess.get_md5(Config.FILE) if FileAccess.file_exists(Config.FILE) else "absent"

func run() -> void:
    var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
    var saved := profile()
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(12)
    await arrival()
    await call_and_rain()
    await greeting()
    await other_person()
    await night_and_choice()
    await morning()
    check(profile()==saved,"profil enregistré du joueur intact")
    world.queue_free()
    await frames(4)
    var left := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)-orphans
    check(left<=0,"aucun nœud orphelin après la fermeture (%d)" % left)
    fini = true
    check(temoin.erreurs.is_empty(),"aucune erreur du moteur ni des scripts")
    bilan()

func arrival() -> void:
    var me = world.actor()
    check(me.is_on_floor() and world.game_minute()%1440==702 and world.objective_label.text.contains("Béa"),"arrivée à 11:42 dans la rue, appel de Béa annoncé")
    var start: Vector3 = me.position
    await hold(KEY_W,60)
    var walked: float = me.position.distance_to(start)
    start = me.position
    key(KEY_SHIFT,true)
    await hold(KEY_W,60)
    key(KEY_SHIFT,false)
    var ran: float = me.position.distance_to(start)
    check(walked>2.0 and ran>walked*1.3,"marche puis course au clavier (%.1f m, %.1f m)" % [walked,ran])
    check(world.camera.global_position.distance_to(me.global_position)<8.0,"la caméra suit le personnage")

func call_and_rain() -> void:
    await press(KEY_TAB)
    check(world.phone_panel.visible and not paused,"téléphone ouvert sans pause")
    await press(KEY_R)
    check(not world.phone_open and world.mission.stage=="incoming" and world.message_label.text.contains("Appel manqué"),"appel remis à plus tard avec R")
    await press(KEY_TAB)
    await press(KEY_E)
    check(world.mission.stage=="tour" and world.mission.owner==0 and world.marker.visible,"appel accepté, repère affiché")
    await press(KEY_TAB)
    # Réglages F2 en pleine mission : la partie continue au même endroit.
    var before: Vector3 = world.actor().position
    var minute: int = world.game_minute()
    await press(KEY_F2)
    var stopped: float = world.time_elapsed
    await hold(KEY_W,30)
    check(world.config_editor.visible and world.actor().position.distance_to(before)<.1 and is_equal_approx(world.time_elapsed,stopped),"atelier F2 ouvert : le jeu attend")
    await press(KEY_F2)
    await edit(func(d): d.modules.mission.contact = "")
    check(world.config_editor.visible and not world.config_editor.feedback.text.is_empty() and world.contact_label.text=="Béa","réglage invalide refusé avec une explication")
    await press(KEY_F2)
    await edit(func(d):
        d.weather.mode = "storm"
        d.modules.mission.recompense = 2250
        d.modules.joueur.course = 7.0
        d.day_minutes = 120)
    check(not world.config_editor.visible and world.mission.stage=="tour" and world.actor().position.distance_to(before)<.5 and absi(world.game_minute()-minute)<=1,"réglages appliqués sans perdre mission, position ni heure")
    check(world.weather_state.label=="Orage" and world.rain_visual.visible and world.city.wetness>.4,"orage visible, chaussée mouillée")
    clock_minute = world.game_minute()
    clock_frame = Engine.get_physics_frames()
    var close := await go(place.bind("tour"),4.0)
    var gap: float = Vector2(world.actor().position.x-place("tour").x,world.actor().position.z-place("tour").z).length()
    await press(KEY_E)
    check(close and gap>float(world.mission.textes.rayon) and world.mission.stage=="tour" and world.hint_label.text.is_empty(),"repère encore trop loin à %.1f m" % gap)
    check(await go(place.bind("tour"),2.0),"rue traversée sous la pluie jusqu'à la tour")
    check(world.hint_label.text.begins_with("E"),"invite à examiner le repère")
    await press(KEY_E)
    check(world.mission.stage=="portail","première étape validée sur place")
    await press(KEY_E)
    check(world.mission.stage=="portail","étape suivante refusée à distance")

func greeting() -> void:
    var someone: CharacterBody3D = world.pedestrians.par_id.claudine
    var reply := ""
    # Une passante pressée peut poursuivre son chemin : réessayer comme un joueur.
    for _attempt in 5:
        if not await go(func(): return someone.global_position,1.4,25.0):
            continue
        await press(KEY_G)
        if world.pedestrians.last_social_outcome=="accepted":
            reply = world.social_reply
            break
        await frames(150)
    check(reply.begins_with(someone.identity) and world.social_label.text==reply,"salut rendu, réponse affichée : "+reply)
    var stop: Vector3 = someone.global_position
    await frames(60)
    check(someone.global_position.distance_to(stop)<.3,"la personne saluée s'arrête un instant")

func other_person() -> void:
    var me = world.actor()
    check(await go(place.bind("portail"),2.0),"retour à pied jusqu'au portail")
    # Personne n'a touché à l'heure depuis l'orage : elle a avancé seule.
    var expected: float = (Engine.get_physics_frames()-clock_frame)/60.0*1440.0/(float(world.configuration.data.day_minutes)*60.0)
    var minute: int = world.game_minute()
    var spent := minute-clock_minute
    check(expected>1.5 and absf(spent-expected)<=1.0 and world.phone_title.text.begins_with("%02d:%02d" % [int(minute/60)%24,minute%60]),"l'heure avance seule pendant les trajets (%d min) et s'affiche" % spent)
    var spot: Vector3 = me.position
    await press(KEY_C)
    check(world.player_index==1 and world.actor()!=me and world.status_label.text.contains("Mission de "+me.identity),"changement de protagoniste, mission toujours à son nom")
    var other_start: Vector3 = world.actor().position
    await hold(KEY_W,40)
    check(world.actor().position.distance_to(other_start)>1.0 and me.position.distance_to(spot)<.3,"seul le protagoniste choisi se déplace")
    var arrived := await go(place.bind("portail"),2.0)
    await press(KEY_E)
    check(arrived and world.mission.stage=="portail","un autre protagoniste, sur place, ne valide pas la mission")
    await press(KEY_C)
    await press(KEY_C)
    check(world.actor()==me and me.position.distance_to(spot)<.3,"retour au premier protagoniste, au même endroit")
    await press(KEY_E)
    check(world.mission.stage=="choice" and world.balance_label.text=="0 FCFA","choix proposé, rien n'est encore payé")
    await press(KEY_C)
    await press(KEY_TAB)
    await press(KEY_1)
    await press(KEY_2)
    check(world.phone_open and world.player_index==1 and world.mission.stage=="choice","un autre protagoniste ne choisit pas à sa place")
    await press(KEY_TAB)
    await press(KEY_C)
    await press(KEY_C)

func night_and_choice() -> void:
    var day_light: float = world.sun.light_energy
    await at_hour(1290)
    check(world.sun.light_energy<day_light and world.city.street_lights.any(func(l): return l.visible),"nuit tombée à 21:30, lampadaires allumés")
    check(world.mission.stage=="choice","la mission attend le joueur malgré l'heure")
    await press(KEY_1)
    check(world.mission.stage=="choice","choix ignoré téléphone rangé")
    await press(KEY_TAB)
    await press(KEY_1)
    check(world.mission.stage=="boutique","correction des tickets choisie sur le téléphone")
    await press(KEY_TAB)
    check(await go(place.bind("boutique"),2.0),"trajet de nuit jusqu'à la boutique")
    await press(KEY_E)
    check(world.mission.stage=="completed" and world.mission.outcome=="tickets" and world.balance_label.text=="2250 FCFA","mission terminée, récompense réglée dans F2 versée")
    await press(KEY_E)
    check(world.mission.reward==2250 and not world.marker.visible,"récompense versée une seule fois")
    await press(KEY_C)
    check(world.balance_label.text=="0 FCFA","l'argent reste à la personne qui a fait la mission")
    await press(KEY_C)
    await press(KEY_C)

func morning() -> void:
    await edit(func(d): d.weather.mode = "clear")
    await at_hour(600)
    check(not world.rain_visual.visible and world.weather_state.label=="Ciel dégagé" and not world.city.street_lights.any(func(l): return l.visible),"lendemain à 10:00, temps sec, lampadaires éteints")
    check(world.sun.light_energy>.8 and world.game_minute()>=1440 and world.district_label.text.contains("Mar"),"plein jour, date avancée au mardi")
    check(world.mission.stage=="completed" and world.mission.reward==2250,"mission et récompense conservées le lendemain")
    var start: Vector3 = world.actor().position
    await hold(KEY_S,60)
    check(world.actor().position.distance_to(start)>1.0,"exploration libre après la mission")
    check(world.characters.all(func(c): return c.condition.mobility()==1.0),"aucun accident pendant le parcours")
