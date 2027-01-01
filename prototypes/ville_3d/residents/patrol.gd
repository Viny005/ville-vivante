extends Node3D
## Patrouilles à pied, reliées aux recherches policières d'un protagoniste.
## Une ronde passe, puis s'en va : le joueur peut toujours se faire oublier.
## Être reconnu suspend le retour au calme sans jamais l'annuler.
const Person = preload("res://player.gd")
const Realiste = preload("res://personnage_realiste.gd")
const Settings = preload("res://reglages/patrouilles.gd")
const Standing = preload("res://residents/standing.gd")
const EDGE := 79.0
const WALK_X := 6.35
const POST := Vector3(WALK_X, .12, -42.0)   # contrôle fixe, près du carrefour
const HIDE := 24.0
const TALK := 2.6               # distance d'un contrôle
const GREET_DISTANCE := 2.2     # même portée que les passants et les habitants
const ESCAPE := 8.0
const LOST_SECONDS := 5.0
## Tenue fictive de la « Garde urbaine », voir docs/PERSONNAGES_ET_VEHICULES.md.
const MODELES := ["patrouille_femme", "patrouille_homme"]
const EQUIPES := {"mixte":MODELES, "femmes":["patrouille_femme"], "hommes":["patrouille_homme"]}

var settings: Dictionary = Settings.defaults()
var agents: Array[Dictionary] = []   # {"body","sens","vu","etat","reste","perdu","poste"}
var people: Array[CharacterBody3D] = []
var last_line := ""
var district := "akwa"
var _line_left := 0.0
var _minute := -1
var _respite := {}                   # protagoniste -> minute de fin du répit
var _spawn_wait := 0.0
var detaille := true
var _arrives := 0
## Modèles gardés en mémoire : sans cela, chaque ronde qui arrive dans une rue
## sans agent recharge 11 Mo en plein jeu et fige l'image.
var _modeles: Array[PackedScene] = []

func in_round(minute: int) -> bool:
    return posmod(minute, int(settings.ronde_intervalle)) < int(settings.ronde_duree)

## Agents attendus dans la rue à cette minute, contrôle fixe compris.
func wanted(standing: Standing, minute: int) -> int:
    var effects := standing.effects(district)
    var count := mini(int(settings.visibles), int(effects.patrouilles))
    if count == 0:
        return 0
    if in_round(minute):
        return count
    return 1 if effects.controles else 0

func words(id: String) -> String:
    for item in settings.phrases:
        if item.id == id:
            return str(item.texte)
    return ""

func _say(id: String) -> void:
    last_line = "Agent : "+words(id)
    _line_left = 4.0

func nearest(at: Vector3, distance: float = GREET_DISTANCE) -> CharacterBody3D:
    var found: CharacterBody3D
    var best := distance
    for body in people:
        var gap := _flat(at, body.global_position)
        if gap <= best and absf(at.y-body.global_position.y) < 1.5:
            best = gap
            found = body
    return found

func greet(at: Vector3, standing: Standing) -> String:
    if nearest(at) == null:
        return ""
    return "Agent : "+words("convoque" if standing.police.level > int(settings.apaise) else "calme")

## Trottoir le plus proche, même au milieu exact de la chaussée.
static func _side(body: CharacterBody3D) -> float:
    return 1.0 if body.position.x >= 0.0 else -1.0

static func _flat(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x-b.x, a.z-b.z).length()

## dark : le joueur est dans l'ombre, hors d'un lampadaire allumé.
func tick(delta: float, minute: int, player: CharacterBody3D, standing: Standing, rain: float, dark: bool) -> void:
    if delta <= 0.0:
        return
    var elapsed := clampi(minute-_minute, 0, 5) if _minute >= 0 else 0
    _minute = minute
    _line_left = maxf(0.0, _line_left-delta)
    if _line_left == 0.0:
        last_line = ""
    _spawn_wait = maxf(0.0, _spawn_wait-delta)
    var count := wanted(standing, minute)
    var fixed: bool = count > 0 and standing.effects(district).controles
    if agents.size() < count and _spawn_wait == 0.0:
        _spawn_wait = 1.5
        _enter(player.global_position)
    _assign_post(fixed)
    var known := false
    for i in range(agents.size()-1, -1, -1):
        known = _drive(agents[i], delta, player, standing, rain, dark, i >= count) or known
    # Seule une ronde suspend le retour au calme, hors répit. Sinon le contrôle
    # fixe, toujours présent, pourrait garder un joueur recherché sans fin.
    if known and elapsed > 0 and in_round(minute) and minute >= int(_respite.get(standing.who, 0)):
        standing.police.hold(elapsed, minute)

