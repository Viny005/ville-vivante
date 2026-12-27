extends Node3D
## Vie des animaux de la rue : où ils vont, quand ils dorment, qui ils évitent.
## Le monde appelle tick() une fois par frame physique, après les passants et la
## circulation. Les animaux restent sur les trottoirs, n'ont aucune collision (ils
## ne peuvent ni bloquer ni faire tomber quelqu'un) et ne sont jamais blessés.
const Reglages = preload("res://animaux/reglages_animaux.gd")
const Animal = preload("res://animaux/animal.gd")
## Trottoirs de la rue d'essai, sans la bordure : x, z, largeur, longueur.
const TROTTOIRS: Array[Rect2] = [Rect2(4.85,-80,4.2,160),Rect2(-9.05,-80,4.2,160)]
const SOL := .053
const CASE := .25
const PERSONNE := .28       ## demi-encombrement d'une personne
const PRESSE := .4          ## marge (m) sous laquelle il trotte devant quelqu'un qui vient
const ESQUIVE := .10        ## marge (m) sous laquelle il fait un pas de côté sans attendre
const REFLEXION := .12      ## secondes entre deux choix de direction
const ANTICIPATION := 1.3   ## secondes d'avance prises sur un véhicule
const COMPLETS := 3         ## animaux affichés avec tous leurs poils à la fois
const CHALEUR := [660,930]  ## de 11 h à 15 h 30, les chiens cherchent le repos
const ENVIES := {
    "chien":{"jour":{"marche":3.0,"renifle":3.0,"arret":2.0,"couche":2.5,"dort":.8},
        "chaleur":{"marche":1.0,"renifle":1.0,"arret":1.0,"couche":4.0,"dort":4.0},
        "nuit":{"marche":5.0,"renifle":4.0,"arret":2.0,"trot":1.5,"couche":.5}},
    "chevre":{"jour":{"broute":5.0,"marche":3.0,"arret":2.0,"couche":1.0}},
    "poule":{"jour":{"picore":6.0,"marche":4.0,"arret":1.5}}}
const DUREES := {"renifle":[2.5,6.0],"arret":[2.0,6.0],"couche":[18.0,45.0],"dort":[30.0,80.0],"broute":[5.0,14.0],"picore":[2.0,7.0]}
const GROUPE := {"chien":26.0,"chevre":6.0,"poule":3.2}   ## éloignement permis du lieu habituel

var reglages: Dictionary = Reglages.defaults()
var zones: Array[Rect2] = TROTTOIRS
var betes: Array[Dictionary] = []
var milans: Array[Dictionary] = []
var pluie := 0.0
var _hasard := RandomNumberGenerator.new()
var _cases: Dictionary = {}
var _gens: Dictionary = {}       ## identifiant -> {ou, elan}
var _voitures: Array[Dictionary] = []
var _horloge := 0.0
var _forme := BoxShape3D.new()
var _pas := 0

func setup() -> void:
    for b in betes+milans:
        b.corps.queue_free()
        remove_child(b.corps)
    betes.clear()
    milans.clear()
    _hasard.seed = 40612
    for espece: String in ["chien","chevre","poule"]:
        var nombre := int(reglages[{"chien":"chiens","chevre":"chevres","poule":"poules"}[espece]])
        var ancre := Vector3.ZERO
        for i in nombre:
            # Chiens chacun de leur côté ; chèvres par trois et poules par cinq.
            if i % int({"chien":1,"chevre":3,"poule":5}[espece])==0:
                ancre = _place(Animal.CORPS[espece].rayon,Vector3.ZERO,0.0)
            _naitre(espece,i,ancre)
    for i in int(reglages.milans):
        var corps := _corps("milan",i)
        milans.append({"corps":corps,"centre":Vector3(_hasard.randf_range(-12,12),0,_hasard.randf_range(-45,45)),
            "rayon":_hasard.randf_range(15,27),"haut":_hasard.randf_range(38,56),"angle":_hasard.randf()*TAU,
            "sens":1.0 if i%2==0 else -1.0,"loin":0.0,"bat":_hasard.randf_range(4,14)})

