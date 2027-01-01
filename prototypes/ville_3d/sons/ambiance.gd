extends Node3D
## Ambiance sonore : écoute le monde (lieu, heure, météo, foule, véhicules) et
## n'y change rien. Volumes et fréquences : reglages/sons.gd, touche F2.
## Sons originaux fabriqués par tools/sons/generer.py. Guide : docs/AMBIANCE_SONORE.md.
const Reglages = preload("res://reglages/sons.gd")
const DOSSIER := "res://sons/fichiers/"
const GENERAL := &"Ambiance"
## Une famille = un bus audio = un volume dans F2.
const FAMILLES := {"circulation":&"Circulation","rue":&"Rue","meteo":&"Meteo","nature":&"Nature","pas":&"Pas"}
## Couches continues : fichier, famille, niveau à plein volume (dB), placée dans la rue ou non.
const COUCHES := {
    "ville":["circulation",-8.0,false],"foule":["rue",-3.0,true],"marche":["rue",-5.0,true],"groupe":["rue",-4.0,true],
    "pluie_fine":["meteo",-9.0,false],"pluie_forte":["meteo",-4.0,false],
    "insectes":["nature",-14.0,false],"grenouilles":["nature",-15.0,false],"oiseaux":["nature",-15.0,false]}
## Moteurs par genre de véhicule ; un genre absent prend celui de la voiture, le vélo est muet.
## Hauteur au ralenti, hauteur en fin de rapport, limites des rapports (km/h), niveau (dB).
const MOTEURS := {
    "voiture":["voiture",.95,1.65,[0.0,14.0,28.0,48.0],-6.0],
    "citadine":["voiture",1.12,1.9,[0.0,12.0,25.0,43.0],-8.5],
    "tout_terrain":["camion",1.05,1.6,[0.0,13.0,26.0,45.0],-6.0],
    "camion":["camion",.85,1.35,[0.0,9.0,18.0,30.0,48.0],-2.0],
    "moto_taxi":["moto",.95,1.9,[0.0,12.0,24.0,38.0],-4.0]}
const PAS := 6
const VOIX_BREVES := 10
const PORTEE_FOULE := 24.0
const FACADE := 10.5
const MUET := -80.0

var reglages: Dictionary = Reglages.defaults()
var monde: Node3D
var niveaux := {}                       ## couche -> 0 à 1, lissé
var historique: Array[String] = []      ## derniers sons brefs, pour les tests et le diagnostic
var _couches := {}
var _breves: Array[AudioStreamPlayer3D] = []
var _semelles: AudioStreamPlayer
var _flux := {}
var _hasard := RandomNumberGenerator.new()
var _acteur: Node3D
var _avant := Vector3.INF
var _parcouru := 0.0
var _secteur_groupe := ""

func installer(world: Node3D) -> void:
    monde = world
    _hasard.randomize()
    _bus(GENERAL,&"Master")
    if AudioServer.get_bus_effect_count(AudioServer.get_bus_index(GENERAL))==0:
        AudioServer.add_bus_effect(AudioServer.get_bus_index(GENERAL),AudioEffectHardLimiter.new())
    for famille in FAMILLES:
        _bus(FAMILLES[famille],GENERAL)
    for nom: String in COUCHES:
        var placee: bool = COUCHES[nom][2]
        var lecteur: Node = _lecteur_3d(7.0,60.0) if placee else AudioStreamPlayer.new()
        lecteur.bus = FAMILLES[COUCHES[nom][0]]
        lecteur.stream = _son(nom,true)
        lecteur.volume_db = MUET
        if not placee:
            add_child(lecteur)
        _couches[nom] = lecteur
        niveaux[nom] = 0.0
    for i in VOIX_BREVES:
        _breves.append(_lecteur_3d(9.0,140.0))
    _semelles = AudioStreamPlayer.new()
    _semelles.bus = FAMILLES.pas
    _semelles.max_polyphony = 3
    add_child(_semelles)
    regler(reglages)

func regler(donnees: Dictionary) -> void:
    reglages = donnees.duplicate(true)
    for famille in FAMILLES:
        _volume_bus(FAMILLES[famille],reglages[famille])
    _attenuer(1.0)

func _process(delta: float) -> void:
    # Les autres vérifications automatiques tournent sans son ; sons/test_sons.gd l'avance lui-même.
    if monde!=null and not monde.test_mode and not monde.weather_state.is_empty():
        avancer(delta)

