extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_rue.gd -- --verify
## Pluie, patrouilles, loisirs et relations, dans la simulation puis dans la scène.
const Sim = preload("res://residents/resident_sim.gd")
const Standing = preload("res://residents/standing.gd")
const Life = preload("res://reglages/vie_rue.gd")
const DAY := 1440
var passed := 0
var failed := 0
var world

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func run() -> void:
    rain()
    relations()
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for _i in 10:
        await physics_frame
    world.set_physics_process(false)   # le test fait avancer la rue lui-même
    await rain_in_street()
    await friends_in_street()
    await greetings()
    await patrols()
    print("BILAN RUE ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

# --- Simulation ----------------------------------------------------------

func rain() -> void:
    var sim := Sim.new()
    sim.setup(600)
    var noon := DAY+10*60
    var covered := []
    for amount in [0.0, .2, .4, .8]:
        sim.set_rain(amount)
        covered.append(range(600).filter(func(id): return sim.state_at(id, noon).raison == "pluie").size())
    check(covered[0] == 0 and covered[1] == 0 and covered[2] > 0 and covered[3] > covered[2], "chacun réagit à sa propre limite %s" % [covered])
    sim.set_rain(.4)
    sim.set_rain(.35)
    var steady: int = range(600).filter(func(id): return sim.state_at(id, noon).raison == "pluie").size()
    sim.set_rain(.4)
    check(steady >= covered[2] and steady == range(600).filter(func(id): return sim.state_at(id, noon).raison == "pluie").size(), "une petite variation ne fait pas entrer et sortir les gens")
    sim.set_rain(0.0)
    check(range(600).all(func(id): return sim.state_at(id, noon).raison != "pluie"), "après la pluie, tout reprend")
    check(sim.felt_rain == 0.0, "une pluie finie ne compte plus dans la suivante")
    sim.set_rain(.9)
    var dry := 0
    var running := 0
    for id in 600:
        var state := sim.state_at(id, DAY+7*60+20)
        dry += 1 if state.activite == "trajet_parapluie" else 0
        running += 1 if state.activite == "trajet_pluie" else 0
    var covered_up := range(600).filter(func(id): return sim.state_at(id, DAY+10*60).parapluie)
    check(not covered_up.is_empty() and covered_up.all(func(id): return sim.state_at(id, DAY+10*60).pose == "parapluie"), "le bras tient le parapluie, courses comprises (%d)" % covered_up.size())
    check(dry > 0 and running > dry, "certains ont un parapluie, les autres se pressent (%d et %d)" % [dry, running])
    var values: Dictionary = Life.defaults()
    values.parapluies = 1.0
    sim.configure_life(values)
    check(range(600).all(func(id): return sim.state_at(id, DAY+7*60+20).activite != "trajet_pluie"), "la part de parapluies se règle")

func relations() -> void:
    var sim := Sim.new()
    sim.setup(600)
    for day in 25:
        sim.advance(day*DAY)
    var told := {}
    for id in 600:
        var item := sim.news(id, 24)
        if not item.is_empty():
            told[item.type] = int(told.get(item.type, 0))+1
            if sim.news(item.avec, 24).get("avec", -1) == id:
                told["partage"] = int(told.get("partage", 0))+1
    check(told.get("dispute", 0) > 0 and told.get("partage", 0) > 0, "les disputes et rapprochements deviennent des nouvelles %s" % [told])
    var spoken := {}
    var clean := true
    for id in 600:
        var words := sim.confidence(id, 24*DAY+9*60)
        if not words.is_empty():
            spoken[words] = true
            clean = clean and not "{" in words and not sim.resident(id).mineur
    check(spoken.size() > 20 and clean, "des habitants racontent leur vie : « %s »" % str(spoken.keys()[0]))
    var data = JSON.parse_string(JSON.stringify(sim.snapshot()))
    var other := Sim.new()
    check(other.restore(data) and other._news == sim._news, "les nouvelles sont dans l'instantané")
    data.erase("nouvelles")
    check(other.restore(data) and other._news.is_empty(), "un instantané plus ancien reste lisible")
    data["nouvelles"] = {"3":{"type":"couple", "avec":99999, "jour":2}}
    check(not other.restore(data), "nouvelle invalide refusée")
    var refused := true
    for day in [1000, -1, 2.5, INF, NAN]:
        data["nouvelles"] = {"3":{"type":"couple", "avec":4, "jour":day}}
        refused = refused and not other.restore(data)
    data["nouvelles"] = {"3":{"type":"couple", "avec":4, "jour":float(data.jour)}}
    check(refused and other.restore(data), "nouvelle datée du futur, négative ou incomplète refusée")
    var adult: int = range(600).filter(func(id): return not sim.resident(id).mineur)[0]
    var child: int = range(600).filter(func(id): return sim.resident(id).mineur)[0]
    for day in range(30, 38):
        for _i in 5:
            sim.befriend(adult, "conversation", day)
        sim.befriend(child, "conversation", day)
    check(sim.opinion(adult, 37) >= 8.0 and sim.opinion(adult, 37) < 20.0 and sim.memories(child).is_empty(), "parler chaque jour rapproche, une fois par jour (%.1f)" % sim.opinion(adult, 37))
    var values: Dictionary = Life.defaults()
    for item in values.loisirs:
        item.actif = item.id == "jouer_ludo"
    sim.advance(40*DAY+8*60)
    var planned: Dictionary = sim._meetings.duplicate(true)
    sim.configure_life(sim.life.duplicate(true))
    check(not planned.is_empty() and sim._meetings == planned, "réappliquer les mêmes loisirs garde les rendez-vous (%d personnes)" % planned.size())
    sim.configure_life(values)
    var kept := true
    for id in sim._meetings:
        var plan: Dictionary = sim._meetings[id]
        kept = kept and plan.activite == "jouer_ludo" and sim._meetings[plan.avec].avec == id
    check(kept and planned.values().any(func(plan): return plan.activite != "jouer_ludo"), "un loisir retiré quitte aussitôt les rendez-vous du jour")
    var others := 0
    for id in 600:
        others += 1 if sim.state_at(id, 40*DAY+18*60).activite in ["boire_un_verre", "manger_poisson", "football"] else 0
    check(others == 0, "les loisirs se choisissent dans l'atelier")

# --- Scène ---------------------------------------------------------------

func street(seconds: float, each: Callable = Callable()) -> void:
    var cast = world.residents
    for _i in int(seconds*60.0):
        cast.tick(1.0/60.0, world.game_minute(), world.actor())
        if each.is_valid():
            each.call()
        await physics_frame

func rain_in_street() -> void:
    var cast = world.residents
    cast.sim.set_rain(.95)
    await street(14.0)
    var sheltered := 0
    var expected := 0
    var walls := true
    var stalls := 0
    for id in cast.cast:
        var actor: Dictionary = cast.cast[id]
        if not cast._present.has(id):
            continue
        var state: Dictionary = cast._present[id]
        if state.activite in ["abriter", "attendre_eclaircie"]:
            expected += 1
            sheltered += 1 if absf(actor.body.position.x) > 8.2 else 0
            walls = walls and absf(actor.body.position.x) < 9.5
        if actor.etal != null and actor.etal.visible:
            stalls += 1 if actor.etal.get_node("Bache").visible else -100
    check(expected > 0 and sheltered >= expected*.7 and walls, "sous l'averse, on rejoint l'abri des façades (%d sur %d)" % [sheltered, expected])
    check(stalls > 0, "les étals visibles sont bâchés (%d)" % stalls)
    # Un passant à parapluie, choisi dans la population.
    var walker := -1
    for id in cast.sim.size():
        var state: Dictionary = cast.sim.state_at(id, DAY+7*60+20)
        if state.parapluie and state.lieu.begins_with("akwa/"):
            walker = id
            break
    cast._present[walker] = cast.sim.state_at(walker, DAY+7*60+20)
    cast._embody(walker, true)
    cast._drive(walker, 1.0/60.0, world.actor().global_position)
    check(cast.cast[walker].parapluie != null and cast.cast[walker].parapluie.visible, "le parapluie est ouvert")
    var dry: bool = cast.cast[walker].body.a_l_abri
    cast._present[walker].merge({"activite":"courses", "pose":"discuter"}, true)
    cast._drive(walker, 1.0/60.0, world.actor().global_position)
    check(dry and cast.cast[walker].parapluie.visible and cast.cast[walker].body.a_l_abri, "sous son parapluie, on reste sec en faisant ses courses")
    cast._present[walker].parapluie = false
    cast._drive(walker, 1.0/60.0, world.actor().global_position)
    check(not cast.cast[walker].parapluie.visible and not cast.cast[walker].body.a_l_abri, "le parapluie fermé, la pluie mouille")
    cast._present[walker] = cast.sim.state_at(walker, DAY+7*60+20)
    await umbrella_hand(walker)
    cast._release(walker)
    cast.sim.set_rain(0.0)
    await street(3.0)
    check(cast.cast.values().all(func(a): return a.parapluie == null or not a.parapluie.visible), "les parapluies se ferment quand la pluie cesse")

func act(id: int, seconds: float, change: Dictionary, still: bool = false) -> void:
    var cast = world.residents
    cast._present[id].merge(change, true)
    if still:
        cast.cast[id].but = cast.cast[id].body.position
    for _i in int(seconds*60.0):
        cast._drive(id, 1.0/60.0, world.actor().global_position)
        await process_frame
        await physics_frame

## Écart entre la main affichée et le manche.
func grip(id: int) -> float:
    var actor: Dictionary = world.residents.cast[id]
    var shaft: Transform3D = actor.parapluie.get_node("Manche").global_transform
    var hand: Vector3 = world.residents._right_hand(actor.body)
    return hand.distance_to(Geometry3D.get_closest_point_to_segment(hand, shaft*Vector3(0, -.5, 0), shaft*Vector3(0, .5, 0)))

## Le modèle détaillé lève le bras après l'animation : le manche doit le suivre.
func umbrella_hand(id: int) -> void:
    var cast = world.residents
    var body: CharacterBody3D = cast.cast[id].body
    check(body.habiller(cast.modele_pour(cast.sim.resident(id))), "modèle détaillé chargé")
    # De près : au loin, les poses sont espacées et la main bouge par à-coups.
    var eye: Vector3 = root.get_camera_3d().global_position
    body.position.z = eye.z-4.0
    var arm = body.realiste.bras_telephone
    var phone = body.realiste.telephone
    await act(id, 1.0, {})
    var walking := grip(id)
    var bones: Skeleton3D = body.realiste.squelette
    var attached: Vector3 = phone.get_parent().global_position
    var raw: Vector3 = bones.global_transform*bones.get_bone_global_pose(bones.find_bone("hand_r")).origin
    check(walking < .03 and attached.distance_to(raw) > .1 and not phone.visible, "la main affichée tient le manche en marchant (%.3f m)" % walking)
    body.montrer_detail(false)
    await act(id, .5, {})
    var far := grip(id)
    body.montrer_detail(true)
    await act(id, .5, {})
    check(far < .03 and grip(id) < .03, "le manche reste en main quand le niveau de détail change")
    await act(id, .5, {"activite":"tenir_callbox", "pose":"telephone", "parapluie":false}, true)
    check(not cast.cast[id].parapluie.visible and phone.visible and arm.melange == 0.0, "le téléphone remplace le parapluie, jamais les deux")
    await act(id, .5, {"activite":"reparer", "pose":"travail"}, true)
    check(body.geste_continu == &"Reparer" and cast.cast[id].etabli.visible, "le mécanicien travaille sur un moteur")
    await act(id, .5, {"activite":"vendre", "pose":"vendre"}, true)
    check(body.geste_continu == &"Vendre" and not cast.cast[id].etabli.visible, "le vendeur a ses propres gestes")
    await act(id, .5, {"activite":"trajet", "pose":"aucune"})
    check(not phone.visible and arm.melange == 0.0, "l'appel fini, le bras revient au repos")
    await act(id, .5, {"activite":"trajet_parapluie", "pose":"parapluie", "parapluie":true})
    check(grip(id) < .03 and not phone.visible, "la pluie revient, le parapluie aussi")
    check(eye.distance_to(body.global_position) < 12.0, "ces contrôles se font sous les yeux du joueur")
    body.position.z = eye.z-45.0
    var worst := 0.0
    for _i in 30:
        await act(id, .02, {})
        worst = maxf(worst, grip(id))
    check(worst < .08, "au loin, le manche suit la main à une image près (%.3f m)" % worst)

func friends_in_street() -> void:
    var cast = world.residents
    var pair := []
    for id in cast.sim.size():
        for other in cast.sim.town.links[id]:
            if pair.is_empty() and cast.sim.town.links[id][other].affinite >= 60.0 and not cast.sim.resident(id).mineur and not cast.sim.resident(other).mineur:
                pair = [id, other]
    for id in cast.cast.keys():
        cast._release(id)
    var base: Dictionary = cast.sim.state_at(pair[0], world.game_minute())
    for id in pair:
        var state: Dictionary = base.duplicate(true)
        state.merge({"id":id, "activite":"trajet", "pose":"aucune", "dehors":true, "lieu":"akwa/rue/1", "avec":[], "raison":""}, true)
        cast._present[id] = state
        cast._embody(id, true)
    var player = world.actor()
    var a: CharacterBody3D = cast.cast[pair[0]].body
    var b: CharacterBody3D = cast.cast[pair[1]].body
    a.position = player.position+Vector3(0, 0, 3)
    b.position = a.position+Vector3(0, 0, 1.4)
    cast.sim.life.amis_saluent = 1.0
    cast._listener = player.global_position
    cast._talk(.02)
    check(cast.cast[pair[0]].reaction == "discuter" and cast.cast[pair[1]].reste > 0.0, "deux proches s'arrêtent en se croisant")
    var first: String = cast.last_line
    cast.last_line = ""
    var reply: Dictionary = cast._answer.duplicate()
    cast._talk(4.0)
    check(cast.sim.resident(pair[1]).prenom in first and cast.last_line.begins_with(cast.sim.resident(pair[1]).prenom), "l'échange s'entend : « %s » puis « %s »" % [first, cast.last_line])
    cast.cast[pair[0]].reste = 0.0
    cast.cast[pair[1]].reste = 0.0
    cast._talk(.02)
    check(cast.cast[pair[0]].reste == 0.0, "ils ne recommencent pas aussitôt")
    cast.last_line = ""
    cast._answer = reply.merged({"reste":0.0}, true)
    cast._listener = b.global_position+Vector3(0, 0, cast.HEARING+1.0)
    cast._talk(.02)
    check(cast.last_line == "" and cast._answer.is_empty(), "la réponse ne s'entend plus si le joueur s'est éloigné")
    cast._listener = player.global_position
    # Ensemble à une table : côte à côte et face à face.
    for i in 2:
        var state: Dictionary = cast._present[pair[i]]
        state.merge({"activite":"boire_un_verre", "pose":"assis", "lieu":"akwa/bar/0", "avec":[pair[1-i]]}, true)
    # Les deux changent de lieu à la même image, depuis l'autre bout de la rue.
    var bar: Vector3 = cast.anchor("akwa/bar/0", pair[0])
    for id in pair:
        cast.cast[id].but = bar+Vector3(0, 0, 60.0)
    for id in pair:
        cast._drive(id, 1.0/60.0, player.global_position)
    check(pair.all(func(id): return cast._flat(cast.cast[id].but, bar) < 8.0), "deux amis qui partent ensemble se retrouvent au nouveau lieu")
    cast.cast[pair[0]].but = cast._spot("akwa/bar/0", pair[0])
    cast.cast[pair[0]].lieu = "akwa/bar/0"
    cast.cast[pair[1]].but = cast._spot("akwa/bar/0", pair[1])
    cast.cast[pair[1]].lieu = "akwa/bar/0"
    a.position = cast.cast[pair[0]].but
    b.position = cast.cast[pair[1]].but
    for _i in 30:
        for id in pair:
            cast._drive(id, 1.0/60.0, player.global_position)
        await physics_frame
    var gap: float = cast._flat(a.position, b.position)
    var toward := Vector2(-sin(a.direction), -cos(a.direction)).dot(Vector2(b.position.x-a.position.x, b.position.z-a.position.z).normalized())
    check(gap > .7 and gap < 1.6 and toward > .9, "deux amis réunis se font face (%.2f m)" % gap)
    for id in pair:
        cast.cast[id].body.habiller(cast.modele_pour(cast.sim.resident(id)))
        cast.cast[id].body.montrer_detail(true)
    # Assis, puis debout : la même personne parle pendant tout son tour, puis l'autre.
    for scene in [["boire_un_verre", "assis"], ["discuter_dehors", "discuter"]]:
        var turns := []
        for turn in 2:
            cast._beat = cast.TURN_SECONDS*(turn+.1)
            for id in pair:
                cast._present[id].merge({"activite":scene[0], "pose":scene[1]}, true)
            for _i in 60:
                for id in pair:
                    cast._drive(id, 1.0/60.0, player.global_position)
                await physics_frame
            turns.append(pair.map(func(id): return cast.cast[id].body.realiste._demande == &"Conversation"))
        check(turns[0] != turns[1] and turns.all(func(t): return t[0] != t[1]), "un seul des deux amis parle, à tour de rôle : %s" % scene[0])

## L'invite, la touche G et la personne qui répond doivent toujours s'accorder.
func greetings() -> void:
    var player = world.actor()
    var patrol = world.patrol
    for body in world.everyone():
        if body != player:
            body.position = Vector3(-6.35, .12, 60)
    player.position = Vector3(6.35, .12, 0)
    patrol._enter(player.position)
    var agent: CharacterBody3D = patrol.people[0]
    var passer: CharacterBody3D = world.pedestrians.par_id.joel
    var local: CharacterBody3D = world.residents.people[0]
    world.social_time = 0.0
    var answers := []
    for order in [[passer, agent, local], [local, agent, passer], [agent, passer, local]]:
        for i in 3:
            order[i].position = player.position+Vector3(0, 0, [1.0, 1.6, 2.1][i])
        await physics_frame
        world.update_hud()
        var shown: String = world.social_label.text.get_slice("\n", 0)
        var reply: String = world.greet_nearby()
        answers.append(shown == "G   Saluer "+str(order[0].identity) and reply.begins_with(str(order[0].identity)))
    check(answers == [true, true, true], "G salue la personne affichée, la plus proche %s" % [answers])
    passer.position.z = 40
    local.position.z = 40
    agent.position = player.position+Vector3(0, 0, 2.4)
    world.update_hud()
    check(world.person_nearby() == null and world.greet_nearby().is_empty() and not world.social_label.text.contains("Saluer"), "hors de portée, ni invite ni salut")
    patrol._leave(patrol.agents[0])

func patrol_for(seconds: float, minute: int, moving: bool = false) -> void:
    for _i in int(seconds*60.0):
        world.patrol.tick(1.0/60.0, minute+int(_i/60.0), world.actor(), world.standing, 0.0, false)
        if moving:
            world.actor().position.z -= 6.0/60.0
        await physics_frame

func bring_agent(gap: float) -> Dictionary:
    var agent: Dictionary = world.patrol.agents[0]
    agent.body.position = world.actor().position+Vector3(0, 0, gap)
    agent.body.direction = 0.0   # regarde vers -Z, donc vers le joueur
    agent.sens = -1.0
    agent.etat = "ronde"
    agent.vu = 0.0
    return agent

## Équipe choisie dans F2 : agents qui arrivent, puis changement en cours de ronde.
func teams(patrol, player) -> void:
    var normal: Dictionary = patrol.settings
    var team := func(name: String) -> void:
        var changed := normal.duplicate(true)
        changed.equipe = name
        patrol.regler(changed)
    var models := func() -> Array:
        return patrol.people.map(func(b): return b.modele)
    for pair in [["femmes", ["patrouille_femme"]], ["hommes", ["patrouille_homme"]], ["mixte", ["patrouille_femme", "patrouille_homme"]]]:
        while patrol.agents.size() > 1:
            patrol._leave(patrol.agents[-1])
        team.call(pair[0])
        patrol._enter(player.position)
        patrol._enter(player.position)
        var seen: Array = models.call()
        check(seen.slice(1).all(func(m): return m in pair[1]) and pair[1].all(func(m): return m in seen), "équipe « %s » respectée à l'arrivée" % pair[0])
    team.call("femmes")
    check(models.call().size() == 3 and models.call().all(func(m): return m == "patrouille_femme"), "équipe changée dans F2 : les agents déjà dans la rue suivent")
    # À effectif constant, le retour à l'équipe mixte montre les deux tenues sans déplacer personne.
    for only in ["femmes", "hommes"]:
        team.call(only)
        var bodies: Array = patrol.people.duplicate()
        var before: Array = bodies.map(func(b): return b.position)
        var states: Array = patrol.agents.map(func(a): return [a.etat, a.poste])
        team.call("mixte")
        var mixed: Array = models.call()
        check(mixed.size() == 3 and "patrouille_femme" in mixed and "patrouille_homme" in mixed, "« %s » puis « mixte » : les deux tenues reviennent dans la ronde" % only)
        check(patrol.people == bodies and bodies.map(func(b): return b.position) == before and patrol.agents.map(func(a): return [a.etat, a.poste]) == states, "mêmes agents, mêmes postes après le changement d'équipe")
        team.call("mixte")
        check(models.call() == mixed, "le même réglage appliqué deux fois garde les tenues")
    while patrol.agents.size() > 1:
        patrol._leave(patrol.agents[-1])
    patrol.regler(normal)

func patrols() -> void:
    var patrol = world.patrol
    var me = world.standing
    var player = world.actor()
    for body in world.pedestrians.people+world.residents.people:
        body.position.x = -absf(body.position.x)
    player.position = Vector3(6.35, .12, 10)
    var minute := 40*100   # début d'une ronde
    await patrol_for(2.0, minute)
    check(patrol.agents.is_empty(), "sans recherche, pas de patrouille")
    me.police.escalate(2, minute, "vol")
    check(patrol.wanted(me, minute) == 1 and patrol.wanted(me, minute+30) == 0, "la ronde passe, puis s'en va")
    await patrol_for(1.0, minute)
    check(patrol.agents.size() == 1 and absf(patrol.agents[0].body.position.z-player.position.z) > 24.0, "l'agent arrive de loin")
    var tenue: Node3D = patrol.agents[0].body.realiste
    check(tenue != null and not tenue.squelette.find_children("*insigne*", "MeshInstance3D", true, false).is_empty(), "l'agent porte l'uniforme et l'insigne")
    check(ResourceLoader.has_cached(patrol.Realiste.DOSSIER % "patrouille_femme") and ResourceLoader.has_cached(patrol.Realiste.DOSSIER % "patrouille_homme"), "les deux modèles d'agents sont en mémoire avant leur arrivée")
    teams(patrol, player)
    world.patrol.habiller(false)
    check(patrol.agents[0].body.realiste == null and patrol.agents[0].body.hips.visible, "silhouette simple si les modèles détaillés sont coupés")
    world.patrol.habiller(true)
    var agent := bring_agent(9.0)
    check(patrol.sees(agent.body, player, 0.0, false) and not patrol.sees(agent.body, player, 1.0, true), "la nuit et la pluie aident à passer inaperçu")
    agent.body.direction = PI
    check(not patrol.sees(agent.body, player, 0.0, false), "un agent ne voit pas dans son dos")
    agent = bring_agent(9.0)
    var calm: int = me.police.last_change
    await patrol_for(7.0, minute)
    check(agent.etat == "controle" and patrol.last_line.contains("Contrôle"), "reconnu, le joueur est contrôlé")
    check(agent.body.geste_continu == &"Conversation", "l'agent parle pendant le contrôle")
    check(me.police.last_change > calm and me.police.level == 2, "être reconnu suspend le retour au calme")
    await patrol_for(8.0, minute+7)
    check(me.police.level == 1 and agent.etat == "ronde", "accepter le contrôle fait descendre d'un niveau")
    # Fuir aggrave, puis semer l'agent reste possible.
    me.police.escalate(3, minute+20, "agression")
    patrol._respite.clear()
    minute += 40
    await patrol_for(1.0, minute)
    if patrol.agents.is_empty():
        await patrol_for(2.0, minute)
    agent = bring_agent(2.0)
    agent.etat = "controle"
    agent.reste = 7.0
    var pending: int = me.police.pending.size()
    player.position.z -= 9.0
    await patrol_for(.1, minute)
    check(agent.etat == "poursuite" and me.police.pending.size() == pending+1, "s'enfuir pendant un contrôle est signalé, une fois")
    player.position = Vector3(6.35, .12, -60)
    await patrol_for(6.0, minute+1)
    check(agent.etat == "ronde", "hors de vue, l'agent abandonne")
    # Même au maximum, avec les patrouilles, le calme ramène à la normale.
    me.police.pending.clear()
    me.police.level = 5
    me.police.last_change = minute
    player.position = Vector3(0, .12, 0)
    var zero := -1
    for m in range(minute, minute+30*DAY):
        # Pire cas : reconnu pendant chaque ronde.
        if posmod(m, int(patrol.settings.ronde_intervalle)) < int(patrol.settings.ronde_duree):
            me.police.hold(1, m)
        me.police.tick(m)
        if me.police.level == 0:
            zero = m-minute
            break
    check(zero > 0, "même reconnu à chaque ronde, on revient de 5 à 0 (%.1f jours de jeu)" % (zero/float(DAY)))
    me.police.escalate(4, minute, "menace_armee")
    check(patrol.wanted(me, minute+30) == 1, "au niveau 4, un contrôle fixe reste au carrefour")
    # En vue du contrôle fixe : hors ronde puis pendant un répit, le calme avance.
    player.position = Vector3(6.35, .12, 10)
    await patrol_for(2.0, minute)
    me.police.level = 5
    var held := []
    for case in [[minute+30, 0], [minute+5, minute+60], [minute+5, 0]]:
        agent = bring_agent(6.0)
        agent.vu = 1.0
        me.police.last_change = minute
        patrol._respite[me.who] = case[1]
        patrol._minute = case[0]-1
        patrol.tick(1.0/60.0, case[0], player, me, 0.0, false)
        held.append(me.police.last_change > minute)
        await physics_frame
    patrol._respite.clear()
    check(held == [false, false, true], "seule une ronde, hors répit, suspend le retour au calme %s" % [held])
    # Pire cas : un agent garde le joueur en vue à chaque minute, jour très lent.
    me.police.escalate(5, minute, "menace_armee")
    me.police.level = 5
    me.police.last_change = minute
    var free := -1
    for m in range(minute, minute+30*DAY):
        agent = bring_agent(6.0)
        agent.vu = 1.0
        patrol._minute = m-1
        patrol.tick(1.0/60.0, m, player, me, 0.0, false)
        me.police.tick(m)
        if me.police.level == 0:
            free = m-minute
            break
        if m%200 == 0:
            await physics_frame
    check(free > 0, "gardé en vue sans arrêt, on revient quand même de 5 à 0 (%.1f jours de jeu)" % (free/float(DAY)))
    player.position = Vector3(0, .12, 0)
    me.police.level = 0
    for _i in 60*60:
        patrol.tick(1.0/30.0, minute+30, player, me, 0.0, false)
        if patrol.agents.is_empty():
            break
        if _i%4 == 0:
            await physics_frame
    check(patrol.agents.is_empty(), "l'affaire finie, les agents quittent la rue")
    # La recherche monte pendant une ronde : le poste survit au départ des autres.
    me.police.level = 3
    for _i in 30*8:
        patrol.tick(1.0/30.0, minute, player, me, 0.0, false)
    var mobile: int = patrol.agents.size()
    me.police.level = 4
    for _i in 30*8:
        patrol.tick(1.0/30.0, minute, player, me, 0.0, false)
    check(mobile > 0 and patrol.agents.size() > 1 and patrol.agents.filter(func(a): return a.poste).size() == 1, "au niveau 4, un seul agent de la ronde tient le carrefour")
    for _i in 150*60:
        patrol.tick(1.0/30.0, minute+30, player, me, 0.0, false)
        if patrol.agents.size() == 1 and absf(patrol.agents[0].body.position.z-patrol.POST.z) < 1.0:
            break
        if _i%4 == 0:
            await physics_frame
    check(patrol.agents.size() == 1 and patrol.agents[0].poste and absf(patrol.agents[0].body.position.z-patrol.POST.z) < 1.0, "entre deux rondes, c'est lui qui reste à son poste")