func regler(donnees: Dictionary) -> void:
    var nombres := ["chiens","chevres","poules","milans"]
    var refaire: bool = betes.is_empty() and milans.is_empty() or nombres.any(func(n): return donnees[n]!=reglages[n])
    reglages = donnees.duplicate(true)
    if refaire:
        setup()
    for b in betes+milans:
        b.corps.vetir(_robe(b.corps.espece,b.corps.get_meta("rang")))

func _robe(espece: String, rang: int) -> Dictionary:
    var liste: Array = reglages.robes.filter(func(r): return r.espece==espece)
    if liste.is_empty():
        liste = Reglages.defaults().robes.filter(func(r): return r.espece==espece)
    return liste[rang%liste.size()]

func _corps(espece: String, rang: int) -> Node3D:
    var corps := Animal.new()
    corps.set_meta("rang",rang)
    add_child(corps)
    corps.naitre(espece,_robe(espece,rang),rang+Animal.ORDRE.find(espece)*10)
    return corps

func _naitre(espece: String, rang: int, ancre: Vector3) -> void:
    var corps := _corps(espece,rang)
    corps.position = _place(corps.rayon,ancre,GROUPE[espece]*.6)
    corps.rotation.y = _hasard.randf()*TAU
    corps.jouer("arret")
    betes.append({"corps":corps,"ancre":ancre,"gite":_gite(corps.rayon,ancre),"etat":"arret","reste":_hasard.randf_range(.5,3.0),
        "but":corps.position,"pense":_hasard.randf()*REFLEXION,"cap":corps.rotation.y,"voulue":0.0,"bloque":0.0,
        "peur":0.0,"horaire":_hasard.randi_range(-20,20),"rang":rang})

# --- Lieux -----------------------------------------------------------------

## Aucun mur, arbre, banc ou lampadaire ici. Chaque case n'est mesurée qu'une fois.
func praticable(ou: Vector3, rayon: float) -> bool:
    var dedans := false
    for z in zones:
        if z.grow(-rayon*.5).has_point(Vector2(ou.x,ou.z)):
            dedans = true
            break
    if not dedans:
        return false
    var cle := Vector3i(roundi(ou.x/CASE),roundi(ou.z/CASE),roundi(rayon*100))
    if not _cases.has(cle):
        _forme.size = Vector3(rayon*1.7,.6,rayon*1.7)
        var question := PhysicsShapeQueryParameters3D.new()
        question.shape = _forme
        question.transform.origin = Vector3(cle.x*CASE,.45,cle.y*CASE)
        var libre := true
        for touche in get_world_3d().direct_space_state.intersect_shape(question,16):
            if touche.collider is StaticBody3D:
                libre = false
        _cases[cle] = libre
    return _cases[cle]

## À appeler si le mobilier de la rue change pendant la partie.
func oublier_lieux() -> void:
    _cases.clear()

func _place(rayon: float, autour: Vector3, ecart: float) -> Vector3:
    for essai in 60:
        var ou := autour
        if ecart<=0:
            var z: Rect2 = zones[_hasard.randi()%zones.size()]
            ou = Vector3(_hasard.randf_range(z.position.x,z.end.x),SOL,_hasard.randf_range(z.position.y+12,z.end.y-12))
        else:
            ou += Vector3(_hasard.randf_range(-3,3),0,_hasard.randf_range(-ecart,ecart))
        ou.y = SOL
        if praticable(ou,rayon) and _garde(ou,null)>rayon+.1:
            return ou
    return autour

