extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_metiers.gd -- --verify
## Part de femmes par métier, moto-taxis et chantier visibles à Akwa.
const Sim = preload("res://residents/resident_sim.gd")
const Settings = preload("res://reglages/metiers.gd")
const Schema = preload("res://reglages/schema.gd")
const DAY := 1440
var passed := 0
var failed := 0

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func run() -> void:
    settings()
    shares()
    saves()
    await street()
    print("BILAN MÉTIERS ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func settings() -> void:
    var values := Settings.defaults()
    check(preload("res://reglages/registre.gd").defaults().has(Settings.CLE), "F2 expose le module des métiers")
    check(Schema.valider(Settings.schema(), values).is_empty() and Schema.normaliser(Settings.schema(), values, values).recursive_equal(values, 8), "les réglages F2 sont décrits et acceptés")
    check(values.metiers.all(func(item): return item.femmes > 0.0 and item.femmes < 1.0), "aucun métier n'est fermé à personne")
    var sample := values.duplicate(true)
    var row: Dictionary = sample.metiers.filter(func(item): return item.id == "mototaxi")[0]
    row.akwa = 0.0
    for limit in [0.0, 1.0]:
        row.femmes = limit
        var path := []
        check(not Schema.valider(Settings.schema(), sample, path).is_empty() and path == ["metiers", "mototaxi", "femmes"], "part interdite refusée : %s" % limit)
    row.femmes = .375
    check(Schema.valider(Settings.schema(), sample).is_empty(), "37,5 % de femmes et 0 % de placement acceptés")
    var sim := Sim.new()
    sim.setup(20)
    var ids: Array = values.metiers.map(func(item): return item.id)
    check(sim.town.routines.metiers.keys().all(func(job): return job in ids or job in ["eleve", "retraite"]), "chaque métier a son réglage")

func shares() -> void:
    var sim := Sim.new()
    sim.setup(6000)
    var count := {}
    var women := {}
    for r in sim.town.residents:
        count[r.metier] = int(count.get(r.metier, 0))+1
        women[r.metier] = int(women.get(r.metier, 0))+(1 if r.corps == "f" else 0)
    var far := []
    for item in Settings.defaults().metiers:
        # Quatre écarts types : l'écart normal d'un tirage, pas plus.
        var n := float(count.get(item.id, 0))
        if n == 0.0 or absf(women[item.id]/n-item.femmes) > 4.0*sqrt(item.femmes*(1.0-item.femmes)/n):
            far.append("%s %d/%d" % [item.id, women.get(item.id, 0), n])
    check(far.is_empty(), "sur 6 000 habitants, chaque métier suit sa part de femmes %s" % [far])
    var all: int = sim.town.residents.filter(func(r): return r.corps == "f").size()
    check(all > 6000*.42 and all < 6000*.58, "la ville garde autant de femmes que d'hommes, à peu près (%d sur 6 000)" % all)
    check(int(women.mototaxi) > 0 and int(women.macon) > 0, "des femmes conduisent des motos-taxis et maçonnent")

func saves() -> void:
    var sim := Sim.new()
    sim.town.jobs = Settings.defaults().metiers.duplicate(true)
    for item in sim.town.jobs:
        item.femmes = .5
        item.akwa = 0.0
    sim.setup(300)
    var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.snapshot()))
    if not saved.has("metiers"):
        check(false, "La sauvegarde doit inclure les métiers")
        return
    var again := Sim.new()
    again.setup(300)
    check(str(again.town.residents) != str(sim.town.residents), "régler les métiers change la ville au prochain lancement")
    check(again.restore(saved) and str(again.town.residents) == str(sim.town.residents), "une partie reprise garde ses habitants")
    var before := Sim.new()
    before.town.jobs = []
    before.setup(300)
    for limit in [0.0, 1.0]:
        var invalid := saved.duplicate(true)
        invalid.metiers[0].femmes = limit
        check(not again.restore(invalid) and str(again.town.residents) == str(sim.town.residents), "reprise refusée sans changement pour la part %s" % limit)
    saved.erase("metiers")
    check(again.restore(saved) and str(again.town.residents) == str(before.town.residents), "un instantané antérieur retrouve ses habitants d'origine")
    var kept := str(again.town.residents)
    saved.metiers = [{"id":"macon", "femmes":4.0}]
    check(not again.restore(saved) and str(again.town.residents) == kept, "des métiers invalides sont refusés sans rien changer")

## Distribution réelle du trottoir, un mardi, sans charger le décor.
func street() -> void:
    var sim := Sim.new()
    sim.setup()
    var cast = preload("res://residents/street_cast.gd").new()
    root.add_child(cast)
    var standing = preload("res://residents/standing.gd").new()
    cast.detaille = false
    var hours := {"mototaxi":0, "macon":0}
    var places := {"mototaxi":"akwa/station_moto/0", "macon":"akwa/chantier/0"}
    var actions := {"mototaxi":"attendre_client", "macon":"maconner"}
    for job in hours:
        var count := sim.town.residents.filter(func(r): return r.metier == job and r.travail == places[job]).size()
        check(count >= 3, "%s : %d personnes au même poste à Akwa" % [job, count])
    for hour in range(10, 16):
        for id in cast.cast.keys():
            cast._release(id)
        cast._present.clear()
        cast.setup(sim, standing, DAY+hour*60+20)
        for job in hours:
            for id in cast.cast:
                var state: Dictionary = cast._present[id]
                if cast.sim.resident(id).metier == job and state.lieu == places[job] and state.activite == actions[job]:
                    hours[job] += 1
                    break
        await physics_frame
    check(hours.mototaxi >= 4, "des moto-taxis attendent à Akwa entre 10 h et 16 h (%d heures sur 6)" % hours.mototaxi)
    check(hours.macon >= 4, "des maçons travaillent à Akwa entre 10 h et 16 h (%d heures sur 6)" % hours.macon)
