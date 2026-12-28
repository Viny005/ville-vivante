extends RefCounted
## Refuse deux objets du marché posés l'un dans l'autre (T-194, refus de Codex sur la PR 57).
## Une emprise : {"nom": String, "pose": Transform3D, "taille": Vector3}.
## « pose » est le centre du volume de collision, tourné autour de la verticale seulement.
const TOLERANCE := 0.001  # mètre : deux objets qui se touchent restent permis

## Message pour F2, vide si tout est bien placé. « marge » : écart demandé au sol, en mètres.
static func coherence(emprises: Array, marge: float = 0.0) -> String:
    for i: int in emprises.size():
        for j: int in range(i+1, emprises.size()):
            if superposees(emprises[i], emprises[j], marge):
                return "%s et %s se chevauchent : écarter l'un des deux." % [emprises[i].nom, emprises[j].nom]
    return ""

static func superposees(a: Dictionary, b: Dictionary, marge: float = 0.0) -> bool:
    # Une enseigne en hauteur peut passer au-dessus d'un chevalet.
    var hauteur: float = (a.taille.y+b.taille.y)*0.5
    if absf(a.pose.origin.y-b.pose.origin.y) >= hauteur-TOLERANCE:
        return false
    var coins_a := coins(a)
    var coins_b := coins(b)
    # Deux rectangles sont séparés s'ils le sont sur l'un de leurs quatre axes.
    for axe: Vector2 in axes(a)+axes(b):
        var pa := projection(coins_a, axe)
        var pb := projection(coins_b, axe)
        if maxf(pa.x, pb.x)-minf(pa.y, pb.y) >= marge-TOLERANCE:
            return false
    return true

static func axes(e: Dictionary) -> Array[Vector2]:
    var base: Basis = e.pose.basis
    return [Vector2(base.x.x, base.x.z).normalized(), Vector2(base.z.x, base.z.z).normalized()]

static func coins(e: Dictionary) -> Array[Vector2]:
    var base: Basis = e.pose.basis
    var centre := Vector2(e.pose.origin.x, e.pose.origin.z)
    var taille: Vector3 = e.taille
    var dx := Vector2(base.x.x, base.x.z)*taille.x*0.5
    var dz := Vector2(base.z.x, base.z.z)*taille.z*0.5
    return [centre-dx-dz, centre+dx-dz, centre+dx+dz, centre-dx+dz]

## Début (x) et fin (y) d'un rectangle le long d'un axe.
static func projection(points: Array[Vector2], axe: Vector2) -> Vector2:
    var debut := INF
    var fin := -INF
    for point: Vector2 in points:
        var valeur := point.dot(axe)
        debut = minf(debut, valeur)
        fin = maxf(fin, valeur)
    return Vector2(debut, fin)
