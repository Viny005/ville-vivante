extends RefCounted
## Sérialisation de la rue expérimentale. La configuration F2 reste distincte.
## Toute restauration s'appuie sur un état préparé et validé avant mutation.
const Errand = preload("res://mission.gd")
const Wallet = preload("res://wallet.gd")
const Encounters = preload("res://encounters.gd")
const Conditions = preload("res://city_conditions.gd")
const Damage = preload("res://vehicle_damage.gd")
const Traffic = preload("res://traffic.gd")
const MISSION_PAYMENT := "mission:akwa-repere:v1"
var last_error := ""

func _vec(point: Vector3) -> Array:
    return [point.x,point.y,point.z]

func _number(value: Variant, lo: float, hi: float, integer: bool = false) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value)>=lo and float(value)<=hi and (not integer or float(value)==floorf(float(value)))

func _position(raw: Variant) -> bool:
    return raw is Array and raw.size()==3 and _number(raw[0],-33.8,33.8) and _number(raw[1],-.10,2.0) and _number(raw[2],-88.8,88.8)

func _point(raw: Array) -> Vector3:
    return Vector3(float(raw[0]),float(raw[1]),float(raw[2]))

func _fail(message: String) -> Dictionary:
    last_error = message
    return {}

func capture(world) -> Dictionary:
    var players: Array = []
    for i in world.characters.size():
        var body: CharacterBody3D = world.characters[i]
        players.append({"slot":i,"position":_vec(body.position),"direction":wrapf(body.direction,-PI,PI),
            "condition":body.condition.snapshot(),"wallet":world.wallets[i].snapshot()})
    var cars: Array = []
    for car in world.traffic.vehicles:
        cars.append({"plate":car.plate_id,"position":_vec(car.position),"speed":car.speed,"damage":car.damage.snapshot()})
    var npcs: Array = []
    for body in world.pedestrians.people:
        npcs.append({"id":body.identity,"position":_vec(body.position),"direction":wrapf(body.direction,-PI,PI),
            "condition":body.condition.snapshot()})
    var walks: Array = []
    for walker in world.pedestrians.walker_states:
        walks.append({"id":walker.body.identity,"sign":walker.sign,"pause":walker.pause})
    return {"version":1,"map":"akwa-prototype-1","minute":world.game_minute(),"player":world.player_index,
        "heading":wrapf(world.heading,-PI,PI),"pitch":world.pitch,"players":players,"mission":world.mission.snapshot(),
        "encounters":world.encounters.snapshot(),"vehicles":cars,"npcs":npcs,"walks":walks,
        "npc_clock":world.pedestrians._clock,"city_events":world.conditions.events.duplicate(true),
        "transaction_seq":world.transaction_seq}

func _safe_point(world, point: Vector3) -> bool:
    # Vérifier le volume statique de la rue. Les véhicules sont validés à
    # partir de leur position sauvegardée, pas de leur position actuelle.
    var shape := CapsuleShape3D.new()
    shape.radius = .21
    shape.height = 1.48
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = Transform3D(Basis.IDENTITY,point+Vector3(0,.92,0))
    query.collision_mask = 1
    var excluded: Array[RID] = []
    for car in world.traffic.vehicles:
        excluded.append(car.get_rid())
    query.exclude = excluded
    return world.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _validate_payment(prepared_wallets: Array, mission) -> bool:
    for i in prepared_wallets.size():
        var ledger = prepared_wallets[i]
        var expected: bool = mission.stage=="completed" and mission.owner==i and mission.reward>0
        if ledger.has_transaction(MISSION_PAYMENT)!=expected:
            return false
        if expected and ledger.transaction(MISSION_PAYMENT)!={"id":MISSION_PAYMENT,"kind":"earn","source":"","destination":"cash","amount":mission.reward}:
            return false
    return true

