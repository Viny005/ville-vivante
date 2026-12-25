extends SceneTree
## Bépanda (quartiers/bepanda.tscn) : relevé réel, sols et murs solides, habitants,
## réglages F2. Lancer avec -- --verify pour ne pas toucher aux réglages du joueur.
var passed := 0
var failed := 0
var world

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

## Premier obstacle solide vers le bas, ou -INF.
func sol(p: Vector3) -> float:
    var rayon := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.2,p+Vector3.DOWN*4.0)
    rayon.collision_mask = 1
    var touche: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(rayon)
    return touche.position.y if not touche.is_empty() else -INF

func run() -> void:
    world = load("res://quartiers/bepanda.tscn").instantiate()
    root.add_child(world)
    await frames(60)
    releve()
    reseau()
    vie()
    await marche()
    lumiere()
    await atelier()
    print("BILAN QUARTIER ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func releve() -> void:
    var d: Dictionary = world.city.donnees
    check(d.batiments.size()>400 and d.rues.size()>30 and d.passerelles.size()==4,"relevé complet : rues, emprises, passerelles")
    check("OpenStreetMap" in d.attribution and "ODbL" in d.licence,"attribution et licence présentes dans les données")
    check(world.mission.stage=="completed" and world.traffic.vehicles.is_empty(),"ni mission ni circulation d'Akwa dans ce quartier")
    check(world.actor().is_on_floor(),"protagoniste posé sur le terrain")

func reseau() -> void:
    var r: AStar3D = world.city.reseau
    var ids := r.get_point_ids()
    var vus := {ids[0]:true}
    var file := [ids[0]]
    while not file.is_empty():
        for voisin in r.get_point_connections(file.pop_back()):
            if not vus.has(voisin):
                vus[voisin] = true
                file.append(voisin)
    check(vus.size()>ids.size()*.9,"%d %% du réseau de ruelles relié" % roundi(100.0*vus.size()/ids.size()))
    var mauvais := 0
    for id in ids:
        var p := r.get_point_position(id)
        if absf(sol(p)-p.y)>.45:
            mauvais += 1
    check(mauvais<=ids.size()/50,"sol praticable le long des ruelles (%d points douteux sur %d)" % [mauvais,ids.size()])
    for a in world.city.ancrages:
        if world.city.distance_canal(a.x,a.z)<2.3 or not world.city.libre(a.x,a.z,.1):
            check(false,"lieu de vie dans un mur ou dans le canal")
            return
    check(world.city.ancrages.size()>80,"lieux de vie dégagés : %d" % world.city.ancrages.size())
    for q: Array in world.city.donnees.passerelles:
        check(sol(Vector3(q[0],world.city.hauteur(q[0],q[1]),q[1]))>-.6,"passerelle solide au-dessus du canal")

func vie() -> void:
    var foule: Node3D = world.residents
    check(foule.district=="bepanda" and foule.cast.size()>0 and foule.cast.size()<=14,"habitants de Bépanda présents : %d" % foule.cast.size())

func marche() -> void:
    var acteurs: Array = world.residents.cast.values()
    var avant := acteurs.map(func(a): return a.body.position)
    await frames(240)
    var bouge := 0
    var tombe := 0
    for i in acteurs.size():
        if not is_instance_valid(acteurs[i].body):
            continue
        var p: Vector3 = acteurs[i].body.position
        bouge += 1 if p.distance_to(avant[i])>1.0 else 0
        tombe += 1 if p.y<world.city.hauteur(p.x,p.z)-.8 else 0
    check(bouge>0,"des habitants se déplacent (%d)" % bouge)
    check(tombe==0,"aucun habitant tombé dans le canal")

func lumiere() -> void:
    world.city.update_street_lighting(true,world.conditions,20*60)
    check(world.city.street_lights.size()<=24 and world.city.street_lights.any(func(l): return l.visible),"lampes allumées la nuit quand il y a du courant")
    world.city.update_street_lighting(false,world.conditions,12*60)
    check(world.city.street_lights.all(func(l): return not l.visible),"lampes éteintes le jour")
    world.city.set_wetness(1.0)
    check(world.city._plan_eau.position.y>-1.0,"le canal monte avec la pluie")
    world.city.set_wetness(0.0)

func atelier() -> void:
    var module: Dictionary = world.configuration.data.modules.bepanda
    module.enseignes[0].texte = "TEST ENSEIGNE"
    module.nom = "Quartier test"
    var decor: Node3D = world.city._decor
    world.apply_modules()
    check(world.city.enseignes[0].text=="TEST ENSEIGNE" and world.city._decor==decor,"enseigne changée en direct")
    check(world.ui.etat.lire("quartier")=="Quartier test","nom du quartier changé en direct")
    module.etals = 2
    module.habitants = 3
    world.apply_modules()
    await frames(5)
    check(world.city._decor!=decor and world.residents.limit==3,"décor reconstruit et limite d'habitants appliquée")
    check(world.actor().is_on_floor(),"le protagoniste reste au sol après la reconstruction")
