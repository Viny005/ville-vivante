extends Node3D
## Circulation autonome à deux sens pour l'axe expérimental, pas un simulateur
## de conduite. Recyclage des véhicules uniquement à distance du joueur.
const Vehicle = preload("res://traffic_vehicle.gd")
const Gabarits = preload("res://gabarits.gd")
const Aleas = preload("res://aleas_route.gd")
var aleas := Aleas.new()
const EDGE := 82.0
const MIN_GAP := 2.0
const RECYCLE_DISTANCE := 48.0
const MAX_SPEED := 8.5
const Reglages = preload("res://reglages/vehicules.gd")
var reglages: Dictionary = Reglages.defaults()
const Caracteres = preload("res://reglages/modeles_vehicules.gd")
var caracteres: Dictionary = Caracteres.facteurs(Caracteres.defaults())
var motos_particulieres: float = Caracteres.defaults().motos_particulieres/100.0
var _visuels := {}   ## derniers réglages d'affichage, pour changer de moto en route
var vehicles: Array[CharacterBody3D] = []
## Un conducteur différent par véhicule, dans l'ordre des identifiants.
const CONDUCTEURS := ["barthelemy_taximan","tchoumi_affaires","passante_sandrine","passant_armand","barthelemy_taximan","passant_joel"]
## Les autres genres ont leurs conducteurs propres.
const CONDUCTEURS_PAR_GENRE := {"moto_taxi":["rodrigue_bendskineur","passant_joel"],"velo":["passant_joel","passante_estelle"],
    "camion":["passant_armand"],"tout_terrain":["tchoumi_affaires","passante_sandrine"]}

func _init() -> void:
    aleas.circulation = self
    add_child(aleas)

func setup() -> void:
    aleas.vider()
    for vehicle in vehicles:
        vehicle.queue_free()
        remove_child(vehicle)
    vehicles.clear()
    var rang := {"nord":0,"sud":0}
    var par_sens := {"nord":0,"sud":0}
    for v in reglages.flotte:
        par_sens[v.sens] += 1
    for v in reglages.flotte:
        var direction := 1.0 if v.sens=="nord" else -1.0
        var body := Vehicle.new()
        var genre: String = v.get("modele",Gabarits.DEFAUT)
        body.configure(v.plaque,Color(v.couleur),v.taxi,-direction*(2.15+float(Gabarits.de(genre).bord)),direction,genre)
        body.solidite = _solidite(vehicles.size())
        add_child(body)
        # Jusqu'à trois véhicules par sens : positions d'origine. Au-delà, on resserre.
        var ecart := 49.0*3.0/maxf(3.0,par_sens[v.sens])
        body.position = Vector3(body.lane,.035,(-61.0+ecart*rang[v.sens])*direction)
        rang[v.sens] += 1
        vehicles.append(body)

## Modèles détaillés. Plaque, peinture et genre viennent de la flotte réglée.
func configurer(visuels: Dictionary) -> void:
    _visuels = visuels
    for i in vehicles.size():
        var fiche: Dictionary = reglages.flotte[i]
        # Un deux-roues sans personne dessus tomberait : il garde toujours son conducteur.
        var genre: String = vehicles[i].genre
        var conducteur := _conducteur(i,genre) if visuels.drivers or Gabarits.deux_roues(genre) else ""
        vehicles[i].passagers = visuels.drivers
        vehicles[i].habiller(modele(i),Color(fiche.couleur),fiche.plaque,conducteur,visuels.vehicles)
        if vehicles[i].realiste!=null:
            vehicles[i].realiste.seuil_vitre = visuels.glass_threshold
            vehicles[i].refresh_damage()

## Modèle affiché pour ce rang de la flotte. Les motos se partagent entre motos-taxis et particulières.
func modele(rang: int) -> String:
    var fiche: Dictionary = reglages.flotte[rang]
    var genre: String = fiche.get("modele",Gabarits.DEFAUT)
    if genre!="moto_taxi":
        return Gabarits.modele(genre,fiche.taxi)
    var avant: int = reglages.flotte.slice(0,rang).filter(func(f): return f.get("modele",Gabarits.DEFAUT)==genre).size()
    return Gabarits.modele_moto(avant,motos_particulieres)

## Caractère du modèle affiché : facteurs de vitesse, reprise, freinage, tenue et solidité.
func caractere(rang: int) -> Dictionary:
    return caracteres[modele(rang)]

func _solidite(rang: int) -> float:
    return reglages.flotte[rang].solidite/100.0*caractere(rang).solidite

## Réglages F2 des modèles. Les véhicules gardent leur position et leurs dégâts.
func regler_modeles(donnees: Dictionary) -> void:
    caracteres = Caracteres.facteurs(donnees)
    var part: float = donnees.motos_particulieres/100.0
    if part!=motos_particulieres:
        motos_particulieres = part
        if not _visuels.is_empty():
            configurer(_visuels)
    for i in vehicles.size():
        vehicles[i].solidite = _solidite(i)

