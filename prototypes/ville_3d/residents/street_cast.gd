extends Node3D
## Donne un corps aux habitants présents dans la rue proche du joueur.
## La simulation décide qui est là et pourquoi ; ce nœud ne fait que montrer.
## Corps : player.gd, habillé du modèle détaillé que choisit modele_pour().
const Person = preload("res://player.gd")
const Standing = preload("res://residents/standing.gd")
const Pricing = preload("res://residents/pricing.gd")
const Tongues = preload("res://residents/langues.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const Props = preload("res://residents/street_props.gd")
const Matieres = preload("res://apparence/matieres.gd")
const Accessoires = preload("res://apparence/accessoires.gd")
const GardeRobe = preload("res://apparence/garde_robe.gd")
const EDGE := 79.0
const WALK_X := 6.35            # bande libre du trottoir
const STAND_X := 7.55
const SHELTER_X := 8.75         # contre la façade, sous les auvents et balcons
const CROSSING := 2.3           # distance où deux proches se remarquent
const HEARING := 7.0            # distance à laquelle le joueur entend un échange
const SELLING := ["vendre", "vendre_nourriture", "braiser", "couvrir_marchandise"]
const LEISURE := ["boire_un_verre", "manger_poisson", "regarder_match", "jouer_ludo", "jouer_dames", "discuter_dehors"]
const HIDE_DISTANCE := 24.0
const GREET_DISTANCE := 2.2
const WITNESS_DISTANCE := 16.0
const STANDING_SHARE := .65     # part maximale de personnes immobiles
const WALKERS := ["trajet", "trajet_pluie", "trajet_parapluie", "courses", "courir"]
const TURN_SECONDS := 3.5       # temps de parole de chacun quand deux amis sont réunis
const BUMP_DISTANCE := .72
const SWEEP := 12               # habitants réévalués par image physique
const SHIRTS := [Color("#8d7454"), Color("#c97d58"), Color("#548476"), Color("#ad8d58"), Color("#5d7790"), Color("#8d687b"), Color("#d9d2c0"), Color("#4c5f86")]
const TROUSERS := [Color("#344658"), Color("#333b47"), Color("#353a32"), Color("#54433c"), Color("#233849")]
const SKINS := [Color("#5d3928"), Color("#68432f"), Color("#794c36"), Color("#4d3022"), Color("#87533b")]
## Bras droit, avant-bras droit, bras gauche, avant-bras gauche, tête (rotation x).
const POSES := {
    "travail":[.55, .95, .50, .90, -.22], "vendre":[.85, .70, .15, .35, .0], "porter":[1.05, 1.20, 1.05, 1.20, .0],
    "telephone":[.60, 1.32, .10, .20, -.18], "attendre":[.10, .30, .10, .30, .05], "discuter":[.55, 1.10, .20, .60, .0],
    "parapluie":[.75, 1.35, .10, .30, .0],
    "proteger":[2.5, .90, .10, .30, -.15], "assis":[.40, .90, .40, .90, -.05]
}

## Même pose, avec une animation du modèle détaillé. Les autres restent au repos.
const GESTES := {"telephone":&"Telephone_main_droite", "discuter":&"Conversation",
    "assis":&"Assis", "vendre":&"Negociation"}
## Gestes propres à une activité, tant que rien ne l'interrompt (apparence/gestuelle.gd).
const METIERS := {"vendre":&"Vendre", "vendre_nourriture":&"Vendre", "braiser":&"Braiser",
    "ranger_etal":&"Ranger", "couvrir_marchandise":&"Ranger", "ouvrir_boutique":&"Attendre",
    "balayer_cour":&"Balayer", "menage":&"Balayer", "reparer":&"Reparer", "garder":&"Garder",
    "tenir_boutique":&"Attendre", "attendre_client":&"Attendre", "attendre_eclaircie":&"Attendre",
    "abriter":&"Attendre", "patienter_coupure":&"Attendre"}

var detaille := false
var sim: Simulation
var standing: Standing         # situation du protagoniste joué
var pricing := Pricing.new()
var minutes_per_second := .4   # suit la durée de journée choisie dans l'atelier
var who := 0                   # protagoniste joué
var district := "akwa"
var limit := 14
var people: Array[CharacterBody3D] = []
var cast := {}                  # id -> {"body","but","etape","reaction","reste","repos"}
var last_social_outcome := "none"
var last_line := ""
var _present := {}
var _cursor := 0
var _minute := 0
var _spawn_wait := 0.0
var _bump_wait := 0.0
var _line_left := 0.0
var _pairs := {}                # "a-b" -> secondes avant de se saluer à nouveau
var _talk_wait := 0.0
var _answer := {}               # réponse attendue d'un échange : {"id", "texte", "reste"}
var _listener := Vector3.INF
var _beat := 0.0                # secondes de jeu, règle les tours de parole
var _rescue := {}               # corps -> secondes restantes avant la prise en charge

func setup(simulation: Simulation, current: Standing, minute: int, maximum: int = 14) -> void:
    sim = simulation
    standing = current
    if pricing.sim == null:
        pricing.setup(sim)
    limit = maximum
    _minute = minute
    sim.advance(minute)
    for id in sim.size():
        _watch(id)
    while cast.size() < limit:
        var waiting := _candidates()
        if waiting.is_empty():
            break
        _embody(waiting[0], true)

## Au changement de protagoniste : sa propre situation.
func play_as(index: int, current: Standing) -> void:
    who = index
    standing = current

func _watch(id: int) -> void:
    var state := sim.state_at(id, _minute)
    var here: bool = state.dehors and state.lieu.begins_with(district+"/")
    # Conduire ne se voit pas sur le trottoir : ce rôle revient à la circulation.
    if here and not state.activite in ["conduire_moto", "conduire_taxi"]:
        _present[id] = state
    else:
        _present.erase(id)

func _candidates() -> Array:
    var standing := cast.keys().filter(func(id): return _present.has(id) and not _present[id].activite in WALKERS).size()
    var full: bool = standing >= int(limit*STANDING_SHARE)
    var ids := _present.keys().filter(func(id): return not cast.has(id) and (_present[id].activite in WALKERS or not full))
    # L'ordre change toutes les heures de jeu : la rue ne montre pas toujours les mêmes.
    var hour := floori(_minute/60.0)
    ids.sort_custom(func(a, b): return Simulation.Population.roll(a, 31, hour) < Simulation.Population.roll(b, 31, hour))
    # Celui qu'un habitant déjà visible attend passe avant les autres.
    var expected := ids.filter(func(id): return _mate(id) >= 0)
    var others := ids.filter(func(id): return not id in expected)
    if Matieres.valeurs.tenues_voisines:
        # D'abord une tenue que personne ne porte encore dans la rue.
        var pareils := others.filter(_meme_tenue)
        others = others.filter(func(id): return not id in pareils)+pareils
    return expected+others

## Partenaire du moment, s'il est incarné et au même endroit ; -1 sinon.
func _mate(id: int) -> int:
    if not _present.has(id):
        return -1
    for other in _present[id].avec:
        if cast.has(other) and _present.has(other) and _present[other].lieu == _present[id].lieu:
            return other
    return -1

## Avec qui cette personne parle : l'ami croisé en chemin, sinon le partenaire du lieu.
func _interlocuteur(id: int) -> Node3D:
    var autre: int = _mate(id) if cast[id].reste == 0.0 else cast[id].ami if cast[id].reaction == "discuter" else -1
    if not cast.has(autre) or _flat(cast[autre].body.position, cast[id].body.position) >= 2.2:
        return null
    return cast[autre].body

## Un lieu garde toujours le même emplacement sur l'axe d'essai. À remplacer
## par les vrais points d'ancrage de la carte (Marker3D nommés par lieu).
func anchor(place: String, id: int) -> Vector3:
    var spot := Simulation.Population.roll(place.hash(), 77)
    var side := 1.0 if Simulation.Population.roll(place.hash(), 78) < .5 else -1.0
    return Vector3(side*STAND_X, .12, lerpf(-70.0, 70.0, spot)+(Simulation.Population.roll(id, 79)-.5)*5.0)

## Emplacement personnel : on ne se tient pas dans quelqu'un d'autre.
func _spot(place: String, id: int) -> Vector3:
    var mate := _mate(id)
    # Un partenaire encore à son lieu précédent n'indique pas où se retrouver.
    var base: Vector3 = anchor(place, id) if mate < 0 or cast[mate].lieu != place else cast[mate].but+Vector3(0, 0, 1.05)
    return _free_place(base, id)

## Sous l'auvent le plus proche, en évitant poteaux, bancs et arbres.
func _shelter(id: int, from: Vector3) -> Vector3:
    return _free_place(Vector3(signf(from.x)*SHELTER_X, .12, from.z), id, true)

func _obstructed(at: Vector3) -> bool:
    var query := PhysicsShapeQueryParameters3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = .34
    shape.height = 1.2
    query.shape = shape
    query.transform.origin = at+Vector3(0, .95, 0)
    query.collision_mask = 1
    return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _free_place(base: Vector3, id: int, check_walls: bool = false) -> Vector3:
    for step in 12:
        var shifted := base+Vector3(0, 0, 1.15*ceilf(step/2.0)*(1.0 if step%2 == 0 else -1.0))
        var free := true
        for other in cast:
            if other != id and (_flat(cast[other].but, shifted) < 1.0 or _flat(cast[other].abri, shifted) < .75):
                free = false
        if free and check_walls:
            free = not _obstructed(shifted)
        if free:
            return shifted
    return base

## Un passant traverse l'îlot de bout en bout, puis sort du champ.
func _is_walker(id: int) -> bool:
    return _present.has(id) and _present[id].activite in WALKERS

func _embody(id: int, already_there: bool, player_position := Vector3.INF) -> void:
    var r := sim.resident(id)
    var goal := _spot(_present[id].lieu, id)
    var start := goal
    if already_there and _is_walker(id):
        start.x = signf(goal.x)*WALK_X
    if not already_there:
        var end_z := -EDGE if Simulation.Population.roll(id, _minute, 80) < .5 else EDGE
        if player_position.is_finite() and absf(player_position.z-end_z) < HIDE_DISTANCE:
            end_z = -end_z
        start = Vector3(signf(goal.x)*WALK_X, .12, end_z)
    var body: CharacterBody3D = Person.new()
    body.configure(r.prenom, SHIRTS[id%SHIRTS.size()], TROUSERS[id%TROUSERS.size()], SKINS[id%SKINS.size()])
    if r.mineur:
        body.figure.scale = Vector3.ONE*lerpf(.68, .95, (float(r.age)-7.0)/10.0)
    add_child(body)
    body.position = start
    body.collision_layer = 0
    body.active = true
    people.append(body)
    body.graine = id+1
    if r.mineur:
        body.stature = clampf(lerpf(.80, 1.0, (float(r.age)-6.0)/5.0), .80, 1.0)
    var tenue := _tenue(id)
    if detaille:
        body.habiller(tenue)
    cast[id] = {"body":body, "tenue":tenue, "but":goal, "lieu":_present[id].lieu, "sens":-signf(start.z) if start.z != 0.0 else 1.0, "part":false, "reaction":"", "reste":0.0, "vers":Vector3.INF, "repos":0.0, "bloque":0.0, "abri":Vector3.INF, "parapluie":null, "etal":null, "ami":-1}

## Tenue stable d'une personne ; voir apparence/garde_robe.gd.
static func modele_pour(r: Dictionary, dimanche: bool = false) -> String:
    var valeurs: Dictionary = Matieres.valeurs
    return GardeRobe.choisir(r, valeurs.tenues, dimanche, valeurs.part_dimanche)

func _tenue(id: int) -> String:
    return modele_pour(sim.resident(id), Simulation.day_kind(floori(_minute/float(Simulation.DAY))) == "dimanche")

## L'imperméable se met sous l'averse et se garde jusqu'à ce qu'il ne pleuve presque plus.
func _pieces(id: int, parapluie: bool) -> Array[String]:
    var actor: Dictionary = cast[id]
    var seuil: float = .03 if actor.get("mouille", false) else .20
    actor.mouille = sim.rain > seuil and not parapluie
    return Accessoires.choisir(sim.resident(id), Simulation.day_kind(floori(_minute/float(Simulation.DAY))) == "dimanche", actor.mouille)

## Quelqu'un porte déjà cette tenue dans la rue.
func _meme_tenue(id: int) -> bool:
    var tenue := _tenue(id)
    return cast.values().any(func(present): return present.tenue == tenue)

func habiller(oui: bool) -> void:
    detaille = oui
    for id in cast:
        cast[id].body.habiller(cast[id].tenue if oui else "")

func _release(id: int) -> void:
    var body: CharacterBody3D = cast[id].body
    people.erase(body)
    _rescue.erase(body)
    cast.erase(id)
    body.queue_free()

func resident_of(body: Node) -> int:
    for id in cast:
        if cast[id].body == body:
            return id
    return -1

func nearest(at: Vector3, distance: float = GREET_DISTANCE) -> CharacterBody3D:
    var found: CharacterBody3D
    var best := distance
    for body in people:
        var gap := _flat(at, body.global_position)
        if gap <= best and absf(at.y-body.global_position.y) < 1.5:
            best = gap
            found = body
    return found

static func _flat(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x-b.x, a.z-b.z).length()

## Même contrat que pedestrians.greet(). Sert aussi à présenter des excuses.
func greet(at: Vector3) -> String:
    last_social_outcome = "none"
    var body := nearest(at)
    if body == null:
        return ""
    var id := resident_of(body)
    if cast[id].repos > 0.0:
        last_social_outcome = "cooldown"
        return ""
    cast[id].repos = 3.0
    # Les excuses s'adressent à qui a vu, ou à une rue encore agitée.
    if standing.quote("excuses", 0, district, _minute).possible and not sim.resident(id).mineur:
        standing.resolve("excuses", 0, district, _minute)
        _react(id, "discuter", 3.0, at)
        last_social_outcome = "accepted"
        var words := "C'est bon, ça arrive. Fais seulement attention."
        var shared_language := _language_with_player(id)
        return str(body.identity)+" : "+(str(pricing.tongues.settings.gestes) if shared_language.is_empty() else pricing.tongues.say("aborder/excuses", words, shared_language))
    var answer := sim.approach(id, _minute, who)
    var language := _language_with_player(id, "amis" if answer.ton == "ami" else "etal" if answer.ton in ["vendre", "attendre"] else "")
    answer.replique = _spoken(answer.parole, language, answer.issue in ["declined", "ignored"])
    if answer.issue != "declined" and answer.ton in ["vendre", "attendre", "pluie", "neutre"]:
        var effects := standing.effects(district)
        var words := pricing.street_line(id, sim.state_at(id, _minute), _minute, {"opinion":sim.opinion(id, floori(_minute/1440.0), who), "hausse":effects.hausse_prix, "salue":true, "langue":language})
        if not words.is_empty():
            answer.replique = words if effects.commerces else pricing.line("refus_vente", {}, language)
    last_social_outcome = answer.issue
    if answer.issue in ["accepted", "joined"]:
        var shared: bool = answer.issue == "joined" and _present.has(id) and _present[id].activite in LEISURE
        sim.befriend(id, "moment_partage" if shared else "conversation", floori(_minute/1440.0), who)
        _react(id, "discuter", 4.0, at)
    return str(answer.prenom)+" : "+str(answer.replique)

## Langue partagée avec le protagoniste joué, "" s'il n'y en a aucune.
func _language_with_player(id: int, place: String = "") -> String:
    return Tongues.common(pricing.tongues.profile(id), pricing.tongues.hero(who), place)

## Sans langue commune, on se salue par gestes : la rencontre continue.
func _spoken(line: Dictionary, language: String, refused: bool) -> String:
    var tongues := pricing.tongues
    if language.is_empty():
        return str(tongues.settings.gestes_refus if refused else tongues.settings.gestes)
    var values: Dictionary = line.valeurs.duplicate()
    if values.has("lieu"):
        values.lieu = tongues.translated("recits/"+values.lieu_cle, values.lieu, language)
        if language in ["anglais", "pidgin"]:
            values.heure = str(values.heure).replace(" h 30", ":30").replace(" h", ":00")
    return tongues.say(line.cle, line.texte, language, values, line.valeurs)

func _react(id: int, pose: String, seconds: float, toward: Vector3 = Vector3.INF) -> void:
    cast[id].reaction = pose
    cast[id].ami = -1
    cast[id].reste = seconds
    cast[id].vers = toward

## Déclenche un incident dans la rue. Renvoie les réactions des témoins.
func incident(kind: String, at: Vector3, by_player: bool, victim: int = -1) -> Array[Dictionary]:
    var near := []
    for id in cast:
        if _flat(at, cast[id].body.global_position) <= WITNESS_DISTANCE and cast[id].body.condition.mobility() > 0.0:
            near.append(id)
    near.sort_custom(func(a, b): return _flat(at, cast[a].body.global_position) < _flat(at, cast[b].body.global_position))
    var reactions := sim.incident(kind, _minute, near, by_player, victim, who)
    var calls := []
    if by_player and victim >= 0 and int(sim.town.social.incidents[kind].gravite) == 1:
        calls.append({"temoin":victim, "delai":0})   # sans excuses, la personne touchée se plaint
    for item in reactions:
        var pose := "discuter"
        var target := at
        match item.reaction:
            "appeler", "filmer": pose = "telephone"
            "observer": pose = "attendre"
            "fuir", "s_eloigner":
                pose = "fuir"
                target = at
            "aider", "s_interposer": pose = "aider"
        _react(item.id, pose, 7.0, target)
        if item.alerte and by_player:
            calls.append({"temoin":item.id, "delai":ceili(float(item.delai_s)*minutes_per_second)})
        if last_line.is_empty() and not str(item.replique).is_empty():
            _say(item.id, pricing.tongues.say(item.cle, item.replique, Tongues.own(pricing.tongues.profile(item.id))))
    if by_player and not reactions.is_empty():
        standing.incident(kind, district, _minute, calls)
    return reactions

func _say(id: int, words: String) -> void:
    last_line = str(sim.resident(id).prenom)+" : "+words
    _line_left = 4.0

## À appeler à chaque image physique par le monde.
func tick(delta: float, minute: int, player: CharacterBody3D) -> void:
    if sim == null or delta <= 0.0:
        return
    _minute = minute
    _beat += delta
    sim.advance(minute)
    for _i in mini(SWEEP, sim.size()):
        _watch(_cursor)
        _cursor = (_cursor+1) % sim.size()
    _line_left = maxf(0.0, _line_left-delta)
    if _line_left == 0.0:
        last_line = ""
    _bump_wait = maxf(0.0, _bump_wait-delta)
    _spawn_wait = maxf(0.0, _spawn_wait-delta)
    if _spawn_wait == 0.0 and cast.size() < limit:
        _spawn_wait = .6   # un seul corps créé à la fois
        var waiting := _candidates()
        if not waiting.is_empty():
            _embody(waiting[0], false, player.global_position)
    _listener = player.global_position
    _talk(delta)
    for id in cast.keys():
        _drive(id, delta, player.global_position)
    _check_bump(player)
    _check_rescue(delta)

func _drive(id: int, delta: float, player_position: Vector3) -> void:
    var actor: Dictionary = cast[id]
    var body: CharacterBody3D = actor.body
    actor.repos = maxf(0.0, actor.repos-delta)
    actor.reste = maxf(0.0, actor.reste-delta)
    if body.condition.mobility() == 0.0:
        body.drive(Vector2.ZERO, 0.0, false, delta, false)
        return
    actor.part = not _present.has(id)
    if not actor.part and actor.lieu != _present[id].lieu:
        actor.lieu = _present[id].lieu
        actor.but = _spot(actor.lieu, id)
    var goal: Vector3 = actor.but
    var sheltering: bool = not actor.part and _present[id].activite in ["abriter", "attendre_eclaircie"]
    if sheltering:
        if not actor.abri.is_finite():
            actor.abri = _shelter(id, body.position)
        goal = actor.abri
    else:
        actor.abri = Vector3.INF
    var pose: String = _present[id].pose if _present.has(id) else "aucune"
    var pace := .62 if pose == "proteger" else .85 if sheltering else .34
    if actor.reste > 0.0:
        pose = actor.reaction
        goal = body.position
        if pose == "fuir":
            var away := signf(body.position.z-actor.vers.z)
            goal = Vector3(signf(body.position.x)*WALK_X, 0, clampf(body.position.z+(away if away != 0.0 else 1.0)*8.0, -EDGE, EDGE))
            pace = .95
            pose = "aucune"
        elif pose == "aider" and signf(actor.vers.x) == signf(body.position.x) and _flat(body.position, actor.vers) > 1.4:
            goal = actor.vers
            pace = .7
        elif pose == "aider":
            pose = "travail"
    elif actor.part or _is_walker(id):
        var end_z: float = EDGE*actor.sens if not actor.part else EDGE if body.position.z > 0.0 else -EDGE
        if _is_walker(id) and _present[id].activite == "courir":
            pace = .85
        # Un mètre de marge : le but est atteint un peu avant le bout de la rue.
        if actor.part and absf(player_position.z-end_z) < HIDE_DISTANCE+1.0:
            end_z = -end_z
        goal = Vector3(signf(body.position.x)*WALK_X, 0, end_z)
        if absf(body.position.z-end_z) < 1.0 and _flat(player_position, body.position) >= HIDE_DISTANCE:
            _release(id)
            return
        if absf(body.position.z-end_z) < 1.0 and not actor.part:
            actor.sens = -actor.sens   # le joueur regarde : faire demi-tour
    var step := _step(body.position, goal)
    body.a_l_abri = _umbrella_open(id) or (sheltering and _flat(body.position, goal) < 1.0)
    body.interlocuteur = _interlocuteur(id) if step == Vector2.ZERO else null
    # Un passant bloqué longe l'obstacle par la bande libre au lieu de pousser.
    if step != Vector2.ZERO and body.velocity.length() < .15:
        actor.bloque += delta
    else:
        actor.bloque = maxf(0.0, actor.bloque-delta*.5)
    if actor.bloque > .8:
        step = Vector2(signf(body.position.x)*WALK_X-body.position.x, signf(step.y)).limit_length(1.0)
    var mate := _mate(id) if step == Vector2.ZERO and actor.reste == 0.0 else -1
    if mate >= 0 and _flat(cast[mate].body.position, body.position) >= 2.2:
        mate = -1
    if mate >= 0:
        # Deux amis réunis parlent à tour de rôle ; celui qui écoute se tait.
        if (int(_beat/TURN_SECONDS)+(0 if id < mate else 1))%2 == 0:
            pose = "discuter"
        elif pose == "discuter":
            pose = "attendre"
    # Avant drive(), qui transmet le geste au modèle détaillé.
    var geste: StringName = GESTES.get(pose, &"")
    if actor.reste == 0.0 and _present.has(id) and pose == _present[id].pose:
        geste = METIERS.get(_present[id].activite, geste)
    body.geste_continu = geste if step == Vector2.ZERO else &""
    body.drive(step*pace, 0.0, false, delta, false)
    if step == Vector2.ZERO:
        if mate >= 0:
            _face(body, cast[mate].body.global_position)
        elif actor.reste > 0.0 and actor.vers.is_finite():
            _face(body, actor.vers)
        else:
            body.direction = PI*.5 if body.position.x > 0.0 else -PI*.5   # face à la chaussée
        _pose(body, pose)
    elif pose in ["porter", "proteger", "parapluie"]:
        _pose(body, pose)
    _show_props(id, step == Vector2.ZERO)   # après la pose : la main est à sa place

## Où se trouve la main droite affichée. Sur le modèle détaillé, le bras levé est
## ajouté après l'animation : seule l'attache de la main le suit, pas la pose
## lue dans le squelette.
static func _right_hand(body: CharacterBody3D) -> Vector3:
    if body.realiste != null and body.realiste.visible and body.realiste.squelette.find_bone("hand_r") >= 0:
        return body.realiste.telephone.get_parent().global_position
    return body.right_forearm.global_transform*Vector3(0, -.29, 0)

## Le parapluie affiché est aussi celui qui protège de la pluie, quelle que soit l'activité.
func _umbrella_open(id: int) -> bool:
    return _present.get(id, {}).get("parapluie", false) and cast[id].reste == 0.0

## Parapluie à la main, étal devant le vendeur et bâche sous la pluie.
func _show_props(id: int, still: bool) -> void:
    var actor: Dictionary = cast[id]
    var body: CharacterBody3D = actor.body
    var state: Dictionary = _present.get(id, {})
    var open := _umbrella_open(id)
    if open and actor.parapluie == null:
        actor.parapluie = Props.umbrella(id)
        body.add_child(actor.parapluie)
    if actor.parapluie != null:
        actor.parapluie.visible = open
        if open:
            if body.realiste != null:
                body.realiste.bras_telephone.cible = 1.0   # même bras levé que pour le téléphone
            var hand := _right_hand(body)
            # Le manche penche un peu vers l'épaule : la toile couvre la tête sans
            # se coucher en arrière, même quand le bras est tendu devant.
            var top: Vector3 = body.global_position.lerp(hand, .55)
            top.y = body.global_position.y+1.80*body.figure.scale.y+.24
            var up := (top-hand).normalized()
            actor.parapluie.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), top-up*Props.CANOPY)
            Props.fit_shaft(actor.parapluie, top.distance_to(hand))
    if body.realiste != null:
        body.realiste.equiper(_pieces(id, open))
    # Le téléphone n'apparaît qu'avec le geste, donc jamais avec le parapluie.
    var calling: bool = body.geste_continu == GESTES.telephone and not open
    body.phone.visible = calling
    if body.realiste != null:
        body.realiste.telephone.visible = calling
    var selling: bool = still and sim.life.etals and state.get("activite", "") in SELLING
    if selling and actor.etal == null:
        actor.etal = Props.stall(id)
        body.add_child(actor.etal)
        actor.etal.position.x = -signf(body.position.x)*.62
    # Fût devant le mécanicien, du côté de la chaussée comme les étals.
    var repairing: bool = still and body.geste_continu == &"Reparer"
    if repairing and actor.get("etabli") == null:
        actor.etabli = Props.workbench()
        body.add_child(actor.etabli)
        actor.etabli.position.x = -signf(body.position.x)*.56
    if actor.get("etabli") != null:
        actor.etabli.visible = repairing
    if actor.etal != null:
        actor.etal.visible = selling
        actor.etal.get_node("Bache").visible = state.get("activite", "") == "couvrir_marchandise"

