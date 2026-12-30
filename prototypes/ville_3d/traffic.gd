extends Node3D
## Circulation autonome à deux sens pour l'axe expérimental, pas un simulateur
## de conduite. Recyclage des véhicules uniquement à distance du joueur.
const Vehicle = preload("res://traffic_vehicle.gd")
const EDGE := 82.0
const MIN_GAP := 2.0
const RECYCLE_DISTANCE := 48.0
const MAX_SPEED := 8.5
const RAYON_PIETON := .35
const Reglages = preload("res://reglages/vehicules.gd")
var reglages: Dictionary = Reglages.defaults()
var vehicles: Array[CharacterBody3D] = []
var _nuit := false
var _freinage: Dictionary = {}
## Un conducteur différent par véhicule, dans l'ordre des identifiants.
const CONDUCTEURS := ["barthelemy_taximan","tchoumi_affaires","passante_sandrine","passant_armand","barthelemy_taximan","passant_joel"]

func setup() -> void:
    for vehicle in vehicles:
        vehicle.queue_free()
        remove_child(vehicle)
    vehicles.clear()
    _freinage.clear()
    var rang := {"nord":0,"sud":0}
    var par_sens := {"nord":0,"sud":0}
    for v in reglages.flotte:
        par_sens[v.sens] += 1
    for v in reglages.flotte:
        var direction := 1.0 if v.sens=="nord" else -1.0
        var body := Vehicle.new()
        body.configure(v.plaque,Color(v.couleur),v.taxi,-direction*2.15,direction)
        body.solidite = v.solidite/100.0
        add_child(body)
        # Jusqu'à trois véhicules par sens : positions d'origine. Au-delà, on resserre.
        var ecart := 49.0*3.0/maxf(3.0,par_sens[v.sens])
        body.position = Vector3(body.lane,.035,(-61.0+ecart*rang[v.sens])*direction)
        rang[v.sens] += 1
        vehicles.append(body)

## À la création de la flotte, avant la recherche de place. Réserver le même
## volume aux deux distances, même si le véhicule attend hors de la rue.
func monter_minibus(i: int, visuels: Dictionary) -> bool:
    if i < 0 or i >= vehicles.size() or not visuels.vehicles:
        return false
    var corps := vehicles[i]
    if corps.realiste != null or not corps.aspect.is_empty():
        return false
    var boite: CollisionShape3D
    for enfant in corps.get_children():
        if enfant is CollisionShape3D and enfant.shape is BoxShape3D:
            boite = enfant
            break
    if boite == null:
        return false
    var fiche: Dictionary = reglages.flotte[i]
    var pilote: String = CONDUCTEURS[i % CONDUCTEURS.size()] if visuels.drivers else ""
    var bus := preload("res://vehicules_loin/minibus.gd").new()
    corps.add_child(bus)
    if not bus.installer(Color(fiche.couleur), fiche.plaque, pilote):
        bus.free()
        return false
    # Un aspect non vide force aussi habiller() à démonter le bus en mode simple.
    corps.aspect = {"modele":"car", "boite":boite, "taille":boite.shape.size, "centre":boite.position}
    boite.shape.size = bus.GABARIT.size
    boite.position = bus.GABARIT.get_center()
    corps.realiste = bus
    corps.is_taxi = false
    corps._montrer_simple(false)
    bus.seuil_vitre = visuels.glass_threshold
    corps.refresh_damage()
    bus.regler_nuit(_nuit)
    bus.freiner(_freinage.get(corps, false))
    return true

## Revenir au modèle de la fiche sans attendre la recréation de la flotte.
func demonter_minibus(i: int) -> void:
    var corps := vehicles[i]
    var aspect: Dictionary = corps.aspect
    if not aspect.has("boite"):
        return
    var boite: CollisionShape3D = aspect.boite
    boite.shape.size = aspect.taille
    boite.position = aspect.centre
    corps.realiste.hide()
    var fiche: Dictionary = reglages.flotte[i]
    corps.habiller("taxi" if fiche.taxi else "berline", Color(fiche.couleur), fiche.plaque, "", false)

