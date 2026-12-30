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

func touche(code: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)

func tester_scene() -> void:
    var scene = preload("res://succes/ville.tscn").instantiate()
    scene.carnet = Carnet.new("test", ConfigFile.new())
    root.add_child(scene)
    touche(KEY_F6)
    verifier(scene.panneau.visible and "0/5" in scene.page.text, "Ouverture F6")
    scene.ville.mission.accept(0)
    scene._process(0.0)
    verifier("1/5" in scene.page.text, "Mise à jour du carnet ouvert")
    touche(KEY_ESCAPE)
    verifier(not scene.panneau.visible, "Fermeture Échap")
    touche(KEY_F6)
    Input.action_press("configure_game")
    await physics_frame
    await physics_frame
    Input.action_release("configure_game")
    await process_frame
    await process_frame
    touche(KEY_F6)
    verifier(scene.ville.config_editor.visible and not scene.panneau.visible, "Priorité F2")
    scene.free()

func tester_lecture() -> void:
    var fichier := ConfigFile.new()
    var mission := preload("res://mission.gd").new()
    mission.accept(0)
    for valeur in ["invalide", ["futur"], [3]]:
        fichier.set_value("carnet", "ordre", valeur)
        var carnet := Carnet.new("test", fichier)
        verifier(carnet.observer(mission).is_empty(), "Format inconnu")
        verifier(fichier.get_value("carnet", "ordre") == valeur, "Original conservé")
    fichier.set_value("carnet", "ordre", ["appel", "appel"])
    var relu := Carnet.new("test", fichier)
    verifier(relu.observer(mission).is_empty(), "Doublon déjà enregistré")
    verifier("1/5" in relu.afficher(Textes.defaults()), "Une seule entrée")

func tester() -> void:
    tester_lecture()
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
    await tester_scene()
    if memoire == null:
        DirAccess.remove_absolute(chemin)
    print("T-134 erreurs = ", erreurs)
    quit(erreurs)