func prepare(state: Dictionary, world) -> Dictionary:
    last_error = ""
    if state.get("version")!=1 or state.get("map")!="akwa-prototype-1":
        return _fail("Version ou carte de sauvegarde incompatible.")
    if not _number(state.get("minute"),0,100000000,true) or not _number(state.get("player"),0,world.characters.size()-1,true) or not _number(state.get("heading"),-PI-.001,PI+.001) or not _number(state.get("pitch"),-.881,.181) or not _number(state.get("transaction_seq"),0,100000000,true) or not _number(state.get("npc_clock"),0,100000000):
        return _fail("Horloge, caméra ou protagoniste invalide.")
    for key in ["players","vehicles","npcs","walks","city_events"]:
        if not (state.get(key) is Array):
            return _fail("Liste du monde invalide : "+key)
    for key in ["mission","encounters"]:
        if not (state.get(key) is Dictionary):
            return _fail("État invalide : "+key)
    if state.players.size()!=world.characters.size() or state.vehicles.size()!=world.traffic.vehicles.size() or state.npcs.size()!=world.pedestrians.people.size() or state.walks.size()!=world.pedestrians.walker_states.size() or state.city_events.size()>500:
        return _fail("Population ou nombre de véhicules incompatible.")
    var mission := Errand.new()
    if not mission.restore(state.mission):
        return _fail("Progression de mission incohérente.")
    var prepared_wallets: Array = []
    for i in state.players.size():
        var record: Variant = state.players[i]
        if not (record is Dictionary) or record.get("slot")!=i or not _position(record.get("position")) or not _number(record.get("direction"),-PI-.001,PI+.001) or not _number(record.get("condition"),0,1):
            return _fail("État du protagoniste invalide.")
        if not _safe_point(world,_point(record.position)):
            return _fail("Position sauvegardée dans un obstacle statique.")
        var wallet := Wallet.new()
        if not wallet.restore(record.get("wallet")):
            return _fail("Portefeuille incohérent : "+wallet.last_error)
        # Le compteur global est conservé avec le journal.
        for tx in wallet.snapshot().transactions:
            if str(tx.id).begins_with("ui:"):
                var suffix: String = str(tx.id).trim_prefix("ui:")
                if not suffix.is_valid_int() or int(suffix)<1 or int(suffix)>int(state.transaction_seq):
                    return _fail("Compteur de transfert incohérent.")
        prepared_wallets.append(wallet)
    if not _validate_payment(prepared_wallets,mission):
        return _fail("Paiement de mission incohérent avec le journal.")
    var director := Encounters.new(-1,world.configuration.data.events)
    director.probe_gap = world.configuration.data.probe_gap
    director.global_gap = world.configuration.data.global_gap
    director.speaker_gap = world.configuration.data.speaker_gap
    if not director.restore(state.encounters):
        return _fail("Historique des rencontres invalide.")
    for entry in director.history.values():
        if int(entry.owner)>=world.characters.size() or int(entry.minute)>int(state.minute):
            return _fail("Historique des rencontres hors période/identité.")
    for i in state.vehicles.size():
        var record: Variant = state.vehicles[i]
        var car = world.traffic.vehicles[i]
        if not (record is Dictionary) or record.get("plate")!=car.plate_id or not _position(record.get("position")) or absf(float(record.position[0])-car.lane)>.03 or absf(float(record.position[1])-.035)>.05 or absf(float(record.position[2]))>Traffic.EDGE+.1 or not _number(record.get("speed"),0,Traffic.MAX_SPEED+.01) or not (record.get("damage") is Dictionary):
            return _fail("État de véhicule invalide.")
        var damage := Damage.new()
        if not damage.restore(record.damage):
            return _fail("Dégâts de véhicule invalides.")
        # Une sauvegarde ne peut replacer un protagoniste au milieu d'une voiture.
        for person in state.players:
            var offset := _point(person.position)-_point(record.position)
            if absf(offset.y)<1.5 and absf(offset.x)<1.08 and absf(offset.z)<2.30:
                return _fail("Position sauvegardée occupée par un véhicule.")
    for i in state.npcs.size():
        var record: Variant = state.npcs[i]
        if not (record is Dictionary) or record.get("id")!=world.pedestrians.people[i].identity or not _position(record.get("position")) or not _number(record.get("direction"),-PI-.001,PI+.001) or not _number(record.get("condition"),0,1):
            return _fail("État de passant invalide.")
    for i in state.walks.size():
        var record: Variant = state.walks[i]
        if not (record is Dictionary) or record.get("id")!=world.pedestrians.walker_states[i].body.identity or record.get("sign") not in [-1,1] or not _number(record.get("pause"),0,60):
            return _fail("Trajet de passant invalide.")
    var prepared_conditions := Conditions.new()
    for entry in state.city_events:
        if not (entry is Dictionary) or not _number(entry.get("start"),0,100000000,true) or not _number(entry.get("end"),0,100000000,true) or not (entry.get("zone") is String) or not (entry.get("kind") is String):
            return _fail("Événement urbain invalide.")
        if not prepared_conditions.schedule_event(entry.zone,entry.kind,int(entry.start),int(entry.end-entry.start)):
            return _fail("Événement urbain incohérent.")
    return {"mission":mission,"wallets":prepared_wallets,"encounters":director,"conditions":prepared_conditions}

