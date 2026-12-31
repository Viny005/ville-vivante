extends RefCounted
## Etats ludiques adultes non graphiques, indépendants d'une évaluation médicale.
## Un événement de jeu fournit une gravité fictive, jamais un seuil biomédical.
enum State {WELL, HURT, LIMITED, NEEDS_HELP}
var _strain := 0.0

func apply_incident(grade: int) -> bool:
    if grade<1 or grade>3:
        return false
    var previous := _strain
    _strain = minf(1.0,_strain+[0.0,.22,.48,.85][grade])
    return _strain>previous

func state() -> State:
    if _strain>=.80:
        return State.NEEDS_HELP
    if _strain>=.40:
        return State.LIMITED
    if _strain>0.0:
        return State.HURT
    return State.WELL

func mobility() -> float:
    match state():
        State.HURT: return .72
        State.LIMITED: return .38
        State.NEEDS_HELP: return 0.0
        _: return 1.0

func can_run() -> bool:
    return state()==State.WELL

func status_text() -> String:
    match state():
        State.HURT: return "Blessure légère (jeu)"
        State.LIMITED: return "Mobilité réduite"
        State.NEEDS_HELP: return "Besoin de secours"
        _: return ""

func receive_care() -> void:
    # A connecter au système fictif de secours/hôpital, coût et temps inclus.
    _strain = 0.0

func snapshot() -> float:
    return _strain

func restore(value: float) -> bool:
    if not is_finite(value) or value<0.0 or value>1.0:
        return false
    _strain = value
    return true