## Tant que le contrôle fixe est demandé, un agent et un seul le tient. Il est
## placé en tête de liste : la fin d'une ronde renvoie les autres, jamais lui.
func _assign_post(fixed: bool) -> void:
    if not fixed:
        for agent in agents:
            agent.poste = false
    elif not agents.is_empty() and not agents[0].poste:
        var holder := 0
        for i in agents.size():
            if _flat(agents[i].body.position, POST) < _flat(agents[holder].body.position, POST):
                holder = i
        var agent: Dictionary = agents.pop_at(holder)
        agent.poste = true
        agents.push_front(agent)

func _enter(player_at: Vector3) -> void:
    var body: CharacterBody3D = Person.new()
    # Silhouette simple, montrée au loin ; le modèle détaillé porte la même tenue fictive.
    body.configure("Agent", Color("#416468"), Color("#2b2f36"), Color("#5d3928"))
    add_child(body)
    var side := 1.0 if agents.size()%2 == 0 else -1.0
    var from := -EDGE if player_at.z > 0.0 else EDGE
    # Le contrôle fixe arrive aussi à pied : personne n'apparaît sous les yeux du joueur.
    body.position = Vector3(side*WALK_X, .12, from)
    body.collision_layer = 0
    body.active = true
    var cap := MeshInstance3D.new()
    var shape := SphereMesh.new()
    shape.radius = .102
    shape.height = .15
    cap.mesh = shape
    var peak := MeshInstance3D.new()
    var brim := BoxMesh.new()
    brim.size = Vector3(.13, .008, .08)
    peak.mesh = brim
    peak.position = Vector3(0, -.03, -.115)
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color("#273f46")
    cap.material_override = paint
    peak.material_override = paint
    cap.add_child(peak)
    cap.position = Vector3(0, .205, .004)
    body.head.add_child(cap)
    body.set_meta("tenue", _tenue_suivante())
    if detaille:
        body.habiller(body.get_meta("tenue"))
    people.append(body)
    agents.append({"body":body, "sens":-signf(from), "vu":0.0, "etat":"ronde", "reste":0.0, "perdu":0.0, "poste":false, "bloque":0.0})

func _tenues() -> Array:
    return EQUIPES.get(settings.get("equipe", "mixte"), MODELES)

func _tenue_suivante() -> String:
    var tenues := _tenues()
    _arrives += 1
    return tenues[(_arrives-1)%tenues.size()]

## Réglages F2. Les agents déjà dans la rue suivent aussi l'équipe choisie, à leur
## poste : une ronde d'au moins deux agents montre toutes les tenues de l'équipe.
func regler(nouveaux: Dictionary) -> void:
    settings = nouveaux
    var tenues := _tenues()
    for body in people:
        if not body.get_meta("tenue") in tenues:
            _changer(body, _tenue_suivante())
    var portees := people.map(func(b): return b.get_meta("tenue"))
    for tenue: String in tenues:
        if tenue in portees or people.size() < tenues.size():
            continue
        # Une tenue manque : la donner à un agent sur deux.
        for i in range(1, people.size(), 2):
            _changer(people[i], tenue)

func _changer(body: CharacterBody3D, tenue: String) -> void:
    body.set_meta("tenue", tenue)
    if detaille:
        body.habiller(tenue)

func habiller(oui: bool) -> void:
    detaille = oui
    if not oui:
        _modeles.clear()
    elif _modeles.is_empty():
        for nom: String in MODELES:
            if Realiste.disponible(nom):
                _modeles.append(load(Realiste.DOSSIER % nom))
    for body in people:
        body.habiller(body.get_meta("tenue") if oui else "")

func _leave(agent: Dictionary) -> void:
    people.erase(agent.body)
    agents.erase(agent)
    agent.body.queue_free()

