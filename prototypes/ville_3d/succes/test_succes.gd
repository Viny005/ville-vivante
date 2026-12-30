extends SceneTree

const Textes = preload("res://succes/textes.gd")
const Carnet = preload("res://succes/carnet.gd")
var erreurs := 0

func verifier(ok: bool, message: String) -> void:
    if not ok:
        erreurs += 1
        push_error(message)

func _initialize() -> void:
    tester.call_deferred()

func tester() -> void:
    var memoire: ConfigFile = null if "--disque" in OS.get_cmdline_user_args() else ConfigFile.new()
    var chemin := "user://test_succes_%d.cfg" % Time.get_ticks_usec()
    var carnet := Carnet.new(chemin, memoire)
    for option in [2, 1]:
        var mission := preload("res://mission.gd").new()
        verifier(carnet.observer(mission).is_empty(), "Départ")
        mission.accept(0)
        verifier(carnet.observer(mission) == (["appel"] if option == 2 else []), "Appel")
        mission.interact(0, mission.target_position())
        mission.interact(0, mission.target_position())
        mission.choose(0, option)
        if option == 1:
            mission.interact(0, mission.target_position())
        var attendus := ["tour", "portail", "photo"] if option == 2 else ["tickets"]
        verifier(carnet.observer(mission) == attendus, "Parcours %d" % option)
        verifier(carnet.observer(mission).is_empty(), "Doublon")
        carnet = Carnet.new(chemin, memoire)
        verifier(carnet.observer(mission).is_empty(), "Rechargement")
    Textes.inscrire()
    Textes.inscrire()
    var config := preload("res://game_config.gd").new()
    var atelier := preload("res://config_editor.gd").new()
    root.add_child(atelier)
    atelier.populate(config.data)
    atelier.montrer("succes")
    for champ in atelier.pages.succes.find_children("*", "LineEdit", true, false):
        if champ.text == Textes.TITRES.appel:
            champ.text = "Allô Douala"
    verifier(config.apply(atelier.collect()), "Validation F2")
    var rendu := carnet.afficher(config.data.modules.succes)
    verifier("Allô Douala" in rendu and "5/5" in rendu, "Lecture F2")
    atelier.free()
    if memoire == null:
        DirAccess.remove_absolute(chemin)
    print("T-134 erreurs = ", erreurs)
    quit(erreurs)