# --- Relations visibles --------------------------------------------------

func _exchange(kind: String) -> Dictionary:
    for item in sim.life.paroles:
        if item.id == kind:
            return item
    return {}

func _idle(id: int) -> bool:
    return cast[id].reste == 0.0 and _present.has(id) and not sim.resident(id).mineur \
        and cast[id].body.condition.mobility() > 0.0 and not _present[id].activite in ["trajet_pluie", "courir"]

## Deux proches qui se croisent s'arrêtent ; ceux qui sont ensemble se parlent.
func _talk(delta: float) -> void:
    _talk_wait = maxf(0.0, _talk_wait-delta)
    if not _answer.is_empty():
        _answer.reste -= delta
        if _answer.reste <= 0.0:
            # Le joueur a pu s'éloigner depuis la première phrase.
            if cast.has(_answer.id) and _flat(cast[_answer.id].body.global_position, _listener) <= HEARING:
                _say(_answer.id, _answer.texte)
            _answer = {}
    for key in _pairs.keys():
        _pairs[key] -= delta
        if _pairs[key] <= 0.0:
            _pairs.erase(key)
    var ids := cast.keys()
    for i in ids.size():
        for j in range(i+1, ids.size()):
            var a: int = mini(ids[i], ids[j])
            var b: int = maxi(ids[i], ids[j])
            var link: Dictionary = sim.town.links[a].get(b, {})
            if link.is_empty() or not _idle(a) or not _idle(b) or _flat(cast[a].body.position, cast[b].body.position) > CROSSING:
                continue
            var together := _mate(a) == b
            if together:
                var topic: String = _present[a].activite
                if _present[a].raison == "pluie":
                    topic = "pluie"
                elif sim.news(a, floori(_minute/1440.0)).get("type", "") == "dispute" and int(sim.news(a, floori(_minute/1440.0)).avec) == b:
                    topic = "dispute"
                _speak(a, b, topic)
            elif float(link.affinite) >= Simulation.FRIEND and (_is_walker(a) or _is_walker(b)) and not _pairs.has("%d-%d" % [a, b]):
                _pairs["%d-%d" % [a, b]] = float(sim.life.amis_attente)
                if Simulation.Population.roll(a, b, _minute, 81) < float(sim.life.amis_saluent):
                    _react(a, "discuter", float(sim.life.amis_duree), cast[b].body.global_position)
                    _react(b, "discuter", float(sim.life.amis_duree), cast[a].body.global_position)
                    cast[a].ami = b
                    cast[b].ami = a
                    _speak(a, b, "salut")

