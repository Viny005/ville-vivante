extends RefCounted
## Recherches policières, de 0 à 5. Ne monte que si quelqu'un a appelé.
## Ne sait rien de la réputation ni de la foule : standing.gd relie les trois.
const Settings = preload("res://reglages/consequences.gd")

var settings: Dictionary = Settings.defaults()
var level := 0
var last_change := 0
var motive := ""
var pending: Array[Dictionary] = []

func info() -> Dictionary:
    return settings.police[level]

## Un témoin appelle : l'alerte part après un délai en minutes de jeu.
func report(kind: String, gravity: int, witness: int, minute: int, delay: int = 8) -> bool:
    if gravity < 1 or gravity > 4 or minute < 0 or delay < 0:
        return false
    pending.append({"type":kind, "gravite":gravity, "temoin":witness, "echeance":minute+delay})
    return true

## Les faits légers plafonnent bas : bousculer dix personnes ne mène jamais à 5.
func escalate(gravity: int, minute: int, kind: String = "") -> void:
    var cap := mini(5, gravity+1)
    if level < cap:
        level = mini(cap, maxi(gravity, level+1))
        motive = kind
    last_change = minute

func calm_needed(ease: float = 1.0) -> int:
    return maxi(1, roundi(float(info().calme_min)*ease)) if level > 0 else 0

## Chaque niveau finit par retomber, y compris 4 et 5, sans nouvel incident.
func tick(minute: int, ease: float = 1.0) -> void:
    pending.sort_custom(func(a, b): return a.echeance < b.echeance)
    while not pending.is_empty() and int(pending[0].echeance) <= minute:
        var alert: Dictionary = pending.pop_front()
        _cool(int(alert.echeance), ease)
        escalate(int(alert.gravite), int(alert.echeance), str(alert.type))
    _cool(minute, ease)

func _cool(minute: int, ease: float) -> void:
    while level > 0 and minute-last_change >= calm_needed(ease):
        last_change += calm_needed(ease)
        level -= 1
    if level == 0:
        motive = ""

## Reconnu par une patrouille : le calme attend, sans repartir de zéro.
func hold(minutes: int, minute: int) -> void:
    if level > 0:
        last_change = maxi(last_change, mini(minute, last_change+minutes))

func step(method: String, at_level: int) -> Dictionary:
    for item in settings.demarches:
        if item.methode == method and int(item.niveau) == at_level:
            return item
    return {}

func worst_pending() -> int:
    var worst := 0
    for alert in pending:
        worst = maxi(worst, int(alert.gravite))
    return worst

## Fixe le niveau après une démarche. Les alertes plus légères tombent.
func settle(new_level: int, minute: int, cleared_gravity: int = 4) -> void:
    pending = pending.filter(func(a): return int(a.gravite) > cleared_gravity)
    level = clampi(new_level, 0, level)
    last_change = minute
    if level == 0:
        motive = ""

func snapshot() -> Dictionary:
    return {"niveau":level, "depuis":last_change, "motif":motive, "alertes":pending.duplicate(true)}

static func readable(data: Dictionary) -> bool:
    if not _number(data.get("niveau")) or not _number(data.get("depuis")) or not data.get("motif") is String or not data.get("alertes") is Array:
        return false
    if int(data.niveau) < 0 or int(data.niveau) > 5 or int(data.depuis) < 0 or data.alertes.size() > 200:
        return false
    for item in data.alertes:
        if not item is Dictionary or not item.get("type") is String or not _number(item.get("gravite")) or not _number(item.get("temoin")) or not _number(item.get("echeance")):
            return false
        if int(item.gravite) < 1 or int(item.gravite) > 4:
            return false
    return true

func restore(data: Dictionary) -> bool:
    if not readable(data):
        return false
    level = int(data.niveau)
    last_change = int(data.depuis)
    motive = data.motif
    pending.clear()
    for item in data.alertes:
        pending.append({"type":item.type, "gravite":int(item.gravite), "temoin":int(item.temoin), "echeance":int(item.echeance)})
    return true

static func _number(value) -> bool:
    return (value is int or value is float) and is_finite(value)
