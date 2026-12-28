extends CanvasLayer

const Reglages = preload("res://tutoriel/reglages.gd")
const Schema = preload("res://reglages/schema.gd")
const ETAPES := ["marche", "telephone", "carte", "rencontre"]
var textes := Reglages.defaults()
var faits := {}
var passe := false
var rappel := 0.0
var conseil := Label.new()
var origine := Vector2.ZERO
var personnage := 0

func _ready() -> void:
    layer = 3
    conseil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    conseil.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    conseil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    conseil.add_theme_font_size_override("font_size", 17)
    var fond := StyleBoxFlat.new()
    fond.bg_color = Color("#132322ed")
    fond.set_content_margin_all(10)
    fond.set_corner_radius_all(8)
    conseil.add_theme_stylebox_override("normal", fond)
    add_child(conseil)
    conseil.set_anchors_preset(Control.PRESET_TOP_WIDE)
    conseil.anchor_left = 0.26
    conseil.anchor_right = 0.74
    conseil.offset_top = 18
    afficher()

func configurer(modules: Dictionary) -> void:
    var valeurs: Variant = modules.get(Reglages.CLE, {})
    if not Schema.valider(Reglages.schema(), valeurs).is_empty():
        valeurs = {}
    textes = Schema.normaliser(Reglages.schema(), Reglages.defaults(), valeurs)
    afficher()

func etape() -> String:
    if not passe:
        for cle in ETAPES:
            if not faits.has(cle):
                return cle
    return ""

func valider(cle: String) -> void:
    if not textes.actif or passe or faits.has(cle) or cle not in ETAPES:
        return
    faits[cle] = true
    if etape().is_empty():
        rappel = 5.0
    afficher()

func afficher() -> void:
    var cle := etape()
    conseil.visible = textes.actif and (not cle.is_empty() or rappel > 0)
    conseil.text = textes.rejouer if cle.is_empty() else textes[cle] + "\n" + textes.passer
    conseil.offset_bottom = conseil.offset_top + conseil.get_combined_minimum_size().y

func _unhandled_input(event: InputEvent) -> void:
    if not visible or not textes.actif or not event is InputEventKey:
        return
    if event.pressed and not event.echo and event.keycode == KEY_F1:
        if etape().is_empty():
            faits.clear()
            personnage = 0
            passe = false
            rappel = 0
        else:
            passe = true
            rappel = 5.0
        afficher()
        get_viewport().set_input_as_handled()

# Appeler après la simulation, même pendant l'ouverture de la carte.
func observer(monde, delta: float) -> void:
    visible = not monde.config_editor.visible and not monde.menu_open
    if not textes.actif or monde.config_editor.visible:
        return
    if monde.ui.nom_ecran == "Carte" and monde.ui.ecran != null:
        valider("carte")
    if not visible:
        return
    if rappel > 0:
        rappel = maxf(0, rappel - delta)
        if rappel == 0:
            afficher()
    if etape().is_empty():
        return
    if monde.phone_open:
        valider("telephone")
    var corps: CharacterBody3D = monde.actor()
    var position := Vector2(corps.global_position.x, corps.global_position.z)
    if personnage != corps.get_instance_id():
        personnage = corps.get_instance_id()
        origine = position
    if position.distance_to(origine) >= 1.0 and Input.get_vector(
            "walk_left", "walk_right", "walk_forward", "walk_back") != Vector2.ZERO:
        valider("marche")
