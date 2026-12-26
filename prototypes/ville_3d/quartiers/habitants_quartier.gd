extends "res://residents/street_cast.gd"
## Habitants d'un quartier à ruelles : mêmes règles que street_cast.gd, mais les
## lieux et les trajets suivent le réseau de marche du quartier, pas un trottoir droit.
const ARRIVEE := .7
var ville: Node3D

func _au_sol(p: Vector3) -> Vector3:
    return Vector3(p.x,ville.hauteur(p.x,p.z)+.12,p.z)

## Un lieu de la simulation garde toujours le même bord de ruelle.
func anchor(place: String, _id: int) -> Vector3:
    var points: Array[Vector3] = ville.ancrages
    return _au_sol(points[int(Simulation.Population.roll(place.hash(),77)*points.size())%points.size()])

func _spot(place: String, id: int) -> Vector3:
    var base := anchor(place,id)
    for pas in 14:
        var a := pas*2.39996
        var p := base+Vector3(cos(a),0,sin(a))*(.0 if pas==0 else .9+pas*.16)
        var bon: bool = ville.libre(p.x,p.z,.35) and ville.distance_canal(p.x,p.z)>2.3
        for autre in cast:
            bon = bon and (autre==id or _flat(cast[autre].but,p)>=1.0)
        if bon:
            return _au_sol(p)
    return base

## Point du réseau éloigné du joueur, tiré au sort mais reproductible.
func _bout(id: int, loin_de: Vector3) -> Vector3:
    var ids: PackedInt64Array = ville.reseau.get_point_ids()
    var choix := Vector3.ZERO
    for essai in 9:
        choix = ville.reseau.get_point_position(ids[int(Simulation.Population.roll(id,_minute,90+essai)*ids.size())%ids.size()])
        if not loin_de.is_finite() or _flat(choix,loin_de)>=HIDE_DISTANCE+8.0:
            break
    return _au_sol(choix)

func _embody(id: int, already_there: bool, player_position := Vector3.INF) -> void:
    super(id,already_there,player_position)
    var acteur: Dictionary = cast[id]
    var depart: Vector3 = acteur.but if already_there and not _is_walker(id) else _bout(id,player_position)
    acteur.body.position = depart
    acteur["chemin"] = PackedVector3Array()
    acteur["cible"] = Vector3.INF

func _route(acteur: Dictionary, vers: Vector3) -> Vector3:
    var ici: Vector3 = acteur.body.position
    if acteur.cible!=vers:
        acteur.cible = vers
        var reseau: AStar3D = ville.reseau
        acteur.chemin = PackedVector3Array() if _flat(ici,vers)<5.0 else reseau.get_point_path(reseau.get_closest_point(ici),reseau.get_closest_point(vers),true)
    while not acteur.chemin.is_empty() and _flat(ici,acteur.chemin[0])<ARRIVEE+.5:
        acteur.chemin = acteur.chemin.slice(1)
    if acteur.chemin.is_empty():
        return vers
    # Chacun tient sa droite, avec un écart qui lui est propre.
    var but: Vector3 = acteur.chemin[0]
    var axe := (but-ici).normalized()
    return but+Vector3(-axe.z,0,axe.x)*acteur.get("ecart",.6)

func _drive(id: int, delta: float, player_position: Vector3) -> void:
    var acteur: Dictionary = cast[id]
    var body: CharacterBody3D = acteur.body
    acteur.repos = maxf(0.0,acteur.repos-delta)
    acteur.reste = maxf(0.0,acteur.reste-delta)
    if body.condition.mobility()==0.0:
        body.drive(Vector2.ZERO,0.0,false,delta,false)
        return
    if not acteur.has("ecart"):
        acteur["ecart"] = Simulation.Population.roll(id,95)*.9+.2
    acteur.part = not _present.has(id) or acteur.get("trop",false)
    if not acteur.part and acteur.lieu!=_present[id].lieu:
        acteur.lieu = _present[id].lieu
        acteur.but = _spot(acteur.lieu,id)
    var pose: String = _present[id].pose if _present.has(id) else "aucune"
    var allure := .34 if pose!="proteger" else .62
    var but: Vector3 = acteur.but
    var marche := false
    if acteur.reste>0.0:
        pose = acteur.reaction
        but = body.position
        if pose=="fuir":
            if not acteur.has("abri") or not acteur.abri.is_finite():
                acteur["abri"] = _bout(id,acteur.vers)
            but = acteur.abri
            allure = .95
            pose = "aucune"
            marche = true
        elif pose=="aider" and _flat(body.position,acteur.vers)>1.4:
            but = acteur.vers
            allure = .7
            marche = true
        elif pose=="aider":
            pose = "travail"
    elif acteur.part or _is_walker(id):
        acteur["abri"] = Vector3.INF
        if not acteur.has("destination") or _flat(body.position,acteur.destination)<1.6:
            if acteur.part and acteur.has("destination") and _flat(body.position,player_position)>=HIDE_DISTANCE:
                _release(id)
                return
            acteur["destination"] = _bout(id,player_position if acteur.part else body.position)
        but = acteur.destination
        marche = true
        if _is_walker(id) and _present[id].activite=="courir":
            allure = .85
    var pas := Vector2.ZERO
    if marche or _flat(body.position,but)>.35:
        var etape := _route(acteur,but)
        pas = Vector2(etape.x-body.position.x,etape.z-body.position.z)
        pas = Vector2.ZERO if pas.length()<.25 else pas.normalized()
    body.geste_continu = GESTES.get(pose,&"") if pas==Vector2.ZERO else &""
    if pas!=Vector2.ZERO and body.velocity.length()<.15:
        acteur.bloque += delta
    else:
        acteur.bloque = maxf(0.0,acteur.bloque-delta*.5)
    if acteur.bloque>.8:
        # Contourner par le côté, puis recalculer la route.
        pas = Vector2(-pas.y,pas.x)*(1.0 if id%2==0 else -1.0)
        if acteur.bloque>2.2:
            acteur.bloque = 0.0
            acteur.cible = Vector3.INF
    body.drive(pas*allure,0.0,false,delta,false)
    # Parapluies de la rue vivante, quand ce module est présent. Les étals sont déjà dans le décor.
    if has_method("_show_props"):
        call("_show_props",id,false)
    if pas==Vector2.ZERO:
        if acteur.reste>0.0 and acteur.vers.is_finite():
            _face(body,acteur.vers)
        else:
            _face(body,ville.reseau.get_point_position(ville.reseau.get_closest_point(body.position)))
        _pose(body,pose)
    elif pose in ["porter","proteger","parapluie"]:
        _pose(body,pose)