## Vue directe, dans l'angle du regard, réduite par la nuit et la pluie.
func sees(body: CharacterBody3D, player: CharacterBody3D, rain: float, dark: bool) -> bool:
    var reach: float = float(settings.vue)*(1.0-float(settings.pluie)*clampf(rain, 0.0, 1.0))*(float(settings.nuit) if dark else 1.0)
    var gap := player.global_position-body.global_position
    var flat := Vector2(gap.x, gap.z)
    if flat.length() > reach:
        return false
    if flat.length() > 2.0:
        var ahead := Vector2(-sin(body.direction), -cos(body.direction))
        if absf(rad_to_deg(ahead.angle_to(flat))) > float(settings.angle)*.5:
            return false
    var eye := body.global_position+Vector3(0, 1.6, 0)
    var query := PhysicsRayQueryParameters3D.create(eye, player.global_position+Vector3(0, 1.4, 0), 1, [body.get_rid(), player.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

## Fait avancer un agent. Renvoie vrai si le joueur est reconnu.
func _drive(agent: Dictionary, delta: float, player: CharacterBody3D, standing: Standing, rain: float, dark: bool, leaving: bool) -> bool:
    var body: CharacterBody3D = agent.body
    var at := player.global_position
    var gap := _flat(body.position, at)
    var searched: bool = standing.police.level > 0
    var visible_now := searched and sees(body, player, rain, dark)
    agent.vu = clampf(agent.vu+(delta/float(settings.reconnaitre) if visible_now else -delta*.25), 0.0, 1.0) if searched else 0.0
    var known: bool = visible_now and agent.vu >= 1.0
    agent.reste = maxf(0.0, agent.reste-delta)
    agent.perdu = 0.0 if visible_now else agent.perdu+delta
    var resting: bool = _minute < int(_respite.get(standing.who, 0))
    var goal := body.position
    var pace := .40
    if not searched:
        agent.etat = "ronde"
    match agent.etat:
        "ronde":
            if known and not resting and standing.police.level >= 2 and player.condition.mobility() > 0.0:
                agent.etat = "approche"
        "approche":
            goal = at
            pace = .62
            if gap <= TALK:
                agent.etat = "controle"
                agent.reste = float(settings.controle)
                _say("controle")
            elif agent.perdu > LOST_SECONDS or resting:
                agent.etat = "ronde"
        "controle":
            if gap > ESCAPE:
                _flee(agent, standing)
            elif gap > TALK:
                goal = at   # marcher à côté du joueur, sans le bloquer
                pace = .62
            if agent.etat == "controle" and agent.reste == 0.0:
                _settle(agent, standing)
        "poursuite":
            goal = at
            pace = 1.0
            if gap <= 1.3:
                agent.etat = "controle"
                agent.reste = float(settings.controle)
                _say("rattrape")
            elif agent.reste == 0.0 or agent.perdu > LOST_SECONDS:
                agent.etat = "ronde"
                agent.vu = 0.0
                _say("perdu")
    if agent.etat == "ronde":
        if leaving:
            var end := EDGE if body.position.z > 0.0 else -EDGE
            # Un mètre de marge : le but est atteint un peu avant le bout de la rue.
            if absf(at.z-end) < HIDE+1.0:
                end = -end
            goal = Vector3(_side(body)*WALK_X, 0, end)
            if absf(body.position.z-end) < 1.0 and gap >= HIDE:
                _leave(agent)
                return false
        elif agent.poste:
            goal = Vector3(_side(body)*POST.x, 0, POST.z)
        else:
            if absf(body.position.z-EDGE*agent.sens) < 1.0:
                agent.sens = -agent.sens
            goal = Vector3(_side(body)*WALK_X, 0, EDGE*agent.sens)
    var way := Vector2(goal.x-body.position.x, goal.z-body.position.z)
    var stop := 1.6 if agent.etat in ["approche", "controle"] else .8 if agent.etat == "poursuite" else .3
    var step := Vector2.ZERO if way.length() < stop else way.normalized()
    # Contourner un obstacle par la bande libre du trottoir, comme les habitants.
    if step != Vector2.ZERO and body.velocity.length() < .15:
        agent.bloque += delta
    else:
        agent.bloque = maxf(0.0, agent.bloque-delta*.5)
    if agent.bloque > .8:
        step = Vector2(_side(body)*WALK_X-body.position.x, signf(step.y)).limit_length(1.0)
    body.drive(step*pace, 0.0, agent.etat == "poursuite", delta, false)
    body.geste_continu = &"Conversation" if step == Vector2.ZERO and agent.etat == "controle" else &"Repos"
    if step == Vector2.ZERO:
        if agent.etat != "ronde":
            body.direction = atan2(-(at.x-body.position.x), -(at.z-body.position.z))
        elif agent.poste:
            # Le regard balaie le carrefour au lieu de fixer un mur.
            body.direction = PI*.5*_side(body)+sin(Time.get_ticks_msec()*.0004)*1.2
    return known

func _settle(agent: Dictionary, standing: Standing) -> void:
    agent.etat = "ronde"
    agent.vu = 0.0
    _respite[standing.who] = _minute+int(settings.repit)
    if standing.police.level <= int(settings.apaise):
        standing.police.settle(standing.police.level-1, _minute, 1)
        _say("regle")
    else:
        _say("convoque")

func _flee(agent: Dictionary, standing: Standing) -> void:
    agent.etat = "poursuite"
    agent.reste = float(settings.poursuite)
    _say("fuite")
    standing.incident("fuite_controle", district, _minute, [{"temoin":-1, "delai":0}])

## Au changement de protagoniste, un contrôle en cours s'arrête là.
func reset() -> void:
    for agent in agents:
        agent.etat = "ronde"
        agent.vu = 0.0
