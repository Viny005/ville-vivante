extends RefCounted
## Rencontres facultatives et originales. L'horloge est en minutes virtuelles
## absolues (jour 0 = lundi fictif). Les fréquences sont des réglages de jeu.
const DAY := 1440
const PROBE_GAP := 15
const GLOBAL_GAP := 120
const SPEAKER_GAP := 720
const OFFER_DURATION := 5
const CATALOG := [
    {"id":"bureau_direction","zone":"bureaux","start":420,"end":1120,"gap":DAY,"chance":.26,
        "line":"Excuse-moi, la tour vitrée, c'est bien par ici ?",
        "accept":"Ah, je vois. Merci pour l'indication !","decline":"Pas de souci, je vais demander plus loin."},
    {"id":"service_jour","zone":"commerces","start":480,"end":1080,"gap":DAY,"chance":.25,"open":true,
        "line":"Tu cherches quelqu'un pour réparer ton sac ? Il y a un atelier près du portail.",
        "accept":"Passe un peu plus tard, ils sont encore là normalement.","decline":"D'accord, bonne journée."},
    {"id":"salut_soir","zone":"cour","start":1020,"end":1380,"gap":DAY*2,"chance":.28,
        "line":"On se retrouve parfois pour discuter vers le snack. Tu connais le coin ?",
        "accept":"Ah, sympa ! À une prochaine, alors.","decline":"Tranquille, passe une bonne soirée."},
    {"id":"retour_nuit","zone":"commerces","start":1200,"end":120,"gap":DAY,"chance":.22,
        "line":"Bonsoir ! Tu attends aussi un taxi ? Il y en passe encore quelques-uns.",
        "accept":"D'accord, on verra bien. Bonne route !","decline":"Pas de problème, bonne nuit."},
    {"id":"rue_sombre","zone":"cour","start":1200,"end":330,"gap":DAY*3,"chance":.32,"dark":true,
        "line":"Bonsoir ! Tu as vu, ici on voit à peine le trottoir. Ça va de ton côté ?",
        "accept":"Tant mieux. Je continue par ici, merci.","decline":"D'accord, fais bonne route."},
    {"id":"livraison_weekend","zone":"commerces","start":480,"end":720,"days":[5,6],"gap":DAY*7,"chance":.35,
        "line":"On prépare une livraison exceptionnelle ce matin. Tu sais si le passage est libre ?",
        "accept":"Merci, je vais prévenir mon collègue.","decline":"Pas grave, je vais regarder."},
    {"id":"dernier_jour","zone":"cour","start":540,"end":1080,"gap":DAY,"chance":.07,"unique":true,
        "line":"Je quitte le quartier demain. Ça fait drôle de dire au revoir à tout le monde.",
        "accept":"Merci de m'avoir écouté. Je te souhaite le meilleur.","decline":"Je comprends. Bonne continuation."}
]
var catalog: Array
var pending: Dictionary = {}
var history: Dictionary = {}
var speaker_next: Dictionary = {}
var probe_gap := PROBE_GAP
var global_gap := GLOBAL_GAP
var speaker_gap := SPEAKER_GAP
var next_probe := -1
var next_global := 0
var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = -1, definitions: Array = []) -> void:
    catalog = CATALOG.duplicate(true) if definitions.is_empty() else definitions.duplicate(true)
    if seed_value<0:
        _rng.randomize()
    else:
        _rng.seed = seed_value

func definition(id: String) -> Dictionary:
    for event in catalog:
        if event.id==id:
            return event
    return {}

func eligible(event: Dictionary, minute: int, zone: String, context: Dictionary) -> bool:
    if minute<0 or not event.get("enabled",true) or event.zone!=zone:
        return false
    var t := minute % DAY
    var hours: bool = (t>=event.start and t<event.end) if event.start<event.end else (t>=event.start or t<event.end)
    if not hours or (event.has("days") and int(minute/DAY)%7 not in event.days):
        return false
    if event.get("dark",false) and not context.get("dark",false):
        return false
    if event.get("open",false) and not context.get("open",false):
        return false
    var previous: Dictionary = history.get(event.id,{})
    if not previous.is_empty() and (event.get("unique",false) or minute<int(previous.minute)+int(event.gap)):
        return false
    return true