## Place pour dormir : contre les façades, loin de la chaussée.
func _gite(rayon: float, ancre: Vector3) -> Vector3:
    var meilleur := ancre
    var note := -INF
    for essai in 40:
        var ou := _place(rayon,ancre,GROUPE.chevre if rayon>.3 else GROUPE.poule)
        var voisin := 9.0
        for b in betes:
            voisin = minf(voisin,ou.distance_to(b.gite)-rayon-b.corps.rayon)
        var valeur := absf(ou.x)-(4.0 if voisin<.55 else 0.0)
        if valeur>note:
            note = valeur
            meilleur = ou
    return meilleur

# --- Voisinage -------------------------------------------------------------

func _observer(personnes: Array, vehicules: Array, delta: float) -> void:
    var vus := {}
    for p in personnes:
        if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible:
            continue
        var cle: int = p.get_instance_id()
        var ou: Vector3 = p.global_position
        var elan := Vector3.ZERO
        if _gens.has(cle) and delta>0:
            elan = (ou-_gens[cle].ou)/delta
            elan.y = 0
            elan = Vector3.ZERO if elan.length()>12.0 else _gens[cle].elan.lerp(elan,.25)
        vus[cle] = {"ou":ou,"elan":elan}
    _gens = vus
    _voitures.clear()
    for v in vehicules:
        if not is_instance_valid(v) or not v.is_inside_tree() or not v.visible or v.get("en_attente")==true:
            continue
        var avant: Vector3 = v.global_basis.z.normalized()
        _voitures.append({"ou":v.global_position,"avant":avant,"long":float(v.demi_longueur),"large":float(v.demi_largeur),"vitesse":absf(float(v.speed))})

func _au_vehicule(ou: Vector3, v: Dictionary, avance: float) -> float:
    var ecart: Vector3 = ou-v.ou
    var devant := ecart.dot(v.avant)
    var lateral: float = absf(ecart.dot(Vector3(v.avant.z,0,-v.avant.x)))-v.large
    # Le rectangle balayé jusqu'à « avance » secondes devant le véhicule.
    var long: float = maxf(devant-v.long-v.vitesse*avance,-devant-v.long)
    if lateral<0 and long<0:
        return maxf(lateral,long)
    return Vector2(maxf(lateral,0),maxf(long,0)).length()

## Distance libre autour d'un point : gens, véhicules et autres animaux.
func _garde(ou: Vector3, sauf: Variant, dans := 0.0) -> float:
    var libre := 9.0
    for g in _gens.values():
        var p: Vector3 = g.ou+g.elan*dans
        libre = minf(libre,Vector2(ou.x-p.x,ou.z-p.z).length()-PERSONNE)
    for v in _voitures:
        libre = minf(libre,_au_vehicule(ou,v,dans))
    for b in betes:
        if sauf==null or b.corps!=sauf:
            libre = minf(libre,Vector2(ou.x-b.corps.position.x,ou.z-b.corps.position.z).length()-b.corps.rayon)
    return libre

## Le côté où l'animal est déjà, sauf si un mur ou la chaussée l'y arrête.
func _cote_libre(corps: Node3D, travers: Vector3, decalage: float) -> Vector3:
    var sens := travers if decalage>=0 else -travers
    return sens if praticable(corps.position+sens*(corps.rayon+.5),corps.rayon) else -sens

