extends CanvasLayer
## Installer Reglages.inscrire() avant la création du monde, puis ajouter ce calque au monde.
const Reglages = preload("res://reglages/directions.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const Rue = preload("res://residents/street_cast.gd")
var ville
var message := Label.new()
var cible: Label3D
var joueur := -1
var reste := 0.0
var panneaux: Array[Label3D] = []

func _ready() -> void:
    ville = get_parent()
    layer = 4
    for panneau in ville.city.find_children("*","Label3D",true,false):
        if panneau.has_meta("rang") or panneau.get_parent() == ville.city:
            panneaux.append(panneau)
    add_child(message)
    message.set_anchors_preset(Control.PRESET_CENTER_TOP)
    message.offset_left = -300
    message.offset_right = 300
    message.offset_top = 95
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.add_theme_font_size_override("font_size",21)
    message.add_theme_constant_override("outline_size",7)
    message.mouse_filter = Control.MOUSE_FILTER_IGNORE

# Face à +Z, la gauche est +X. La chaussée est centrée en X=0.
static func repondre(sim: Simulation, id: int, minute: int, qui: int, ici: Vector3,
        but: Label3D, signes: Array[Label3D], textes: Dictionary) -> Dictionary:
    var accueil := sim.approach(id,minute,qui)
    if accueil.is_empty():
        return {}
    var accord: bool = accueil.issue in ["accepted","joined"]
    var phrase: String = textes.presse if accueil.issue == "ignored" else textes.refus
    var distance := but.global_position.z - ici.z
    if accord:
        phrase = textes.gauche if ici.x * distance < 0 else textes.droite
        if absf(distance) <= 2:
            phrase = textes.ici
        elif sim.opinion(id,floori(float(minute)/Simulation.DAY),qui) >= textes.seuil:
            phrase += " " + textes.precision.replace("{m}",str(roundi(absf(distance))))
            var proche := absf(distance)
            var nom := ""
            for panneau in signes:
                var pas := (panneau.global_position.z - ici.z) * signf(distance)
                if panneau.global_position.x * ici.x > 0 and pas > 2 and pas < proche and panneau.is_visible_in_tree():
                    proche = pas
                    nom = panneau.text
            if nom != "":
                phrase += " " + textes.avant.replace("{repere}",nom)
    return {"accord":accord,"texte":str(accueil.prenom)+" — "+phrase.replace("{lieu}",but.text)}

func destination(ici: Vector3) -> Label3D:
    # Viser le commerce le plus central du trottoir, même après renommage F2.
    var choix: Label3D
    for panneau in panneaux:
        if ici.x * panneau.global_position.x <= 0 or not panneau.is_visible_in_tree() or panneau.text.is_empty():
            continue
        if choix == null or absf(panneau.global_position.z) < absf(choix.global_position.z):
            choix = panneau
    return choix

func disponible() -> bool:
    return not (ville.menu_open or ville.phone_open or ville.config_editor.visible or ville.ui.ecran != null)

func terminer() -> void:
    cible = null
    reste = 0
    message.text = ""
    var actif: bool = ville.configuration.data.modules.affichage.mini_carte
    ville.ui.etat.definir({"indications":actif and ville.ui.etat.lire("reglages").reperes == 0})

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and disponible()):
        return
    if cible != null:
        terminer()
        return
    var ici: Vector3 = ville.actor().global_position
    var corps = ville.residents.nearest(ici)
    var but := destination(ici)
    if not corps or not but:
        return
    joueur = ville.player_index
    var t: Dictionary = ville.configuration.data.modules.directions
    var avis := repondre(ville.residents.sim,ville.residents.resident_of(corps),ville.game_minute(),
        joueur,ici,but,panneaux,t)
    if avis.is_empty():
        return
    message.text = avis.texte
    reste = 5
    if avis.accord:
        cible = but
        message.text += "\n[P] " + t.annuler
        ville.ui.etat.definir({"indications":false})

func _process(delta: float) -> void:
    message.visible = disponible()
    if joueur != ville.player_index and (cible != null or reste > 0):
        terminer()
    if not message.visible:
        return
    var ici: Vector3 = ville.actor().global_position
    var t: Dictionary = ville.configuration.data.modules.directions
    if cible != null:
        if ville.ui.etat.lire("indications"):
            ville.ui.etat.definir({"indications":false})
        var but := cible.global_position
        if absf(ici.x-signf(but.x)*Rue.WALK_X) < 1.8 and absf(ici.z-but.z) <= 2:
            var nom := cible.text
            terminer()
            message.text = t.arrivee.replace("{lieu}",nom)
            reste = 4
    elif reste > 0:
        reste -= delta
    else:
        message.text = ""
        if ville.residents.nearest(ici):
            var but := destination(ici)
            if but:
                message.text = "[P] " + t.demande.replace("{lieu}",but.text)
