extends SceneTree

const Photo = preload("res://mode_photo/mode_photo.gd")
var erreurs := 0

func verifier(ok: bool, nom: String) -> void:
    if not ok:
        push_error(nom)
        erreurs += 1

func _initialize() -> void:
    essai.call_deferred()

func essai() -> void:
    var jeu := Camera3D.new()
    root.add_child(jeu)
    jeu.position = Vector3(12, 3, 5)
    var fond := ColorRect.new()
    fond.color = Color.GREEN
    root.add_child(fond)
    fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var hud := CanvasLayer.new()
    root.add_child(hud)
    var cache := CanvasLayer.new()
    root.add_child(cache)
    cache.hide()
    var panneau := ColorRect.new()
    panneau.color = Color.RED
    hud.add_child(panneau)
    panneau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var photo := Photo.new()
    root.add_child(photo)
    photo.interfaces.assign([hud, cache])
    var valeurs := Photo.Reglages.defaults()
    valeurs.rayon = 3.0
    valeurs.champ = 75.0
    verifier(Photo.Schema.valider(Photo.Reglages.schema(), valeurs, []) == "", "Schéma F2")
    photo.configurer(valeurs)
    var clavier := InputEventKey.new()
    clavier.pressed = true
    clavier.keycode = KEY_F9
    root.push_input(clavier)
    verifier(paused and not hud.visible and root.get_camera_3d() == photo.camera, "Ouverture clavier")
    if not photo.camera:
        quit(1)
        return
    verifier(photo.camera.fov == 75.0, "Champ F2")
    photo.deplacer(Vector3.ONE, Vector2(1, 8), 20)
    verifier(is_equal_approx(jeu.position.distance_to(photo.camera.position), 3.0), "Rayon")
    verifier(absf(photo.camera.rotation.x) < PI / 2, "Inclinaison")
    var manette := InputEventJoypadButton.new()
    manette.pressed = true
    manette.button_index = JOY_BUTTON_A
    if DisplayServer.get_name() != "headless":
        root.push_input(manette)
        var resultat: Array = await photo.capture_finie
        verifier(resultat[1] == OK, "Écriture PNG")
        if resultat[1] == OK:
            var image := Image.load_from_file(resultat[0])
            verifier(image != null and image.get_pixel(10, 10).g > 0.9 and image.get_pixel(10, 10).r < 0.1, "PNG sans HUD")
            print("PNG ", resultat[0], " ", image.get_size())
    manette.button_index = JOY_BUTTON_B
    root.push_input(manette)
    verifier(not paused and hud.visible and not cache.visible and root.get_camera_3d() == jeu, "Retour manette")
    manette.button_index = JOY_BUTTON_RIGHT_STICK
    root.push_input(manette)
    verifier(paused, "Ouverture manette")
    clavier.keycode = KEY_ESCAPE
    root.push_input(clavier)
    verifier(not paused, "Retour clavier")
    print("T-136 ", DisplayServer.get_name(), " erreurs = ", erreurs)
    quit(int(erreurs > 0))