## Le joueur n'entend que les échanges proches, un à la fois.
func _speak(a: int, b: int, topic: String) -> void:
    if _talk_wait > 0.0 or not last_line.is_empty() or _flat(cast[a].body.global_position, _listener) > HEARING:
        return
    var words := _exchange(topic)
    var tongues := pricing.tongues
    var first := tongues.profile(a)
    var second := tongues.profile(b)
    var language := Tongues.common(first, second, "amis")
    if words.is_empty() or language.is_empty():
        return   # sans langue commune, les gestes suffisent
    _talk_wait = float(sim.life.paroles_attente)
    _say(a, tongues.say("paroles/"+topic+"_1", words.ligne_1, language, {"prenom":sim.resident(b).prenom}))
    var back := tongues.reply_language(language, second, first, Simulation.Population.roll(a, b, _minute, 92))
    _answer = {"id":b, "texte":tongues.say("paroles/"+topic+"_2", words.ligne_2, back, {"prenom":sim.resident(a).prenom}), "reste":3.5}

func _step(from: Vector3, goal: Vector3) -> Vector2:
    var gap := Vector2(goal.x-from.x, goal.z-from.z)
    if gap.length() < .25:
        return Vector2.ZERO
    if absf(gap.y) > 1.5:
        # Rejoindre la bande libre, longer le trottoir, puis obliquer.
        return Vector2(clampf(signf(from.x)*WALK_X-from.x, -.6, .6), signf(gap.y)).normalized()
    return gap.normalized()