## Modèles détaillés. Plaque, peinture et genre viennent de la flotte réglée.
func configurer(visuels: Dictionary) -> void:
    for i in vehicles.size():
        var fiche: Dictionary = reglages.flotte[i]
        var pilote: String = CONDUCTEURS[i % CONDUCTEURS.size()] if visuels.drivers else ""
        if vehicles[i].aspect.has("boite"):
            if not visuels.vehicles:
                demonter_minibus(i)
                continue
            var bus: Node3D = vehicles[i].realiste
            for vue in [bus.proche, bus.loin]:
                vue.regler_identite(Color(fiche.couleur), fiche.plaque)
            if not bus.regler_conducteur(pilote):
                push_warning("Conducteur indisponible pour le minibus " + fiche.plaque)
        else:
            vehicles[i].habiller("taxi" if fiche.taxi else "berline",Color(fiche.couleur),fiche.plaque,
                pilote,visuels.vehicles)
        if vehicles[i].realiste!=null:
            vehicles[i].realiste.seuil_vitre = visuels.glass_threshold
            vehicles[i].refresh_damage()
            vehicles[i].realiste.regler_nuit(_nuit)
            vehicles[i].realiste.freiner(_freinage.get(vehicles[i], false))

func regler_nuit(nuit: bool) -> void:
    _nuit = nuit
    for car in vehicles:
        if car.realiste!=null:
            car.realiste.regler_nuit(nuit)

## Réglages F2. La flotte n'est refaite que si sa composition change ; sinon les
## véhicules gardent leur position et leurs dégâts.
func regler(donnees: Dictionary, personnes: Array = []) -> void:
    var nature := func(l): return [l.plaque,l.couleur,l.taxi,l.sens]
    var refaire: bool = reglages.flotte.map(nature)!=donnees.flotte.map(nature)
    reglages = donnees.duplicate(true)
    if not refaire:
        for i in vehicles.size():
            vehicles[i].solidite = reglages.flotte[i].solidite/100.0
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

## Boîte centrée sur la voie, avant local +Z, même lorsque le corps attend.
func _demi_gabarit(car: CharacterBody3D) -> Vector3:
    # La boîte est généralement le premier enfant. Éviter de copier la liste
    # des pièces de carrosserie à chaque comparaison entre véhicules.
    for i in car.get_child_count():
        var enfant := car.get_child(i)
        if enfant is CollisionShape3D and enfant.shape is BoxShape3D:
            return enfant.shape.size * .5
    return Vector3(Vehicle.HALF_WIDTH, .71, Vehicle.HALF_LENGTH)

## Déduire la marge des obstacles avant de comparer avec le bout de rue.
## Sans marge, renvoyer la distance physique libre.
func gap_ahead(car: CharacterBody3D, people: Array, marge: float = 0.0) -> float:
    var demi := _demi_gabarit(car)
    var gap: float = EDGE-car.position.z*car.direction
    for other in vehicles:
        if other==car or other.en_attente or other.direction!=car.direction:
            continue
        var ahead: float = (other.position.z-car.position.z)*car.direction
        if ahead>0:
            gap = minf(gap,ahead-demi.z-_demi_gabarit(other).z-marge)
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
            if absf(point.x-car.global_position.x)>demi.x+.54 or absf(point.y-car.global_position.y)>maxf(1.8,demi.y*2):
                continue
            var ahead: float = (point.z-car.global_position.z)*car.direction
            if ahead>=-demi.z:
                gap = minf(gap,ahead-demi.z-RAYON_PIETON-marge)
    return maxf(0.0,gap)

## Le corps conserve sa commande même quand seul le modèle simple roule.
func _animer(car: CharacterBody3D, distance: float, freinage: bool) -> void:
    _freinage[car] = freinage
    car.animate(distance, freinage)

