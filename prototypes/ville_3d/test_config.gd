extends SceneTree

const Config = preload("res://game_config.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

func press(action: StringName) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)

func run() -> void:
    var config := Config.new()
    var original: Dictionary = config.data.duplicate(true)
    check(config.validate(original).is_empty(),"configuration par défaut valide")
    var draft := original.duplicate(true)
    draft.names[0] = "Aïcha"
    draft.names[1] = "Joël"
    draft.names[2] = "Grâce"
    draft.day_minutes = 75
    draft.probe_gap = 25
    draft.global_gap = 240
    draft.events[0].enabled = false
    draft.events[1].zone = "cour"
    draft.events[1].days = [0,2,6]
    draft.events[1].start = 450
    draft.events[1].chance = .37
    draft.events[1].line = "Bonjour, tu as un moment ?"
    check(config.apply(draft) and config.data.names[0]=="Aïcha","noms Unicode modifiables")
    check(config.data.events[1].id==original.events[1].id and config.data.events[1].zone=="cour","données modifiées, identifiant stable")
    var path := "user://vv_config_test_%s.json" % Time.get_ticks_usec()
    check(config.save_file(path) and FileAccess.file_exists(path),"configuration locale enregistrée")
    var loaded := Config.new()
    check(loaded.load_file(path) and loaded.data==config.data,"rechargement de tous les paramètres")
    draft.names[2] = "Nouveau nom"
    check(config.apply(draft) and config.save_file(path) and loaded.load_file(path) and loaded.data.names[2]=="Nouveau nom","remplacement de configuration sans altérer la structure")
    DirAccess.remove_absolute(path)
    var valid := config.data.duplicate(true)
    var invalid := valid.duplicate(true)
    invalid.names[0] = ""
    check(not config.apply(invalid) and config.data==valid,"nom vide rejeté sans changement")
    invalid = valid.duplicate(true)
    invalid.events[0].id = "foreign_id"
    check(not config.apply(invalid) and config.data==valid,"identifiant stable protégé")
    invalid = valid.duplicate(true)
    invalid.events[0].chance = 1.01
    check(not config.apply(invalid),"probabilité hors plage rejetée")
    invalid = valid.duplicate(true)
    invalid.events[0].days = [0,0]
    check(not config.apply(invalid),"jours dupliqués rejetés")
    invalid = valid.duplicate(true)
    invalid.events[0].start = 1440
    check(not config.apply(invalid),"heure invalide rejetée")
    invalid = valid.duplicate(true)
    invalid.day_minutes = 0
    check(not config.apply(invalid),"durée de journée nulle rejetée")
    invalid = valid.duplicate(true)
    invalid.events[0].line = " "
    check(not config.apply(invalid),"dialogue vide rejeté")

    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(10)
    var first: CharacterBody3D = world.actor()
    world.mission.accept(0)
    var old_stage: String = world.mission.stage
    var old_minute: int = world.game_minute()
    var old_position: Vector3 = first.position
    await press("configure_game")
    check(world.config_editor.visible and world.config_editor.name_fields.size()==3,"F2 ouvre l'atelier dans le jeu")
    var old_elapsed: float = world.time_elapsed
    Input.action_press("walk_forward")
    await frames(30)
    Input.action_release("walk_forward")
    check(is_equal_approx(world.time_elapsed,old_elapsed) and first.position.distance_to(old_position)<.2,"édition volontaire suspend horloge et déplacement")
    world.config_editor.name_fields[0].text = "Kenza"
    world.config_editor.duration_fields.day_minutes.value = 90
    world.config_editor.duration_fields.global_gap.value = 360
    world.config_editor.event_fields[0].enabled.button_pressed = false
    world.config_editor.event_fields[1].line.text = "Salut, on peut discuter ?"
    world.config_editor._submit()
    check(not world.config_editor.visible and world.actor()==first and first.identity=="Kenza","appliquer un nom sans recréer le personnage")
    check(world.mission.owner==0 and world.mission.stage==old_stage,"propriétaire et progression conservés")
    check(world.game_minute()==old_minute,"heure absolue conservée au changement de vitesse")
    check(world.encounters.global_gap==360 and not world.encounters.catalog[0].enabled and world.encounters.catalog[1].line=="Salut, on peut discuter ?","règles et dialogue appliqués sans code")
    world.time_elapsed += 90*60
    check(world.game_minute()==old_minute+1440,"durée modifiée réellement utilisée")
    await press("configure_game")
    check(world.config_editor.name_fields[0].text=="Kenza","atelier réouvert avec valeurs modifiées")
    world.config_editor.event_fields[0].start.text = "99:99"
    world.config_editor._submit()
    check(world.config_editor.visible and not world.config_editor.feedback.text.is_empty() and world.configuration.data.events[0].start!=5999,"erreur visible sans application")
    world.config_editor.populate(Config.defaults())
    world.close_config_editor()
    check(world.actor().identity=="Kenza","réinitialisation du brouillon puis annulation sans effet")
    print("BILAN CONFIGURATION ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