static func _face(body: CharacterBody3D, at: Vector3) -> void:
    var gap := at-body.global_position
    if Vector2(gap.x, gap.z).length_squared() > .0025:
        body.direction = atan2(-gap.x, -gap.z)

static func _pose(body: CharacterBody3D, pose: String) -> void:
    if not POSES.has(pose):
        return
    var values: Array = POSES[pose]
    var beat := sin(body.phase)*.12
    body.right_arm.rotation.x = values[0]+beat
    body.right_forearm.rotation.x = values[1]-beat
    body.left_arm.rotation.x = values[2]
    body.left_forearm.rotation.x = values[3]
    body.head.rotation.x = values[4]

func _check_bump(player: CharacterBody3D) -> void:
    if _bump_wait > 0.0 or Vector2(player.velocity.x, player.velocity.z).length() < 4.2:
        return
    var body := nearest(player.global_position, BUMP_DISTANCE)
    if body == null:
        return
    var id := resident_of(body)
    if sim.resident(id).mineur:
        return
    _bump_wait = 4.0
    incident("bousculade", player.global_position, true, id)

## Quelqu'un à terre : les témoins aident et appellent, puis les secours
## fictifs prennent la personne en charge. Aucun seuil médical réel.
func _check_rescue(delta: float) -> void:
    for body in people:
        if body.condition.mobility() == 0.0 and not _rescue.has(body):
            var id := resident_of(body)
            var called := false
            for item in incident("accident", body.global_position, false, id):
                called = called or item.reaction in ["appeler", "aider"]
            _rescue[body] = 25.0 if called else 60.0
    for body in _rescue.keys():
        _rescue[body] -= delta
        if _rescue[body] <= 0.0:
            body.condition.receive_care()
            _rescue.erase(body)
