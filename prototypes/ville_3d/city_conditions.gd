extends RefCounted
## Profils de demande et événements fictifs, réglables par zone.
## Les taux ne constituent pas une estimation statistique de Douala.
const DAY := 1440
const Routes = preload("res://reglages/routes.gd")
const PROFILES := {
    "bureaux":{"label":"Bureaux","base_flow":0.30,"rush_flow":0.92,"open_min":420,"close_min":1140},
    "commerces":{"label":"Commerces","base_flow":0.52,"rush_flow":0.82,"open_min":480,"close_min":1200},
    "cour":{"label":"Habitat","base_flow":0.22,"rush_flow":0.62,"open_min":360,"close_min":1260}
}
var events: Array[Dictionary] = []
var profiles: Dictionary = PROFILES.duplicate(true)
var peaks: Array = [[420,540],[990,1140]]
var night_flow := .3
## État des routes par secteur, lu par city.gd.
var chaussees: Array = Routes.defaults()
var weather: Dictionary = {"rain":0.0,"wetness":0.0,"traffic_factor":1.0}

func sector(position: Vector3) -> String:
    if position.z < -28:
        return "bureaux"
    if position.z > 27:
        return "cour"
    return "commerces"

## Réglages F2 : horaires, affluence et coupures programmées. Les événements
## créés par le jeu avec schedule_event() sont conservés.
func regler(donnees: Dictionary) -> void:
    for s in donnees.secteurs:
        profiles[s.id] = {"label":s.nom,"base_flow":s.calme,"rush_flow":s.pointe,"open_min":s.ouverture,"close_min":s.fermeture}
    peaks = [[donnees.pointe_matin_debut,donnees.pointe_matin_fin],[donnees.pointe_soir_debut,donnees.pointe_soir_fin]]
    night_flow = donnees.nuit
    chaussees = donnees.get("routes",Routes.defaults())
    events = events.filter(func(e): return not e.has("reglage"))
    for c in donnees.coupures:
        var debut: int = c.jour*DAY+c.debut
        if schedule_event(c.secteur,c.genre,debut,c.duree):
            events[-1]["reglage"] = c.id
            if c.chaque_semaine:
                events[-1]["period"] = DAY*7

## Fin de l'événement en cours, ou -1. Tient compte des coupures hebdomadaires.
func event_end(zone: String, kind: String, minute: int) -> int:
    for event in events:
        if event.zone!=zone or event.kind!=kind or minute<event.start:
            continue
        var ecoule: int = minute-event.start
        if event.has("period"):
            ecoule = ecoule%int(event.period)
        if ecoule<event.end-event.start:
            return minute-ecoule+event.end-event.start
    return -1

func schedule_event(zone: String, kind: String, start: int, duration: int) -> bool:
    if not PROFILES.has(zone) or kind not in ["power","water","road"] or start<0 or duration<1 or duration>DAY*2:
        return false
    events.append({"zone":zone,"kind":kind,"start":start,"end":start+duration})
    return true

func active(zone: String, kind: String, minute: int) -> bool:
    return event_end(zone,kind,minute)>=0

func conditions(zone: String, minute: int) -> Dictionary:
    if not PROFILES.has(zone) or minute<0:
        return {}
    var profile: Dictionary = profiles[zone]
    var t := minute % DAY
    var rush := peaks.any(func(p): return t>=p[0] and t<p[1])
    var flow: float = profile.rush_flow if rush else profile.base_flow
    if t<360 or t>=1320:
        flow *= night_flow
    var road := active(zone,"road",minute)
    return {
        "sector":profile.label,"rush":rush,
        "demand":clampf(flow+(.25 if road else 0.0),0,1),
        "power":not active(zone,"power",minute),
        "water":not active(zone,"water",minute),
        "open":t>=profile.open_min and t<profile.close_min,
        "road_event":road,
        "weather_speed":lerpf(1.0,clampf(float(weather.get("traffic_factor",1)),.4,1.0),
            clampf(maxf(float(weather.get("rain",0)),float(weather.get("wetness",0))*.75),0,1))
    }

func service(zone: String, minute: int, requires_power: bool, requires_water: bool, backup_power: bool = false) -> String:
    var info := conditions(zone,minute)
    if info.is_empty() or not info.open:
        return "closed"
    if requires_power and not info.power and not backup_power:
        return "power"
    if requires_water and not info.water:
        return "water"
    return "available"
