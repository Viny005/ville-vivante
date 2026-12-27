extends SceneTree
## Un son différent dans chaque zone : mélange, passage progressif, heure, pluie, réglages F2.
const Ambiance = preload("res://ambiances/ambiance_zones.gd")
const Zones = preload("res://reglages/zones_sonores.gd")
const Config = preload("res://game_config.gd")
const LIEUX := {"marche":Vector3(8.4,.12,0),"bureaux":Vector3(20,.12,-60),"habitations":Vector3(20,.12,55),"axe":Vector3(0,.12,-60)}
var passed := 0
var failed := 0
var world
var son

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    calculs()
    world = load("res://main.tscn").instantiate()
    world.test_mode = true
    root.add_child(world)
    for _i in 10:
        await physics_frame
    son = world.ambiance
    fichiers()
    a_l_heure(780,"clear")
    mixage()
    pluie()
    evenements()
    atelier()
    print("BILAN AMBIANCES ",passed," réussis / ",failed," échecs")
    # Laisser le mélangeur rendre les sons avant de quitter, sinon Godot signale une fuite.
    son._tout_arreter()
    await create_timer(.3).timeout
    world.queue_free()
    await create_timer(.3).timeout
    quit(1 if failed>0 else 0)

func parts(p: Vector3, r: Dictionary = Zones.defaults()) -> Dictionary:
    return Ambiance.parts("akwa",p,r)

func principal(p: Vector3) -> String:
    var m := parts(p)
    var noms := m.keys()
    noms.sort_custom(func(a,b): return m[a]>m[b])
    return noms[0]

func calculs() -> void:
    var r := Zones.defaults()
    check(LIEUX.keys().all(func(n): return principal(LIEUX[n])==n),"chaque lieu d'Akwa a son ambiance dominante")
    var somme := true
    var saut := 0.0
    var avant := parts(Vector3(6.5,0,-88))
    for i in range(1,1760):
        var m := parts(Vector3(6.5,0,-88+i*.1))
        somme = somme and is_equal_approx(m.values().reduce(func(a,b): return a+b,0.0),1.0)
        for p in Zones.PROFILS:
            saut = maxf(saut,absf(m.get(p,0.0)-avant.get(p,0.0)))
        avant = m
    check(somme and saut<.02,"du nord au sud, aucun saut : %.3f au plus tous les 10 cm" % saut)
    var limite := parts(Vector3(30,0,-28))
    check(is_equal_approx(limite.bureaux,limite.marche),"à la limite, moitié bureaux, moitié marché")
    var m := {"marche":1.0}
    for _i in 10:
        m = Ambiance.rapprocher(m,{"bureaux":1.0},.05)
    check(is_equal_approx(m.marche,.5) and is_equal_approx(m.bureaux,.5),"après un saut de lieu, le mélange change peu à peu")
    for _i in 11:
        m = Ambiance.rapprocher(m,{"bureaux":1.0},.05)
    check(m=={"bureaux":1.0},"puis il arrive au nouveau lieu")
    var bureaux: Dictionary = r.profils[1]
    var maison: Dictionary = r.profils[2]
    check(Ambiance.vie(bureaux,780)>Ambiance.vie(bureaux,1170) and Ambiance.vie(maison,1170)>Ambiance.vie(maison,780) and Ambiance.vie(bureaux,120)==bureaux.nuit,"le soir, les bureaux se calment et les habitations s'animent")
    var continu := true
    for p in r.profils:
        for minute in 1440:
            continu = continu and absf(Ambiance.vie(p,minute)-Ambiance.vie(p,(minute+1)%1440))<.01
    check(continu,"la vie d'une zone varie sans à-coup, minuit compris")
    var melanges := {}
    for n in LIEUX:
        melanges[n] = Ambiance.doser(parts(LIEUX[n]),780,r)
    check(melanges.bureaux.marche<.1 and melanges.marche.marche>.6 and melanges.axe.klaxons>melanges.marche.klaxons and melanges.habitations.klaxons<melanges.marche.klaxons*.6,"marché, klaxons : chaque zone a son dosage")
    check(Ambiance.parts("bepanda",Vector3.ZERO,r).is_empty() and Ambiance.doser({},780,r).is_empty(),"quartier sans zones : ambiance d'origine, sans erreur")
    var ailleurs := Zones.defaults()
    ailleurs.zones.append({"id":"b","nom":"Bloc","quartier":"bepanda","profil":"habitations","dessus":false,"ouest":-9,"est":9,"nord":-9,"sud":9})
    check(Ambiance.parts("bepanda",Vector3.ZERO,ailleurs)=={"habitations":1.0} and Ambiance.parts("akwa",Vector3.ZERO,ailleurs)==parts(Vector3.ZERO),"un autre quartier reçoit ses zones sans changer Akwa")

func fichiers() -> void:
    check(Zones.FONDS.keys().all(func(n): return Ambiance.COUCHES.has(n) or (son._fonds.has(n) and son._fonds[n].stream.get_length()>20 and son._fonds[n].stream.loop and son._fonds[n].bus==&"Circulation")),"chaque fond existe, tourne en boucle et suit le volume F2")