func probe_due(minute: int) -> bool:
    return pending.is_empty() and minute>=next_probe and minute>=next_global

func consider(minute: int, zone: String, context: Dictionary, speaker: String, owner: int) -> Dictionary:
    if minute<0 or owner<0 or not probe_due(minute):
        return {}
    if next_probe<0:
        # Ne pas interpeller dès l'apparition du joueur.
        next_probe = minute+probe_gap
        return {}
    next_probe = minute+probe_gap
    if speaker.is_empty() or minute<int(speaker_next.get(speaker,0)):
        return {}
    var candidates: Array = []
    for event in catalog:
        if eligible(event,minute,zone,context):
            candidates.append(event)
    if candidates.is_empty():
        return {}
    # Un seul tirage par créneau, et pas de rattrapage si l'horloge saute.
    var selected: Dictionary = candidates[_rng.randi_range(0,candidates.size()-1)]
    if _rng.randf()>=float(selected.chance):
        return {}
    pending = {"id":selected.id,"speaker":speaker,"owner":owner,"line":selected.line,
        "offered":minute,"expires":minute+OFFER_DURATION}
    # Une scène unique est consommée lorsqu'elle est effectivement proposée.
    history[selected.id] = {"minute":minute,"outcome":"offered","speaker":speaker,"owner":owner}
    next_global = minute+global_gap
    speaker_next[speaker] = minute+speaker_gap
    return pending.duplicate()

func settle(outcome: String) -> Dictionary:
    if pending.is_empty() or outcome not in ["accepted","declined","ignored"]:
        return {}
    var id: String = pending.id
    history[id].outcome = outcome
    var result := pending.duplicate()
    result["outcome"] = outcome
    var event := definition(id)
    result["reply"] = event.accept if outcome=="accepted" else event.decline if outcome=="declined" else ""
    pending = {}
    return result

func expire(minute: int, owner: int, still_near: bool) -> bool:
    if pending.is_empty():
        return false
    if minute>=int(pending.expires) or owner!=int(pending.owner) or not still_near:
        settle("ignored")
        return true
    return false

func respond(outcome: String, minute: int, owner: int, still_near: bool) -> Dictionary:
    if pending.is_empty() or owner!=int(pending.owner) or outcome not in ["accepted","declined"]:
        return {}
    if expire(minute,owner,still_near):
        return {}
    return settle(outcome)

func snapshot() -> Dictionary:
    var records := history.duplicate(true)
    # Un appel en cours n'est pas rejoué après rechargement.
    if not pending.is_empty():
        records[pending.id].outcome = "ignored"
    return {"version":1,"history":records,"speaker_next":speaker_next.duplicate(),
        "next_probe":next_probe,"next_global":next_global}

func _whole(value: Variant, minimum: int = 0) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and float(value)>=minimum and float(value)<1000000000

func restore(data: Dictionary) -> bool:
    if data.get("version")!=1 or not (data.get("history") is Dictionary) or not (data.get("speaker_next") is Dictionary):
        return false
    if not _whole(data.get("next_probe"),-1) or not _whole(data.get("next_global")):
        return false
    if data.history.size()>catalog.size() or data.speaker_next.size()>10000:
        return false
    for id in data.history:
        var record: Variant = data.history[id]
        if not (id is String) or definition(id).is_empty() or not (record is Dictionary):
            return false
        if not _whole(record.get("minute")) or not _whole(record.get("owner")) or record.get("outcome") not in ["ignored","accepted","declined"] or not (record.get("speaker") is String) or record.speaker.is_empty():
            return false
    for name in data.speaker_next:
        if not (name is String) or name.is_empty() or not _whole(data.speaker_next[name]):
            return false
    history = data.history.duplicate(true)
    speaker_next = data.speaker_next.duplicate()
    next_probe = int(data.next_probe)
    next_global = int(data.next_global)
    pending = {}
    return true
