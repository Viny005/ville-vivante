extends Node

signal capture_finie(chemin: String, erreur: Error)

const Reglages = preload("res://mode_photo/reglages.gd")
const Schema = preload("res://reglages/schema.gd")
const DOSSIER := "user://photos"

var options := Reglages.defaults()
var camera: Camera3D
var precedente: Camera3D
var origine: Vector3
var interfaces: Array[CanvasLayer] = []
var masquees: Array[CanvasLayer] = []
var souris: Input.MouseMode
var en_cours := false

func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    set_process(false)

func configurer(valeurs: Dictionary) -> void:
    options = Schema.normaliser(Reglages.schema(), Reglages.defaults(), valeurs)
    if camera:
        camera.fov = options.champ
        deplacer(Vector3.ZERO, Vector2.ZERO, 0.0)

func ouvrir() -> void:
    if camera or get_tree().paused:
        return
    precedente = get_viewport().get_camera_3d()
    if not precedente:
        return
    camera = Camera3D.new()
    add_child(camera)
    camera.global_transform = precedente.global_transform
    origine = camera.global_position
    camera.fov = options.champ
    camera.near = precedente.near
    camera.far = precedente.far
    camera.environment = precedente.environment
    camera.cull_mask = precedente.cull_mask
    camera.make_current()
    for couche in interfaces:
        if is_instance_valid(couche) and couche.visible:
            masquees.append(couche)
            couche.hide()
    souris = Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    get_tree().paused = true
    set_process(true)

func fermer() -> void:
    if not camera:
        return
    set_process(false)
    if is_instance_valid(precedente) and precedente.is_inside_tree():
        precedente.make_current()
    camera.queue_free()
    camera = null
    for couche in masquees:
        if is_instance_valid(couche):
            couche.show()
    masquees.clear()
    Input.mouse_mode = souris
    get_tree().paused = false

func _exit_tree() -> void:
    fermer()

func _input(event: InputEvent) -> void:
    var touche := KEY_NONE
    var bouton := -1
    if event is InputEventKey and event.pressed and not event.echo:
        touche = event.keycode
    elif event is InputEventJoypadButton and event.pressed:
        bouton = event.button_index
    if touche == KEY_F9 or bouton == JOY_BUTTON_RIGHT_STICK:
        if camera:
            fermer()
        else:
            ouvrir()
    elif not camera:
        return
    elif touche == KEY_ESCAPE or bouton == JOY_BUTTON_B:
        fermer()
    elif touche == KEY_ENTER or bouton == JOY_BUTTON_A:
        capturer()
    elif event is InputEventMouseMotion:
        deplacer(Vector3.ZERO, event.relative * 0.002, 0.0)
    get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
    var vol := Vector3(
        int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A)),
        int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_C)),
        int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W)))
    var regard := Vector2(
        int(Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_LEFT)),
        int(Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_UP)))
    for id in Input.get_connected_joypads():
        var stick := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
        if stick.length() > 0.18:
            vol += Vector3(stick.x, 0, stick.y)
        vol.y += int(Input.is_joy_button_pressed(id, JOY_BUTTON_RIGHT_SHOULDER)) - int(Input.is_joy_button_pressed(id, JOY_BUTTON_LEFT_SHOULDER))
        stick = Vector2(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))
        if stick.length() > 0.18:
            regard += stick
    deplacer(vol, regard.limit_length() * deg_to_rad(options.rotation) * delta, delta)

func deplacer(vol: Vector3, regard: Vector2, delta: float) -> void:
    camera.rotation = Vector3(clampf(camera.rotation.x - regard.y, -1.55, 1.55), camera.rotation.y - regard.x, 0)
    var direction := camera.basis * Vector3(vol.x, 0, vol.z) + Vector3.UP * vol.y
    var trajet: Vector3 = camera.global_position - origine + direction.limit_length() * options.vitesse * delta
    camera.global_position = origine + trajet.limit_length(options.rayon)

func capturer() -> void:
    if en_cours or not camera:
        return
    en_cours = true
    var source := camera
    await RenderingServer.frame_post_draw
    en_cours = false
    if not camera or camera != source:
        capture_finie.emit("", ERR_SKIP)
        return
    var chemin := "%s/Akwa_%s_%d.png" % [DOSSIER, Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_usec()]
    var erreur := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
    if erreur == OK:
        var image := get_viewport().get_texture().get_image()
        erreur = image.save_png(chemin) if image and not image.is_empty() else ERR_UNAVAILABLE
    capture_finie.emit(chemin, erreur)