func avancer(delta: float) -> void:
    var menu: bool = monde.menu_open or monde.config_editor.visible
    _attenuer(.3 if menu and reglages.attenuer_menus else 1.0,delta)
    if not reglages.actif:
        _tout_arreter()
        return
    var joueur: Vector3 = monde.actor().global_position
    var contexte := lire_contexte(joueur)
    var voulus := cibles(contexte,reglages)
    _placer(joueur,contexte)
    for nom: String in _couches:
        niveaux[nom] = move_toward(niveaux[nom],voulus[nom],delta/2.5)
        _doser(_couches[nom],niveaux[nom],COUCHES[nom][1])
    _moteurs()
    if monde.config_editor.visible:
        return   # l'atelier fige la rue : ni pas, ni bruits brefs
    _pas(joueur,contexte,delta)
    _evenements(joueur,contexte,delta)

# --- Ce que l'on entend, selon le moment ------------------------------------

func lire_contexte(joueur: Vector3) -> Dictionary:
    var minute: int = monde.game_minute()
    var secteur: String = monde.conditions.sector(joueur)
    var local: Dictionary = monde.conditions.conditions(secteur,minute)
    var proches := _proches(joueur)
    return {"minute":minute%1440,"secteur":secteur,"affluence":local.demand,"ouvert":local.open,"courant":local.power,
        "pluie":float(monde.weather_state.rain),"humidite":float(monde.weather_state.wetness),
        "presents":proches.size(),"centre":_centre(proches,joueur)}

## Niveau de chaque couche, de 0 à 1. Sans effet de bord : testable sans carte son.
static func cibles(c: Dictionary, r: Dictionary) -> Dictionary:
    var nuit := part_de_nuit(c.minute,r.nuit_debut,r.nuit_fin)
    var sec: float = 1.0-.75*c.pluie
    var affluence: float = clampf(c.affluence,0,1)
    return {
        "ville":clampf(.25+.75*affluence,0,1)*lerpf(1.0,.55,nuit),
        "foule":clampf(c.presents/7.0,0,1)*sec,
        "marche":clampf(.25+affluence,0,1)*sec*(1.0-.6*nuit) if c.secteur=="commerces" and c.ouvert else 0.0,
        "groupe":1.0 if r.groupe and not c.courant else 0.0,
        "pluie_fine":smoothstep(.02,.35,c.pluie)*(1.0-.5*smoothstep(.5,.9,c.pluie)),
        "pluie_forte":smoothstep(.40,.90,c.pluie),
        "insectes":nuit*(1.0-smoothstep(.1,.6,c.pluie)),
        # Les grenouilles chantent la nuit sur sol mouillé, surtout après l'averse.
        "grenouilles":nuit*smoothstep(.15,.6,c.humidite)*(1.0-.7*smoothstep(.5,.9,c.pluie)),
        "oiseaux":(1.0-nuit)*(1.0 if c.minute<600 else .45)*(1.0-smoothstep(.1,.5,c.pluie))}

## 0 en plein jour, 1 la nuit, transition d'une demi-heure de jeu.
static func part_de_nuit(minute: int, debut: int, fin: int) -> float:
    var duree := posmod(fin-debut,1440)
    var depuis := posmod(minute-debut,1440)
    if duree==0 or depuis>=duree:
        return 0.0
    return minf(1.0,minf(depuis,duree-depuis)/30.0)

func _proches(joueur: Vector3) -> Array:
    var tous: Array = monde.pedestrians.people+monde.residents.people
    return tous.filter(func(p): return is_instance_valid(p) and p.visible and p.global_position.distance_to(joueur)<PORTEE_FOULE)

func _centre(gens: Array, defaut: Vector3) -> Vector3:
    if gens.is_empty():
        return defaut
    var somme := Vector3.ZERO
    for p in gens:
        somme += p.global_position
    return somme/gens.size()

## Akwa a une rue droite ; ailleurs, les sons se placent autour des passants.
func _rue_droite() -> bool:
    var quartier: Variant = monde.get("quartier")
    return quartier==null or quartier=="akwa"

func _placer(joueur: Vector3, c: Dictionary) -> void:
    _couches.foule.global_position = _couches.foule.global_position.lerp(c.centre+Vector3(0,1.5,0),.05)
    _couches.marche.global_position = Vector3(8.2,1.4,clampf(joueur.z,-26,25)) if _rue_droite() else c.centre+Vector3(0,1.4,0)
    # Un groupe par secteur coupé : il reste sur place tant qu'on ne change pas de secteur.
    if c.courant:
        _secteur_groupe = ""
    elif _secteur_groupe!=c.secteur:
        _secteur_groupe = c.secteur
        _couches.groupe.global_position = Vector3(-FACADE if _rue_droite() else joueur.x-9.0,.6,joueur.z+8.0)

# --- Véhicules ----------------------------------------------------------------

