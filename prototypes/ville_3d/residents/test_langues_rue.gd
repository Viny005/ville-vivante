extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_langues_rue.gd -- --verify
## Les langues dans la vraie scène : salut, incident, amis et réglages F2.
const Registre = preload("res://reglages/registre.gd")
const Settings = preload("res://reglages/langues.gd")
var passed := 0
var failed := 0
var world
var cast

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

## Comme un enregistrement dans F2 : tous les habitants ont le profil donné.
func everyone_speaks(profile: String, hero: Dictionary = {}) -> void:
    var values := Settings.defaults()
    for item in values.profils:
        item.part = 1.0 if item.id == profile else 0.0
    for item in values.protagonistes:
        item.merge(hero, true)
    world.configuration.data.modules[Settings.CLE] = values
    world.apply_modules()
    world.configure_residents()

func greet(id: int) -> String:
    cast.cast[id].repos = 0.0
    return cast.greet(cast.cast[id].body.global_position)

func run() -> void:
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for _i in 10:
        await physics_frame
    world.set_physics_process(false)
    cast = world.residents
    check(Registre.DOMAINES.has(Settings.CLE) and world.configuration.data.modules.has(Settings.CLE), "la page « %s » est dans F2" % Settings.TITRE)
    var id: int = cast.cast.keys()[0]
    everyone_speaks("francais")
    var french := greet(id)
    everyone_speaks("pidgin", {"francais":"non", "pidgin":"bien"})
    var pidgin := greet(id)
    check(" (" in pidgin and pidgin != french, "le même salut, « %s » devient « %s »" % [french, pidgin])
    var settings: Dictionary = cast.pricing.tongues.settings
    everyone_speaks("anglais", {"anglais":"non"})
    var silent := greet(id)
    check(settings.gestes in silent or settings.gestes_refus in silent or "téléphone" in silent, "sans langue commune : « %s »" % silent)
    var all := true
    for profile in ["camfranglais", "anglais", "toutes"]:
        everyone_speaks(profile)
        for other in cast.cast.keys():
            var words := greet(other)
            all = all and " : " in words and not "{" in words
    check(all, "chaque passant répond, sans accolade restante")
    # Deux amis : même langue, ou silence sans langue commune.
    var ids: Array = cast.cast.keys()
    everyone_speaks("anglais")
    cast._listener = cast.cast[ids[0]].body.global_position
    cast._talk_wait = 0.0
    cast.last_line = ""
    cast._speak(ids[0], ids[1], "salut")
    check("What's new?" in cast.last_line and "how is the family" in str(cast._answer.texte).to_lower(), "deux anglophones se parlent en anglais : « %s »" % cast.last_line)
    cast.last_line = ""
    everyone_speaks("anglais")
    cast.incident("bousculade", cast.cast[ids[0]].body.global_position, false, ids[0])
    check(not cast.last_line.is_empty() and " (" in cast.last_line, "un témoin réagit dans sa langue : « %s »" % cast.last_line)
    print("BILAN LANGUES RUE ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)
