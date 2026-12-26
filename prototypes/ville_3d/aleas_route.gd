extends Node
## Aléas de la circulation : pannes, dépannage sur place, remorquage, chutes de
## deux-roues. traffic.gd garde les déplacements ; ce script décide seulement qui
## est immobilisé, à quelle vitesse limite et sur quelle ligne rouler.
## Aucune blessure : un conducteur tombé se relève et repart.
const Gabarits = preload("res://gabarits.gd")
const BORD := 4.40                 ## limite de chaussée utilisable, en mètres
const VUE := 26.0                  ## distance à laquelle un obstacle est contourné
const VITESSE_POUSSEE := .8
const VITESSE_REMORQUE := 3.4
const CORDE := 2.4
const MARGE_CHOC := .05
const DUREE_ACCROCHE := 6.0
const PATIENCE_REMORQUE := 120.0
const PATIENCE_RANGER := 25.0
const DUREE_CHUTE := .55
const DUREE_AU_SOL := 3.2
const DUREE_RELEVER := 3.0
const DUREE_REDRESSER := 1.4
const TRACTEURS := ["tout_terrain","camion"]
var circulation: Node3D
var hasard := RandomNumberGenerator.new()
## véhicule -> {genre, phase, temps, tracteur, ...}
var cas: Dictionary = {}
var _minute := -1

func _init() -> void:
    # Suite reproductible : les contrôles rejouent toujours la même rue.
    hasard.seed = 20251225

func vider() -> void:
    cas.clear()

func en_cours(car: Node3D) -> bool:
    return cas.has(car)

func phase(car: Node3D) -> String:
    return cas[car].phase if cas.has(car) else ""

## Le véhicule tire-t-il quelqu'un, ou s'apprête-t-il à le faire ?
func client(car: Node3D) -> Node3D:
    for autre: Node3D in cas:
        if cas[autre].get("tracteur")==car:
            return autre
    return null

func est_remorque(car: Node3D) -> bool:
    return phase(car)=="remorque"

## Ligne du bord où se range un véhicule en panne.
func ligne_bord(car: Node3D) -> float:
    return signf(car.lane)*maxf(absf(car.lane),BORD-car.demi_largeur)

func declarer_panne(car: Node3D, pousse: bool = false) -> bool:
    if cas.has(car) or client(car)!=null or car.genre=="velo" or car.en_attente:
        return false
    cas[car] = {"genre":"panne","phase":"ranger","temps":0.0,"pousse":pousse,"tracteur":null,"vu":0}
    return true

func declarer_chute(car: Node3D) -> bool:
    if cas.has(car) or not Gabarits.deux_roues(car.genre) or car.en_attente:
        return false
    cas[car] = {"genre":"chute","phase":"tombe","temps":0.0,"tracteur":null,"vu":0}
    car.speed = 0.0
    return true

## Tirages au sort, une fois par minute de jeu.
func tirer(minute: int, pluie_forte: Callable) -> void:
    if _minute<0 or minute<=_minute or minute-_minute>30:
        _minute = minute
        return
    var part := float(minute-_minute)/1440.0
    _minute = minute
    var r: Dictionary = circulation.reglages
    var en_panne := cas.values().filter(func(c): return c.genre=="panne").size()
    for car: Node3D in circulation.vehicles:
        if absf(car.position.z)>62.0:
            continue
        if Gabarits.deux_roues(car.genre) and car.speed>2.0 and pluie_forte.call(car) and hasard.randf()<float(r.chutes_pluie)*part:
            declarer_chute(car)
        elif en_panne<int(r.pannes_max) and hasard.randf()<float(r.pannes_jour)*part:
            if declarer_panne(car):
                en_panne += 1

func tick(delta: float, joueur: Vector3) -> void:
    for car: Node3D in cas.keys():
        if not is_instance_valid(car):
            cas.erase(car)
            continue
        var c: Dictionary = cas[car]
        c.temps += delta
        if c.genre=="chute":
            _suivre_chute(car,c)
        else:
            _suivre_panne(car,c,joueur)
        if cas.has(car):
            _mettre_en_scene(car,c)

func _passer(c: Dictionary, nom: String) -> void:
    c.phase = nom
    c.temps = 0.0
    c.vu = 0

