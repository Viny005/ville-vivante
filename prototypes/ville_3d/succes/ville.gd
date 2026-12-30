extends Node

var ville
const Carnet = preload("res://succes/carnet.gd")
var carnet: Carnet
var panneau := PanelContainer.new()
var page := RichTextLabel.new()
var precedent := ""

func _ready() -> void:
    if carnet == null:
        carnet = Carnet.new()
    preload("res://succes/textes.gd").inscrire()
    ville = preload("res://main.tscn").instantiate()
    add_child(ville)
    var couche := CanvasLayer.new()
    couche.layer = 50
    add_child(couche)
    couche.add_child(panneau)
    panneau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panneau.anchor_left = 0.1
    panneau.anchor_right = 0.9
    panneau.anchor_top = 0.1
    panneau.anchor_bottom = 0.9
    panneau.add_child(page)
    page.add_theme_font_size_override("normal_font_size", 24)
    panneau.hide()

func _input(event: InputEvent) -> void:
    if not ville.is_node_ready() or ville.config_editor.visible:
        return
    if event is InputEventKey and event.is_pressed() and not event.echo:
        if event.keycode == KEY_F6 or (panneau.visible and event.keycode == KEY_ESCAPE):
            panneau.visible = not panneau.visible
            page.text = carnet.afficher(ville.configuration.data.modules.succes)
            get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    if not ville.is_node_ready():
        return
    if ville.config_editor.visible:
        panneau.hide()
    if precedent != ville.mission.stage:
        precedent = ville.mission.stage
        if not carnet.observer(ville.mission).is_empty():
            page.text = carnet.afficher(ville.configuration.data.modules.succes)
