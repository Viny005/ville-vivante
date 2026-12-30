extends RefCounted
## Habitants fictifs générés à partir d'une graine : même graine, même ville.
## Rien ici ne dépend du rendu. Les proportions sont des réglages de jeu.
const DATA_DIR := "res://residents/data/"
const Jobs = preload("res://reglages/metiers.gd")
const TRAITS := ["sociabilite", "courage", "solidarite", "patience", "energie", "calme", "ponctualite"]

var routines: Dictionary
var activities: Dictionary
var social: Dictionary
var residents: Array[Dictionary] = []
var links: Array[Dictionary] = []   # habitant -> {autre_id: {"lien", "affinite"}}
var seed_value := 0
## Réglages F2 lus par generate(). Vide : les règles d'avant ces réglages, pour
## retrouver les mêmes habitants dans une ancienne partie.
var jobs: Array = Jobs.defaults().metiers
var _jobs := {}

func load_data() -> bool:
    routines = _json("routines.json")
    activities = _json("activities.json").get("activites", {})
    if activities.has("maconner"):
        activities.maconner.dehors = true
        activities.maconner.pluie = "abriter"
    social = _json("social.json")
    return not routines.is_empty() and not activities.is_empty() and not social.is_empty()

static func _json(file: String) -> Dictionary:
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR+file))
    return parsed if parsed is Dictionary else {}

## Tirage stable dans [0, 1[, indépendant de l'ordre des appels.
static func roll(a: int, b: int, c: int = 0, d: int = 0) -> float:
    var h := 2166136261
    for value in [a, b, c, d]:
        h = ((h ^ (value & 0xffffffff)) * 16777619) & 0xffffffff
        h = ((h ^ (h >> 15)) * 2246822519) & 0xffffffff
    h ^= h >> 13
    return float(h & 0xffffffff) / 4294967296.0

static func minutes(text: String) -> int:
    var parts := text.split(":")
    return int(parts[0])*60+int(parts[1])

func generate(count: int, seed_number: int) -> void:
    seed_value = seed_number
    _jobs.clear()
    for item in jobs:
        _jobs[item.id] = item
    residents.clear()
    links.clear()
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_number
    var home_draw := _weights(routines.quartiers, "habitat")
    var job_draw := _weights(routines.metiers, "poids")
    var household := 0
    while residents.size() < count:
        _household(rng, household, home_draw, job_draw, count)
        household += 1
    _weave(rng)

func _weights(source: Dictionary, field: String) -> Dictionary:
    var keys: Array[String] = []
    var sums: Array[float] = []
    var total := 0.0
    for key in source:
        var weight := float(source[key][field])
        if weight > 0.0:
            total += weight
            keys.append(key)
            sums.append(total)
    return {"keys":keys, "sums":sums, "total":total}

func _draw(rng: RandomNumberGenerator, table: Dictionary) -> String:
    var value := rng.randf()*float(table.total)
    for i in table.sums.size():
        if value < table.sums[i]:
            return table.keys[i]
    return table.keys[-1]

func _household(rng: RandomNumberGenerator, household: int, home_draw: Dictionary, job_draw: Dictionary, limit: int) -> void:
    var district := _draw(rng, home_draw)
    var span: Array = routines.quartiers[district].niveau
    var level := rng.randi_range(int(span[0]), int(span[1]))
    var home := "%s/domicile/%d" % [district, household]
    var first := residents.size()
    var faith := rng.randf()
    var worship := "dimanche" if faith < .6 else "vendredi" if faith < .8 else "aucun"
    var adults := 1 if rng.randf() < .35 else 2
    for _i in adults:
        _resident(rng, household, district, home, level, _job_for(rng, job_draw, level), 20, 58)
    if rng.randf() < .12:
        _resident(rng, household, district, home, level, "retraite", 61, 82)
    if adults == 2 or rng.randf() < .4:
        for _i in rng.randi_range(0, 2):
            _resident(rng, household, district, home, level, "eleve", 7, 17)
    for i in range(first, residents.size()):
        residents[i].culte = worship
    while residents.size() > limit:
        residents.pop_back()
        links.pop_back()
    for a in range(first, residents.size()):
        for b in range(a+1, residents.size()):
            var couple: bool = b == first+1 and adults == 2 and not residents[a].mineur and not residents[b].mineur
            connect_pair(a, b, "couple" if couple else "famille", rng.randf_range(55, 90))