func _suivre_chute(car: Node3D, c: Dictionary) -> void:
    match c.phase:
        "tombe":
            if car.realiste!=null:
                car.realiste.coucher(ease(c.temps/DUREE_CHUTE,2.0))
            if c.temps>=DUREE_CHUTE:
                _passer(c,"au_sol")
        "au_sol":
            if c.temps>=DUREE_AU_SOL:
                _passer(c,"se_releve")
        "se_releve":
            if c.temps>=DUREE_RELEVER:
                _passer(c,"redresse")
        "redresse":
            if car.realiste!=null:
                car.realiste.coucher(1.0-smoothstep(0.0,1.0,c.temps/DUREE_REDRESSER))
            if c.temps>=DUREE_REDRESSER:
                _terminer(car)

func _suivre_panne(car: Node3D, c: Dictionary, joueur: Vector3) -> void:
    var r: Dictionary = circulation.reglages
    match c.phase:
        "ranger":
            # Moteur coupé en roulant : le conducteur ne descend pousser qu'une
            # fois la voiture presque arrêtée.
            if c.pousse and not c.get("dehors",false) and car.speed<=VITESSE_POUSSEE+.05:
                c.dehors = true
                c.vu = 0
            if _range(car,c) and car.speed<.05:
                _passer(c,"attente")
        "attente":
            if c.temps>=float(r.attente_secours):
                var veut: bool = hasard.randf()<float(r.part_remorquage) and not Gabarits.deux_roues(car.genre) and car.genre!="camion"
                _passer(c,"attend_tracteur" if veut and _tracteur_possible(car) else "reparation")
        "attend_tracteur":
            if c.tracteur==null:
                c.tracteur = _choisir_tracteur(car)
            elif not _valide(c.tracteur):
                c.tracteur = null
            elif _arrive(car,c.tracteur):
                c.tracteur.speed = 0.0
                _passer(c,"accroche")
                return
            elif _devant(car,c.tracteur)>_ecart_remorque(car,c.tracteur)+1.0:
                c.tracteur = null
            if c.temps>PATIENCE_REMORQUE:
                c.tracteur = null
                _passer(c,"reparation")
        "accroche":
            if not _valide(c.tracteur):
                c.tracteur = null
                _passer(c,"reparation")
            elif c.temps>=DUREE_ACCROCHE:
                # La corde se noue à la distance réelle : rien n'est déplacé d'un coup.
                c.corde = _devant(car,c.tracteur)-car.demi_longueur-c.tracteur.demi_longueur
                _passer(c,"remorque")
        "remorque":
            if not _valide(c.tracteur):
                _detacher(car,c)
            elif c.tracteur.position.z*c.tracteur.direction>=circulation.EDGE-.6 and car.position.distance_to(joueur)>circulation.RECYCLE_DISTANCE:
                # Au garage : il reviendra réparé par l'entrée de la rue.
                _terminer(car)
                car.attendre(true)
        "reparation":
            if c.temps>=float(r.duree_reparation):
                _terminer(car)

## Au bord, ou coincé trop longtemps : on s'arrête là.
func _range(car: Node3D, c: Dictionary) -> bool:
    return absf(car.position.x-ligne_bord(car))<.03 or c.temps>PATIENCE_RANGER

## Le tracteur n'est plus utilisable en plein remorquage : le véhicule tiré est
## poussé au bord et attend un autre secours, pour que la voie se libère.
func _detacher(car: Node3D, c: Dictionary) -> void:
    c.tracteur = null
    c.erase("corde")
    c.erase("dehors")
    c.pousse = true
    if car.realiste!=null:
        car.realiste.tendre_corde(null)
    _passer(c,"ranger")

func _terminer(car: Node3D) -> void:
    if cas[car].genre=="panne":
        car.repair_damage()
    cas.erase(car)
    if car.realiste!=null:
        car.realiste.signaler_panne(false,false)
        car.realiste.coucher(0.0)
        car.realiste.tendre_corde(null)
        car.realiste.remonter()

func _valide(car: Variant) -> bool:
    return car!=null and is_instance_valid(car) and not car.en_attente and not cas.has(car) and car.damage.speed_factor()>0.0