func tick(delta: float, player: Vector3, people: Array, conditions, minute: int) -> void:
    # Les distances sont déterminées avant les déplacements, même si les
    # voitures sont ensuite déplacées successivement par le moteur physique.
    var gaps: Array[float] = []
    for car in vehicles:
        gaps.append(gap_ahead(car,people,reglages.distance_securite))
    for i in vehicles.size():
        var car := vehicles[i]
        var at_end: bool = car.position.z*car.direction >= EDGE-.12
        if car.en_attente:
            var place := Vector3(car.lane,.035,-EDGE*car.direction)
            if place.distance_to(player)>RECYCLE_DISTANCE and entry_clear(place,car,people):
                car.position = place
                car.attendre(false)
            continue
        if car.damage.speed_factor()==0.0:
            car.speed = 0.0
            _animer(car, 0, true)
            continue
        if at_end:
            car.speed = 0.0
            var entry := Vector3(car.lane,.035,-EDGE*car.direction)
            if car.position.distance_to(player)>RECYCLE_DISTANCE and entry.distance_to(player)>RECYCLE_DISTANCE and entry_clear(entry,car,people):
                car.position = entry
            _animer(car, 0, true)
            continue
        var local: Dictionary = conditions.conditions(conditions.sector(car.position),minute)
        var fiche: Dictionary = reglages.flotte[i]
        var limit: float = (fiche.vitesse/3.6)*(reglages.facteur_pointe if local.get("rush",false) else 1.0)*car.damage.speed_factor()*float(local.get("weather_speed",1.0))
        if local.get("road_event",false):
            limit *= reglages.facteur_travaux
        # Freinage progressif puis immobilisation ; la distance restante est
        # une borne dure même pour un grand delta ou un obstacle soudain.
        var allowed := gaps[i]
        var desired := minf(limit,sqrt(2.0*.7*float(fiche.freinage)*allowed))
        var before: float = car.speed
        car.speed = move_toward(car.speed,desired,delta*(float(fiche.reprise) if desired>car.speed else float(fiche.freinage)))
        var distance := minf(car.speed*delta,allowed)
        var prior: Vector3 = car.position
        var collision := car.move_and_collide(Vector3(0,0,distance*car.direction))
        var travelled := absf(car.position.z-prior.z)
        if collision!=null and distance>0.0:
            # Impulsion normalisée pour le jeu, pas un modèle de sécurité routière.
            var other := collision.get_collider()
            var relative: Vector3 = Vector3(0,0,car.direction*car.speed) - collision.get_collider_velocity()
            if other is Vehicle:
                relative = Vector3(0,0,car.direction*car.speed-other.direction*other.speed)
            var intensity := clampf(-relative.dot(collision.get_normal())/MAX_SPEED,0.0,1.0)
            if car.register_contact(car.to_local(collision.get_position()),intensity):
                if other is Vehicle:
                    other.register_contact(other.to_local(collision.get_position()),intensity)
                elif is_instance_valid(other) and other.has_method("apply_incident") and intensity>.26:
                    # Evenement abstrait, uniquement sur les adultes du prototype.
                    other.apply_incident(1 if intensity<.55 else 2 if intensity<.85 else 3)
        elif travelled>.04:
            car.contact_latched = false
        if collision!=null or distance<car.speed*delta-.001:
            car.speed = 0.0
        _animer(car, travelled, car.speed<before-.01 or car.speed<.05)

func entry_clear(entry: Vector3, car: CharacterBody3D, people: Array) -> bool:
    var demi := _demi_gabarit(car)
    var marge := float(reglages.distance_securite)
    # Conserver les marges historiques de la voiture (1,90 m entre axes,
    # rectangle de demi-côtés 1,60 et 5 m autour du centre pour un piéton).
    for other in vehicles:
        if other==car or other.en_attente:
            continue
        var ensemble := demi + _demi_gabarit(other)
        if absf(other.position.x-entry.x)<ensemble.x+.06 and absf(other.position.z-entry.z)<ensemble.z+marge:
            return false
    # Devant, ne pas entrer dans la distance de freinage déjà réservée au piéton.
    var avant := demi.z + maxf(2.82, marge + RAYON_PIETON)
    for person in people:
        if not is_instance_valid(person) or absf(person.global_position.x-entry.x)>=demi.x+.68:
            continue
        var longitudinal: float = (person.global_position.z-entry.z)*car.direction
        if longitudinal > -demi.z-2.82 and longitudinal < avant:
            return false
    return true