func _moteurs() -> void:
    for vehicule in monde.traffic.vehicles:
        var fiche := fiche_moteur(vehicule.get("genre"))
        var lecteur: AudioStreamPlayer3D = vehicule.get_node_or_null("Moteur")
        if fiche.is_empty():
            if lecteur!=null:
                lecteur.stop()
            continue
        if lecteur==null:
            # Enfant du véhicule : il le suit et disparaît avec lui.
            lecteur = _lecteur_3d(6.0,60.0,vehicule)
            lecteur.name = "Moteur"
            lecteur.position.y = .6
            lecteur.bus = FAMILLES.circulation
            lecteur.set_meta("timbre",_hasard.randf_range(.92,1.08))
        var flux := _son("moteur_"+str(fiche[0]),true)
        if lecteur.stream!=flux:
            lecteur.stream = flux
        lecteur.max_distance = reglages.portee
        var tourne: bool = not vehicule.en_attente and vehicule.damage.speed_factor()>0.0
        var kmh: float = vehicule.speed*3.6
        lecteur.pitch_scale = regime(kmh,fiche)*lecteur.get_meta("timbre")
        _doser(lecteur,lerpf(.55,1.0,clampf(kmh/30.0,0,1)) if tourne else 0.0,fiche[4])

## Vide pour un vélo ; un genre inconnu s'entend comme une voiture.
static func fiche_moteur(genre: Variant) -> Array:
    return [] if genre=="velo" else MOTEURS.get(genre,MOTEURS.voiture)

## Le régime monte dans un rapport, puis retombe au suivant.
static func regime(kmh: float, fiche: Array) -> float:
    var limites: Array = fiche[3]
    for i in range(1,limites.size()):
        if kmh<limites[i] or i==limites.size()-1:
            var part := clampf((kmh-limites[i-1])/(limites[i]-limites[i-1]),0,1)
            var bas: float = fiche[1] if i==1 else lerpf(fiche[1],fiche[2],.4)
            return lerpf(bas,fiche[2],part)
    return fiche[1]

# --- Pas du personnage --------------------------------------------------------

func _pas(joueur: Vector3, c: Dictionary, delta: float) -> void:
    var acteur: Node3D = monde.actor()
    var ecart := Vector2(joueur.x-_avant.x,joueur.z-_avant.z).length() if _acteur==acteur and _avant.is_finite() else 0.0
    _acteur = acteur
    _avant = joueur
    if ecart>1.0 or not acteur.is_on_floor():
        return   # déplacement instantané ou chute : pas de semelle
    _parcouru += ecart
    var allure: float = Vector2(acteur.velocity.x,acteur.velocity.z).length()
    if allure<.2:
        _parcouru = minf(_parcouru+delta*.2,.4)   # le premier pas s'entend tôt
        return
    if _parcouru<foulee(allure):
        return
    _parcouru = 0.0
    var mouille: bool = c.humidite>.45
    _semelles.stream = _son("%s_%d" % ["pas_mouille" if mouille else "pas",_hasard.randi_range(1,PAS)])
    _semelles.pitch_scale = _hasard.randf_range(.92,1.08)
    _semelles.volume_db = lerpf(-9.0,-3.0,clampf((allure-1.0)/4.6,0,1))+_hasard.randf_range(-1.5,1.0)
    _semelles.play()
    _noter("pas_mouille" if mouille else "pas")

## Longueur d'un pas (m) selon la vitesse : environ 0,75 m en marchant, 1,2 m en courant.
static func foulee(allure: float) -> float:
    return clampf(.42+allure*.14,.5,1.35)

# --- Bruits brefs -------------------------------------------------------------

func _evenements(joueur: Vector3, c: Dictionary, delta: float) -> void:
    var nuit := part_de_nuit(c.minute,reglages.nuit_debut,reglages.nuit_fin)
    var activite: float = clampf(c.affluence/.8,0,1)*lerpf(1.0,.5,nuit)
    if _tirage(reglages.klaxons*activite,delta):
        _klaxon(joueur)
    if _tirage(reglages.motos*activite*(1.0-.6*c.pluie),delta):
        _jouer("moto_passage",_autour(joueur,38,62),"circulation",-3.0)
    if c.pluie>=.72 and _tirage(reglages.tonnerre,delta):
        _jouer("tonnerre_%d" % _hasard.randi_range(1,3),_autour(joueur,20,70)+Vector3(0,25,0),"meteo",4.0)
    if nuit>.5 and _tirage(.7,delta):
        _jouer("chien",_autour(joueur,35,70),"nature",-6.0)
    if c.minute>=285 and c.minute<420 and _tirage(1.6,delta):
        _jouer("coq",_autour(joueur,35,65),"nature",-6.0)