func _tracteur_possible(car: Node3D) -> bool:
    return circulation.vehicles.any(func(v): return v!=car and v.genre in TRACTEURS and v.direction==car.direction and _valide(v))

## Avance d'un véhicule sur un autre, dans le sens de la marche.
func _devant(car: Node3D, autre: Node3D) -> float:
    return (autre.position.z-car.position.z)*car.direction

func _ecart_remorque(car: Node3D, tracteur: Node3D) -> float:
    return car.demi_longueur+tracteur.demi_longueur+(float(cas[car].get("corde",CORDE)) if cas.has(car) else CORDE)

func _choisir_tracteur(car: Node3D) -> Node3D:
    for v: Node3D in circulation.vehicles:
        if v!=car and v.genre in TRACTEURS and v.direction==car.direction and _valide(v) and client(v)==null:
            var avance := _devant(car,v)
            if avance<-4.0 and avance>-60.0 and v.damage.speed_factor()>.6:
                return v
    return null

func _arrive(car: Node3D, tracteur: Node3D) -> bool:
    return absf(_devant(car,tracteur)-_ecart_remorque(car,tracteur))<.35 and tracteur.speed<.6

## Vitesse que l'aléa impose au véhicule ; INF s'il roule librement.
func limite(car: Node3D) -> float:
    if cas.has(car):
        var c: Dictionary = cas[car]
        if c.genre=="panne" and c.phase=="ranger":
            return 0.0 if _range(car,c) else VITESSE_POUSSEE if c.pousse else 4.0
        return 0.0
    var tire := client(car)
    if tire==null:
        return INF
    match phase(tire):
        "accroche": return 0.0
        "remorque": return VITESSE_REMORQUE
        "attend_tracteur":
            var reste := _ecart_remorque(tire,car)-_devant(tire,car)
            return maxf(.5,sqrt(2.0*2.0*maxf(0.0,reste-.1))) if reste>.2 else 0.0
    return INF

## Ligne à suivre : bord en cas de panne, écart pour contourner, sinon la voie.
func ligne(car: Node3D) -> float:
    var se_range: bool = phase(car)=="ranger"
    if cas.has(car) and not se_range:
        return car.position.x
    var cote := signf(car.lane)
    var voulue := absf(ligne_bord(car) if se_range else car.lane)
    for obstacle: Node3D in cas:
        if obstacle==car or obstacle.direction!=car.direction or est_remorque(obstacle) or cas[obstacle].phase=="ranger" and not cas[obstacle].pousse:
            continue
        var avance := _devant(car,obstacle)
        # En panne à hauteur d'un autre véhicule arrêté : finir de le dépasser avant
        # de rejoindre le bord. S'il est encore devant, on se range derrière lui.
        var portee: float = car.demi_longueur+obstacle.demi_longueur+.3 if se_range else VUE
        if avance>portee or avance<-(car.demi_longueur+obstacle.demi_longueur+.8):
            continue
        var libre: float = absf(obstacle.position.x)-obstacle.demi_largeur-car.demi_largeur-.16
        # Jamais au-delà de l'axe : sans place, on attend derrière.
        if libre>=car.demi_largeur+.08:
            voulue = minf(voulue,libre)
    return cote*voulue

## Une personne entre le tracteur et le véhicule tiré, ou contre celui-ci.
## anticipe : compter aussi celles qui vont y entrer, pour freiner en douceur.
func passage_occupe(car: Node3D, personnes: Array, anticipe: bool = false) -> bool:
    var tire := client(car)
    if tire==null or phase(tire)!="remorque":
        return false
    for personne in personnes:
        if not is_instance_valid(personne):
            continue
        var place: Vector3 = personne.global_position
        if anticipe and personne is CharacterBody3D:
            place += personne.velocity*.65
        if absf(place.x-tire.position.x)<tire.demi_largeur+.5 and absf(place.y-tire.position.y)<1.8:
            var avance: float = (place.z-tire.position.z)*tire.direction
            if avance>-tire.demi_longueur-.3 and avance<_ecart_remorque(tire,car):
                return true
    return false

