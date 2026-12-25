extends RefCounted
## Profils de demande et événements fictifs, réglables par zone.
## Les taux ne constituent pas une estimation statistique de Douala.
const DAY := 1440
const PROFILES := {
    "bureaux":{"label":"Bureaux","base_flow":0.30,"rush_flow":0.92,"open_min":420,"close_min":1140},
    "commerces":{"label":"Commerces","base_flow":0.52,"rush_flow":0.82,"open_min":480,"close_min":1200},
    "cour":{"label":"Habitat","base_flow":0.22,"rush_flow":0.62,"open_min":360,"close_min":1260}
}
var events: Array[Dictionary] = []
var weather: Dictionary = {"rain":0.0,"wetness":0.0,"traffic_factor":1.0}

func sector(position: Vector3) -> String:
    if position.z < -28:
        return "bureaux"
    if position.z > 27:
        return "cour"
    return "commerces"

func schedule_event(zone: String, kind: String, start: int, duration: int) -> bool:
    if not PROFILES.has(zone) or kind not in ["power","water","road"] or start<0 or duration<1 or duration>DAY*2:
        return false
    events.append({"zone":zone,"kind":kind,"start":start,"end":start+duration})
    return true

func active(zone: String, kind: String, minute: int) -> bool:
    for event in events:
        if event.zone==zone and event.kind==kind and minute>=event.start and minute<event.end:
            return true
    return false

func conditions(zone: String, minute: int) -> Dictionary:
    if not PROFILES.has(zone) or minute<0:
        return {}
    var profile: Dictionary = PROFILES[zone]
    var t := minute % DAY
    var rush := (t>=420 and t<540) or (t>=990 and t<1140)
    var flow: float = profile.rush_flow if rush else profile.base_flow
    if t<360 or t>=1320:
        flow *= .3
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
