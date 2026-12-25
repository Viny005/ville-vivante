extends SceneTree

var passed := 0
var failed := 0
var pedestrians

func _initialize() -> void:
    call_deferred("run")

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
        pedestrians.tick(1.0/60.0)

func run() -> void:
    var scene := Node3D.new()
    root.add_child(scene)
    var city = load("res://city.gd").new()
    scene.add_child(city)
    city.build()
    pedestrians = load("res://pedestrians.gd").new()
    scene.add_child(pedestrians)
    pedestrians.setup()
    pedestrians.setup()
    check(pedestrians.people.size()==10,"dix passants fictifs, création idempotente")
    check(pedestrians.walker_states.size()==6 and pedestrians.conversations.size()==2,"six passants mobiles et deux groupes")
    var transparent := true
    for person in pedestrians.people:
        transparent = transparent and person.collision_layer==0 and person.collision_mask==1
    check(transparent,"collisions avec le décor sans obstacle pour le joueur")
    await frames(20)
    var all_grounded := true
    for person in pedestrians.people:
        all_grounded = all_grounded and person.is_on_floor()
    check(all_grounded,"tous les passants posés sur le sol")
    var first: CharacterBody3D = pedestrians.people[0]
    var before: Vector3 = first.global_position
    await frames(120)
    check(absf(first.global_position.z-before.z)>1.5,"déplacement autonome réel")
    check(absf(first.global_position.x-before.x)<0.1,"trajet sur le trottoir")
    var player_position: Vector3 = first.global_position+Vector3(-0.9,0,0)
    check(pedestrians.nearest(player_position)==first,"passant proche reconnu")
    check(pedestrians.nearest(player_position+Vector3(0,20,0))==null,"autre niveau exclu")
    check(pedestrians.greet(Vector3(0,0,130))=="","pas de salut à distance")
    check(pedestrians.greet(player_position).begins_with("Joël"),"salut contextuel immédiat")
    await frames(20)
    var stopped := first.global_position
    check(absf(first.velocity.z)<0.05 and not paused,"réaction arrêtée, simulation non mise en pause")
    check(pedestrians.greet(player_position)=="","pas de salut répété pendant la réaction")
    await frames(40)
    check(first.global_position.distance_to(stopped)<0.04,"arrêt naturel pendant le salut")
    await frames(180)
    check(first.global_position.distance_to(stopped)>0.5,"reprise autonome du trajet")
    var group: Dictionary = pedestrians.conversations[0]
    var group_pos: Vector3 = group.a.global_position
    var line: String = pedestrians.overheard(group_pos)
    check(not line.is_empty(),"conversation entre passants observable")
    await frames(240)
    check(pedestrians.overheard(group_pos)!=line,"alternance des répliques ou silence")
    check(pedestrians.overheard(Vector3(0,0,160))=="","pas de réplique hors portée")
    # Horloge explicite pour tester les trois contextes d'une même discussion.
    pedestrians._clock = 0.1
    check(not pedestrians.greet(group_pos).is_empty() and pedestrians.last_social_outcome=="ignored",
        "conversation occupée : le joueur est d'abord ignoré")
    pedestrians._cooldown[group.a] = 0.0
    pedestrians._clock = 5.0
    check(not pedestrians.greet(group_pos).is_empty() and pedestrians.last_social_outcome=="declined",
        "conversation privée : refus verbal sans arrêt du jeu")
    pedestrians._cooldown[group.a] = 0.0
    pedestrians._clock = 9.0
    check(not pedestrians.greet(group_pos).is_empty() and pedestrians.last_social_outcome=="joined",
        "conversation disponible : le joueur rejoint le groupe")
    check(pedestrians._reactions[group.a].left>0.0 and pedestrians._reactions[group.b].left>0.0 and not paused,
        "les deux passants se tournent vers le joueur et le monde continue")
    # Même passant, disponibilité différente lorsqu'il approche de sa destination.
    first.position.z = pedestrians.walker_states[0].end-0.8
    pedestrians.walker_states[0].sign = 1
    pedestrians.walker_states[0].pause = 0.0
    pedestrians._cooldown[first] = 0.0
    pedestrians._reactions[first].left = 0.0
    check(not pedestrians.greet(first.global_position).is_empty() and pedestrians.last_social_outcome=="ignored",
        "un passant pressé continue son chemin")
    # Un croisement réel sur deux lignes du trottoir produit deux salutations.
    var other: CharacterBody3D = pedestrians.people[1]
    first.position.z = -26.0
    other.position.z = -25.5
    pedestrians.walker_states[1].sign = -1
    pedestrians._encounter_cooldown.clear()
    pedestrians._encounters.clear()
    await frames(2)
    check(not pedestrians._encounters.is_empty(),"salutations spontanées lors d'un croisement")
    var greet_line: String = pedestrians.overheard(first.global_position)
    check(greet_line.contains("Bonjour"),"première salutation audible")
    await frames(100)
    check(pedestrians.overheard(other.global_position).contains("Salut"),"réponse du second passant")
    print("BILAN PASSANTS ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
