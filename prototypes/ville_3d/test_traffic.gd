extends SceneTree

const Traffic = preload("res://traffic.gd")
const Conditions = preload("res://city_conditions.gd")
const Vehicle = preload("res://traffic_vehicle.gd")
var traffic
var weather = Conditions.new()
var passed := 0
var failed := 0

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func advance(count: int, camera_pos := Vector3(15,0,0), people: Array = [], minute := 720) -> void:
    # Each step uses the engine's physics space, not a pure mocked position.
    for _i in count:
        await physics_frame
        traffic.tick(1.0/60.0,camera_pos,people,weather,minute)

func run() -> void:
    traffic = Traffic.new()
    root.add_child(traffic)
    # Règles de base sur six voitures ; les autres genres sont contrôlés ensuite.
    traffic.reglages.flotte = traffic.reglages.flotte.slice(0,6)
    traffic.setup()
    check(traffic.vehicles.size()==6,"six véhicules, flotte bornée")
    var ids := {}
    var taxis := 0
    for car in traffic.vehicles:
        ids[car.plate_id] = true
        if car.is_taxi:
            taxis += 1
        check(car.wheels.size()==4 and car.collision_layer==1,"quatre roues et collision du véhicule "+car.plate_id)
    check(ids.size()==6 and taxis==2,"plaques fictives uniques et taxis distincts")
    var first = traffic.vehicles[0]
    var opposite = traffic.vehicles[3]
    var origin: Vector3 = first.position
    var reverse: Vector3 = opposite.position
    await advance(120)
    check(first.position.z>origin.z+2.0 and opposite.position.z<reverse.z-2.0,"circulation réelle dans les deux sens")
    check(absf(first.position.x-first.lane)<.01 and first.speed<=Traffic.MAX_SPEED,"respect de la voie et vitesse max")
    check(absf(first.wheels[0].rotation.x)>.01,"rotation des roues")
    # Place un personnage-test sur la voie, pas de layer collision : le
    # corridor d'anticipation doit l'éviter même comme un PNJ social.
    var person := Node3D.new()
    root.add_child(person)
    person.position = first.position+Vector3(0,0,8.0)
    await advance(120,Vector3(15,0,0),[person])
    check(first.speed<.05,"arrêt pour un passant sans collider")
    check(person.position.z-first.position.z>=Vehicle.HALF_LENGTH+.35+Traffic.MIN_GAP-.03,"distance d'arrêt préservée")
    check(first.brake_material.emission_energy_multiplier>1.0,"feux de frein allumés à l'arrêt")
    person.position.x = 7.0
    var stopped_at: float = first.position.z
    await advance(120,Vector3(15,0,0),[person])
    check(first.position.z>stopped_at+2.0 and first.speed>1.0,"reprise après libération de la voie")
    # Test de file : la première voiture reste immobilisée devant le piéton,
    # une suivante doit conserver son écart sans collision.
    var follower = traffic.vehicles[1]
    first.position = Vector3(first.lane,.035,0)
    first.speed = 0
    follower.position = Vector3(follower.lane,.035,-11)
    follower.speed = 7
    person.position = Vector3(first.lane,0,4.0)
    await advance(180,Vector3(15,0,0),[person])
    check(first.position.z-follower.position.z>=2*Vehicle.HALF_LENGTH+Traffic.MIN_GAP-.05,"file sans chevauchement ni réduction de l'écart minimal")
    check(follower.speed<.05,"file arrêtée derrière la voiture")
    # Extrémité de l'îlot : ne pas se téléporter devant le joueur.
    first.position.z = Traffic.EDGE
    first.speed = 0
    await advance(2,Vector3(first.lane,0,Traffic.EDGE-5),[])
    check(first.position.z>Traffic.EDGE-1,"aucun recyclage à proximité du joueur")
    # Libérer le point d'entrée ; le recyclage est à distance des deux bouts.
    follower.position.z = -20
    traffic.vehicles[2].position.z = 20
    await advance(2,Vector3(15,0,0),[])
    check(first.position.z < -Traffic.EDGE+1,"réintroduction hors proximité du joueur")
    check(traffic.vehicles.size()==6 and first.plate_id=="VV 0001","pas de création supplémentaire ni changement d'identité")
    check(weather.schedule_event("bureaux","road",720,60),"événement de circulation fictif accepté")
    first.position.z = -55
    first.speed = 0
    follower.position.z = -10
    traffic.vehicles[2].position.z = 35
    await advance(180,Vector3(15,0,0),[],720)
    check(first.speed <= Traffic.MAX_SPEED*.48+.02,"réduction de vitesse dans le secteur perturbé")
    # Voie entièrement occupée : aucun véhicule n'est posé de force.
    var foule: Array = []
    var voie: float = first.lane
    for z in range(-85,86,4):
        var gens := Node3D.new()
        root.add_child(gens)
        gens.position = Vector3(voie,0,z)
        foule.append(gens)
    var flotte: Dictionary = traffic.reglages.duplicate(true)
    flotte.flotte[0].plaque = "VV 0100"
    traffic.regler(flotte,foule)
    var bloques: Array = traffic.vehicles.filter(func(v): return v.lane==voie)
    var libres: Array = traffic.vehicles.filter(func(v): return v.lane!=voie)
    check(bloques.size()==3 and bloques.all(func(v): return v.en_attente and not v.visible),"rue pleine : véhicules mis en attente")
    check(libres.size()==3 and libres.all(func(v): return not v.en_attente and v.visible),"l'autre voie n'est pas touchée")
    await advance(30,Vector3(15,0,0),foule)
    check(bloques.all(func(v): return v.en_attente),"attente tant que l'entrée est occupée")
    await advance(5,Vector3(voie,0,-Traffic.EDGE+5),[])
    check(bloques.all(func(v): return v.en_attente),"aucune entrée sous les yeux du joueur")
    await advance(900,Vector3(15,0,0),[])
    check(bloques.all(func(v): return not v.en_attente and v.visible and v.position.z>-Traffic.EDGE),"entrée un par un quand la voie se libère")
    # La dernière place essayée compte : une seule place libre dans la rue.
    var seule: float = 0.0
    for gens in foule:
        gens.position.z = gens.position.z if absf(gens.position.z-seule)>7.0 else 500.0
    flotte.flotte[0].plaque = "VV 0101"
    traffic.regler(flotte,foule)
    var poses: Array = traffic.vehicles.filter(func(v): return v.lane==voie and not v.en_attente)
    check(poses.size()==1 and traffic.entry_clear(poses[0].position,poses[0],foule),"une place libre : un seul véhicule posé, à cet endroit")
    await autres_genres()
    await pannes()
    await chutes()
    print("BILAN CIRCULATION ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func autres_genres() -> void:
    traffic.regler(preload("res://reglages/vehicules.gd").defaults())
    var par_genre := {}
    for car in traffic.vehicles:
        par_genre[car.genre] = car
    check(par_genre.size()==5 and traffic.vehicles.size()==11,"voitures, 4x4, camion, motos et vélo ensemble")
    var camion = par_genre.camion
    var velo = par_genre.velo
    check(velo.wheels.size()==2 and camion.wheels.size()==4 and not velo.is_taxi,"roues propres à chaque genre")
    for car in traffic.vehicles:
        car.speed = 0.0
        car.position.z = -80.0*car.direction
    # Un vélo lent au bord ne retient pas la voiture ; un camion dans la voie, si.
    var voiture = traffic.vehicles[3]
    voiture.position.z = 40.0
    velo.position.z = 32.0
    camion.position.z = -70.0
    check(traffic.gap_ahead(voiture,[])>60.0,"vélo au bord : la voie reste libre")
    camion.position.z = 25.0
    check(is_equal_approx(traffic.gap_ahead(voiture,[]),15.0-camion.demi_longueur-voiture.demi_longueur),"distance calculée sur la vraie longueur du camion")
    var depart: float = velo.position.z
    await advance(120)
    check(depart-velo.position.z>2.0 and velo.speed<=14.4/3.6+.01,"vélo en mouvement à sa vitesse propre")
    check(absf(velo.position.x-velo.lane)<.01,"vélo maintenu au bord de la chaussée")
    camion.repair_damage()
    camion.solidite = 1.0
    camion.apply_impact(Vector3(1.05,1.0,2.0),1.0)
    check(camion.damage.level(&"right")>.5 and camion.damage.level(&"front")==0.0,"choc latéral du camion bien localisé")

func pannes() -> void:
    traffic.regler(preload("res://reglages/vehicules.gd").defaults())
    traffic.setup()
    # Le joueur est près de l'entrée : personne d'autre n'entre pendant la scène.
    var joueur := Vector3(8,0,-70)
    for i in traffic.vehicles.size():
        traffic.vehicles[i].attendre(not i in [0,1,7])
    var panne = traffic.vehicles[0]
    var suivante = traffic.vehicles[1]
    var tracteur = traffic.vehicles[7]
    traffic.reglages.attente_secours = 8
    traffic.reglages.duree_reparation = 3
    traffic.reglages.part_remorquage = 0.0
    panne.position.z = -20.0
    suivante.position.z = -45.0
    tracteur.position.z = 60.0
    check(traffic.aleas.declarer_panne(panne) and not traffic.aleas.declarer_panne(panne),"panne déclarée une seule fois")
    await advance(300,joueur,[],900)
    check(absf(panne.position.x-traffic.aleas.ligne_bord(panne))<.05 and panne.speed<.01,"véhicule en panne rangé au bord")
    check(traffic.aleas.phase(panne) in ["attente","reparation"],"conducteur en attente de secours")
    await advance(150,joueur,[],900)
    check(suivante.position.z>panne.position.z+5.0,"la voiture suivante contourne la panne")
    check(suivante.damage.level(&"front")==0.0 and panne.damage.level(&"rear")==0.0,"contournement sans choc")
    await advance(480,joueur,[],900)
    check(absf(suivante.position.x-suivante.lane)<.05,"retour dans la voie après le contournement")
    check(not traffic.aleas.en_cours(panne) and panne.position.z>-14.0,"réparée sur place, la voiture repart")
    # Véhicule détruit : poussé au bord, puis remorqué par le 4x4.
    panne.position = Vector3(panne.lane,.035,0)
    tracteur.position = Vector3(tracteur.lane,.035,-60)
    traffic.reglages.attente_secours = 1
    suivante.attendre(true)
    traffic.reglages.part_remorquage = 1.0
    panne.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    panne.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    check(panne.damage.speed_factor()==0.0,"moteur détruit")
    var remorque := false
    var ecart := 0.0
    for _i in 130:
        await advance(30,joueur,[],900)
        if traffic.aleas.phase(panne)=="remorque":
            if not remorque:
                await obstacles_remorquage(panne,tracteur,joueur)
            remorque = true
            ecart = maxf(ecart,absf(traffic.aleas._devant(panne,tracteur)-traffic.aleas._ecart_remorque(panne,tracteur)))
        if not traffic.aleas.en_cours(panne):
            break
    check(remorque and ecart<.05,"remorquage à distance constante")
    check(panne.en_attente and panne.damage.level(&"front")==0.0,"emmenée au garage, réparée hors de la rue")

## Un obstacle entre dans le passage alors que l'attelage roule déjà.
func obstacles_remorquage(tire, tracteur, joueur: Vector3) -> void:
    await advance(150,joueur,[],900)
    var sens: float = tire.direction
    check(tracteur.speed>2.0 and is_equal_approx(tire.speed,tracteur.speed),"l'attelage roule")
    # Habitant à 5 cm devant la carrosserie du véhicule tiré, à pleine vitesse.
    tracteur.speed = 3.4
    var habitant := Node3D.new()
    root.add_child(habitant)
    habitant.global_position = tire.position+Vector3(0,0,(tire.demi_longueur+.05)*sens)
    var depart: float = tire.position.z
    var tenu := true
    for _k in 90:
        await advance(1,joueur,[habitant],900)
        tenu = tenu and absf(tire.position.z-depart)<.001
    check(tenu and tracteur.speed==0.0,"remorquage figé dès le premier pas devant un habitant")
    # Même avec un pas de temps énorme.
    tracteur.speed = 3.4
    traffic.tick(1.0,joueur,[habitant],weather,900)
    check(absf(tire.position.z-depart)<.001,"arrêt certain même avec un grand pas de temps")
    habitant.free()
    await advance(120,joueur,[],900)
    check((tire.position.z-depart)*sens>.5,"le remorquage reprend quand le passage est libre")
    # Obstacles physiques absents de la liste des personnes : caisse, puis moto.
    var caisse := StaticBody3D.new()
    var forme := CollisionShape3D.new()
    forme.shape = BoxShape3D.new()
    forme.shape.size = Vector3(.6,1.2,.4)
    forme.position.y = .7
    caisse.add_child(forme)
    root.add_child(caisse)
    var moto = traffic.vehicles.filter(func(v): return v.genre=="moto_taxi")[0]
    for obstacle: Node3D in [caisse,moto]:
        var epaisseur: float = .2 if obstacle==caisse else moto.demi_longueur
        if obstacle==moto:
            moto.attendre(false)
            traffic.aleas.cas[moto] = {"genre":"chute","phase":"au_sol","temps":-1000.0,"tracteur":null,"vu":0}
        obstacle.global_position = Vector3(tire.position.x,tire.position.y,tire.position.z+(tire.demi_longueur+epaisseur+.10)*sens)
        var face: float = obstacle.global_position.z*sens-epaisseur
        tracteur.speed = 3.4
        await advance(60,joueur,[],900)
        var nom := "une caisse" if obstacle==caisse else "une moto tombée"
        check(tire.position.z*sens+tire.demi_longueur<=face+.005,"le véhicule tiré ne traverse pas "+nom+" (%.3f m)" % (face-tire.position.z*sens-tire.demi_longueur))
        check(absf(traffic.aleas._devant(tire,tracteur)-traffic.aleas._ecart_remorque(tire,tracteur))<.01,"corde inchangée devant "+nom)
        if obstacle==moto:
            traffic.aleas.cas.erase(moto)
            moto.attendre(true)
        else:
            caisse.free()
            await physics_frame

func chutes() -> void:
    traffic.regler(preload("res://reglages/vehicules.gd").defaults())
    traffic.setup()
    for i in traffic.vehicles.size():
        traffic.vehicles[i].attendre(i!=6)
    var moto = traffic.vehicles[6]
    moto.position.z = -20.0
    check(not traffic.aleas.declarer_chute(traffic.vehicles[0]),"une voiture ne tombe pas")
    check(traffic.aleas.declarer_chute(moto),"chute de moto déclarée")
    var ou: float = moto.position.z
    await advance(240,Vector3(8,0,-70),[],900)
    check(absf(moto.position.z-ou)<.05,"moto immobile pendant la chute")
    await advance(360,Vector3(8,0,-70),[],900)
    check(not traffic.aleas.en_cours(moto) and moto.position.z>ou+1.0,"le conducteur se relève et repart")