## Direction à fuir, ou zéro. Une personne tranquille fait s'écarter l'animal, une
## personne qui court ou un véhicule qui arrive sur lui le fait partir au trot.
func _menace(corps: Node3D) -> Dictionary:
    var fuite := Vector3.ZERO
    var urgence := 0.0
    for g in _gens.values():
        var ecart: Vector3 = corps.position-g.ou
        ecart.y = 0
        var pres: float = ecart.length()-PERSONNE-corps.rayon
        var portee: float = corps.garde*reglages.crainte*(.55 if corps.geste in Animal.COUCHES else 1.0)
        var elan: float = g.elan.length()
        var vient: bool = elan>.2 and g.elan.dot(ecart)>0
        if elan>2.4 and vient:
            portee *= 2.4
        elif not vient:
            portee *= .45
        if pres<portee:
            var part := 1.0-maxf(pres,0)/portee
            var vers := ecart.normalized()
            if vient:
                # Hors du chemin de la personne plutôt que droit devant elle.
                var travers := Vector3(g.elan.z,0,-g.elan.x)/elan
                vers = (vers*.4+_cote_libre(corps,travers,ecart.dot(travers))).normalized()
            fuite += vers*part
            urgence = maxf(urgence,2.0 if elan>2.4 or pres<(PRESSE if vient else .1) else 1.0)
    for v in _voitures:
        if v.vitesse<.3 and _au_vehicule(corps.position,v,0.0)>corps.rayon+.1:
            continue
        if _au_vehicule(corps.position,v,ANTICIPATION)<corps.rayon+.25:
            var travers := Vector3(v.avant.z,0,-v.avant.x)
            fuite += _cote_libre(corps,travers,(corps.position-v.ou).dot(travers))*2.0
            urgence = 3.0
    return {"vers":fuite,"urgence":urgence}

# --- Décisions -------------------------------------------------------------

func periode(minute: int, decalage := 0) -> String:
    var m := posmod(minute-decalage,1440)
    if m<int(reglages.matin) or m>=int(reglages.soir):
        return "nuit"
    return "chaleur" if m>=CHALEUR[0] and m<CHALEUR[1] else "jour"

func _veille(b: Dictionary, quand: String) -> bool:
    # Le même chien garde son caractère : actif ou dormeur, nuit après nuit.
    return b.corps.espece=="chien" and fposmod((b.rang+1)*.381966,1.0)<reglages.nuit_chiens if quand=="nuit" else true

func _choisir(b: Dictionary, minute: int) -> void:
    var corps: Node3D = b.corps
    var quand := periode(minute,b.horaire)
    var au_gite := corps.position.distance_to(b.gite)<.5
    if not _veille(b,quand) or pluie>.25:
        # Nuit ou averse : rejoindre sa place contre les façades, puis s'y tenir.
        if not au_gite and b.bloque<6.0:
            _partir(b,b.gite,"trot" if pluie>.25 else "marche")
            return
        b.bloque = 0.0
        b.etat = "dort" if quand=="nuit" or corps.espece=="poule" else "couche"
        b.reste = _hasard.randf_range(12,25)
        return
    b.bloque = 0.0
    var table: Dictionary = ENVIES[corps.espece].get(quand,ENVIES[corps.espece].jour)
    var total := 0.0
    for poids in table.values():
        total += poids
    var tirage := _hasard.randf()*total
    var envie := "arret"
    for nom in table:
        tirage -= table[nom]
        if tirage<=0:
            envie = nom
            break
    if envie in ["marche","trot"] or envie==b.etat:
        _partir(b,_place(corps.rayon,b.ancre,GROUPE[corps.espece]),"trot" if envie=="trot" else "marche")
    else:
        b.etat = envie
        b.reste = _hasard.randf_range(DUREES[envie][0],DUREES[envie][1])

func _partir(b: Dictionary, vers: Vector3, geste: String) -> void:
    b.but = vers
    b.etat = geste
    b.reste = 40.0

## Meilleur cap parmi seize : vers le but, sans mur, personne, véhicule ni animal.
func _cap(b: Dictionary, vers: Vector3, portee := INF) -> float:
    var corps: Node3D = b.corps
    var meilleur := INF
    var choix: float = corps.rotation.y
    var visee := atan2(vers.x,vers.z)
    for k in 16:
        var angle := visee+k*TAU/16
        var sens := Vector3(sin(angle),0,cos(angle))
        var cout := 1.0-cos(angle-visee)+.25*(1.0-cos(angle-b.cap))
        for loin: float in [.35,.8,1.4]:
            var recul := minf(loin,maxf(portee,.3))   # rien à craindre du mur derrière le but
            var la: Vector3 = corps.position+sens*recul
            if not praticable(la,corps.rayon):
                cout += 3.5/recul
            var libre: float = _garde(la,corps,recul*.6)-corps.rayon
            if libre<.35:
                cout += (.35-libre)*4.0/recul
        if cout<meilleur:
            meilleur = cout
            choix = angle
    return choix

