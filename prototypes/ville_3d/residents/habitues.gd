extends Node
## Inscrire les réglages avant de créer le monde, puis lui ajouter ce nœud.
const Reglages = preload("res://reglages/habitues.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const HEURES := [6, 12, 18]
var ville
var sim: Simulation
var ids: Array[int] = []
var notes := {} # protagoniste -> habitant -> créneau -> texte entendu
var dernier := Vector2i(-1, -1)

func _ready() -> void:
    ville = get_parent()
    sim = ville.residents.sim
    var noms := {}
    for id in sim.size():
        var personne := sim.resident(id)
        if personne.quartier != "akwa" or personne.mineur or noms.has(personne.prenom):
            continue
        ids.append(id)
        noms[personne.prenom] = true
        if ids.size() == Reglages.RECITS.size():
            break
    if ids.is_empty():
        set_process(false)
        return
    var onglets: Array = ville.ui.etat.lire("onglets").duplicate()
    if "Gens" not in onglets:
        onglets.append("Gens")
    ville.ui.etat.definir({"onglets":onglets})
    ville.ui.demande.connect(_demande)
    actualiser()

static func periode(minute: int) -> int:
    var heure := posmod(minute, Simulation.DAY) / 60.0
    if heure < HEURES[0] or heure >= HEURES[2]:
        return 2
    return 0 if heure < HEURES[1] else 1

func appeler(id: int, minute: int, qui: int) -> String:
    var rang := ids.find(id)
    if rang < 0 or minute < 0:
        return ""
    var etat := sim.state_at(id, minute)
    if etat.is_empty() or etat.activite == "dormir":
        return ""
    var carnet: Dictionary = notes.get_or_add(qui, {})
    var fiche: Dictionary = carnet.get_or_add(id, {})
    var moment := periode(minute)
    if fiche.has(moment):
        return ""
    var cle: String = Reglages.RECITS.keys()[rang] + str(moment)
    fiche[moment] = ville.configuration.data.modules.habitues[cle]
    return fiche[moment]

func _demande(action: String, choix: Variant) -> void:
    if action == "Gens" and choix is int and choix > 0 and choix <= ids.size():
        appeler(ids[choix - 1], ville.game_minute(), ville.player_index)
        actualiser()

func _process(_delta: float) -> void:
    if ville.ui.nom_ecran != "Gens":
        dernier = Vector2i(-1, -1)
        return
    if dernier != Vector2i(ville.game_minute(), ville.player_index):
        actualiser()
    var t: Dictionary = ville.configuration.data.modules.habitues
    ville.ui.ecran.aides = [["Espace", t.appel], ["Échap", t.retour]]

func actualiser() -> void:
    var minute: int = ville.game_minute()
    var qui: int = ville.player_index
    dernier = Vector2i(minute, qui)
    var gens := [{"nom":ville.ui.etat.lire("nom"), "x":-277, "z":-553}]
    var quartiers: Dictionary = sim.town.routines.quartiers
    var t: Dictionary = ville.configuration.data.modules.habitues
    for id in ids:
        var etat := sim.state_at(id, minute)
        var quartier: Dictionary = quartiers[etat.lieu.get_slice("/", 0)]
        var fiche: Dictionary = notes.get(qui, {}).get(id, {})
        var lignes := []
        var manque := []
        for i in HEURES.size():
            if fiche.has(i):
                lignes.append(fiche[i])
            else:
                manque.append("%02dh" % HEURES[i])
        var avis := sim.opinion(id, floori(minute / 1440.0), qui)
        var lien := clampi(fiche.size() + signi(int(avis)), 0, 3)
        gens.append({"nom":sim.resident(id).prenom, "lien":lien, "memoire":lignes,
            "role":t.fini if manque.is_empty() else t.appel + " · " + " / ".join(manque),
            "ou":quartier.nom + " · " + etat.nom,
            "x":-277 + (quartier.lon - quartiers.akwa.lon) * 111000,
            "z":-553 - (quartier.lat - quartiers.akwa.lat) * 110600})
    ville.ui.etat.definir({"gens":gens})