## Distance que l'attelage peut parcourir sans que le véhicule tiré touche quoi
## que ce soit. C'est une borne dure : elle ne dépend ni du freinage ni du pas.
func course_libre(tracteur: Node3D, personnes: Array, distance: float) -> float:
    var tire := client(tracteur)
    if tire==null or phase(tire)!="remorque" or distance<=0.0:
        return distance
    if passage_occupe(tracteur,personnes):
        return 0.0
    # Regarder un peu plus loin que le pas : un pas infime ne suffit pas à
    # déclencher la détection et ferait avancer l'attelage millimètre par millimètre.
    var choc: KinematicCollision3D = tire.move_and_collide(Vector3(0,0,(distance+MARGE_CHOC)*tire.direction),true)
    return distance if choc==null else clampf(choc.get_travel().z*tire.direction-MARGE_CHOC,0.0,distance)

## Le véhicule tiré suit son tracteur, à longueur de corde constante. L'avance a
## déjà été bornée par course_libre ; l'écart latéral s'arrête au premier contact.
func tirer_client(tracteur: Node3D, parcouru: float) -> void:
    var tire := client(tracteur)
    if tire==null or phase(tire)!="remorque":
        return
    tire.speed = tracteur.speed
    var avant: float = tire.position.x
    if parcouru>0.0:
        tire.position.z = tracteur.position.z-_ecart_remorque(tire,tracteur)*tracteur.direction
        var ecart := lerpf(avant,tracteur.position.x,1.0-exp(-parcouru*.35))-avant
        if absf(ecart)>.0001:
            tire.move_and_collide(Vector3(ecart,0,0))
    tire.orienter(tire.position.x-avant,parcouru)
    tire.animate(parcouru,parcouru<.0001)
    if tire.realiste!=null and tire.realiste.visible:
        tire.realiste.tendre_corde(tracteur.to_global(Vector3(0,.45,-tracteur.demi_longueur+.05)))

## Ce que l'on voit. Rejoué si le modèle détaillé vient d'être recréé.
func _mettre_en_scene(car: Node3D, c: Dictionary) -> void:
    var modele: Node3D = car.realiste
    if modele==null or c.vu==modele.get_instance_id():
        return
    c.vu = modele.get_instance_id()
    var cote_trottoir := Vector3(-(car.demi_largeur+.75),.10,.35)
    if c.genre=="chute":
        # La moto se couche vers le trottoir, le conducteur tombe à côté.
        var place := Vector3(-.55,0,-.45)
        match c.phase:
            "tombe":
                modele.descendre(place,PI,&"Chute_arriere")
                modele.ecarter_passager(place+Vector3(-.15,0,-1.0),PI,&"Chute_arriere")
            "se_releve":
                modele.descendre(place,PI,&"Se_relever")
                modele.ecarter_passager(place+Vector3(-.15,0,-1.0),PI,&"Se_relever")
        if c.phase in ["au_sol","se_releve"]:
            modele.coucher(1.0)
        return
    var avant := Vector3(0,0,car.demi_longueur+.48)
    if Gabarits.deux_roues(car.genre):
        avant = Vector3(-.62,0,.05)
    var moteur_a_nu: bool = car.damage.level(&"front")>.4 or c.get("fume",false)
    if c.phase in ["attente","reparation"]:
        modele.ecarter_passager(cote_trottoir+Vector3(0,0,-1.1),-PI*.5,&"Repos")
    match c.phase:
        "ranger":
            modele.signaler_panne(true,true)
            modele.ouvrir("capot",0.0)
            if c.get("dehors",false):
                modele.descendre(Vector3(0,0,-car.demi_longueur-.62),PI,&"Pousser")
        "attente","attend_tracteur":
            modele.signaler_panne(true,moteur_a_nu or c.phase=="attente")
            modele.descendre(cote_trottoir,-PI*.5,&"Appel_telephone" if c.phase=="attente" else &"Repos",c.phase=="attente")
        "accroche":
            modele.signaler_panne(true,false)
            modele.ouvrir("capot",0.0)
            modele.descendre(avant,0.0,&"Reparer")
        "remorque":
            modele.signaler_panne(true,false)
            modele.ouvrir("capot",0.0)
            modele._triangle.visible = false
            modele.remonter()
        "reparation":
            modele.signaler_panne(true,false)
            modele.descendre(avant,-PI*.5 if Gabarits.deux_roues(car.genre) else 0.0,&"Reparer")