func _vivre(b: Dictionary, delta: float, minute: int) -> void:
    var corps: Node3D = b.corps
    b.pense -= delta
    b.peur = maxf(0.0,b.peur-delta)
    b.reste -= delta
    if b.pense<=0:
        b.pense = REFLEXION
        var menace := _menace(corps)
        if menace.urgence>0:
            b.peur = maxf(b.peur,.5+.4*menace.urgence)
            b.etat = "trot" if menace.urgence>1.5 else "marche"
            b.voulue = corps.vitesse_du(b.etat)*(1.35 if menace.urgence>2.5 else 1.0)
            b.cap = _cap(b,menace.vers)
            b.reste = 0.0
        elif b.peur<=0:
            var vers: Vector3 = b.but-corps.position
            vers.y = 0
            if b.etat in ["marche","trot"] and b.reste>0 and vers.length()>.4:
                b.cap = _cap(b,vers,vers.length())
                b.voulue = corps.vitesse_du(b.etat)
            elif b.etat in ["marche","trot"] or b.reste<=0:
                b.voulue = 0.0
                _choisir(b,minute)
            else:
                b.voulue = 0.0
                # Le soir ou l'averse interrompt une sieste ou un repas.
                var rentrer: bool = pluie>.25 or b.etat not in Animal.COUCHES and not _veille(b,periode(minute,b.horaire))
                if rentrer and corps.position.distance_to(b.gite)>.5:
                    b.reste = minf(b.reste,1.0)
    # Il tourne d'abord, puis avance : jamais de glissade de côté.
    var ecart := angle_difference(corps.rotation.y,b.cap)
    var vise: float = b.voulue*clampf(1.25-absf(ecart)*.8,.12,1.0)
    corps.allure = move_toward(corps.allure,vise,delta*(6.0 if b.peur>0 else 2.2))
    if b.voulue>0:
        corps.rotation.y += clampf(ecart,-corps.tour*delta*(1.5 if b.peur>0 else 1.0),corps.tour*delta*(1.5 if b.peur>0 else 1.0))
    if corps.allure>.01:
        var la: Vector3 = corps.position+corps.basis.z.normalized()*corps.allure*delta
        var apres: float = _garde(la,corps)-corps.rayon
        if (praticable(la,corps.rayon) or not praticable(corps.position,corps.rayon)) and (apres>.04 or apres>_garde(corps.position,corps)-corps.rayon):
            corps.position = la
            b.bloque = maxf(0.0,b.bloque-delta*.5)
        else:
            corps.allure = 0.0
            b.bloque += delta
            if b.bloque>2.5 and b.peur<=0 and b.reste>.0 and b.but!=b.gite:
                b.reste = 0.0
    _pas_de_cote(corps,delta)
    var bouge: bool = corps.allure>.06
    if bouge:
        corps.jouer("trot" if corps.allure>corps.vitesse_du("marche")*1.5 else "marche")
    elif b.etat in ["marche","trot"]:
        corps.jouer("arret")
    else:
        corps.jouer(b.etat)

## Dernier recours, quand quelqu'un arrive sur lui avant qu'il ait pu se tourner :
## un petit pas de côté, vers le premier endroit libre qui l'éloigne.
func _pas_de_cote(corps: Node3D, delta: float) -> void:
    for g in _gens.values():
        var ecart := Vector3(corps.position.x-g.ou.x,0,corps.position.z-g.ou.z)
        var marge: float = ecart.length()-PERSONNE-corps.rayon
        if marge>=ESQUIVE:
            continue
        var loin := ecart.normalized() if ecart.length()>.01 else Vector3.RIGHT
        for tour: float in [0.0,.6,-.6,1.2,-1.2]:
            var la: Vector3 = corps.position+loin.rotated(Vector3.UP,tour)*minf(ESQUIVE-marge,maxf(1.2,g.elan.length()*1.15)*delta)
            if praticable(la,corps.rayon):
                corps.position = la
                break