func _conducteur(rang: int, genre: String) -> String:
    if not CONDUCTEURS_PAR_GENRE.has(genre):
        return CONDUCTEURS[rang%CONDUCTEURS.size()]
    var avant := 0
    for i in rang:
        if vehicles[i].genre==genre:
            avant += 1
    var choix: Array = CONDUCTEURS_PAR_GENRE[genre]
    return choix[avant%choix.size()]

func regler_nuit(nuit: bool) -> void:
    for car in vehicles:
        if car.realiste!=null:
            car.realiste.regler_feux(false,nuit)

## Réglages F2. La flotte n'est refaite que si sa composition change ; sinon les
## véhicules gardent leur position et leurs dégâts.
func regler(donnees: Dictionary, personnes: Array = []) -> void:
    var nature := func(l): return [l.plaque,l.couleur,l.taxi,l.sens,l.get("modele",Gabarits.DEFAUT)]
    var refaire: bool = reglages.flotte.map(nature)!=donnees.flotte.map(nature)
    reglages = donnees.duplicate(true)
    if not refaire:
        for i in vehicles.size():
            vehicles[i].solidite = _solidite(i)
        return
    setup()
    for car in vehicles:
        # Jamais de véhicule qui apparaît sur quelqu'un : on cherche une place libre.
        # Rue pleine : le véhicule attend et entre au bout de la rue dès que possible.
        car.attendre(not _trouver_place(car,personnes))

func _trouver_place(car: CharacterBody3D, personnes: Array) -> bool:
    for essai in 33:   # 33 pas de 5 m couvrent toute la rue
        if entry_clear(car.position,car,personnes):
            return true
        car.position.z = wrapf(car.position.z+5.0*car.direction,-EDGE+1.0,EDGE-1.0)
    return false

func gap_ahead(car: CharacterBody3D, people: Array) -> float:
    var gap: float = EDGE-car.position.z*car.direction
    for other in vehicles:
        if other==car or other.en_attente or other.direction!=car.direction or not _meme_file(other,car,car.position.x):
            continue
        var ahead: float = (other.position.z-car.position.z)*car.direction
        if ahead>0:
            gap = minf(gap,ahead-other.demi_longueur-car.demi_longueur)
    # Passants et protagonistes : anticipation dans un corridor élargi,
    # indépendamment des layers physiques propres à leur simulation sociale.
    for person in people:
        if not is_instance_valid(person):
            continue
        var pos: Vector3 = person.global_position
        var predicted := pos
        if person is CharacterBody3D:
            predicted += person.velocity*.65
        for point in [pos,predicted]:
            if absf(point.x-car.global_position.x)>car.demi_largeur+.54 or absf(point.y-car.global_position.y)>1.8:
                continue
            var ahead: float = (point.z-car.global_position.z)*car.direction
            if ahead>=-car.demi_longueur:
                gap = minf(gap,ahead-car.demi_longueur-.35)
    return maxf(0.0,gap)

## Deux véhicules se gênent si leurs largeurs se recouvrent, marge comprise. Un
## vélo au bord de la chaussée peut donc être doublé.
func _meme_file(a: CharacterBody3D, b: CharacterBody3D, x: float) -> bool:
    return absf(a.position.x-x)<a.demi_largeur+b.demi_largeur+.10