func validate(state: Dictionary, world) -> bool:
    return not prepare(state,world).is_empty()

func restore(state: Dictionary, world) -> bool:
    var staged := prepare(state,world)
    if staged.is_empty():
        return false
    if not world.encounters.pending.is_empty():
        world.end_encounter()
    world.player_index = int(state.player)
    for i in world.characters.size():
        var body: CharacterBody3D = world.characters[i]
        var record: Dictionary = state.players[i]
        body.position = _point(record.position)
        body.velocity = Vector3.ZERO
        body.direction = float(record.direction)
        body.figure.rotation.y = body.direction
        body.active = i==world.player_index
        body.condition.restore(float(record.condition))
    for i in world.traffic.vehicles.size():
        var car = world.traffic.vehicles[i]
        car.position = _point(state.vehicles[i].position)
        car.velocity = Vector3.ZERO
        car.speed = float(state.vehicles[i].speed)
        car.restore_damage(state.vehicles[i].damage)
    for i in world.pedestrians.people.size():
        var body = world.pedestrians.people[i]
        var record: Dictionary = state.npcs[i]
        body.position = _point(record.position)
        body.velocity = Vector3.ZERO
        body.direction = float(record.direction)
        body.figure.rotation.y = body.direction
        body.condition.restore(float(record.condition))
        world.pedestrians._reactions[body] = {"left":0.0,"heading":body.direction}
        world.pedestrians._cooldown[body] = 0.0
    for i in world.pedestrians.walker_states.size():
        world.pedestrians.walker_states[i].sign = int(state.walks[i].sign)
        world.pedestrians.walker_states[i].pause = float(state.walks[i].pause)
        world.pedestrians.walker_states[i].stuck = 0.0
    world.pedestrians._clock = float(state.npc_clock)
    world.pedestrians._encounters.clear()
    world.pedestrians._encounter_cooldown.clear()
    world.mission = staged.mission
    world.wallets = staged.wallets
    world.encounters = staged.encounters
    world.conditions = staged.conditions
    world.transaction_seq = int(state.transaction_seq)
    world.clock_anchor_minute = int(state.minute)
    world.clock_anchor_elapsed = 0.0
    world.time_elapsed = 0.0
    world.heading = float(state.heading)
    world.pitch = float(state.pitch)
    world.phone_open = false
    world.social_reply = ""
    world.social_time = 0.0
    world.lighting_minute = -1
    world.update_daylight()
    world.update_rain(0.0)
    world.update_camera(0)
    world.update_hud()
    return true
