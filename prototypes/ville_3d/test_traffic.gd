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
    await caracteres_modeles()
    await pannes()
    await chutes()
    await gestes()
    await pannes_combinees()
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

## Gestes réellement joués par les modèles détaillés pendant un aléa. Les scènes
## précédentes n'ont pas de modèle : elles ne prouvent que positions et phases.
func gestes() -> void:
    var loin := Vector3(8,0,-70)
    var moto = _flotte_habillee([6])[0]
    var vus := {}
    moto.position.z = -20.0
    await advance(120,loin,[],900)
    check(moto.speed>4.0 and _geste(moto)==&"Conduite_moto","moto en route, conducteur en selle")
    traffic.aleas.declarer_chute(moto)
    for _i in 600:
        await advance(1,loin,[],900)
        if not traffic.aleas.en_cours(moto):
            break
        vus[traffic.aleas.phase(moto)+" "+_geste(moto)] = true
    check(vus.has("tombe Chute_arriere") and vus.has("au_sol Chute_arriere") and vus.has("se_releve Se_relever"),"chute : le conducteur tombe, reste au sol puis se relève")
    check(not vus.keys().any(func(v): return v.ends_with("Arret_moto")),"chute : jamais en pose assise à côté de la moto")
    await advance(90,loin,[],900)
    check(_geste(moto)==&"Conduite_moto","le conducteur remonte et repart en pose de conduite")
    # Panne de la même moto.
    traffic.reglages.attente_secours = 4
    traffic.reglages.duree_reparation = 3
    vus.clear()
    var dehors_en_roulant := false
    traffic.aleas.declarer_panne(moto)
    for _i in 1500:
        await advance(1,loin,[],900)
        if not traffic.aleas.en_cours(moto):
            break
        vus[traffic.aleas.phase(moto)+" "+_geste(moto)] = true
        dehors_en_roulant = dehors_en_roulant or traffic.aleas.phase(moto)=="attente" and moto.speed>.05
    check(vus.has("attente Appel_telephone") and vus.has("reparation Reparer") and not vus.has("attente Arret_moto"),"panne : le conducteur de la moto téléphone puis répare")
    check(not dehors_en_roulant,"le conducteur ne descend qu'une fois la moto arrêtée")
    # Moteur détruit en roulant.
    var voiture = _flotte_habillee([0])[0]
    voiture.position.z = -20.0
    await advance(120,loin,[],900)
    voiture.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    voiture.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    var rapide: bool = voiture.speed>3.0
    var pousse := false
    var trop_tot := false
    for _i in 600:
        await advance(1,loin,[],900)
        if _geste(voiture)==&"Pousser":
            pousse = true
            trop_tot = trop_tot or voiture.speed>1.0
        if traffic.aleas.phase(voiture)=="attente":
            break
    check(rapide and pousse and not trop_tot,"moteur détruit : le conducteur pousse seulement une fois ralenti")

## Chaque modèle suit son caractère réglé dans F2.
func caracteres_modeles() -> void:
    var loin := Vector3(15,0,0)
    var Caracteres = preload("res://reglages/modeles_vehicules.gd")
    var Gabarits = preload("res://gabarits.gd")
    var connus: Array = traffic.caracteres.keys()
    check(Gabarits.TOUS.keys().all(func(g): return Gabarits.modele(g,false) in connus) and Gabarits.modele(Gabarits.DEFAUT,true) in connus,"chaque modèle a son caractère")
    var flotte: Dictionary = preload("res://reglages/vehicules.gd").defaults()
    flotte.flotte = flotte.flotte.slice(0,3)
    for i in 3:
        flotte.flotte[i].merge({"plaque":"VV 30%d" % i,"taxi":false,"sens":["nord","sud","sud"][i],"modele":["voiture","citadine","monospace"][i]},true)
    traffic.regler(flotte)
    var allures := func(minute: int) -> Array:
        for i in 3:
            traffic.vehicles[i].position.z = [-60.0,60.0,20.0][i]
            traffic.vehicles[i].speed = 0.0
        await advance(360,loin,[],minute)
        return traffic.vehicles.map(func(v): return v.speed)
    var saison = weather
    weather = Meteo.new()
    var sec: Array = await allures.call(720)
    check(sec[1]<sec[2]-.1 and sec[2]<sec[0]-.1,"vitesses différentes : petite voiture, monospace, berline")
    check(is_equal_approx(sec[0],30.6/3.6),"la berline garde sa vitesse d'origine")
    check(traffic.vehicles[1].solidite<1.0 and traffic.vehicles[2].solidite>1.0 and is_equal_approx(traffic.vehicles[0].solidite,1.0),"solidités différentes")
    var choix: Dictionary = Caracteres.defaults()
    for l in choix.modeles:
        l.merge({"vitesse":100,"tenue":50 if l.id=="citadine" else 200 if l.id=="monospace" else 100,"solidite":300},true)
    var place: Vector3 = traffic.vehicles[0].position
    traffic.regler_modeles(choix)
    check(is_equal_approx(traffic.vehicles[0].solidite,3.0) and traffic.vehicles[0].position==place,"solidité réglée sans replacer les véhicules")
    weather.facteur = .8
    var pluie: Array = await allures.call(720)
    weather = saison
    check(pluie[1]<pluie[0]-.1 and pluie[0]<pluie[2]-.1,"sous la pluie, un modèle stable ralentit moins")
    traffic.regler_modeles(Caracteres.defaults())