## Le niveau de vie du foyer reste compatible avec le métier, quand c'est possible.
func _job_for(rng: RandomNumberGenerator, table: Dictionary, level: int) -> String:
    var job := ""
    for _try in 8:
        job = _draw(rng, table)
        var span: Array = routines.metiers[job].niveau
        if level >= int(span[0]) and level <= int(span[1]):
            break
    return job

func _resident(rng: RandomNumberGenerator, household: int, district: String, home: String, level: int, job: String, age_min: int, age_max: int) -> void:
    var info: Dictionary = routines.metiers[job]
    var rule: Dictionary = _jobs.get(job, {})
    var body := "f" if rng.randf() < float(rule.get("femmes", .5)) else "h"
    var age := rng.randi_range(age_min, 32 if job == "etudiant" else age_max)
    var where: String = info.ou
    var work_district := district
    if routines.zones_travail.has(where):
        var options: Array = routines.zones_travail[where]
        work_district = options[rng.randi_range(0, options.size()-1)]
    var names: Array = social.prenoms[body]
    var character := {}
    for key in TRAITS:
        character[key] = clampf(rng.randfn(.5, .2), 0.0, 1.0)
    # Conserver la séquence historique des tirages pour les anciennes parties.
    var first_name: String = names[rng.randi_range(0, names.size()-1)]
    var work := "%s/%s/" % [work_district, info.travail]
    var spot := rng.randi_range(0, maxi(0, int(routines.lieux[info.travail])-1))
    # Tirage à part : régler Akwa ne change ni l'âge, ni le foyer, ni les autres.
    if roll(seed_value, residents.size(), 95) < float(rule.get("akwa", 0.0)):
        work = "akwa/%s/" % info.travail
        spot = 0   # la même station, le même chantier : on s'y retrouve
    residents.append({
        "id":residents.size(), "prenom":first_name, "corps":body, "age":age,
        "metier":job, "mineur":bool(info.get("mineur", false)), "niveau":level, "foyer":household,
        "quartier":district, "domicile":home,
        "travail":work+str(spot),
        "traits":character
    })
    links.append({})

func connect_pair(a: int, b: int, kind: String, affinity: float) -> void:
    if a == b or links[a].has(b):
        return
    # Un même enregistrement des deux côtés : la relation reste symétrique.
    var link := {"lien":kind, "affinite":clampf(affinity, -100, 100)}
    links[a][b] = link
    links[b][a] = link

func _weave(rng: RandomNumberGenerator) -> void:
    var by_work := {}
    var by_home := {}
    for r in residents:
        if r.mineur:
            continue
        by_work.get_or_add(r.travail, []).append(r.id)
        by_home.get_or_add(r.quartier, []).append(r.id)
    for r in residents:
        if r.mineur:
            continue
        var around: Array = by_home[r.quartier]
        var colleagues: Array = by_work[r.travail]
        for _i in 1+int(float(r.traits.sociabilite)*4.0):
            connect_pair(r.id, around[rng.randi_range(0, around.size()-1)], "voisin", rng.randf_range(5, 65))
        for _i in 2:
            connect_pair(r.id, colleagues[rng.randi_range(0, colleagues.size()-1)], "collegue", rng.randf_range(0, 60))
        # Un ami hors du quartier relie les secteurs entre eux.
        var other: Dictionary = residents[rng.randi_range(0, residents.size()-1)]
        if not other.mineur and rng.randf() < .6:
            connect_pair(r.id, other.id, "ami", rng.randf_range(30, 80))