func a_l_heure(minute: int, meteo: String) -> void:
    world.configuration.data.weather.mode = meteo
    world.clock_anchor_minute = minute
    world.clock_anchor_elapsed = world.time_elapsed
    world.lighting_minute = -1
    world.update_daylight()

func aller(lieu: String) -> void:
    world.actor().global_position = LIEUX[lieu]
    for _i in 160:
        son.avancer(.05)

## Volume réellement donné à un lecteur ; très bas s'il est arrêté.
func volume(lecteur: Node) -> float:
    return lecteur.volume_db if lecteur.playing else Ambiance.MUET

func fond(nom: String) -> float:
    return volume(son._couches.ville if nom=="ville" else son._fonds[nom])

func mixage() -> void:
    var attendus := {"marche":"ville","bureaux":"fond_bureaux","habitations":"fond_habitations","axe":"fond_axe"}
    for lieu in attendus:
        aller(lieu)
        check(Zones.FONDS.keys().all(func(n): return n==attendus[lieu] or fond(n)<fond(attendus[lieu])),"%s : son propre fond domine" % Zones.PROFILS[lieu])
    aller("marche")
    var ici := volume(son._couches.marche)
    aller("bureaux")
    check(ici>-15.0 and volume(son._couches.marche)<ici-10.0,"le marché ne s'entend plus au milieu des bureaux")
    # Traverser la limite en marchant : ni silence ni à-coup.
    world.actor().global_position = Vector3(20,.12,-48)
    for _i in 160:
        son.avancer(.05)
    var energie := func() -> float: return Zones.FONDS.keys().reduce(func(a,n): return a+pow(db_to_linear(fond(n)),2),0.0)
    var precedente: float = energie.call()
    var pire := 0.0
    var creux := precedente
    for i in 560:
        world.actor().global_position.z = -48+i*.07
        son.avancer(.05)
        var e: float = energie.call()
        pire = maxf(pire,absf(linear_to_db(sqrt(e/precedente))))
        creux = minf(creux,e)
        precedente = e
    check(pire<.5 and creux>0.0,"des bureaux au marché à pied : passage sans à-coup (%.2f dB au plus)" % pire)

func pluie() -> void:
    a_l_heure(780,"storm")
    aller("bureaux")
    var bureaux := volume(son._couches.pluie_forte)
    aller("marche")
    check(bureaux>-30.0 and volume(son._couches.pluie_forte)>bureaux+2.0,"la pluie frappe plus fort sous les tôles du marché")
    a_l_heure(780,"clear")
    aller("marche")

func compter(debut: String, lieu: String, minute: int) -> int:
    a_l_heure(minute,"clear")
    aller(lieu)
    var c: Dictionary = son.lire_contexte(world.actor().global_position)
    c.affluence = .6
    son._hasard.seed = 11
    var n := 0
    for _i in 24000:
        son.historique.clear()
        son._evenements(Vector3.ZERO,c,.05)
        n += son.historique.filter(func(x): return x.begins_with(debut)).size()
        for lecteur in son._breves:
            lecteur.stop()
    return n

func evenements() -> void:
    var general: Dictionary = son.reglages.duplicate()
    var axe := compter("klaxon","axe",780)
    var maisons := compter("klaxon","habitations",780)
    check(axe>maisons*2 and maisons>0,"klaxons en 20 minutes : %d sur le grand axe, %d près des maisons" % [axe,maisons])
    var coqs := compter("coq","habitations",350)
    var coqs_bureaux := compter("coq","bureaux",350)
    check(coqs>coqs_bureaux*2,"coqs le matin : %d près des maisons, %d aux bureaux" % [coqs,coqs_bureaux])
    check(son.reglages==general,"les réglages généraux restent intacts")
    a_l_heure(780,"clear")

func atelier() -> void:
    aller("bureaux")
    var d: Dictionary = world.configuration.data.duplicate(true)
    d.modules.zones_sonores.profils[1].fond = "fond_axe"
    world.apply_configuration(d)
    aller("bureaux")
    check(fond("fond_axe")>-20.0 and fond("fond_bureaux")==Ambiance.MUET,"F2 : changer le fond d'une zone s'entend aussitôt")
    d.modules.zones_sonores.actif = false
    world.apply_configuration(d)
    aller("bureaux")
    check(son._fonds.values().all(func(l): return not l.playing) and son._couches.ville.playing,"F2 : zones désactivées, ambiance d'origine partout")
    d.modules.zones_sonores.actif = true
    d.modules.sons.actif = false
    world.apply_configuration(d)
    aller("bureaux")
    check(son._fonds.values().all(func(l): return not l.playing),"son coupé : les fonds se taisent aussi")
    d.modules.sons.actif = true
    d.modules.zones_sonores.zones[0].ouest = 40
    var c := Config.new()
    check(not c.apply(d) and "Marché" in c.last_error,"une zone aux limites inversées est refusée")
    var ancien := Config.defaults()
    ancien.modules.erase("zones_sonores")
    check(c.apply(ancien) and c.data.modules.zones_sonores==Zones.defaults(),"un ancien profil reçoit les zones par défaut")
