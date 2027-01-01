extends Node3D
## Petit ensemble déterministe de passants fictifs. Les itinéraires ne
## remplacent pas un système de navigation ni une simulation de foule.
## Le monde appelle tick() une fois par frame physique.
const Person = preload("res://player.gd")
const GREET_DISTANCE := 2.2
const WALK_SPEED := 1.05
const WALK_NOMINAL_SPEED := 3.2
const GREET_SECONDS := 2.6
const GROUP_PERIOD := 14.0
const GROUP_LINE_SECONDS := 4.0
const Reglages = preload("res://reglages/passants.gd")
const POSES := {"debout":&"Conversation","negocie":&"Negociation","assis":&"Assis"}
var reglages: Dictionary = Reglages.defaults()
var allure := WALK_SPEED
var par_id: Dictionary = {}   ## identifiant stable -> corps
var people: Array[CharacterBody3D] = []
var walker_states: Array[Dictionary] = []
var conversations: Array[Dictionary] = []
var _replies: Dictionary = {}
var _reactions: Dictionary = {}
var _clock := 0.0
var last_social_outcome := "none"
var _cooldown: Dictionary = {}
var _encounters: Array[Dictionary] = []
var _encounter_cooldown: Dictionary = {}
## Modèle détaillé de chaque passant ; sa silhouette simple reste le repli.
const MODELES := {"joel":"passant_joel","estelle":"passante_estelle","armand":"passant_armand",
    "claudine":"passante_claudine","isaac":"rodrigue_bendskineur","sandrine":"passante_sandrine",
    "sylvie":"ngo_vendeuse","marcel":"tchoumi_affaires","paul":"eboa_notable","nadine":"passante_nadine"}

func setup() -> void:
    if not people.is_empty():
        return
    allure = reglages.vitesse
    _walker("joel",Vector3(6.2,0.12,-36.0),-42.0,-21.0,1)
    _walker("estelle",Vector3(7.1,0.12,-19.0),-29.0,-7.0,-1)
    _walker("armand",Vector3(6.2,0.12,28.5),23.0,40.0,1)
    _walker("claudine",Vector3(-7.1,0.12,-35.0),-40.0,-21.0,1)
    _walker("isaac",Vector3(-6.2,0.12,-8.0),-15.0,8.0,-1)
    _walker("sandrine",Vector3(-7.1,0.12,42.0),33.0,54.0,-1)
    _group("boutique","sylvie","marcel",Vector3(6.3,0.12,18.0),Vector3(7.05,0.12,19.1))
    _group("snack","paul","nadine",Vector3(-6.3,0.12,14.0),Vector3(-7.05,0.12,15.1))

func habiller(detaille: bool) -> void:
    for id in par_id:
        par_id[id].habiller(MODELES.get(id,"") if detaille else "")

func _fiche(liste: String, id: String) -> Dictionary:
    for l in reglages[liste]:
        if l.id==id:
            return l
    return {}

func _lignes(id: String) -> Array:
    var c := _fiche("conversations",id)
    return [c.ligne_1,c.ligne_2,c.ligne_3]

## Réglages F2 : noms, réponses, tenues, conversations et allure. Personne
## n'est recréé ni déplacé.
func regler(donnees: Dictionary) -> void:
    var avant := reglages
    reglages = donnees.duplicate(true)
    allure = reglages.vitesse
    for i in reglages.personnes.size():
        var f: Dictionary = reglages.personnes[i]
        var body: CharacterBody3D = par_id.get(f.id)
        if body==null:
            continue
        body.identity = f.nom
        _replies[body] = f.reponse
        for l in avant.personnes:
            if l.id==f.id and [l.haut,l.bas,l.peau]!=[f.haut,f.bas,f.peau]:
                body.rhabiller(Color(f.haut),Color(f.bas),Color(f.peau))
        body.porte_charge = f.bassine
    for conversation in conversations:
        conversation.lines = _lignes(conversation.id)
        _poser(conversation)

