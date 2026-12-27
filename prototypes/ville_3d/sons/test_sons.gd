extends SceneTree
## Ambiance sonore : réactions au lieu, à l'heure et à la météo, réglages F2.
const Ambiance = preload("res://sons/ambiance.gd")
const Reglages = preload("res://reglages/sons.gd")
const Registre = preload("res://reglages/registre.gd")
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

func frames(n: int) -> void:
    for _i in n:
        await physics_frame

func contexte(change: Dictionary = {}) -> Dictionary:
    var c := {"minute":720,"secteur":"commerces","affluence":.6,"ouvert":true,"courant":true,"pluie":0.0,"humidite":0.0,"presents":5}
    c.merge(change,true)
    return c

func niveaux(change: Dictionary = {}) -> Dictionary:
    return Ambiance.cibles(contexte(change),Reglages.defaults())

func a_l_heure(minute: int, meteo: String) -> void:
    world.configuration.data.weather.mode = meteo
    world.clock_anchor_minute = minute
    world.clock_anchor_elapsed = world.time_elapsed
    world.lighting_minute = -1
    world.update_daylight()

func ecouter(secondes: float) -> void:
    for _i in int(secondes*20):
        son.avancer(.05)

## Le temps simulé va plus vite que les sons : libérer les lecteurs occupés.
func taire() -> void:
    for lecteur in son._breves:
        lecteur.stop()

## Nombre de bruits brefs dont le nom commence ainsi, en « minutes » de rue simulées.
func compter(debut: String, minutes: int, change: Dictionary) -> int:
    var n := 0
    var c := contexte(change)
    son._hasard.seed = 11
    taire()
    for _i in minutes*1200:
        son.historique.clear()
        son._evenements(Vector3.ZERO,c,.05)
        for nom: String in son.historique:
            n += int(nom.begins_with(debut))
        if not son.historique.is_empty():
            taire()
    son.historique.clear()
    return n

func niveau_bus(nom: String) -> float:
    return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(nom))

## Les véhicules à moteur ; un vélo n'en a pas.
func motorises() -> Array:
    return world.traffic.vehicles.filter(func(v): return v.get("genre")!="velo")

func run() -> void:
    regles()
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(12)
    son = world.ambiance
    fichiers()
    ambiances()
    frequences()
    await vehicules()
    await marche_a_pied()
    await atelier()
    print("BILAN SONS ",passed," réussis / ",failed," échecs")
    # Laisser le mélangeur rendre les sons avant de quitter, sinon Godot signale une fuite.
    son._tout_arreter()
    son._semelles.stop()
    await create_timer(.3).timeout
    world.queue_free()
    await create_timer(.3).timeout
    quit(1 if failed>0 else 0)

