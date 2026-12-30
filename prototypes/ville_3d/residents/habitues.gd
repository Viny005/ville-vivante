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
    if rang < 0 or minute < 0 or qui < 0 or qui >= Simulation.PLAYERS:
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
    var texte: String = ville.configuration.data.modules.habitues[cle].strip_edges()
    if texte.is_empty() or texte in fiche.values():
        return ""
    fiche[moment] = texte
    return fiche[moment]

# Format indépendant des clés numériques converties en chaînes par JSON.
func exporter() -> Dictionary:
    var lignes := []
    for qui in notes:
        for id in notes[qui]:
            var rang := ids.find(id)
            for moment in notes[qui][id]:
                lignes.append([str(qui), Reglages.RECITS.keys()[rang], str(id),
                    str(moment), notes[qui][id][moment]])
    return {"graine":str(sim.town.seed_value), "indices":lignes}

func restaurer(data: Dictionary) -> bool:
    if data.get("graine") != str(sim.town.seed_value) or not data.get("indices") is Array:
        return false
    var copie := {}
    for ligne in data.indices:
        if not ligne is Array or ligne.size() != 5:
            return false
        var rang := Reglages.RECITS.keys().find(ligne[1])
        if rang < 0 or rang >= ids.size() or ligne[2] != str(ids[rang]):
            return false
        if not ligne[0] is String or not ligne[3] is String or not ligne[4] is String:
            return false
        var qui := int(ligne[0])
        var moment := int(ligne[3])
        if qui < 0 or qui >= Simulation.PLAYERS or str(qui) != ligne[0]:
            return false
        if moment < 0 or moment >= HEURES.size() or str(moment) != ligne[3]:
            return false
        var fiche: Dictionary = copie.get_or_add(qui, {}).get_or_add(ids[rang], {})
        if fiche.has(moment) or ligne[4].strip_edges().is_empty() or ligne[4] in fiche.values():
            return false
        fiche[moment] = ligne[4]
    notes = copie
    actualiser()
    return true

func _demande(action: String, choix: Variant) -> void:
    if action != "Gens" or not choix is int:
        return
    var gens: Array = ville.ui.etat.lire("gens")
    if choix > 0 and choix < gens.size() and gens[choix].has("habitue_id"):
        appeler(gens[choix].habitue_id, ville.game_minute(), ville.player_index)
        actualiser()

func _process(_delta: float) -> void:
    if ville.ui.nom_ecran != "Gens":
        dernier = Vector2i(-1, -1)
        return
    if dernier != Vector2i(ville.game_minute(), ville.player_index):
        actualiser()
    var t: Dictionary = ville.configuration.data.modules.habitues
    var gens: Array = ville.ui.etat.lire("gens")
    var choix: int = ville.ui.ecran.choix
    if choix > 0 and choix < gens.size() and gens[choix].has("habitue_id"):
        if not ville.ui.ecran.has_meta("aides_contacts"):
            ville.ui.ecran.set_meta("aides_contacts", ville.ui.ecran.aides)
        ville.ui.ecran.aides = [["Espace", t.appel], ["Échap", t.retour]]
    elif ville.ui.ecran.has_meta("aides_contacts"):
        ville.ui.ecran.aides = ville.ui.ecran.get_meta("aides_contacts")

func actualiser() -> void:
    var minute: int = ville.game_minute()
    var qui: int = ville.player_index
    dernier = Vector2i(minute, qui)
    # Garder les indices des contacts utilisés par les fils de rumeur.
    var existants: Array = ville.ui.etat.lire("gens")
    var gens := existants.filter(func(g): return not g.has("habitue_id"))
    if gens.is_empty():
        gens.append({"nom":ville.ui.etat.lire("nom"), "x":-277, "z":-553, "repere_habitues":true})
    elif gens[0].has("repere_habitues"):
        gens[0] = gens[0].duplicate()
        gens[0].nom = ville.ui.etat.lire("nom")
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
        gens.append({"habitue_id":id, "nom":sim.resident(id).prenom, "lien":lien, "memoire":lignes,
            "role":t.fini if manque.is_empty() else t.appel + " · " + " / ".join(manque),
            "ou":quartier.nom + " · " + etat.nom,
            "x":-277 + (quartier.lon - quartiers.akwa.lon) * 111000,
            "z":-553 - (quartier.lat - quartiers.akwa.lat) * 110600})
    ville.ui.etat.definir({"gens":gens})
