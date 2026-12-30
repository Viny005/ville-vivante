extends SceneTree
## --script res://residents/test_habitues.gd -- --jouer puis B, E et Espace.
const Habitues = preload("res://residents/habitues.gd")
const Registre = preload("res://reglages/registre.gd")
var erreurs := 0

class Quartier extends Node:
    var residents := {"sim":Habitues.Simulation.new()}
    var configuration := {"data":{"modules":Registre.defaults()}}
    var player_index := 0
    var ui := preload("res://interface/interface.gd").new()

    func game_minute() -> int:
        return 600

    func _ready() -> void:
        add_child(ui)

func verifier(ok: bool, detail: String) -> void:
    if not ok:
        erreurs += 1
        push_error(detail)

func _initialize() -> void:
    lancer.call_deferred()

func lancer() -> void:
    Habitues.Reglages.inscrire()
    var ville
    if "--jouer" in OS.get_cmdline_user_args():
        ville = load("res://main.tscn").instantiate()
    else:
        ville = Quartier.new()
        verifier(ville.residents.sim.setup(), "Simulation")
    root.add_child(ville)
    current_scene = ville
    var h := Habitues.new()
    ville.add_child(h)
    if "--jouer" in OS.get_cmdline_user_args():
        return
    await physics_frame
    verifier(h.ids.size() == 12, "Douze adultes distincts à Akwa")
    var modules := Registre.defaults()
    verifier(Registre.valider(modules) == "", "Textes F2")
    modules.habitues.radio0 = "Poste à piles"
    var copie := Registre.normaliser(JSON.parse_string(JSON.stringify(modules)))
    verifier(copie.habitues.radio0 == "Poste à piles", "Aller-retour JSON")
    modules.habitues.radio1 = modules.habitues.radio0
    verifier(Registre.valider(modules) != "", "Doublon F2")
    ville.configuration.data.modules.habitues = copie.habitues
    verifier(h.appeler(-1, 600, 0) == "", "Inconnu")
    var vus := {}
    for id in h.ids:
        for minute in [1140, 2040, 2220]:
            var indice := h.appeler(id, minute, 1)
            verifier(indice != "" and not vus.has(indice), "Indice unique %s à %s" % [id, minute])
            vus[indice] = true
            verifier(h.appeler(id, minute + 1441, 1) == "", "Déjà entendu")
    verifier(vus.size() == 36 and vus.has("Poste à piles"), "36 indices modifiables")
    ville.ui.ouvrir("Gens")
    var espace := InputEventKey.new()
    espace.pressed = true
    espace.keycode = KEY_SPACE
    ville.ui.traiter(espace)
    ville.ui.traiter(espace)
    await process_frame
    var gens: Array = ville.ui.etat.lire("gens")
    verifier(gens.size() == 13 and gens[1].memoire.size() == 1, "Appel Gens distinct par joueur")
    ville.ui.fermer()
    h.actualiser()
    verifier(ville.ui.etat.lire("gens")[1].memoire == gens[1].memoire, "Relecture")
    var sauvegarde: Dictionary = JSON.parse_string(JSON.stringify(h.exporter()))
    var reprise := Habitues.new()
    h.free()
    ville.add_child(reprise)
    verifier(reprise.restaurer(sauvegarde), "Reprise du carnet JSON")
    verifier(reprise.exporter() == sauvegarde, "Tous les indices conservés")
    var premier := reprise.ids[0]
    verifier(reprise.appeler(premier, 2040, 0) == "", "Pas de répétition après reprise")
    sauvegarde.indices.append(sauvegarde.indices[0])
    verifier(not reprise.restaurer(sauvegarde), "Refuser une sauvegarde avec doublon")
    verifier(reprise.exporter().indices.size() == 37, "Rejet sans perte")
    var contacts := [gens[0], {"nom":"Contact", "lien":2, "x":12, "z":30}]
    ville.ui.etat.definir({"gens":contacts})
    reprise.actualiser()
    reprise.actualiser()
    var liste: Array = ville.ui.etat.lire("gens")
    verifier(liste.size() == 14 and liste[1] == contacts[1], "Contacts conservés sans doublon")
    ville.player_index = 2
    ville.ui.demande.emit("Gens", 1)
    verifier(not reprise.notes.has(2), "Appel du contact existant ignoré")
    ville.ui.demande.emit("Gens", 2)
    verifier(ville.ui.etat.lire("gens")[2].memoire == ["Poste à piles"], "Appel après décalage")
    print("T-181 erreurs = ", erreurs)
    quit(1 if erreurs else 0)