func _poser(conversation: Dictionary) -> void:
    var pose: StringName = POSES[_fiche("conversations",conversation.id).pose]
    conversation.a.geste_continu = pose
    conversation.b.geste_continu = pose
    conversation.a.interlocuteur = conversation.b
    conversation.b.interlocuteur = conversation.a

func _person(id: String, spawn: Vector3) -> CharacterBody3D:
    var fiche := _fiche("personnes",id)
    var body = Person.new()
    # Le nœud porte l'identifiant stable ; le nom affiché est une donnée.
    body.configure(id,Color(fiche.haut),Color(fiche.bas),Color(fiche.peau))
    body.identity = fiche.nom
    body.porte_charge = fiche.bassine
    par_id[id] = body
    _replies[body] = fiche.reponse
    add_child(body)
    body.position = spawn
    # Le passant heurte le décor par sa collision_mask, mais sa capsule
    # ne fait pas obstacle au protagoniste ou aux autres acteurs.
    body.collision_layer = 0
    body.active = true
    people.append(body)
    _reactions[body] = {"left":0.0, "heading":0.0}
    _cooldown[body] = 0.0
    return body

func _walker(id: String, spawn: Vector3, min_z: float, max_z: float, sign_z: int) -> void:
    var body := _person(id,spawn)
    walker_states.append({"body":body, "start":min_z, "end":max_z, "sign":sign_z, "pause":0.0, "stuck":0.0})
    body.direction = PI if sign_z > 0 else 0.0
    body.figure.rotation.y = body.direction

func _group(id: String, first: String, second: String, a: Vector3, b: Vector3) -> void:
    var person_a := _person(first,a)
    var person_b := _person(second,b)
    conversations.append({"id":id,"a":person_a, "b":person_b, "lines":_lignes(id), "offset":float(conversations.size())*4.0})
    _poser(conversations[-1])
    _face(person_a,person_b.position)
    _face(person_b,person_a.position)
    person_a.figure.rotation.y = person_a.direction
    person_b.figure.rotation.y = person_b.direction

func _within(a: Vector3, b: Vector3, distance: float) -> bool:
    return absf(a.y-b.y) < 1.5 and Vector2(a.x-b.x, a.z-b.z).length() <= distance

func _face(body: CharacterBody3D, position_world: Vector3) -> void:
    var toward := position_world-body.global_position
    if Vector2(toward.x,toward.z).length_squared() > 0.0025:
        body.direction = atan2(-toward.x,-toward.z)

## Le personnage le plus proche dans le rayon horizontal, sur le même niveau.
func nearest(position_world: Vector3, max_distance: float = GREET_DISTANCE) -> CharacterBody3D:
    var nearest_body: CharacterBody3D
    var best := maxf(max_distance,0.0)
    for body in people:
        if not is_instance_valid(body) or not _within(position_world, body.global_position,best):
            continue
        best = Vector2(position_world.x-body.global_position.x,position_world.z-body.global_position.z).length()
        nearest_body = body
    return nearest_body

## Un événement choisit un marcheur déjà présent, disponible et sur le même niveau.
func encounter_candidate(position_world: Vector3, max_distance: float = 3.2) -> CharacterBody3D:
    var candidate: CharacterBody3D
    var best := max_distance
    for state in walker_states:
        var body: CharacterBody3D = state.body
        if not is_instance_valid(body) or body.condition.mobility()==0.0:
            continue
        if _reactions[body].left>0.0 or float(_cooldown[body])>0.0 or not _within(position_world,body.global_position,best):
            continue
        best = Vector2(position_world.x-body.global_position.x,position_world.z-body.global_position.z).length()
        candidate = body
    return candidate

func begin_callout(body: CharacterBody3D, position_world: Vector3, seconds: float) -> void:
    if is_instance_valid(body) and _reactions.has(body):
        _react(body,position_world,seconds)

