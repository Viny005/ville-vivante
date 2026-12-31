extends RefCounted
## Réaction de la population, de 0 à 5, quartier par quartier.
## Immédiate et courte : elle suit ce que la rue vient de voir, pas un dossier.
const Settings = preload("res://reglages/consequences.gd")

var settings: Dictionary = Settings.defaults()
var districts := {}     # quartier -> {"niveau", "depuis", "motif"}

func level(district: String) -> int:
    return int(districts[district].niveau) if districts.has(district) else 0

func info(district: String) -> Dictionary:
    return settings.population[level(district)]

func stir(district: String, strength: int, kind: String, minute: int) -> void:
    if strength < 1 or district.is_empty():
        return
    var now := level(district)
    var cap := mini(5, strength+1)
    if now < cap:
        now = mini(cap, maxi(strength, now+1))
    districts[district] = {"niveau":now, "depuis":minute, "motif":kind}

func soothe(district: String, steps: int, minute: int) -> void:
    if districts.has(district):
        districts[district].niveau = maxi(0, level(district)-steps)
        districts[district].depuis = minute
        _forget(district)

func calm_needed(district: String, ease: float) -> int:
    return maxi(1, roundi(float(info(district).calme_min)*ease))

## floors : niveau plancher par quartier, tant qu'une recherche ou une très
## mauvaise réputation entretient la méfiance.
func tick(minute: int, eases: Dictionary, floors: Dictionary, cause: String = "recherche") -> void:
    for district in floors:
        if level(district) < int(floors[district]):
            districts[district] = {"niveau":int(floors[district]), "depuis":minute, "motif":cause}
    for district in districts.keys():
        var floor_level := int(floors.get(district, 0))
        while level(district) > floor_level and minute-int(districts[district].depuis) >= calm_needed(district, float(eases.get(district, 1.0))):
            districts[district].depuis = int(districts[district].depuis)+calm_needed(district, float(eases.get(district, 1.0)))
            districts[district].niveau = level(district)-1
        _forget(district)

func _forget(district: String) -> void:
    if level(district) == 0:
        districts.erase(district)

func snapshot() -> Dictionary:
    return districts.duplicate(true)

static func readable(data) -> bool:
    if not data is Dictionary or data.size() > 200:
        return false
    for key in data:
        var item = data[key]
        if not key is String or not item is Dictionary or not item.get("motif") is String:
            return false
        for field in ["niveau", "depuis"]:
            if not (item.get(field) is int or item.get(field) is float) or not is_finite(item[field]) or item[field] < 0:
                return false
        if int(item.niveau) > 5:
            return false
    return true

func restore(data: Dictionary) -> bool:
    if not readable(data):
        return false
    districts.clear()
    for key in data:
        districts[key] = {"niveau":int(data[key].niveau), "depuis":int(data[key].depuis), "motif":data[key].motif}
    return true
