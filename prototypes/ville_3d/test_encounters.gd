extends SceneTree

const Director = preload("res://encounters.gd")
const DAY := Director.DAY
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

func forced(id: String) -> RefCounted:
    var prototype := Director.new(5)
    var event := prototype.definition(id).duplicate(true)
    event.chance = 1.0
    var director := Director.new(5,[event])
    # Tests déterministes, sans attendre la première fenêtre du jeu.
    director.next_probe = 0
    return director

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

func press(action: StringName) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)

func run() -> void:
    var director := Director.new(7)
    check(director.catalog.size()==7,"sept rencontres originales")
    var ids := {}
    for event in director.catalog:
        ids[event.id] = true
    check(ids.size()==director.catalog.size(),"identifiants distincts")
    check(director.consider(702,"commerces",{"open":true},"A",0).is_empty() and director.next_probe==717,"aucun événement immédiat au démarrage")
    check(director.consider(703,"commerces",{"open":true},"A",0).is_empty(),"pas de tirage par frame")
    var service := director.definition("service_jour")
    check(director.eligible(service,600,"commerces",{"open":true}),"service diurne en zone ouverte")
    check(not director.eligible(service,600,"bureaux",{"open":true}),"lieu exact requis")
    check(not director.eligible(service,600,"commerces",{"open":false}),"fermeture du lieu respectée")
    check(not director.eligible(service,1200,"commerces",{"open":true}),"service de jour absent la nuit")
    var night := director.definition("retour_nuit")
    check(director.eligible(night,1260,"commerces",{}) and director.eligible(night,DAY+60,"commerces",{}),"horaire nocturne traverse minuit")
    check(not director.eligible(night,DAY+120,"commerces",{}),"borne de fin exclusive")
    var dark := director.definition("rue_sombre")
    check(director.eligible(dark,1290,"cour",{"dark":true}) and not director.eligible(dark,1290,"cour",{"dark":false}),"contexte d'obscurité requis")
    var rare := forced("livraison_weekend")
    check(not rare.eligible(rare.catalog[0],540,"commerces",{}),"jour de semaine incompatible")
    var saturday := DAY*5+540
    check(rare.consider(saturday,"commerces",{},"A",0).id=="livraison_weekend","événement le samedi")
    check(rare.respond("accepted",saturday,1,true).is_empty() and not rare.pending.is_empty(),"autre protagoniste ne peut pas répondre")
    check(rare.respond("accepted",saturday,0,true).outcome=="accepted","réponse unique enregistrée")
    check(rare.respond("accepted",saturday,0,true).is_empty(),"seconde réponse impossible")
    check(rare.consider(saturday+DAY,"commerces",{},"B",1).is_empty(),"dimanche suivant trop proche")
    check(rare.consider(saturday+DAY*7,"commerces",{},"B",1).id=="livraison_weekend","retour possible une semaine plus tard")
    check(rare.expire(saturday+DAY*7+Director.OFFER_DURATION,1,true) and rare.history["livraison_weekend"].outcome=="ignored","expiration sans réponse")
    var single := forced("dernier_jour")
    check(single.consider(600,"cour",{},"C",0).id=="dernier_jour","événement unique proposé")
    check(single.expire(601,0,false) and single.history["dernier_jour"].outcome=="ignored","départ libre sans validation imposée")
    check(single.consider(600+DAY*365,"cour",{},"D",2).is_empty(),"événement unique jamais répété, même ignoré")
    var state: Dictionary = JSON.parse_string(JSON.stringify(single.snapshot()))
    var restored := forced("dernier_jour")
    check(restored.restore(state) and restored.consider(600+DAY*730,"cour",{},"E",0).is_empty(),"unicité conservée après aller-retour JSON")
    var invalid := state.duplicate(true)
    invalid.history["dernier_jour"].outcome = "unknown"
    var before: Dictionary = restored.snapshot()
    check(not restored.restore(invalid) and restored.snapshot()==before,"état invalide refusé atomiquement")
    var daily := forced("service_jour")
    check(daily.consider(600,"commerces",{"open":true},"",0).is_empty(),"pas d'interpellation en absence de PNJ")
    check(daily.consider(615,"commerces",{"open":true},"F",0).id=="service_jour","prochain créneau avec PNJ")
    var offered_state: Dictionary = daily.snapshot()
    check(offered_state.history["service_jour"].outcome=="ignored" and daily.history["service_jour"].outcome=="offered","snapshot offre active sans mutation")
    check(daily.respond("declined",616,0,true).outcome=="declined","refus volontaire")
    check(not daily.probe_due(615+Director.GLOBAL_GAP-1),"repos global entre rencontres")
    check(daily.consider(615+DAY,"commerces",{"open":true},"F",0).id=="service_jour","répétition possible après cooldown")
    check(daily.expire(616+DAY,1,true),"changement de protagoniste clôture l'offre")
    # Vérification du cooldown PNJ indépendamment du cooldown de l'événement.
    var first := director.definition("bureau_direction").duplicate(true)
    first.chance = 1.0
    first.gap = 1
    var quiet := Director.new(8,[first])
    quiet.next_probe = 0
    quiet.consider(480,"bureaux",{},"J",0)
    quiet.respond("accepted",481,0,true)
    check(quiet.consider(600,"bureaux",{},"J",0).is_empty(),"même passant protégé d'une répétition rapide")
    check(quiet.consider(615,"bureaux",{},"K",0).id=="bureau_direction","autre passant disponible après repos global")
    # Scène réelle : pas de création de PNJ pour la rencontre, aucun blocage
    # de la mission ni de la locomotion et contrôle des feux jour/nuit.
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(12)
    var count: int = world.pedestrians.people.size()
    # Isoler le cycle d'éclairage des épisodes météo automatiques.
    world.configuration.data.weather.mode = "clear"
    world.lighting_minute = -1
    world.update_daylight()
    check(world.sun.light_energy>.9 and not world.city.street_lights[0].visible,"éclairage du jour")
    world.time_elapsed = (1380-702)*2.5
    world.update_daylight()
    check(world.sun.light_energy<.1 and world.city.street_lights[0].visible,"éclairage nocturne")
    world.update_hud()
    check(world.district_label.text.contains("Lun 23:00"),"jour et heure visibles sans téléphone")
    check(world.city.lit_at(Vector3(6.5,0,29)),"zone de lampadaire reconnue")
    world.conditions.schedule_event("cour","power",1381,20)
    world.time_elapsed = (1381-702)*2.5
    world.update_daylight()
    check(not world.city.lit_at(Vector3(6.5,0,29)),"coupure éteint les lampadaires du secteur")
    world.time_elapsed = (750-702)*2.5
    world.update_daylight()
    var passer = world.pedestrians.people[4]
    world.actor().position = passer.position+Vector3(.4,0,.4)
    world.actor().velocity = Vector3.ZERO
    await frames(2)
    world.encounters = forced("service_jour")
    world.update_encounters()
    world.update_hud()
    check(not world.encounters.pending.is_empty() and world.encounter_speaker==passer,"le PNJ déjà présent interpelle le joueur")
    check(world.pedestrians.people.size()==count and world.social_label.text.contains("H  Répondre"),"affichage non modal sans nouveau PNJ")
    check(not paused and world.mission.stage=="incoming","aucune pause ni changement de mission")
    await press("encounter_accept")
    check(world.encounters.pending.is_empty() and world.encounters.history["service_jour"].outcome=="accepted" and not world.social_reply.is_empty(),"touche H répond réellement à la rencontre")
    # Laisse refroidir la salutation sans faire avancer le scénario.
    await frames(180)
    world.actor().position = passer.position+Vector3(.4,0,.4)
    world.actor().velocity = Vector3.ZERO
    await frames(2)
    world.encounters = forced("service_jour")
    world.update_encounters()
    check(not world.encounters.pending.is_empty(),"deuxième scène de contrôle")
    var start: Vector3 = world.actor().position
    Input.action_press("walk_forward")
    await frames(140)
    Input.action_release("walk_forward")
    world.update_encounters()
    check(world.actor().position.distance_to(start)>5.0 and world.encounters.pending.is_empty() and world.encounters.history["service_jour"].outcome=="ignored","marche libre, départ clôture la rencontre")
    check(world.mission.stage=="incoming" and world.pedestrians.people.size()==count,"campagne et population inchangées")
    print("BILAN RENCONTRES ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
