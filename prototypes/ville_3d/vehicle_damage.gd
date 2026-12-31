extends RefCounted
## Dégâts de jeu originaux, localisés et déterministes. Les unités sont des
## paramètres ludiques, pas une simulation d'accident validée en laboratoire.
const ZONES := [&"front",&"rear",&"left",&"right"]
var _damage := {&"front":0.0,&"rear":0.0,&"left":0.0,&"right":0.0}

func zone_at(local_point: Vector3) -> StringName:
    # Coordonnées locales : avant +Z ; gauche/droite selon les axes du modèle.
    if absf(local_point.z)/2.18 >= absf(local_point.x)/.92:
        return &"front" if local_point.z>=0.0 else &"rear"
    return &"right" if local_point.x>=0.0 else &"left"

func level(zone: StringName) -> float:
    return float(_damage.get(zone,0.0))

func apply_impact(local_point: Vector3, intensity: float) -> bool:
    if not local_point.is_finite() or not is_finite(intensity) or intensity<.12:
        return false
    var zone := zone_at(local_point)
    var prior := level(zone)
    _damage[zone] = minf(1.0,prior+clampf(intensity,0.0,1.0)*.62)
    return level(zone)>prior

func deform(original: Vector3) -> Vector3:
    # Déformation conservatrice, calculée depuis le sommet d'origine ; aucune
    # accumulation numérique. Ne modifie pas les collisions au stade prototype.
    var front_weight := smoothstep(.70,2.18,original.z)
    var rear_weight := smoothstep(.70,2.18,-original.z)
    var side_weight := smoothstep(.24,.92,absf(original.x))
    var side_center := 1.0-smoothstep(.35,2.18,absf(original.z))
    var side := level(&"right") if original.x>=0.0 else level(&"left")
    var p := original
    p.z += .51*(level(&"rear")*rear_weight-level(&"front")*front_weight)
    p.y += .10*(level(&"front")*front_weight+level(&"rear")*rear_weight)*clampf(original.y,0.0,1.0)
    p.x -= signf(original.x)*.26*side*side_weight*side_center
    return p

func speed_factor() -> float:
    if level(&"front")>=.95:
        return 0.0
    return clampf(1.0-.65*level(&"front")-.15*(level(&"left")+level(&"right"))-.10*level(&"rear"),.15,1.0)

func snapshot() -> Dictionary:
    return _damage.duplicate()

func restore(state: Dictionary) -> bool:
    # Valider complètement avant écriture ; pas d'état partiellement importé.
    if state.size()!=ZONES.size():
        return false
    for zone in ZONES:
        var value: Variant = state.get(zone,null)
        if not (value is float or value is int) or not is_finite(float(value)) or float(value)<0.0 or float(value)>1.0:
            return false
    for zone in ZONES:
        _damage[zone] = float(state[zone])
    return true

func repair() -> void:
    for zone in ZONES:
        _damage[zone] = 0.0