func tick(delta: float, player: Vector3, people: Array, conditions, minute: int) -> void:
    # Les distances sont déterminées avant les déplacements, même si les
    # voitures sont ensuite déplacées successivement par le moteur physique.
    aleas.tirer(minute,func(car): return float(conditions.conditions(conditions.sector(car.position),minute).get("weather_speed",1.0))<.86)
    aleas.tick(delta,player)
    var gaps: Array[float] = []
    for car in vehicles:
        gaps.append(gap_ahead(car,people))
    for i in vehicles.size():
        var car := vehicles[i]
        var at_end: bool = car.position.z*car.direction >= EDGE-.12
        if car.en_attente:
            var place := Vector3(car.lane,.035,-EDGE*car.direction)
            if place.distance_to(player)>RECYCLE_DISTANCE and entry_clear(place,car,people):
                car.position = place
                car.attendre(false)
            continue
        if aleas.est_remorque(car):
            continue
        # Moteur détruit : on pousse la voiture au bord pour libérer la voie.
        if car.damage.speed_factor()==0.0 and not aleas.en_cours(car) and (not reglages.depannage or not aleas.declarer_panne(car,true)):
            car.speed = 0.0
            car.animate(0,true)
            continue
        if at_end and aleas.client(car)!=null and aleas.phase(aleas.client(car))=="remorque":
            car.speed = 0.0
            car.animate(0,true)
            aleas.tirer_client(car,0.0)
            continue
        if at_end:
            car.speed = 0.0
            var entry := Vector3(car.lane,.035,-EDGE*car.direction)
            if car.position.distance_to(player)>RECYCLE_DISTANCE and entry.distance_to(player)>RECYCLE_DISTANCE and entry_clear(entry,car,people):
                car.position = entry
            car.animate(0,true)
            continue
        var local: Dictionary = conditions.conditions(conditions.sector(car.position),minute)
        var fiche: Dictionary = reglages.flotte[i]
        var propre := caractere(i)
        var freinage: float = fiche.freinage*propre.freinage
        # Un modèle peu stable perd plus de vitesse sur chaussée mouillée.
        var meteo := clampf(1.0-(1.0-float(local.get("weather_speed",1.0)))/float(propre.tenue),.2,1.0)
        var limit: float = (fiche.vitesse/3.6)*propre.vitesse*(reglages.facteur_pointe if local.get("rush",false) else 1.0)*car.damage.speed_factor()*meteo
        if local.get("road_event",false):
            limit *= reglages.facteur_travaux
        var imposee: float = aleas.limite(car)
        limit = minf(limit,imposee) if car.damage.speed_factor()>0.0 else imposee
        if aleas.passage_occupe(car,people,true):
            limit = 0.0
        var gap := gaps[i]
        # Freinage progressif puis immobilisation ; la distance restante est
        # une borne dure même pour un grand delta ou un obstacle soudain.
        var stop_gap := 0.0 if gap >= EDGE-car.position.z*car.direction-.001 else float(reglages.distance_securite)
        var allowed := maxf(0.0,gap-stop_gap)
        var desired := minf(limit,sqrt(2.0*.7*freinage*allowed))
        var before: float = car.speed
        car.speed = move_toward(car.speed,desired,delta*(float(fiche.reprise)*propre.reprise if desired>car.speed else freinage))
        var distance := minf(car.speed*delta,allowed)
        var libre: float = aleas.course_libre(car,people,distance)
        var retenu := libre<distance-.0001
        distance = libre
        var prior: Vector3 = car.position
        # Changement de ligne progressif ; très lent, à l'arrêt derrière un obstacle.
        var ecart: float = aleas.ligne(car)-car.position.x
        var lateral := 0.0
        if absf(ecart)>.001 and imposee>0.0 and not retenu:
            lateral = clampf(ecart,-1.0,1.0)*minf(1.0,delta*maxf(.32*car.speed*propre.tenue,.45 if gap<5.0 or aleas.en_cours(car) else 0.0)/absf(clampf(ecart,-1.0,1.0)))
        var collision := car.move_and_collide(Vector3(lateral,0,distance*car.direction))
        var travelled := absf(car.position.z-prior.z)
        car.orienter(car.position.x-prior.x,travelled)
        aleas.tirer_client(car,travelled)
        if collision!=null and distance>0.0:
            # Impulsion normalisée pour le jeu, pas un modèle de sécurité routière.
            var other := collision.get_collider()
            var relative: Vector3 = Vector3(0,0,car.direction*car.speed) - collision.get_collider_velocity()
            if other is Vehicle:
                relative = Vector3(0,0,car.direction*car.speed-other.direction*other.speed)
            var intensity := clampf(-relative.dot(collision.get_normal())/MAX_SPEED,0.0,1.0)
            if car.register_contact(car.to_local(collision.get_position()),intensity):
                for touche in [car,other]:
                    if touche is Vehicle and intensity>float(reglages.seuil_chute):
                        aleas.declarer_chute(touche)
                if other is Vehicle:
                    other.register_contact(other.to_local(collision.get_position()),intensity)
                elif is_instance_valid(other) and other.has_method("apply_incident") and intensity>.26:
                    # Evenement abstrait, uniquement sur les adultes du prototype.
                    other.apply_incident(1 if intensity<.55 else 2 if intensity<.85 else 3)
        elif travelled>.04:
            car.contact_latched = false
        if collision!=null or distance<car.speed*delta-.001:
            car.speed = 0.0
        car.animate(travelled,car.speed<before-.01 or car.speed<.05)

func entry_clear(entry: Vector3, car: CharacterBody3D, people: Array) -> bool:
    for other in vehicles:
        if other!=car and not other.en_attente and _meme_file(other,car,entry.x) and absf(other.position.z-entry.z)<other.demi_longueur+car.demi_longueur+MIN_GAP:
            return false
    for person in people:
        if is_instance_valid(person) and absf(person.global_position.x-entry.x)<1.6 and absf(person.global_position.z-entry.z)<car.demi_longueur+2.82:
            return false
    return true