func regles() -> void:
    check(Registre.DOMAINES.has(Reglages.CLE),"la page « Sons et ambiance » est inscrite dans F2")
    var jour := niveaux()
    var nuit := niveaux({"minute":0,"affluence":.15,"ouvert":false,"presents":0})
    check(jour.insectes==0.0 and nuit.insectes==1.0,"insectes la nuit seulement")
    check(jour.oiseaux>0.0 and nuit.oiseaux==0.0 and niveaux({"minute":480}).oiseaux>jour.oiseaux,"oiseaux le jour, surtout le matin")
    check(nuit.ville<jour.ville and nuit.ville>0.0,"la ville baisse la nuit sans se taire")
    check(jour.marche>0.0 and nuit.marche==0.0 and niveaux({"secteur":"cour"}).marche==0.0,"marché aux heures d'ouverture, dans son secteur")
    check(niveaux({"presents":0}).foule==0.0 and niveaux({"presents":2}).foule<niveaux({"presents":7}).foule,"les voix suivent le nombre de personnes présentes")
    var averse := niveaux({"pluie":.45,"humidite":.45})
    var orage := niveaux({"pluie":1.0,"humidite":1.0})
    check(jour.pluie_fine==0.0 and averse.pluie_fine>averse.pluie_forte and orage.pluie_forte>orage.pluie_fine,"pluie fine puis forte selon l'intensité")
    check(orage.foule<jour.foule and orage.oiseaux==0.0,"la pluie calme les voix et les oiseaux")
    check(niveaux({"minute":0,"humidite":.8}).grenouilles>.9 and nuit.grenouilles==0.0,"grenouilles la nuit après l'averse")
    check(jour.groupe==0.0 and niveaux({"courant":false}).groupe==1.0,"groupe électrogène pendant une coupure")
    check(Ambiance.part_de_nuit(1110,1110,350)==0.0 and Ambiance.part_de_nuit(1125,1110,350)==.5 and Ambiance.part_de_nuit(1439,1110,350)==1.0 and Ambiance.part_de_nuit(350,1110,350)==0.0,"tombée de la nuit progressive, par-dessus minuit")
    var r := Reglages.defaults()
    r.groupe = false
    r.nuit_debut = 600
    r.nuit_fin = 900
    var autres := Ambiance.cibles(contexte({"courant":false}),r)
    check(autres.groupe==0.0 and autres.insectes==1.0 and autres.oiseaux==0.0,"F2 : groupe électrogène désactivé, horaires de nuit déplacés")
    var tous := true
    for i in 1440:
        for v in niveaux({"minute":i,"pluie":fmod(i*.013,1.0),"humidite":fmod(i*.017,1.0),"affluence":fmod(i*.011,1.0),"presents":i%15}).values():
            tous = tous and is_finite(v) and v>=0.0 and v<=1.0
    check(tous,"niveaux entre 0 et 1 à chaque minute du jour")
    var voiture: Array = Ambiance.MOTEURS.voiture
    check(Ambiance.regime(0,voiture)<Ambiance.regime(13,voiture) and Ambiance.regime(15,voiture)<Ambiance.regime(13,voiture),"régime : montée puis passage de rapport")
    check(is_equal_approx(Ambiance.regime(200,voiture),1.65),"régime borné à grande vitesse")
    var citadine: Array = Ambiance.fiche_moteur("citadine")
    check([0,10,20,40,60].all(func(k): return Ambiance.regime(k,citadine)>Ambiance.regime(k,voiture)) and citadine[4]<voiture[4],"petite voiture : moteur plus aigu et plus discret")
    check(Ambiance.fiche_moteur("genre_a_venir")==voiture and Ambiance.fiche_moteur(null)==voiture and Ambiance.fiche_moteur("velo").is_empty(),"genre inconnu : bruit de voiture ; vélo muet")
    check(Ambiance.foulee(1.5)<Ambiance.foulee(3.2) and Ambiance.foulee(3.2)<Ambiance.foulee(5.6),"foulée plus longue en courant")

func fichiers() -> void:
    var noms: Array = Ambiance.COUCHES.keys()+["moto_passage","chien","coq"]
    for i in 3:
        noms.append_array(["klaxon_%d" % (i+1),"tonnerre_%d" % (i+1)])
    for i in Ambiance.PAS:
        noms.append_array(["pas_%d" % (i+1),"pas_mouille_%d" % (i+1)])
    for genre in Ambiance.MOTEURS:
        noms.append("moteur_"+Ambiance.MOTEURS[genre][0])
    var places: Array = Ambiance.COUCHES.keys().filter(func(n): return Ambiance.COUCHES[n][2])+noms.filter(func(n): return not Ambiance.COUCHES.has(n) and not n.begins_with("pas"))
    check(places.all(func(n): return canaux(n)==1),"les sons placés dans l'espace sont en mono")
    check(noms.all(func(n): return ResourceLoader.exists(Ambiance.DOSSIER+n+".ogg") and load(Ambiance.DOSSIER+n+".ogg").get_length()>.2),"chaque son demandé existe et se lit")

## Vrai si, sur 40 klaxons, au moins un part de ce véhicule, écouté à 70 m.
func klaxonne(v: Node3D, portee: int) -> bool:
    son.reglages.portee = portee
    son._hasard.seed = 5
    var entendu := false
    for _i in 40:
        taire()
        son._klaxon(v.global_position+Vector3(70,0,0))
        entendu = entendu or son._breves[0].global_position.distance_to(v.global_position)<2.0
    taire()
    return entendu

## Nombre de canaux, lu dans l'en-tête Vorbis du fichier.
func canaux(nom: String) -> int:
    var octets := FileAccess.get_file_as_bytes(Ambiance.DOSSIER+nom+".ogg")
    for i in 100:
        if octets[i]==1 and octets.slice(i+1,i+7).get_string_from_ascii()=="vorbis":
            return octets[i+11]
    return 0

