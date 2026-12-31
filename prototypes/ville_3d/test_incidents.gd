extends SceneTree

const Damage = preload("res://vehicle_damage.gd")
const Condition = preload("res://character_condition.gd")
const Vehicle = preload("res://traffic_vehicle.gd")
const Person = preload("res://player.gd")
const Traffic = preload("res://traffic.gd")
const Conditions = preload("res://city_conditions.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func make_car(id: String) -> CharacterBody3D:
    var car := Vehicle.new()
    car.configure(id,Color("#d6b43b"),true,0.0,1.0)
    return car

func run() -> void:
    var car := make_car("VV TEST 1")
    root.add_child(car)
    var intact: AABB = car.shell_parts[0].node.mesh.get_aabb()
    check(car.damage.speed_factor()==1.0,"voiture intacte à sa création")
    check(not car.apply_impact(Vector3(0,.7,2.18),.05),"contact léger sans dégâts")
    check(not car.apply_impact(Vector3(0,.7,2.18),NAN),"intensité non finie rejetée")
    check(car.apply_impact(Vector3(0,.7,2.18),1.0),"impact frontal appliqué")
    check(is_equal_approx(car.damage.level(&"front"),.62) and car.damage.level(&"rear")==0.0,"zone frontale indépendante")
    var dented: AABB = car.shell_parts[0].node.mesh.get_aabb()
    check(dented.end.z<intact.end.z-.2 and is_equal_approx(dented.position.z,intact.position.z),"vrai maillage raccourci à l'avant seulement")
    check(car.damage.speed_factor()<1.0 and car.damage.speed_factor()>0.0,"performances dégradées")
    check(car.apply_impact(Vector3(0,.7,2.18),1.0) and car.damage.speed_factor()==0.0,"immobilisation ludique après dégâts cumulés")
    check(not car.front_lights[0].visible and car.rear_lights[0].visible,"feux avant désactivés, arrière intact")
    check(not car.apply_impact(Vector3(0,.7,2.18),1.0),"saturation sans nouveau maillage")
    var saved: Dictionary = car.damage.snapshot()
    var parsed: Dictionary = JSON.parse_string(JSON.stringify(saved))
    car.repair_damage()
    check(car.shell_parts[0].node.mesh.get_aabb().is_equal_approx(intact) and car.front_lights[0].visible,"réparation restaure géométrie et phares")
    check(car.damage.speed_factor()==1.0 and car.plate_id=="VV TEST 1","réparation sans changement d'identité")
    check(car.restore_damage(parsed) and car.damage.snapshot()==saved,"aller-retour JSON de l'état")
    var invalid := saved.duplicate()
    invalid[&"rear"] = -0.5
    check(not car.restore_damage(invalid) and car.damage.snapshot()==saved,"restauration invalide atomiquement rejetée")
    car.repair_damage()
    check(car.apply_impact(Vector3(-.92,.8,0),.9) and car.damage.level(&"left")>0.0 and car.damage.level(&"right")==0.0,"impact latéral gauche localisé")
    check(car.apply_impact(Vector3(0,.7,-2.18),.8) and car.damage.level(&"rear")>0.0 and car.damage.level(&"front")==0.0,"impact arrière localisé")
    check(car.register_contact(Vector3(.92,.8,0),.7) and not car.register_contact(Vector3(.92,.8,0),.7),"même contact non compté deux fois")
    car.queue_free()
    await process_frame

    var traffic := Traffic.new()
    root.add_child(traffic)
    var moving := make_car("VV TEST 2")
    traffic.add_child(moving)
    moving.position.y = .035
    moving.speed = 7.0
    traffic.vehicles.append(moving)
    var wall := StaticBody3D.new()
    var wall_shape := CollisionShape3D.new()
    var wall_box := BoxShape3D.new()
    wall_box.size = Vector3(3,2,1)
    wall_shape.shape = wall_box
    wall.add_child(wall_shape)
    root.add_child(wall)
    wall.position = Vector3(0,1,3.0)
    var weather := Conditions.new()
    for i in 20:
        await physics_frame
        traffic.tick(1.0/60.0,Vector3(10,0,0),[],weather,720)
    check(moving.damage.level(&"front")>0.0 and moving.damage.level(&"rear")==0.0,"collision physique avec obstacle : dégâts frontaux automatiques")
    check(moving.position.z<.40,"obstacle non traversé")
    var after: Dictionary = moving.damage.snapshot()
    for i in 30:
        await physics_frame
        traffic.tick(1.0/60.0,Vector3(10,0,0),[],weather,720)
    check(moving.damage.snapshot()==after,"pas d'accumulation artificielle à l'arrêt contre l'obstacle")
    wall.queue_free()
    traffic.queue_free()
    await process_frame

    var adult := Person.new()
    adult.configure("Adulte test",Color("#dddddd"),Color("#34404b"),Color("#825b42"))
    root.add_child(adult)
    adult.active = true
    var ground := StaticBody3D.new()
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(100,1,100)
    ground_shape.shape = ground_box
    ground.add_child(ground_shape)
    root.add_child(ground)
    ground.position.y = -.5
    for i in 30:
        await physics_frame
        adult.drive(Vector2(0,-1),0,true,1.0/60.0,false)
    check(is_equal_approx(absf(adult.velocity.z),5.6),"course normale sur sol physique")
    check(not adult.apply_incident(0) and adult.condition.state()==Condition.State.WELL,"événement invalide sans effet")
    check(adult.apply_incident(1) and adult.condition.state()==Condition.State.HURT,"état léger")
    for i in 30:
        await physics_frame
        adult.drive(Vector2(0,-1),0,true,1.0/60.0,false)
    check(absf(adult.velocity.z)<3.2 and absf(adult.velocity.z)>1.0,"course désactivée et mouvement ralenti")
    check(adult.apply_incident(2) and adult.condition.state()==Condition.State.LIMITED,"mobilité réduite")
    check(adult.apply_incident(3) and adult.condition.state()==Condition.State.NEEDS_HELP,"besoin de secours")
    for i in 30:
        await physics_frame
        adult.drive(Vector2(0,-1),0,true,1.0/60.0,true)
    check(absf(adult.velocity.z)<.01 and not adult.phone.visible,"immobilisation et animation téléphone désactivée")
    check(not adult.condition.restore(NAN) and adult.condition.state()==Condition.State.NEEDS_HELP,"état incohérent rejeté")
    adult.condition.receive_care()
    for i in 30:
        await physics_frame
        adult.drive(Vector2(0,-1),0,true,1.0/60.0,false)
    check(adult.condition.state()==Condition.State.WELL and is_equal_approx(absf(adult.velocity.z),5.6),"soins fictifs et mobilité restaurée")
    check(adult.condition.restore(.48) and adult.condition.state()==Condition.State.LIMITED,"restauration d'état valide")
    adult.condition.receive_care()
    # Collision imprévue : personne absente de la liste d'anticipation pour
    # vérifier le contact physique indépendamment du freinage de sécurité.
    adult.active = false
    adult.position = Vector3(0,0,3.0)
    adult.velocity = Vector3.ZERO
    var unexpected := Traffic.new()
    root.add_child(unexpected)
    var crossing := make_car("VV TEST 3")
    unexpected.add_child(crossing)
    crossing.position.y = .035
    crossing.speed = 7.0
    unexpected.vehicles.append(crossing)
    for i in 12:
        await physics_frame
        unexpected.tick(1.0/60.0,Vector3(10,0,0),[],weather,720)
    check(adult.condition.state()!=Condition.State.WELL,"contact physique imprévu transmet un événement au personnage adulte")
    var prior_condition: float = adult.condition.snapshot()
    for i in 20:
        await physics_frame
        unexpected.tick(1.0/60.0,Vector3(10,0,0),[],weather,720)
    check(adult.condition.snapshot()==prior_condition,"contact continu n'accumule pas les blessures artificiellement")
    print("BILAN INCIDENTS ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