func _voler(m: Dictionary, delta: float, minute: int) -> void:
    var corps: Node3D = m.corps
    # Le soir et sous l'averse, les milans s'éloignent ; ils reviennent ensuite.
    var absent := periode(minute)=="nuit" or pluie>.25
    m.loin = move_toward(m.loin,1.0 if absent else 0.0,delta/25.0)
    var rayon: float = m.rayon+m.loin*190.0
    var vitesse := 7.5
    m.angle += m.sens*vitesse/rayon*delta
    var haut: float = m.haut+m.loin*30.0+3.0*sin(_horloge*.13+m.angle)
    corps.position = m.centre+Vector3(cos(m.angle)*rayon,haut,sin(m.angle)*rayon)
    corps.rotation = Vector3(0,atan2(-sin(m.angle)*m.sens,cos(m.angle)*m.sens),0)
    # Incliné vers le centre du cercle, comme un vrai virage.
    corps.rotate_object_local(Vector3.BACK,m.sens*atan(vitesse*vitesse/(9.8*rayon))*1.4)
    m.bat -= delta
    if m.bat<-1.8:
        m.bat = _hasard.randf_range(7,19)
    corps.jouer("bat" if m.bat<0 or m.loin>.02 and m.loin<.98 else "plane")
    corps.allure = vitesse

# --- Affichage ---------------------------------------------------------------

func _afficher(oeil: Vector3, delta: float) -> void:
    var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
    if camera!=null:
        oeil = camera.global_position
    var ordre: Array = betes.duplicate()
    for b in ordre:
        b.loin = b.corps.position.distance_to(oeil)
    ordre.sort_custom(func(a,b): return a.loin<b.loin)
    var fine: float = reglages.distance_fine
    for i in ordre.size():
        var corps: Node3D = ordre[i].corps
        var d: float = ordre[i].loin/(1.0 if corps.rayon>.3 else .6)
        # Marge pour ne pas hésiter à la limite.
        var niveau := 0 if d<fine+(.6 if corps.finesse==0 else 0.0) and i<COMPLETS else 1 if d<fine*3.5+(2.0 if corps.finesse in [0,1] else 0.0) else 2
        if ordre[i].loin>reglages.distance_visible:
            niveau = -1
        corps.montrer(niveau,ordre[i].loin<28.0)
        var vu: bool = niveau>=0 and (camera==null or ordre[i].loin<3.0 or camera.is_position_in_frustum(corps.position+Vector3.UP*.3))
        corps.animer(delta,-1.0 if not vu else 0.0 if d<18 else .05 if d<40 else .1)
    for m in milans:
        var loin: float = m.corps.position.distance_to(oeil)
        m.corps.montrer(-1 if m.loin>.98 else 0 if loin<30 else 1)
        m.corps.animer(delta,-1.0 if m.loin>.98 else 0.0)

## personnes : protagonistes, passants et habitants. vehicules : traffic.vehicles.
## ciel : état de weather.gd ({"rain", "wetness"}), vide par temps sec.
func tick(delta: float, oeil: Vector3, personnes: Array, vehicules: Array, minute: int, ciel: Dictionary = {}) -> void:
    _horloge += delta
    pluie = float(ciel.get("rain",0.0))
    _observer(personnes,vehicules,delta)
    for b in betes:
        _vivre(b,delta,minute)
    for m in milans:
        _voler(m,delta,minute)
    _pas += 1
    if _pas%30==1:
        for b in betes:
            b.corps.mouiller(clampf(pluie*1.4,0,1))
    _afficher(oeil,delta)