func frequences() -> void:
    a_l_heure(720,"clear")
    son.reglages = Reglages.defaults()
    var plein := {"affluence":.8}
    var orage := {"affluence":.8,"pluie":1.0}
    # Valeurs de départ : 5 klaxons, 4 motos et 3 coups de tonnerre par minute, comptés sur 20 minutes.
    var klaxons := compter("klaxon",20,plein)
    var motos := compter("moto_passage",20,plein)
    var tonnerre := compter("tonnerre",20,orage)
    check(absi(klaxons-100)<=30 and absi(motos-80)<=27 and absi(tonnerre-60)<=23,"fréquences par minute respectées : %d klaxons, %d motos, %d coups de tonnerre en 20 minutes" % [klaxons,motos,tonnerre])
    var de_nuit := compter("klaxon",20,{"affluence":.8,"minute":0})
    var calme := compter("klaxon",20,{"affluence":.2})
    check(de_nuit<klaxons*.75 and calme<klaxons*.5 and de_nuit>0 and calme>0,"klaxons moins nombreux la nuit (%d) et en temps calme (%d)" % [de_nuit,calme])
    check(compter("chien",5,{})==0,"pas de chien en plein jour")
    son.reglages.nuit_debut = 600
    son.reglages.nuit_fin = 900
    check(compter("chien",20,{})>0,"les chiens suivent les horaires de nuit de F2")
    son.reglages = Reglages.defaults()
    for cle in ["klaxons","motos","tonnerre"]:
        son.reglages[cle] = 0.0
    check(compter("",10,orage)==0,"klaxons, motos et tonnerre à zéro : aucun bruit bref")
    son.reglages = Reglages.defaults()
    son._jouer("chien",Vector3.ZERO,"nature",-6.0)
    check(son._breves.any(func(l): return l.playing and l.bus==&"Nature"),"un bruit bref joue vraiment, dans sa famille")
    taire()

func ambiances() -> void:
    a_l_heure(720,"clear")
    ecouter(4)
    check(son._couches.ville.playing and son._couches.oiseaux.playing and not son._couches.insectes.playing and not son._couches.pluie_forte.playing,"midi sec : ville et oiseaux, ni pluie ni insectes")
    a_l_heure(780,"storm")
    son.reglages.tonnerre = 12.0
    son._hasard.seed = 7
    ecouter(60)
    check(son._couches.pluie_forte.playing and son.historique.any(func(n): return n.begins_with("tonnerre")),"orage : pluie forte et tonnerre")
    a_l_heure(1380,"clear")
    son.historique.clear()
    ecouter(60)
    check(son._couches.insectes.playing and not son._couches.pluie_forte.playing and not son.historique.any(func(n): return n.begins_with("tonnerre")),"nuit claire : insectes, plus de tonnerre")
    a_l_heure(720,"clear")
    var debut: int = world.game_minute()
    world.conditions.schedule_event(world.conditions.sector(world.actor().global_position),"power",debut,60)
    ecouter(4)
    var place: Vector3 = son._couches.groupe.global_position
    check(son._couches.groupe.playing and place.distance_to(world.actor().global_position)<30.0,"coupure : un groupe démarre à proximité")
    ecouter(2)
    check(son._couches.groupe.global_position==place,"le groupe électrogène reste à sa place")
    a_l_heure(debut+200,"clear")
    ecouter(4)
    check(not son._couches.groupe.playing,"courant rétabli : le groupe s'arrête")

