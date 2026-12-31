extends CanvasLayer
## Point d'entrée. Dans le jeu :
##   var ui = preload("res://interface/interface.gd").new(); add_child(ui)
##   ui.etat.definir({"heure":"11:42","argent":{"poche":3250}})
##   ui.ouvrir_telephone("messages"); ui.ouvrir("Carte"); ui.fermer()
signal demande(action: String, valeur: Variant)   ## ce que le joueur veut faire ; le jeu décide

const VV = preload("style.gd")
const Etat = preload("etat.gd")
const Affichage = preload("composants/affichage.gd")
const Telephone = preload("composants/telephone.gd")
const ECRANS := {
    "Carte":preload("ecrans/carte.gd"),"Carnet":preload("ecrans/carnet.gd"),"Gens":preload("ecrans/gens.gd"),
    "Sac":preload("ecrans/sac.gd"),"Réglages":preload("ecrans/reglages.gd")
}
const ORDRE := ["Carte","Carnet","Gens","Sac","Réglages"]
const FLECHES := {KEY_UP:Vector2i(0,-1),KEY_DOWN:Vector2i(0,1),KEY_LEFT:Vector2i(-1,0),KEY_RIGHT:Vector2i(1,0)}
const LETTRES := {
    "AZERTY":{KEY_Z:Vector2i(0,-1),KEY_S:Vector2i(0,1),KEY_Q:Vector2i(-1,0),KEY_D:Vector2i(1,0)},
    "QWERTY":{KEY_W:Vector2i(0,-1),KEY_S:Vector2i(0,1),KEY_A:Vector2i(-1,0),KEY_D:Vector2i(1,0)}
}

var etat := Etat.new()
var racine: Control
var affichage
var telephone
var ecran: Control
var nom_ecran := ""
var _repete := 0.0          ## répétition du stick dans les menus
var _sens := Vector2i.ZERO

func _ready() -> void:
    racine = Control.new()
    racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(racine)
    racine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    affichage = Affichage.new()
    affichage.etat = etat
    racine.add_child(affichage)
    affichage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    telephone = Telephone.new()
    telephone.etat = etat
    racine.add_child(telephone)
    affichage.telephone = telephone

func ouvrir_telephone(page: String = "accueil") -> void:
    telephone.montrer(page)

func ranger_telephone() -> void:
    telephone.ranger()

func ouvrir(nom: String) -> void:
    if not ECRANS.has(nom) or not nom in etat.lire("onglets"):
        push_warning("Interface : écran absent « %s »" % nom)
        return
    fermer()
    nom_ecran = nom
    ecran = ECRANS[nom].new()
    ecran.etat = etat
    racine.add_child(ecran)
    affichage.visible = false
    VV.dans_menu = true
    _sens = Vector2i.ONE   # un stick déjà penché doit revenir au centre

func fermer() -> void:
    if ecran!=null:
        ecran.queue_free()
        racine.remove_child(ecran)
    ecran = null
    nom_ecran = ""
    affichage.visible = true
    VV.dans_menu = false

func onglet_voisin(sens: int) -> void:
    if ecran!=null:
        var ordre: Array = ORDRE.filter(func(n): return n in etat.lire("onglets"))
        ouvrir(ordre[posmod(ordre.find(nom_ecran)+sens,ordre.size())])

## À appeler depuis _unhandled_input du jeu. Retourne vrai si l'interface a consommé la touche.
func traiter(event: InputEvent) -> bool:
    if event is InputEventJoypadButton and ecran!=null:
        return _bouton(event)
    if not event is InputEventKey or not event.pressed or event.echo or ecran==null:
        return false
    var clavier: String = ["AZERTY","QWERTY"][etat.lire("reglages").clavier]
    var sens: Dictionary = FLECHES.merged(LETTRES[clavier])
    var touche: int = event.keycode
    if touche==KEY_ESCAPE:
        fermer()
    elif sens.has(touche):
        ecran.naviguer(sens[touche])
    elif touche==(KEY_A if clavier=="AZERTY" else KEY_Q):
        onglet_voisin(-1)
    elif touche==KEY_E:
        onglet_voisin(1)
    elif touche in [KEY_SPACE,KEY_ENTER]:
        _valider()
    elif touche in [KEY_X,KEY_F] and ecran.has_method("action"):
        ecran.action(touche,demande)
    else:
        return false
    return true

func _valider() -> void:
    if ecran.has_method("demander"):
        ecran.demander(demande)
    else:
        demande.emit(nom_ecran,ecran.get("choix"))

const CROIX := {JOY_BUTTON_DPAD_UP:Vector2i(0,-1),JOY_BUTTON_DPAD_DOWN:Vector2i(0,1),JOY_BUTTON_DPAD_LEFT:Vector2i(-1,0),JOY_BUTTON_DPAD_RIGHT:Vector2i(1,0)}

## Boutons fixes dans les menus : bas valide, droite revient, LB et RB changent d'onglet.
func _bouton(event: InputEventJoypadButton) -> bool:
    if not event.pressed:
        return true
    match event.button_index:
        JOY_BUTTON_A: _valider()
        JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK: fermer()
        JOY_BUTTON_LEFT_SHOULDER: onglet_voisin(-1)
        JOY_BUTTON_RIGHT_SHOULDER: onglet_voisin(1)
        JOY_BUTTON_X, JOY_BUTTON_Y:
            if ecran.has_method("action"):
                ecran.action(KEY_X if event.button_index==JOY_BUTTON_X else KEY_F,demande)
        _:
            if CROIX.has(event.button_index):
                ecran.naviguer(CROIX[event.button_index])
    return true

## Stick gauche dans les menus : un pas, puis une répétition tant qu'il reste penché.
func incliner(stick: Vector2, delta: float) -> void:
    if ecran==null:
        return
    var sens := Vector2i.ZERO
    if stick.length()>.6:
        sens = Vector2i(int(signf(stick.x)),0) if absf(stick.x)>absf(stick.y) else Vector2i(0,int(signf(stick.y)))
    if _sens==Vector2i.ONE and sens!=Vector2i.ZERO:
        return
    _repete -= delta
    if sens!=Vector2i.ZERO and (sens!=_sens or _repete<=0.0):
        _repete = .4 if sens!=_sens else .13
        ecran.naviguer(sens)
    _sens = sens
