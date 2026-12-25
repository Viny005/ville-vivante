extends Node3D
## Circulation autonome à deux sens pour l'axe expérimental, pas un simulateur
## de conduite. Recyclage des véhicules uniquement à distance du joueur.
const Vehicle = preload("res://traffic_vehicle.gd")
const EDGE := 82.0
const MIN_GAP := 2.0
const RECYCLE_DISTANCE := 48.0
const MAX_SPEED := 8.5
var max_speed := MAX_SPEED
var damage_factor := 1.0
var vehicles: Array[CharacterBody3D] = []
## Un conducteur différent par véhicule, dans l'ordre des identifiants.
const CONDUCTEURS := ["barthelemy_taximan","tchoumi_affaires","passante_sandrine","passant_armand","barthelemy_taximan","passant_joel"]

func setup() -> void:
    var colors := [Color("#d6b43b"),Color("#84969d"),Color("#dedbd0"),Color("#375d68"),Color("#d6b43b"),Color("#575f63")]
    for i in colors.size():
        var direction := 1.0 if i<3 else -1.0
        var body := Vehicle.new()
        body.configure("VV %04d" % (i+1),colors[i],i==0 or i==4,-direction*2.15,direction)
        add_child(body)
        body.position = Vector3(body.lane,.035,(-61.0+49.0*(i%3))*direction)
        vehicles.append(body)

func configurer(reglages: Dictionary) -> void:
    max_speed = reglages.max_speed
    damage_factor = reglages.damage_factor
    for i in vehicles.size():
        var voiture: Dictionary = reglages.cars[i]
        var detaille: bool = reglages.vehicles
        vehicles[i].habiller(voiture.model,Color(voiture.color),voiture.plate,
            CONDUCTEURS[i] if reglages.drivers else "",detaille)
        if vehicles[i].realiste!=null:
            vehicles[i].realiste.seuil_vitre = reglages.glass_threshold
            vehicles[i].refresh_damage()

func regler_nuit(nuit: bool) -> void:
    for car in vehicles:
        if car.realiste!=null:
            car.realiste.regler_feux(false,nuit)

func gap_ahead(car: CharacterBody3D, people: Array) -> float:
    var gap: float = EDGE-car.position.z*car.direction
    for other in vehicles:
        if other==car or other.direction!=car.direction:
            continue
        var ahead: float = (other.position.z-car.position.z)*car.direction
        if ahead>0:
            gap = minf(gap,ahead-2.0*Vehicle.HALF_LENGTH)
    # Passants et protagonistes : anticipation dans un corridor élargi,
    # indépendamment des layers physiques propres à leur simulation sociale.
    for person in people:
        if not is_instance_valid(person):
            continue
        var pos: Vector3 = person.global_position
        var predicted := pos
        if person is CharacterBody3D:
            predicted += person.velocity*.65
        for point in [pos,predicted]:
            if absf(point.x-car.global_position.x)>Vehicle.HALF_WIDTH+.54 or absf(point.y-car.global_position.y)>1.8:
                continue
            var ahead: float = (point.z-car.global_position.z)*car.direction
            if ahead>=-Vehicle.HALF_LENGTH:
                gap = minf(gap,ahead-Vehicle.HALF_LENGTH-.35)
    return maxf(0.0,gap)

func tick(delta: float, player: Vector3, people: Array, conditions, minute: int) -> void:
    # Les distances sont déterminées avant les déplacements, même si les
    # voitures sont ensuite déplacées successivement par le moteur physique.
    var gaps: Array[float] = []
    for car in vehicles:
        gaps.append(gap_ahead(car,people))
    for i in vehicles.size():
        var car := vehicles[i]
        var at_end: bool = car.position.z*car.direction >= EDGE-.12
        if car.damage.speed_factor()==0.0:
            car.speed = 0.0
            car.animate(0,true)
            continue
        if at_end:
            car.speed = 0.0
            var entry := Vector3(car.lane,.035,-EDGE*car.direction)
            if car.position.distance_to(player)>RECYCLE_DISTANCE and entry.distance_to(player)>RECYCLE_DISTANCE and entry_clear(entry,car,people):
                car.position = entry
            car.animate(0,true)
            continue
        var local: Dictionary = conditions.conditions(conditions.sector(car.position),minute)
        var limit: float = max_speed*(.72 if local.get("rush",false) else 1.0)*car.damage.speed_factor()*float(local.get("weather_speed",1.0))
        if local.get("road_event",false):
            limit *= .48
        var gap := gaps[i]
        # Freinage progressif puis immobilisation ; la distance restante est
        # une borne dure même pour un grand delta ou un obstacle soudain.
        var stop_gap := 0.0 if gap >= EDGE-car.position.z*car.direction-.001 else MIN_GAP
        var allowed := maxf(0.0,gap-stop_gap)
        var desired := minf(limit,sqrt(2.0*3.5*allowed))
        var before: float = car.speed
        car.speed = move_toward(car.speed,desired,delta*(2.2 if desired>car.speed else 5.0))
        var distance := minf(car.speed*delta,allowed)
        var prior: Vector3 = car.position
        var collision := car.move_and_collide(Vector3(0,0,distance*car.direction))
        var travelled := absf(car.position.z-prior.z)
        if collision!=null and distance>0.0:
            # Impulsion normalisée pour le jeu, pas un modèle de sécurité routière.
            var other := collision.get_collider()
            var relative: Vector3 = Vector3(0,0,car.direction*car.speed) - collision.get_collider_velocity()
            if other is Vehicle:
                relative = Vector3(0,0,car.direction*car.speed-other.direction*other.speed)
            var intensity := clampf(-relative.dot(collision.get_normal())/MAX_SPEED,0.0,1.0)
            var force := intensity*damage_factor
            if car.register_contact(car.to_local(collision.get_position()),force):
                if other is Vehicle:
                    other.register_contact(other.to_local(collision.get_position()),force)
                elif is_instance_valid(other) and other.has_method("apply_incident") and intensity>.26:
                    # Evenement abstrait, uniquement sur les adultes du prototype.
                    other.apply_incident(1 if intensity<.55 else 2 if intensity<.85 else 3)
        elif travelled>.04:
            car.contact_latched = false
        if collision!=null or distance<car.speed*delta-.001:
            car.speed = 0.0
        car.animate(travelled,car.speed<before-.01 or car.speed<.05)

func entry_clear(entry: Vector3, car: CharacterBody3D, people: Array) -> bool:
    for other in vehicles:
        if other!=car and absf(other.position.x-entry.x)<1.9 and absf(other.position.z-entry.z)<Vehicle.HALF_LENGTH*2+MIN_GAP:
            return false
    for person in people:
        if is_instance_valid(person) and absf(person.global_position.x-entry.x)<1.6 and absf(person.global_position.z-entry.z)<5.0:
            return false
    return true