func end_callout(body: CharacterBody3D) -> void:
    if is_instance_valid(body) and _reactions.has(body):
        _reactions[body].left = 0.0
        _cooldown[body] = GREET_SECONDS

## Le passant se tourne vers le joueur et s'arrête quelques secondes.
## Aucun menu modal, aucune pause, aucune récompense de mission.
func greet(position_world: Vector3) -> String:
    last_social_outcome = "none"
    var body := nearest(position_world, GREET_DISTANCE)
    if body == null:
        return ""
    if float(_cooldown[body]) > 0.0 or float(_reactions[body].left) > 0.0:
        last_social_outcome = "cooldown"
        return ""
    _cooldown[body] = GREET_SECONDS
    # Une personne proche de sa destination peut être pressée. Elle ne dépend
    # d'aucune caractéristique d'identité du joueur ou du passant.
    for state in walker_states:
        if state.body == body:
            var goal: float = state.end if state.sign > 0 else state.start
            if absf(body.position.z-goal)<2.0 and state.pause<=0.0:
                last_social_outcome = "ignored"
                return str(body.identity)+" poursuit son chemin."
    # Quand deux personnes parlent, leur disponibilité varie au fil des
    # répliques. Un refus est verbal et ne modifie pas la physique du joueur.
    for conversation in conversations:
        if body != conversation.a and body != conversation.b:
            continue
        var phase := fposmod(_clock+float(conversation.offset),GROUP_PERIOD)
        if phase < GROUP_LINE_SECONDS:
            last_social_outcome = "ignored"
            return "La discussion continue."
        if phase < 2.0*GROUP_LINE_SECONDS:
            last_social_outcome = "declined"
            return str(body.identity)+" : Désolé, c'est une conversation privée."
        var partner: CharacterBody3D = conversation.b if body==conversation.a else conversation.a
        _react(body,position_world,4.0)
        _react(partner,position_world,4.0)
        _cooldown[partner] = 4.0
        last_social_outcome = "joined"
        return str(body.identity)+" : Oui, bien sûr, viens discuter avec nous !"
    _react(body,position_world,GREET_SECONDS)
    last_social_outcome = "accepted"
    return str(body.identity)+" : "+str(_replies[body])

func _react(body: CharacterBody3D, position_world: Vector3, seconds: float) -> void:
    _face(body,position_world)
    _reactions[body] = {"left":seconds,"heading":body.direction}
    # Une personne assise répond sans se lever ; une porteuse garde sa bassine en main.
    if body.geste_continu!=&"Assis" and not body.porte_charge:
        body.faire_geste(&"Salut",minf(seconds,GREET_SECONDS))

## Conversation contextuelle facultative. Les lignes sont toutes originales.
## Le HUD décide si et comment les afficher.
func overheard(position_world: Vector3, max_distance: float = 4.0) -> String:
    var result := ""
    var best := max_distance
    for conversation in conversations:
        var a: CharacterBody3D = conversation.a
        var b: CharacterBody3D = conversation.b
        if not _within(position_world,a.global_position,best) and not _within(position_world,b.global_position,best):
            continue
        if _reactions[a].left > 0.0 or _reactions[b].left > 0.0:
            continue
        var phase := fposmod(_clock+float(conversation.offset),GROUP_PERIOD)
        var line_index := int(phase/GROUP_LINE_SECONDS)
        if line_index >= conversation.lines.size():
            continue
        var speaker := a if line_index % 2 == 0 else b
        result = str(speaker.identity)+" : "+str(conversation.lines[line_index])
        best = minf(best,Vector2(position_world.x-speaker.global_position.x,position_world.z-speaker.global_position.z).length())
    for encounter in _encounters:
        var a: CharacterBody3D = encounter.a
        var b: CharacterBody3D = encounter.b
        if _reactions[a].left>0.0 or _reactions[b].left>0.0:
            continue
        var speaker := a if encounter.left>1.5 else b
        if _within(position_world,speaker.global_position,best):
            best = Vector2(position_world.x-speaker.global_position.x,position_world.z-speaker.global_position.z).length()
            result = str(speaker.identity)+(" : Bonjour !" if speaker==a else " : Salut, bonne journée.")
    return result