## Vrai en moyenne « par_minute » fois par minute réelle.
func _tirage(par_minute: float, delta: float) -> bool:
    return _hasard.randf()<par_minute*delta/60.0

## Un véhicule présent, de préférence arrêté, sinon une rue voisine.
func _klaxon(joueur: Vector3) -> void:
    var presents: Array = monde.traffic.vehicles.filter(func(v): return not v.en_attente and v.get("genre")!="velo" and v.global_position.distance_to(joueur)<reglages.portee)
    var arretes := presents.filter(func(v): return v.speed<1.0)
    var choix: Array = arretes if not arretes.is_empty() else presents
    if choix.is_empty() or _hasard.randf()<.35:
        _jouer("klaxon_%d" % _hasard.randi_range(1,3),_autour(joueur,40,65),"circulation",-4.0)
        return
    var auteur: Node3D = choix[_hasard.randi_range(0,choix.size()-1)]
    var moto: bool = auteur.get("genre")=="moto_taxi"
    _jouer("klaxon_%d" % (3 if moto else _hasard.randi_range(1,2)),auteur.global_position+Vector3(0,.8,0),"circulation",-3.0)

func _autour(joueur: Vector3, proche: float, loin: float) -> Vector3:
    var distance := _hasard.randf_range(proche,loin)
    # Dans la rue droite, une rue voisine est derrière les immeubles, donc de côté.
    var angle := _hasard.randf_range(-.9,.9)+(PI if _hasard.randf()<.5 else 0.0) if _rue_droite() else _hasard.randf_range(0,TAU)
    return joueur+Vector3(cos(angle)*distance,1.0,sin(angle)*distance)

func _jouer(nom: String, ou: Vector3, famille: String, niveau: float) -> void:
    for lecteur in _breves:
        if lecteur.playing:
            continue
        lecteur.stream = _son(nom)
        lecteur.bus = FAMILLES[famille]
        lecteur.volume_db = niveau
        lecteur.pitch_scale = _hasard.randf_range(.94,1.06)
        lecteur.global_position = ou
        lecteur.play()
        _noter(nom)
        return

func _noter(nom: String) -> void:
    historique.append(nom)
    if historique.size()>40:
        historique.pop_front()

# --- Lecteurs et bus ------------------------------------------------------------

func _son(nom: String, boucle := false) -> AudioStream:
    if not _flux.has(nom):
        var flux: AudioStreamOggVorbis = load(DOSSIER+nom+".ogg")
        flux.loop = boucle
        _flux[nom] = flux
    return _flux[nom]

func _lecteur_3d(taille: float, portee: float, parent: Node = self) -> AudioStreamPlayer3D:
    var lecteur := AudioStreamPlayer3D.new()
    lecteur.unit_size = taille
    lecteur.max_distance = portee
    lecteur.panning_strength = .8
    parent.add_child(lecteur)
    return lecteur

## Une couche inaudible est arrêtée : elle ne coûte plus rien.
func _doser(lecteur: Node, part: float, plein: float) -> void:
    if part<=.004:
        if lecteur.playing:
            lecteur.stop()
        return
    lecteur.volume_db = plein+linear_to_db(part)
    if not lecteur.playing:
        # Départ au hasard : deux moteurs identiques ne battent pas ensemble.
        lecteur.play(_hasard.randf()*lecteur.stream.get_length())

func _tout_arreter() -> void:
    for nom in _couches:
        niveaux[nom] = 0.0
        _couches[nom].stop()
    for lecteur in _breves:
        lecteur.stop()
    for vehicule in monde.traffic.vehicles:
        var moteur: Node = vehicule.get_node_or_null("Moteur")
        if moteur!=null:
            moteur.stop()

func _bus(nom: StringName, vers: StringName) -> void:
    if AudioServer.get_bus_index(nom)>=0:
        return
    AudioServer.add_bus()
    var i := AudioServer.bus_count-1
    AudioServer.set_bus_name(i,nom)
    AudioServer.set_bus_send(i,vers)

func _volume_bus(nom: StringName, part: float) -> void:
    var i := AudioServer.get_bus_index(nom)
    AudioServer.set_bus_mute(i,part<=0.0)
    AudioServer.set_bus_volume_db(i,linear_to_db(maxf(part,.0001)))

## Baisse progressive dans les menus ; delta nul = immédiat.
var _presence := 1.0
func _attenuer(voulu: float, delta := INF) -> void:
    _presence = move_toward(_presence,voulu,delta*2.0)
    _volume_bus(GENERAL,reglages.general*_presence if reglages.actif else 0.0)
