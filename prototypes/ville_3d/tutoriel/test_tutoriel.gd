extends SceneTree

const Conseils = preload("res://tutoriel/tutoriel.gd")
var config_editor := {"visible":false}
var menu_open := false
var phone_open := false
var ui := {"nom_ecran":"", "ecran":null}
var corps := CharacterBody3D.new()

func actor() -> CharacterBody3D:
    return corps

func _initialize() -> void:
    tester.call_deferred()

func tester() -> void:
    for action in ["walk_left","walk_right","walk_forward","walk_back"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    root.add_child(corps)
    var t := Conseils.new()
    root.add_child(t)
    assert(t.conseil.mouse_filter == Control.MOUSE_FILTER_IGNORE and not paused)
    assert(t.Schema.valider(t.Reglages.schema(), t.Reglages.defaults()).is_empty())
    t.configurer({"tutoriel":{"marche":"  Avance  "}})
    assert(t.conseil.text.begins_with("Avance\n"))
    t.configurer({"tutoriel":{"marche":"  "}})
    assert(t.textes == t.Reglages.defaults())
    t.configurer({"tutoriel":{"actif":false}})
    t.valider("telephone")
    assert(not t.conseil.visible and t.faits.is_empty())
    t.configurer({})
    var touche := InputEventKey.new()
    touche.keycode = KEY_F1
    touche.pressed = true
    config_editor.visible = true
    t.observer(self, 0)
    t._unhandled_input(touche)
    assert(not t.visible and not t.passe)
    config_editor.visible = false
    t.observer(self, 0)
    t._unhandled_input(touche)
    t.observer(self, 6)
    assert(t.passe and not t.conseil.visible)
    t._unhandled_input(touche)
    assert(t.etape() == "marche" and t.conseil.visible)
    t.observer(self, 0)
    Input.action_press("walk_forward")
    corps.position.y = 2
    t.observer(self, 0)
    assert(t.etape() == "marche")
    corps.position.z = -2
    t.observer(self, 0)
    Input.action_release("walk_forward")
    assert(t.etape() == "telephone")
    menu_open = true
    ui = {"nom_ecran":"Carte", "ecran":true}
    t.observer(self, 0)
    assert(not t.visible and t.faits.has("carte"))
    menu_open = false
    ui.ecran = null
    phone_open = true
    t.observer(self, 0)
    assert(t.etape() == "rencontre")
    phone_open = false
    t.valider("rencontre")
    assert(t.etape().is_empty() and t.conseil.text == t.textes.rejouer)
    t._unhandled_input(touche)
    assert(t.faits.is_empty() and t.etape() == "marche")
    print("T-133 OK")
    quit()