## À appeler exclusivement pendant un frame physique.
func tick(delta: float) -> void:
    if delta <= 0.0:
        return
    _clock += delta
    for body in people:
        var reaction: Dictionary = _reactions[body]
        reaction.left = maxf(0.0,float(reaction.left)-delta)
        _cooldown[body] = maxf(0.0,float(_cooldown[body])-delta)
    for state in walker_states:
        _walk(state,delta)
    for conversation in conversations:
        var a: CharacterBody3D = conversation.a
        var b: CharacterBody3D = conversation.b
        for body: CharacterBody3D in [a,b]:
            var partner := b if body == a else a
            if _reactions[body].left > 0.0:
                body.direction = _reactions[body].heading
            else:
                _face(body,partner.global_position)
            body.drive(Vector2.ZERO,0.0,false,delta,false)
    _passer_greetings(delta)

## Lorsque deux passants se croisent, ils échangent un salut sans quitter
## leur trajet. Une temporisation par paire évite les salutations répétitives.
func _passer_greetings(delta: float) -> void:
    for key in _encounter_cooldown.keys():
        _encounter_cooldown[key] = maxf(0.0,float(_encounter_cooldown[key])-delta)
    for i in range(_encounters.size()-1,-1,-1):
        _encounters[i].left -= delta
        if _encounters[i].left<=0.0:
            _encounters.remove_at(i)
    for i in walker_states.size():
        var ai: Dictionary = walker_states[i]
        var a: CharacterBody3D = ai.body
        for j in range(i+1,walker_states.size()):
            var bi: Dictionary = walker_states[j]
            var b: CharacterBody3D = bi.body
            var key := str(i)+"-"+str(j)
            if float(_encounter_cooldown.get(key,0.0))>0.0 or ai.sign==bi.sign:
                continue
            if a.condition.mobility()==0.0 or b.condition.mobility()==0.0:
                continue
            if _reactions[a].left>0.0 or _reactions[b].left>0.0:
                continue
            if signf(a.position.x)==signf(b.position.x) and _within(a.global_position,b.global_position,1.9):
                _encounters.append({"a":a,"b":b,"left":3.0})
                _encounter_cooldown[key] = 20.0

func _walk(state: Dictionary, delta: float) -> void:
    var body: CharacterBody3D = state.body
    if body.condition.mobility()==0.0:
        body.drive(Vector2.ZERO,0.0,false,delta,false)
        return
    if _reactions[body].left > 0.0:
        body.direction = _reactions[body].heading
        body.drive(Vector2.ZERO,0.0,false,delta,false)
        return
    var target_z: float = state.end if state.sign > 0 else state.start
    var reaches_target := absf(target_z-body.position.z)<0.18 or (target_z-body.position.z)*float(state.sign)<0.0
    if reaches_target:
        state.sign = -state.sign
        state.pause = 1.3
        state.stuck = 0.0
    state.pause = maxf(0.0,float(state.pause)-delta)
    if state.pause > 0.0:
        body.drive(Vector2.ZERO,0.0,false,delta,false)
        return
    var start_z := body.position.z
    # Les trottoirs sont rectilignes ; conserver x et varier seulement z.
    # drive() réalise collisions, gravité et animation de marche.
    var input_z := float(state.sign)*allure/WALK_NOMINAL_SPEED
    body.drive(Vector2(0.0,input_z),0.0,false,delta,false)
    if absf(body.position.z-start_z) < delta*0.15:
        state.stuck += delta
        if state.stuck > 0.7:
            state.sign = -state.sign
            state.pause = 1.0
            state.stuck = 0.0
    else:
        state.stuck = 0.0
