extends SceneTree

var world
var failed := 0
var passed := 0

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func frames(count: int) -> void:
    for _i in range(count):
        await physics_frame

func press(action: StringName) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)

func walk(action: StringName, ticks: int) -> void:
    Input.action_press(action)
    await frames(ticks)
    Input.action_release(action)
    await frames(8)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(12)
    var person = world.actor()
    check(world.characters.size()==3,"trois personnages distincts")
    check(person.is_on_floor(),"joueur posé sur le sol")
    var car_start: Vector3 = world.traffic.vehicles[0].position
    var start: Vector3 = person.position
    await walk("walk_forward",60)
    check(person.position.distance_to(start)>2.0,"déplacement physique sans ouvrir le téléphone")
    check(world.traffic.vehicles[0].position.distance_to(car_start)>.5,"circulation intégrée dans la scène principale")
    var saved_elapsed: float = world.time_elapsed
    var initial_minute: int = world.game_minute()
    world.time_elapsed += 3600.0
    check(world.game_minute()-initial_minute==1440,"une heure active égale une journée virtuelle")
    world.time_elapsed = saved_elapsed
    await press("phone")
    check(world.phone_open and world.phone_panel.visible and not paused,"téléphone latéral sans pause")
    start = person.position
    await walk("walk_forward",60)
    check(person.position.distance_to(start)>2.0,"déplacement maintenu avec téléphone ouvert")
    await press("later")
    check(not world.phone_open and world.mission.stage=="incoming","appel différé sans délai imposé")
    await press("phone")
    await press("interact")
    check(world.mission.stage=="tour" and world.mission.owner==0,"appel accepté en exploration")
    await press("phone")
    check(not world.phone_open and world.mission.stage=="tour","mission conservée téléphone fermé")
    start=person.position
    await press("switch_person")
    check(world.player_index==1 and world.actor()!=person,"changement de protagoniste")
    check(person.position.distance_to(start)<1.0 and world.mission.owner==0,"position et propriétaire de mission conservés")
    await press("switch_person")
    check(world.player_index==2,"troisième protagoniste")
    await press("switch_person")
    check(world.actor()==person,"retour au protagoniste initial")
    check(not world.mission.interact(0,Vector3(0,0,500)),"pas de validation de repère à distance")
    await exercise_mission("photo")
    world.mission = load("res://mission.gd").new()
    world.mission.accept(0)
    await exercise_mission("tickets")
    var neighbour = world.pedestrians.people[0]
    person.position = neighbour.position + Vector3(.5,0,0)
    person.velocity = Vector3.ZERO
    await frames(3)
    await press("greet")
    check(not world.social_reply.is_empty() and not paused,"salutation de proximité depuis le monde")
    var before_greeting: Vector3 = person.position
    await walk("walk_forward",40)
    check(person.position.distance_to(before_greeting)>1.0,"départ possible pendant une réaction sociale")
    # Marcher à travers une façade depuis le trottoir doit être bloqué.
    person.position = Vector3(7.0,.22,-3.0)
    person.velocity = Vector3.ZERO
    await frames(12)
    world.heading = 0
    await walk("walk_right",100)
    check(person.position.x<10.5,"collision bâtiment / joueur")
    check(person.position.y<1.0,"joueur reste au niveau du trottoir")
    print("BILAN ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func travel_to(stage: String) -> void:
    var node: Vector3 = world.mission.TARGETS[stage]
    world.actor().position = Vector3(node.x,.35,node.z)
    world.actor().velocity = Vector3.ZERO
    await frames(15)
    await press("interact")

func exercise_mission(outcome: String) -> void:
    var person = world.actor()
    await travel_to("tour")
    check(world.mission.stage=="portail","repère de la tour validé")
    await travel_to("portail")
    check(world.mission.stage=="choice","repère du portail validé")
    world.phone_open = true
    if outcome=="photo":
        await press("choice_two")
    else:
        await press("choice_one")
        check(world.mission.stage=="boutique","solution tickets sélectionnée")
        await travel_to("boutique")
    check(world.mission.stage=="completed" and world.mission.outcome==outcome and world.mission.reward==1500,"fin "+outcome)
    check(not world.mission.choose(0,1) and not world.mission.interact(0,Vector3.ZERO) and world.mission.reward==1500,"récompense non répétable")