## Même temps partout, pour comparer les modèles.
class Meteo:
    var facteur := 1.0
    func sector(_ou: Vector3) -> String:
        return ""
    func conditions(_secteur: String, _minute: int) -> Dictionary:
        return {"weather_speed":facteur}

func _geste(car) -> StringName:
    return car.realiste.conducteur._demande

func _flotte_habillee(gardes: Array) -> Array:
    traffic.regler(preload("res://reglages/vehicules.gd").defaults())
    traffic.setup()
    traffic.configurer({"drivers":true,"vehicles":true,"glass_threshold":.55})
    for i in traffic.vehicles.size():
        traffic.vehicles[i].attendre(not i in gardes)
    return gardes.map(func(i): return traffic.vehicles[i])

## Aléas qui se combinent : la voie finit toujours par se libérer.
func pannes_combinees() -> void:
    var loin := Vector3(8,0,-70)
    traffic.regler(preload("res://reglages/vehicules.gd").defaults())
    traffic.setup()
    for i in traffic.vehicles.size():
        traffic.vehicles[i].attendre(not i in [0,7])
    var tire = traffic.vehicles[0]
    var tracteur = traffic.vehicles[7]
    traffic.reglages.attente_secours = 1
    traffic.reglages.duree_reparation = 3
    traffic.reglages.part_remorquage = 1.0
    tire.position.z = 0.0
    tracteur.position.z = -40.0
    traffic.aleas.declarer_panne(tire)
    for _i in 60:
        await advance(30,loin,[],900)
        if traffic.aleas.phase(tire)=="remorque" and tracteur.speed>2.0:
            break
    check(traffic.aleas.phase(tire)=="remorque","remorquage commencé")
    tracteur.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    tracteur.damage.apply_impact(Vector3(0,.6,2.1),1.0)
    await advance(2,loin,[],900)
    check(traffic.aleas.client(tracteur)==null and traffic.aleas.phase(tire)=="ranger" and traffic.aleas.en_cours(tracteur),"tracteur détruit : corde détachée, chacun se range")
    traffic.reglages.part_remorquage = 0.0
    await advance(2400,loin,[],900)
    check(not traffic.aleas.en_cours(tire) and not traffic.aleas.en_cours(tracteur),"tracteur détruit : la voie se libère")
    # Panne en plein contournement d'un véhicule déjà rangé.
    for pousse in [false,true]:
        traffic.setup()
        for i in traffic.vehicles.size():
            traffic.vehicles[i].attendre(not i in [0,1])
        var arretee = traffic.vehicles[0]
        var suivante = traffic.vehicles[1]
        traffic.reglages.attente_secours = 60
        arretee.position.z = -10.0
        suivante.position.z = -60.0
        traffic.aleas.declarer_panne(arretee)
        for _i in 1200:
            await advance(1,loin,[],900)
            if absf(suivante.position.x-suivante.lane)>.2 and absf(suivante.position.z-arretee.position.z)<1.0:
                break
        var devie: bool = absf(suivante.position.x-suivante.lane)>.2
        if pousse:
            for _k in 2:
                suivante.damage.apply_impact(Vector3(0,.6,2.1),1.0)
        else:
            traffic.aleas.declarer_panne(suivante)
        var limite := 0
        while limite<1500 and traffic.aleas.phase(suivante)!="attente":
            limite += 1
            await advance(1,loin,[],900)
        check(devie and absf(suivante.position.x-traffic.aleas.ligne_bord(suivante))<.05 and arretee.damage.level(&"left")+arretee.damage.level(&"right")==0.0,"panne en plein contournement : rangé au bord sans choc (%s, %.1f s)" % ["poussé" if pousse else "en roulant",limite/60.0])
