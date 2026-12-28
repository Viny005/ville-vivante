extends RefCounted
## Deux passants proches ne portent jamais la même tenue.
## Le contrôle porte sur tout le trajet, pas sur la position du moment : deux
## tenues pareilles qui ne se touchent pas à l'arrivée pourraient se croiser plus loin.
## « presents » : id -> {"tenue": String, "zone": Rect2}. Une tenue vide (silhouette
## simple) n'est pas contrôlée. Un rayon nul désactive la règle.
const RAYON := 8.0        # mètres ; les deux trottoirs sont à plus de 12 m l'un de l'autre
const RAYON_MAX := 12.0

## Rectangle au sol (x, z) qui contient tous les points d'un trajet.
static func zone(points: Array) -> Rect2:
    var premier: Vector3 = points[0]
    var boite := Rect2(premier.x, premier.z, 0.0, 0.0)
    for point: Vector3 in points:
        boite = boite.expand(Vector2(point.x, point.z))
    return boite

## Trajet d'un arrivant ou d'un passant déjà là. Un marcheur fait des allers-retours :
## il occupe tout son trottoir. Les autres longent la bande libre jusqu'à leur but.
static func trajet(debut: Vector3, but: Vector3, marcheur: bool, allee_x: float, bout: float) -> Rect2:
    var x := (-1.0 if but.x < 0.0 else 1.0)*allee_x
    if marcheur:
        return zone([debut, but, Vector3(x, 0, -bout), Vector3(x, 0, bout)])
    return zone([debut, Vector3(x, 0, debut.z), Vector3(x, 0, but.z), but])

## Plus petite distance entre deux zones, nulle si elles se touchent.
static func ecart(a: Rect2, b: Rect2) -> float:
    var dx := maxf(0.0, maxf(a.position.x-b.end.x, b.position.x-a.end.x))
    var dz := maxf(0.0, maxf(a.position.y-b.end.y, b.position.y-a.end.y))
    return Vector2(dx, dz).length()

static func libre(tenue: String, place: Rect2, presents: Dictionary, rayon: float, sauf: int = -1) -> bool:
    if tenue.is_empty() or rayon <= 0.0:
        return true
    for id in presents:
        if id != sauf and presents[id].tenue == tenue and ecart(place, presents[id].zone) < rayon:
            return false
    return true

## Première variante portable sur ce trajet, dans l'ordre de préférence. null : aucune.
static func choisir(variantes: Array, place: Rect2, presents: Dictionary, rayon: float, sauf: int = -1) -> Variant:
    for tenue: String in variantes:
        if libre(tenue, place, presents, rayon, sauf):
            return tenue
    return null

## Premier arrivant admissible d'une file déjà triée, ou {} si tous doivent attendre.
## Une personne attendue par un partenaire passe en tête de file, mais sans dispense.
## « file » : [{"id": int, "variantes": Array, "zone": Rect2}]
static func arrivee(file: Array, presents: Dictionary, rayon: float) -> Dictionary:
    for candidat: Dictionary in file:
        var tenue: Variant = choisir(candidat.variantes, candidat.zone, presents, rayon)
        if tenue != null:
            return {"id":candidat.id, "tenue":tenue, "zone":candidat.zone}
    return {}

## Une personne déjà visible ne se change pas : elle prend le premier trajet
## libre, ou reste où elle est (-1) et redemande plus tard.
static func depart(id: int, trajets: Array, presents: Dictionary, rayon: float) -> int:
    for rang in trajets.size():
        if libre(presents[id].tenue, trajets[rang], presents, rayon, id):
            return rang
    return -1

## Contrôle de ce qui se voit vraiment : paires de même tenue à moins de « rayon ».
## « visibles » : id -> {"tenue": String, "position": Vector3}
static func paires(visibles: Dictionary, rayon: float) -> Array:
    var trouvees := []
    var ids := visibles.keys()
    for i in ids.size():
        for j in range(i+1, ids.size()):
            var a: Dictionary = visibles[ids[i]]
            var b: Dictionary = visibles[ids[j]]
            if a.tenue.is_empty() or a.tenue != b.tenue:
                continue
            if Vector2(a.position.x-b.position.x, a.position.z-b.position.z).length() < rayon:
                trouvees.append([ids[i], ids[j]])
    return trouvees
