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
    await canal()
    await carte()
    await courant()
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

## Un corps poussé vers l'eau, le long des deux rives, reste sur la berge.
func canal() -> void:
    var ville: Node3D = world.city
    var espace: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
    var forme := SphereShape3D.new()
    forme.radius = .25
    var ouverts := 0
    var essais := 0
    for q: Array in ville.donnees.passerelles:
        var u := Vector2(cos(float(q[2])),-sin(float(q[2])))
        var n := Vector2(-u.y,u.x)
        for cote in [-1.0,1.0]:
            for pas in range(-24,25):
                var x: float = pas*.25
                if absf(x)<1.3:
                    continue
                var d: Vector2 = Vector2(q[0],q[1])+u*x+n*cote*3.0
                var a := Vector2(q[0],q[1])+u*x
                var y: float = ville.hauteur(d.x,d.y)+.62
                var essai := PhysicsShapeQueryParameters3D.new()
                essai.shape = forme
                essai.collision_mask = 1
                essai.transform = Transform3D(Basis.IDENTITY,Vector3(d.x,y,d.y))
                essai.motion = Vector3(a.x-d.x,0,a.y-d.y)
                essais += 1
                if espace.cast_motion(essai)[0]>=1.0:
                    ouverts += 1
    check(ouverts==0,"berges fermées près des passerelles (%d passages ouverts sur %d)" % [ouverts,essais])
    # Et si l'on se retrouve quand même au fond, on en sort.
    var corps: CharacterBody3D = world.actor()
    var avant := corps.position
    var q: Array = ville.donnees.passerelles[1]
    var u := Vector2(cos(float(q[2])),-sin(float(q[2])))
    corps.position = Vector3(q[0]+u.x*5.0,-1.3,q[1]+u.y*5.0)
    await frames(240)
    check(corps.position.y>ville.hauteur(corps.position.x,corps.position.z)-.5 and ville.distance_canal(corps.position.x,corps.position.z)>2.0,"retour sur la berge depuis le fond du canal")
    corps.position = avant
    corps.velocity = Vector3.ZERO
    await frames(20)

## La carte n'a pas de trajet tracé ici : elle doit s'ouvrir et se dessiner sans erreur.
func carte() -> void:
    var ui = world.ui
    ui.ouvrir("Carte")
    await frames(4)
    await process_frame
    var ecran = ui.ecran
    check(ecran!=null and ecran.get("maquette")!=null and ecran.has_method("_trace") and ecran._trace().is_empty() and not ecran.trajet.is_empty(),"carte ouverte sans trajet tracé, prix conservés")
    ui.fermer()
    await frames(4)

## Les habitants suivent les coupures de l'habitat, pas celles des commerces.
func courant() -> void:
    var prevus: Array = world.conditions.events
    world.clock_anchor_minute = 12*60+12
    world.clock_anchor_elapsed = world.time_elapsed
    for cas in [["commerces",false],["cour",true]]:
        var aucun: Array[Dictionary] = []
        world.conditions.events = aucun
        world.conditions.schedule_event(cas[0],"power",12*60,120)
        # Le temps de réévaluer tous les habitants au moins une fois.
        await frames(ceili(world.residents.sim.size()/12.0)+6)
        var attente: int = world.residents._present.values().filter(func(e): return e.activite=="patienter_coupure").size()
        check((attente>0)==cas[1],"coupure « %s » : %d habitants attendent le courant" % [cas[0],attente])
    world.conditions.events = prevus
    await frames(4)

func lumiere() -> void:
    var vitres: Dictionary = world.city._vitres
    world.city.update_street_lighting(true,world.conditions,20*60)
    check(vitres.size()==4 and vitres.vitre_a.emission_energy_multiplier>0.0,"fenêtres éclairées le soir")
    world.city.update_street_lighting(false,world.conditions,12*60)
    check(vitres.vitre_a.emission_energy_multiplier==0.0 and world.ambiance.niveaux.size()>0,"fenêtres éteintes à midi, ambiance sonore branchée")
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
    var foule: Node3D = world.residents
    world.apply_modules()
    await frames(5)
    check(world.city._decor!=decor and world.residents.limit==3,"décor reconstruit et limite d'habitants appliquée")
    check(world.actor().is_on_floor(),"le protagoniste reste au sol après la reconstruction")
    module.baraques = 0.0
    world.apply_modules()
    var peu: int = world.city.cabanes
    module.baraques = 1.0
    world.apply_modules()
    check(world.city.cabanes>peu,"réglage des baraques suivi (%d puis %d)" % [peu,world.city.cabanes])
    await frames(5)
    # Limite à zéro : la rue se vide vraiment, elle ne cesse pas seulement de se remplir.
    module.habitants = 0
    world.apply_modules()
    for _i in 90:
        if foule.cast.is_empty():
            break
        await frames(60)
    check(foule.cast.is_empty() and foule.people.is_empty(),"habitants en trop partis après la baisse du réglage (reste %d)" % foule.cast.size())
    module.habitants = 6
    world.apply_modules()
    for _i in 20:
        if foule.cast.size()>0:
            break
        await frames(60)
    check(foule.cast.size()>0 and foule.cast.size()<=6,"habitants de retour quand le réglage remonte (%d)" % foule.cast.size())
