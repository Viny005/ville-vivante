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

func fermer() -> void:
    if ecran!=null:
        ecran.queue_free()
        racine.remove_child(ecran)
    ecran = null
    nom_ecran = ""
    affichage.visible = true

func onglet_voisin(sens: int) -> void:
    if ecran!=null:
        var ordre: Array = ORDRE.filter(func(n): return n in etat.lire("onglets"))
        ouvrir(ordre[posmod(ordre.find(nom_ecran)+sens,ordre.size())])

## À appeler depuis _unhandled_input du jeu. Retourne vrai si l'interface a consommé la touche.
func traiter(event: InputEvent) -> bool:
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
        if ecran.has_method("demander"):
            ecran.demander(demande)
        else:
            demande.emit(nom_ecran,ecran.get("choix"))
    else:
        return false
    return true
