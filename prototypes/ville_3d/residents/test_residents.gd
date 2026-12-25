extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_residents.gd
const Sim = preload("res://residents/resident_sim.gd")
const Standing = preload("res://residents/standing.gd")
const Settings = preload("res://reglages/consequences.gd")
const DAY := 1440
var passed := 0
var failed := 0

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func count(sim, minute: int, activities: Array) -> int:
    var total := 0
    for id in sim.size():
        if sim.state_at(id, minute).activite in activities:
            total += 1
    return total

func run() -> void:
    data_checks()
    daily_life()
    society()
    reactions()
    consequence_rules()
    saving()
    await street()
    print("BILAN HABITANTS ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func data_checks() -> void:
    var sim := Sim.new()
    check(sim.setup(600), "600 habitants générés")
    var known := true
    var ordered := true
    for key in sim._blocks:
        var last := -1
        for block in sim._blocks[key]:
            known = known and (block.activite == "libre" or sim.town.activities.has(block.activite))
            var place: String = block.lieu.trim_suffix("@travail")
            known = known and (place in ["travail", "libre"] or sim.town.routines.lieux.has(place))
            ordered = ordered and block.debut > last
            last = block.debut
    for option in sim.town.routines.loisirs:
        known = known and sim.town.activities.has(option.activite) and sim.town.routines.lieux.has(option.lieu)
    for info in sim.town.activities.values():
        known = known and (not info.has("pluie") or sim.town.activities.has(info.pluie))
    check(known, "toutes les activités et tous les lieux cités existent")
    check(ordered, "horaires croissants dans chaque journée type")
    var twin := Sim.new()
    twin.setup(600)
    check(str(twin.town.residents) == str(sim.town.residents) and str(twin.town.links) == str(sim.town.links), "même graine, même ville")
    var symmetric := true
    var separate := true
    for id in sim.size():
        for other in sim.town.links[id]:
            symmetric = symmetric and sim.town.links[other].has(id) and other != id
            if sim.town.residents[id].mineur:
                separate = separate and sim.town.links[id][other].lien == "famille"
    check(symmetric, "relations réciproques")
    check(separate, "les mineurs n'ont de liens simulés qu'avec leur famille")

func daily_life() -> void:
    var sim := Sim.new()
    sim.setup(600)
    sim.advance(0)
    var night := count(sim, DAY+2*60, ["dormir"])
    check(night > 450, "la ville dort à 2 h (%d sur 600)" % night)
    check(count(sim, DAY+2*60, ["garder", "soigner"]) > 0, "des gardiens et soignants veillent")
    var market := ["vendre"]
    check(count(sim, DAY+10*60, market) > 3*maxi(1, count(sim, DAY+20*60, market)), "le marché vit le matin, se vide le soir")
    check(count(sim, DAY+6*60+30, ["vendre_nourriture"]) > 0, "les beignets sont servis dès l'aube")
    var social := ["boire_un_verre", "manger_poisson", "regarder_match", "discuter_dehors", "jouer_ludo"]
    check(count(sim, DAY+19*60, social) > count(sim, DAY+9*60, social), "la vie sociale s'anime en soirée")
    check(count(sim, 6*DAY+10*60, ["culte"]) > 100 and count(sim, DAY+10*60, ["culte"]) == 0, "le dimanche a son propre rythme")
    check(count(sim, 5*DAY+10*60, ["en_classe"]) == 0 and count(sim, DAY+10*60, ["en_classe"]) > 0, "école en semaine seulement")
    var safe := true
    var valid := true
    var on_road := 0
    for minute in range(0, 7*DAY, 45):
        for id in range(0, 600, 3):
            var state := sim.state_at(id, minute)
            valid = valid and state.avancement >= 0.0 and state.avancement <= 1.0 and state.fin > minute and not state.animation.is_empty()
            on_road += 1 if state.activite == "trajet" else 0
            if sim.resident(id).mineur:
                safe = safe and not state.activite in ["boire_un_verre", "servir"] and not "/bar/" in state.lieu
    check(valid, "états cohérents sur une semaine entière")
    check(on_road > 100, "les habitants passent du temps en trajet")
    check(safe, "aucun mineur dans un bar, à aucune heure")
    var noon := DAY+10*60
    var selling := count(sim, noon, market)
    sim.set_rain(.8)
    check(count(sim, noon, market) == 0 and count(sim, noon, ["couvrir_marchandise"]) >= selling, "sous l'averse, les étals sont couverts")
    sim.set_rain(0.0)
    check(count(sim, noon, market) == selling, "la vente reprend après la pluie")
    sim.set_power("akwa", false)
    var other_district := true
    var waiting := 0
    for id in sim.size():
        var state := sim.state_at(id, noon)
        if state.activite == "patienter_coupure":
            waiting += 1
            other_district = other_district and state.lieu.begins_with("akwa/")
    check(waiting > 0 and other_district, "coupure à Akwa sans effet sur les autres quartiers")
    var big := Sim.new()
    big.setup(3000)
    var begin := Time.get_ticks_usec()
    big.advance(0)
    var plan := (Time.get_ticks_usec()-begin)/1000.0
    begin = Time.get_ticks_usec()
    for id in 3000:
        big.state_at(id, noon)
    print("MESURE • 3000 habitants : plan du jour %.1f ms, état %.1f µs par habitant" % [plan, (Time.get_ticks_usec()-begin)/3000.0])

func society() -> void:
    var sim := Sim.new()
    sim.setup(600)
    sim.advance(0)
    var agreed := true
    var together := 0
    for id in sim._meetings:
        var plan := sim.meeting(id)
        var other := sim.meeting(plan.avec)
        agreed = agreed and other.avec == id and other.lieu == plan.lieu and not sim.resident(id).mineur
        var a := sim.state_at(id, plan.a-15)
        var b := sim.state_at(plan.avec, plan.a-15)
        if a.lieu == b.lieu and a.lieu == plan.lieu:
            together += 1
    check(sim._meetings.size() > 40 and agreed, "rendez-vous réciproques entre adultes (%d personnes)" % sim._meetings.size())
    check(together > sim._meetings.size()*.8, "les deux amis se retrouvent vraiment au même endroit")
    var before := str(sim.town.links)
    sim.state_at(5, 40*DAY)
    check(str(sim.town.links) == before, "consulter le futur ne change pas la ville")
    for day in range(1, 29):
        sim.advance(day*DAY)
    var closer := 0
    var apart := 0
    var proper := true
    var fresh := Sim.new()
    fresh.setup(600)
    for id in sim.size():
        for other in sim.town.links[id]:
            var now: Dictionary = sim.town.links[id][other]
            closer += 1 if now.affinite > fresh.town.links[id][other].affinite else 0
            apart += 1 if now.affinite < fresh.town.links[id][other].affinite else 0
            if now.lien == "couple":
                proper = proper and not sim.resident(id).mineur and not sim.resident(other).mineur
    check(closer > 0 and apart > 0, "en un mois, des liens se renforcent et d'autres se tendent")
    check(proper, "couples entre adultes uniquement")

func reactions() -> void:
    var sim := Sim.new()
    sim.setup(600)
    sim.advance(DAY)
    var minute := DAY+10*60
    var adult := -1
    var child := -1
    for id in sim.size():
        if sim.resident(id).mineur and child < 0:
            child = id
        if sim.resident(id).metier == "bayam_sellam" and adult < 0:
            adult = id
    check(sim.approach(adult, minute).issue == "accepted", "une vendeuse au travail répond au client")
    var sleeper := sim.approach(adult, DAY+2*60)
    check(sleeper.issue == "declined", "on ne dérange pas quelqu'un qui dort")
    var crowd := range(0, 40)
    var result := sim.incident("vol", minute, crowd, true)
    var kinds := {}
    var children_leave := true
    for item in result:
        kinds[item.reaction] = true
        if sim.resident(item.id).mineur:
            children_leave = children_leave and item.reaction == "s_eloigner" and not item.alerte and sim.memories(item.id).is_empty()
    check(kinds.size() >= 4, "réactions variées face au même vol : "+", ".join(kinds.keys()))
    check(children_leave, "les enfants s'éloignent, sans témoigner ni garder ce souvenir")
    check(sim.opinion(adult, 1) == 0.0 or adult in crowd, "sans l'avoir vu ni appris, pas d'opinion")
    var seen := sim._memories.size()
    sim.advance(2*DAY)
    var heard := false
    for id in sim._memories:
        for item in sim.memories(id):
            heard = heard or item.source == "entendu"
    check(sim._memories.size() > seen and heard, "la nouvelle circule entre proches (%d puis %d personnes)" % [seen, sim._memories.size()])
    var shared := false
    for id in sim._memories:
        shared = shared or sim.opinion(id, 2, 1) != 0.0
    check(not shared and sim.reputation("akwa", 2, 1) == 0.0 and sim.reputation("akwa", 2, 0) < 0.0, "le vol de l'un ne ternit pas la réputation des autres")
    var witness: int = -1
    for id in crowd:
        if not sim.resident(id).mineur:
            witness = id
            break
    var noon := 2*DAY+10*60
    check(sim.approach(witness, noon).issue == "declined", "un témoin méfiant refuse de parler")
    check(sim.approach(witness, noon, 1).ton != "mefiant", "le même témoin n'est pas méfiant envers un autre protagoniste")
    check(absf(sim.opinion(witness, 60)) < absf(sim.opinion(witness, 2))*.1, "le souvenir s'estompe avec le temps")
    var help := sim.incident("malaise", minute, crowd, false)
    var helped := help.any(func(item): return item.reaction == "aider")
    check(helped and help.all(func(item): return not item.alerte), "un malaise attire de l'aide, pas une alerte contre le joueur")
    check(sim.incident("inconnu", minute, crowd, true).is_empty(), "incident inconnu refusé")

func standing_for(sim) -> Standing:
    var result := Standing.new()
    result.setup(sim, 0)
    return result

func consequence_rules() -> void:
    var sim := Sim.new()
    sim.setup(300)
    var me := standing_for(sim)
    check(me.settings.police.size() == 6 and me.settings.population.size() == 6, "six niveaux exactement, de 0 à 5, pour chaque système")
    me.incident("vol", "akwa", 100, [])
    me.tick(105, "akwa")
    check(me.population.level("akwa") > 0 and me.population.level("deido") == 0, "la rue réagit, dans ce quartier seulement")
    me = standing_for(sim)
    me.incident("bousculade", "akwa", 100, [])
    me.tick(200, "akwa")
    check(me.police.level == 0, "sans appel, la police ne sait rien")
    me.incident("bousculade", "akwa", 300, [{"temoin":3, "delai":0}])
    check(me.police.level == 0 and me.quote("excuses", 0, "akwa", 301).possible, "l'alerte peut être désamorcée avant l'appel")
    me.resolve("excuses", 0, "akwa", 301)
    me.tick(400, "akwa")
    check(me.police.level == 0 and me.population.level("akwa") == 0, "des excuses à temps évitent la conséquence")
    for i in 10:
        me.incident("bousculade", "akwa", 500+i, [{"temoin":i, "delai":0}])
    me.tick(530, "akwa")
    check(me.police.level == 2, "des faits légers répétés plafonnent au niveau 2")
    me.tick(530+180+45+10, "akwa")
    check(me.police.level == 0, "le calme fait retomber les niveaux 1 et 2")
    for i in 3:
        me.incident("menace_armee", "akwa", 1000+i, [{"temoin":i, "delai":0}])
    me.tick(1100, "akwa")
    check(me.police.level == 5, "seuls des faits graves répétés mènent à 5")
    me.tick(1101, "deido")
    check(me.population.level("deido") >= 3, "être très recherché inquiète aussi les autres quartiers")
    check(not me.effects("akwa").taxis, "recherché en ville, les taxis refusent")
    var state := me.etat("akwa", 1101)
    check(state.police.niveau == 5 and state.police.reste_min > 0 and not state.police.retour.is_empty() and me.etat("deido", 1101).population.reste_min == -1, "l'état explique toujours comment revenir")
    check(not me.quote("excuses", 0, "akwa", 1101).possible and not me.quote("dedommagement", 999999, "akwa", 1101).possible, "ni excuses ni argent ne suffisent au niveau 5")
    var broke := me.quote("se_presenter", 0, "akwa", 1101)
    check(broke.possible and broke.cout_fcfa == 0 and broke.duree_min > 4320, "sans argent, la sortie reste ouverte mais plus longue")
    var patient := standing_for(sim)
    patient.restore(me.snapshot())
    me.resolve("se_presenter", 200000, "akwa", 1101)
    check(me.police.level == 2, "se présenter ramène de 5 à 2")
    var levels := {}
    for minute in range(1102, 1102+16*DAY, 60):
        patient.tick(minute, "akwa")
        levels[patient.police.level] = true
    check(levels.size() == 6 and patient.police.level == 0 and patient.population.districts.is_empty(), "même au maximum, le calme ramène à la normale, palier par palier")
    # Interactions entre réputation, population et police.
    me = standing_for(sim)
    me.police.escalate(2, 2000)
    check(not me.quote("mediation", 0, "akwa", 2000).possible, "la médiation demande une bonne réputation locale")
    var everyone := range(0, sim.size())
    for i in 4:
        sim.incident("secours", 2000+i, everyone, true)
    check(me.reputation("akwa", 2010) >= 10.0 and me.quote("mediation", 0, "akwa", 2010).possible, "un quartier reconnaissant se porte garant")
    check(me.police.last_change == 2000 and me.etat("akwa", 2000).police.reste_min == 126, "une bonne réputation abrège les recherches")
    me = standing_for(sim)
    me.incident("vol", "akwa", 2010, [{"temoin":1, "delai":0}])
    check(int(me.police.pending[0].echeance) == 2010+6+12, "un quartier qui t'apprécie laisse un sursis")
    var values: Dictionary = Settings.defaults()
    values.alerte_delai = 40
    values.incidents[0].gravite = 3
    me = standing_for(sim)
    me.configure(values)
    me.incident("bousculade", "newbell", 5000, [{"temoin":1, "delai":0}])
    check(int(me.police.pending[0].gravite) == 3 and int(me.police.pending[0].echeance) >= 5040, "les réglages de l'atelier changent les règles")
    check(not me.police.report("x", 9, 0, 0), "gravité invalide refusée")

func saving() -> void:
    var sim := Sim.new()
    sim.setup(400, 99)
    for day in 5:
        sim.advance(day*DAY)
    sim.incident("vol", 4*DAY+600, range(0, 25), true)
    sim.incident("secours", 4*DAY+610, range(0, 25), true, -1, 2)
    # Passage réel par JSON : les entiers deviennent des flottants.
    var data = JSON.parse_string(JSON.stringify(sim.snapshot()))
    var other := Sim.new()
    check(other.restore(data), "sauvegarde relue")
    var same := true
    for id in 400:
        same = same and str(other.state_at(id, 4*DAY+1130)) == str(sim.state_at(id, 4*DAY+1130)) and is_equal_approx(other.opinion(id, 5), sim.opinion(id, 5)) and is_equal_approx(other.opinion(id, 5, 2), sim.opinion(id, 5, 2))
    check(same, "mêmes activités, rendez-vous et opinions après rechargement")
    print("MESURE • sauvegarde de 400 habitants : %.1f Ko" % (JSON.stringify(sim.snapshot()).length()/1024.0))
    var bad: Dictionary = data.duplicate(true)
    bad.liens["0-99999"] = ["ami", 10]
    var state_before := str(other.snapshot())
    check(not other.restore(bad) and not other.restore({}) and str(other.snapshot()) == state_before, "sauvegarde invalide refusée sans toucher la partie")
    var me := standing_for(sim)
    me.incident("vol", "akwa", 50, [{"temoin":1, "delai":0}])
    me.tick(100, "akwa")
    me.incident("vol", "akwa", 101, [{"temoin":1, "delai":0}])
    var copy := standing_for(sim)
    check(copy.restore(JSON.parse_string(JSON.stringify(me.snapshot()))) and str(copy.snapshot()) == str(me.snapshot()) and copy.police.pending.size() == 1, "recherches et population sauvegardées")
    var wrong: Dictionary = me.snapshot()
    wrong.police.niveau = 9
    check(not copy.restore(wrong) and not copy.restore({}) and copy.police.level == me.police.level, "niveau hors limites refusé")

func street() -> void:
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for _i in 30:
        await physics_frame
    var cast = world.residents
    check(cast.people.size() > 4 and cast.people.size() <= cast.limit, "habitants incarnés dans la rue d'Akwa (%d)" % cast.people.size())
    var grounded := true
    for body in cast.people:
        grounded = grounded and body.is_on_floor() and absf(body.position.x) > 4.5 and absf(body.position.x) < 9.5
    check(grounded, "chacun est au sol et sur un trottoir")
    var player = world.actor()
    var target: CharacterBody3D
    for body in cast.people:
        if not cast.sim.resident(cast.resident_of(body)).mineur:
            target = body
            break
    var id: int = cast.resident_of(target)
    player.position = target.position+Vector3(-.4, 0, 0)
    player.velocity = Vector3(0, 0, 5.0)
    cast._check_bump(player)
    check(world.standing.police.pending.size() == 1 and cast.sim.opinion(id, 0) < 0.0 and not cast.last_line.is_empty(), "bousculer quelqu'un le fait réagir et lance une alerte")
    cast.cast[id].repos = 0.0
    player.position = target.position+Vector3(-.4, 0, 0)
    check(not cast.greet(player.position).is_empty() and world.standing.police.pending.is_empty() and world.standing.population.level("akwa") == 0, "s'excuser règle l'affaire")
    world.standing.police.escalate(2, world.game_minute())
    world.switch_person()
    check(world.standing.police.level == 0 and world.standings[0].police.level == 2 and cast.who == 1, "changer de protagoniste change de situation")
    world.switch_person()
    world.switch_person()
    check(world.standing.police.level == 2 and cast.who == 0, "le premier retrouve les siennes")
    target.condition.apply_incident(3)
    target.condition.apply_incident(3)
    check(target.condition.mobility() == 0.0, "une personne a besoin de secours")
    for _i in 4:
        await physics_frame
    check(cast._rescue.has(target), "les témoins sont prévenus")
    cast._rescue[target] = .01
    for _i in 3:
        await physics_frame
    check(target.condition.mobility() == 1.0, "la personne est prise en charge et repart")
    # Avancer l'horloge vers la nuit : la rue doit se renouveler et se vider.
    var by_day: int = cast._present.size()
    world.time_elapsed += (26.0*60.0-world.game_minute())/.4
    for _i in 60:
        await physics_frame
    check(cast._present.size() < by_day*.5, "à 2 h du matin, la rue se vide (%d puis %d présents)" % [by_day, cast._present.size()])
    world.queue_free()
    await process_frame