func vehicules() -> void:
    son.avancer(.05)
    var tous := motorises()
    check(tous.all(func(v): return v.has_node("Moteur") and v.get_node("Moteur").playing) and world.traffic.vehicles.all(func(v): return tous.has(v) or not v.has_node("Moteur")),"chaque véhicule à moteur s'entend, le vélo non")
    var v: Node3D = tous[0]
    var moteur: AudioStreamPlayer3D = v.get_node("Moteur")
    var vitesse: float = v.speed
    v.speed = 0.0
    son._moteurs()
    var ralenti := moteur.pitch_scale
    var bas := moteur.volume_db
    v.speed = 8.0
    son._moteurs()
    check(moteur.pitch_scale>ralenti and moteur.volume_db>bas and moteur.global_position.distance_to(v.global_position)<1.0,"le moteur suit la vitesse et la place du véhicule")
    son.reglages.portee = 90
    son._moteurs()
    check(moteur.max_distance==90.0,"F2 : distance d'écoute des véhicules")
    # Un véhicule arrêté à 70 m klaxonne si la portée est de 90 m, jamais si elle est de 30 m.
    v.speed = 0.0
    check(klaxonne(v,90) and not klaxonne(v,30),"F2 : la distance choisit aussi le véhicule qui klaxonne")
    v.speed = vitesse
    v.attendre(true)
    son._moteurs()
    check(not moteur.playing,"un véhicule hors de la rue est muet")
    v.attendre(false)
    var flotte: Dictionary = world.configuration.data.modules.vehicules.duplicate(true)
    flotte.flotte[0].taxi = not flotte.flotte[0].taxi
    world.traffic.regler(flotte)
    son.avancer(.05)
    await frames(3)
    check(motorises().all(func(x): return x.has_node("Moteur")) and not is_instance_valid(moteur),"flotte refaite : nouveaux moteurs, aucun son orphelin")

func marche_a_pied() -> void:
    a_l_heure(720,"clear")
    son.historique.clear()
    son.reglages.klaxons = 0.0
    son.reglages.motos = 0.0
    for _i in 60:
        await physics_frame
        son.avancer(1.0/60.0)
    check(son.historique.is_empty(),"à l'arrêt : aucun pas")
    Input.action_press("walk_forward")
    var entendu := false
    for _i in 180:
        await physics_frame
        son.avancer(1.0/60.0)
        entendu = entendu or son._semelles.playing
    Input.action_release("walk_forward")
    var n: int = son.historique.count("pas")
    check(n>=8 and n<=14 and entendu,"trois secondes de marche : %d pas, réellement joués" % n)
    son.historique.clear()
    world.switch_person()
    son.avancer(.02)
    son.avancer(.02)
    check(son.historique.is_empty(),"changer de personnage ne fait pas de bruit de pas")
    a_l_heure(780,"rain")
    Input.action_press("walk_back")
    for _i in 120:
        await physics_frame
        son.avancer(1.0/60.0)
    Input.action_release("walk_back")
    check(son.historique.has("pas_mouille") and not son.historique.has("pas"),"sol mouillé : autres pas")

func atelier() -> void:
    var d: Dictionary = world.configuration.data.duplicate(true)
    var volumes := {"general":.4,"circulation":.35,"rue":.25,"meteo":.45,"nature":.15}
    d.modules.sons.merge(volumes,true)
    d.modules.sons.pas = 0.0
    world.apply_configuration(d)
    check(is_equal_approx(niveau_bus("Ambiance"),linear_to_db(.4)),"volume général F2 appliqué")
    check(Ambiance.FAMILLES.keys().all(func(f): return f=="pas" or is_equal_approx(niveau_bus(Ambiance.FAMILLES[f]),linear_to_db(volumes[f]))) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Pas")),"volumes F2 appliqués par famille")
    world.toggle_config_editor()
    ecouter(2)
    var dans := niveau_bus("Ambiance")
    world.close_config_editor()
    ecouter(2)
    check(dans<niveau_bus("Ambiance")-6.0,"son atténué dans l'atelier, puis rétabli")
    d = world.configuration.data.duplicate(true)
    d.modules.sons.attenuer_menus = false
    world.apply_configuration(d)
    world.toggle_config_editor()
    ecouter(2)
    check(is_equal_approx(niveau_bus("Ambiance"),linear_to_db(.4)),"F2 : son maintenu dans l'atelier si on le demande")
    world.close_config_editor()
    d = world.configuration.data.duplicate(true)
    d.modules.sons.actif = false
    world.apply_configuration(d)
    ecouter(1)
    check(son._couches.values().all(func(l): return not l.playing) and motorises().all(func(v): return not v.get_node("Moteur").playing) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambiance")),"son coupé : plus rien ne joue")
    d = world.configuration.data.duplicate(true)
    d.modules.sons.actif = true
    world.apply_configuration(d)
    ecouter(4)
    check(son._couches.ville.playing,"son rétabli sans relancer le jeu")
    d.modules.sons.general = 3.0
    var avant: Dictionary = world.configuration.data.duplicate(true)
    world.apply_configuration(d)
    check(world.configuration.data==avant,"volume hors limites refusé")
    await frames(1)
