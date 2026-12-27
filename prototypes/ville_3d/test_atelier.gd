extends SceneTree
## Atelier F2 étendu (reglages/*.gd) et raccord de l'interface, dans la vraie scène.
const Config = preload("res://game_config.gd")
const Registre = preload("res://reglages/registre.gd")
const Schema = preload("res://reglages/schema.gd")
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

func press(action: StringName) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)

func key(code: int) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = true
    world._unhandled_input(e)

## Ouvre l'atelier, laisse modifier le brouillon, enregistre.
func edit(change: Callable) -> void:
    await press("configure_game")
    var d: Dictionary = world.config_editor.collect()
    change.call(d)
    world.config_editor._remplir(d)
    world.config_editor._submit()
    await frames(2)

func run() -> void:
    settings()
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(10)
    await workshop()
    await situation()
    print("BILAN ATELIER ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func settings() -> void:
    for m in Registre.modules():
        check(Schema.valider(m.schema(),m.defaults()).is_empty() and Schema.normaliser(m.schema(),m.defaults(),{})==Schema.normaliser(m.schema(),m.defaults(),m.defaults()),"réglages par défaut valides : "+m.TITRE)
    var c := Config.new()
    var v2: Dictionary = Config.defaults()
    v2.erase("modules")
    v2.version = 2
    v2.names[1] = "Nom gardé"
    check(c.apply(v2) and c.data.version==3 and c.data.names[1]=="Nom gardé" and c.data.modules==Registre.defaults(),"migration v2 vers v3 sans perte")
    # Vrais fichiers enregistrés par les deux versions 2 qui ont existé.
    var officiel := Config.new()
    check(officiel.load_file("res://profils_anciens/v2_officiel.json") and officiel.data.names[1]=="Nom gardé" and is_equal_approx(officiel.data.weather.wind,.4) and officiel.data.modules==Registre.defaults(),"profil v2 officiel repris")
    var ancien := Config.new()
    check(ancien.load_file("res://profils_anciens/v2_intermediaire.json") and ancien.data.names[1]=="Nom gardé","profil v2 intermédiaire repris")
    var flotte: Array = ancien.data.modules.vehicules.flotte
    check(flotte[1].plaque=="DLA 12 A" and flotte[1].couleur=="#112233" and flotte[1].taxi and not flotte[2].taxi,"plaque, peinture et modèle transférés")
    check(flotte.all(func(v): return is_equal_approx(v.vitesse,36.0) and v.solidite==200) and ancien.data.modules.joueur.champ==80,"vitesse, solidité et champ de vision transférés")
    check(not ancien.data.visuals.has("cars") and not ancien.data.graphics.has("champ"),"anciennes clés retirées")
    var brut: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://profils_anciens/v2_intermediaire.json"))
    brut.visuals.cars[3].plate = brut.visuals.cars[2].plate
    check(ancien.apply(brut) and ancien.data.modules.vehicules.flotte[3].plaque!=ancien.data.modules.vehicules.flotte[2].plaque,"anciennes plaques identiques départagées")
    var d: Dictionary = c.data.duplicate(true)
    d.modules.mission.recompense = 2250
    d.modules.secteurs.coupures.append({"id":"ligne_9","titre":"Travaux","secteur":"bureaux","genre":"road","jour":2,"debut":600,"duree":90,"chaque_semaine":true})
    d.modules.secteurs.coupures.remove_at(0)
    var chemin := "user://vv_atelier_%d.json" % Time.get_ticks_usec()
    var relu := Config.new()
    check(c.apply(d) and c.save_file(chemin) and relu.load_file(chemin) and relu.data==c.data,"ajout, suppression et valeurs relus à l'identique")
    DirAccess.remove_absolute(chemin)
    var avant: Dictionary = c.data.duplicate(true)
    for faux in [["prix négatif",func(x): x.modules.mission.recompense = -5],["couleur invalide",func(x): x.modules.vehicules.flotte[0].couleur = "rouge"],
            ["plaque en double",func(x): x.modules.vehicules.flotte[1].plaque = x.modules.vehicules.flotte[0].plaque],["plaque en double à une espace près",func(x): x.modules.vehicules.flotte[1].plaque = " VV 0001"],["plaque en double à la casse près",func(x): x.modules.vehicules.flotte[1].plaque = "vv 0001"],
            ["heure impossible",func(x): x.modules.secteurs.secteurs[0].ouverture = -1],
            ["fermeture avant ouverture",func(x): x.modules.secteurs.secteurs[0].fermeture = 10],["identifiant en double",func(x): x.modules.passants.personnes[1].id = "joel"],
            ["ronde sans pause",func(x): x.modules.patrouilles.ronde_duree = x.modules.patrouilles.ronde_intervalle],["texte vide",func(x): x.modules.passants.personnes[0].nom = "  "],["type inattendu",func(x): x.modules.tarifs = 12],["flotte vide",func(x): x.modules.vehicules.flotte = []]]:
        var x: Dictionary = avant.duplicate(true)
        faux[1].call(x)
        check(not c.apply(x) and c.data==avant and not c.last_error.is_empty(),"refusé sans changement : "+faux[0])
    var y: Dictionary = avant.duplicate(true)
    y.modules.passants.personnes[3].nom = ""
    c.apply(y)
    check(c.last_error_path==["passants","personnes","claudine","nom"],"la faute désigne son réglage")

func workshop() -> void:
    await press("configure_game")
    var e = world.config_editor
    check(e.visible and Registre.modules().all(func(m): return e.pages.has(m.CLE)),"une page par domaine")
    check(e.pages.keys().all(func(k): return JSON.stringify(e._extrait(e.collect(),k))==JSON.stringify(e._extrait(world.configuration.data,k))) and e.bilan.text.is_empty(),"ouvrir l'atelier ne change rien")
    e.recherche.text = "récompense"
    e._filtrer("récompense")
    check(e.entrees.mission.visible and not e.entrees.vehicules.visible and e.page=="mission","recherche d'un réglage")
    # Rétablir une page garde les saisies des autres, même invalides.
    e.recherche.text = ""
    e._filtrer("")
    e.event_fields[0].start.text = "99:99"
    e.name_fields[0].text = ""
    e.duration_fields.day_minutes.value = 90
    e.montrer("temps")
    e._retablir_page()
    check(e.duration_fields.day_minutes.value==60 and e.page=="temps" and e.event_fields[0].start.text=="99:99" and e.name_fields[0].text.is_empty(),"rétablir une page ne touche pas aux autres")
    e.montrer("vehicules")
    var avant_retour: int = e.collect().modules.vehicules.flotte.size()
    e._retablir_page()
    check(avant_retour==Config.defaults().modules.vehicules.flotte.size() and JSON.stringify(e._extrait(e.collect(),"vehicules"))==JSON.stringify(e._extrait(Config.defaults(),"vehicules")) and e.collect().events[0].start<0,"page de module rétablie seule")
    world.close_config_editor()
    var passant: CharacterBody3D = world.pedestrians.par_id.joel
    var lieu: Vector3 = passant.position
    var voitures: Array = world.traffic.vehicles.duplicate()
    await edit(func(d):
        d.modules.passants.personnes[0].nom = "Didier"
        d.modules.passants.personnes[0].haut = "#112233"
        d.modules.passants.personnes[0].reponse = "On dit quoi ?"
        d.modules.mission.recompense = 2250
        d.modules.mission.contact = "Clarisse"
        d.modules.joueur.course = 7.0
        d.modules.joueur.champ = 82
        d.modules.vehicules.flotte[0].vitesse = 18.0
        d.modules.vehicules.flotte[0].solidite = 200
        d.modules.tarifs.niveau_general = 2.0
        d.modules.secteurs.coupures.append({"id":"ligne_9","titre":"Panne","secteur":"commerces","genre":"power","jour":0,"debut":600,"duree":600,"chaque_semaine":true}))
    check(not e.visible,"brouillon valide enregistré "+e.feedback.text)
    check(world.pedestrians.par_id.joel==passant and passant.identity=="Didier" and passant.position.distance_to(lieu)<1.0 and passant._materials.has("112233ff_0.86"),"passant renommé et rhabillé sur place")
    check(world.pedestrians._replies[passant]=="On dit quoi ?","réplique modifiée")
    check(world.actor().course==7.0 and is_equal_approx(world.camera.fov,82.0),"déplacement et caméra modifiés")
    check(world.traffic.vehicles==voitures and world.traffic.reglages.flotte[0].vitesse==18.0,"caractéristiques changées sans refaire la flotte")
    var car = world.traffic.vehicles[0]
    car.register_contact(Vector3(0,.7,2.1),.5)
    check(is_equal_approx(car.damage.level(&"front"),.155),"carrosserie deux fois plus solide")
    check(world.residents.pricing.ride("bus","akwa","deido",720).prix==750,"niveau général des prix appliqué")
    var cond = world.conditions
    check(cond.event_end("commerces","power",1440*7+660)==1440*7+1200 and not cond.active("commerces","power",1440*8+660),"coupure hebdomadaire ajoutée")
    check(world.message_label.text.contains("Béa") and world.contact_label.text=="Clarisse","contact de mission modifié")
    await edit(func(d):
        d.modules.vehicules.flotte.append({"id":"ligne_7","plaque":"VV 0077","couleur":"#22aa66","taxi":true,"sens":"nord","vitesse":25.0,"reprise":2.0,"freinage":5.0,"solidite":100})
        d.modules.vehicules.flotte.remove_at(5))
    check(world.traffic.vehicles.size()==world.traffic.reglages.flotte.size() and world.traffic.vehicles[-1].plate_id=="VV 0077","véhicule ajouté, véhicule retiré")
    await frames(60)
    check(world.traffic.vehicles.all(func(v): return absf(v.position.z)<=83.0),"nouvelle flotte en circulation")
    # Un habitant sur la chaussée compte aussi quand la flotte est refaite.
    var habitant: CharacterBody3D = world.residents.people[0]
    habitant.position = Vector3(-2.15,habitant.position.y,-61)
    var occupee: float = habitant.position.z
    await edit(func(d): d.modules.vehicules.flotte[0].plaque = "VV 0099")
    check(world.traffic.vehicles.all(func(v): return absf(v.position.x+2.15)>1.6 or absf(v.position.z-occupee)>4.0),"aucun véhicule posé sur un habitant")
    # Caractère d'un modèle : la page F2 agit sur les véhicules en train de rouler.
    var berlines: Array = world.traffic.vehicles.filter(func(v): return v.genre=="voiture" and not v.is_taxi)
    var pointe := func(images: int) -> float:
        var maxi := 0.0
        for _i in images:
            await physics_frame
            maxi = maxf(maxi,berlines.map(func(v): return v.speed).max())
        return maxi
    var libre: float = await pointe.call(180)
    var roulantes: Array = world.traffic.vehicles.duplicate()
    await edit(func(d):
        for l in d.modules.modeles_vehicules.modeles:
            if l.id=="berline":
                l.merge({"vitesse":25,"solidite":200},true))
    await pointe.call(180)   # le temps de ralentir
    var bride: float = await pointe.call(180)
    check(world.traffic.vehicles==roulantes and libre>4.0 and bride>.5 and bride<=30.6*.25/3.6+.01 and berlines.all(func(v): return is_equal_approx(v.solidite,2.0)),"caractère d'un modèle appliqué aux véhicules qui roulent")
    # Même garantie pour un agent de patrouille, puis pour une voie saturée d'agents.
    habitant.position = Vector3(7.5,habitant.position.y,-61)
    world.patrol._enter(world.actor().global_position)
    var agent: CharacterBody3D = world.patrol.people[0]
    agent.position = Vector3(-2.15,.12,-61)
    world.configuration.data.modules.vehicules.flotte[0].plaque = "VV 0098"
    world.apply_modules()
    check(world.traffic.vehicles.all(func(v): return v.en_attente or absf(v.position.x-agent.position.x)>1.6 or absf(v.position.z-agent.position.z)>4.0),"aucun véhicule posé sur un agent de patrouille")
    for i in 41:
        world.patrol._enter(world.actor().global_position)
        world.patrol.people[-1].position = Vector3(-2.15,.12,-82.0+i*4.0)
    world.configuration.data.modules.vehicules.flotte[0].plaque = "VV 0097"
    world.apply_modules()
    var voie: Array = world.traffic.vehicles.filter(func(v): return absf(v.position.x+2.15)<.5)
    var autre: Array = world.traffic.vehicles.filter(func(v): return absf(v.position.x+2.15)>=.5)
    check(not voie.is_empty() and voie.all(func(v): return v.en_attente) and autre.any(func(v): return not v.en_attente),"voie occupée par des agents : les véhicules attendent, l'autre voie roule")
    for a in world.patrol.agents.duplicate():
        world.patrol._leave(a)
    # Les tests tournent sans profil : rien n'a été écrit chez le joueur.
    await edit(func(d): d.modules = Registre.defaults())

func situation() -> void:
    var ui = world.ui
    world.update_hud()
    check(ui.etat.lire("police").niveau==0 and ui.etat.lire("population").niveau==0 and ui.etat.lire("argent").poche==0,"partie neuve : rien à signaler, rien d'inventé")
    var ici: Vector2 = ui.etat.lire("position")
    var minute: int = world.game_minute()
    world.standing.population.stir("akwa",3,"degradation",minute)
    world.update_hud()
    check(ui.etat.lire("population").niveau==3 and ui.etat.lire("police").niveau==0,"la rue réagit, la police ne sait rien")
    world.standing.police.report("degradation",2,-1,minute,10)
    world.update_hud()
    check(ui.etat.lire("police").alerte_dans_min>=0 and ui.etat.lire("police").niveau==0,"appel en cours visible avant la police")
    world.standing.police.escalate(4,minute,"menace_armee")
    world.standing.police.level = 5
    world.update_hud()
    check(ui.etat.lire("police").niveau==5 and ui.etat.lire("police").zone is Vector2,"recherche maximale et zone de recherche")
    var zone: Vector2 = ui.etat.lire("police").zone
    world.actor().position.z += 8.0
    await frames(3)
    check(ui.etat.lire("police").zone==zone and ui.etat.lire("position").distance_to(ici)>5.0,"la zone reste où l'on t'a vu")
    # Le carnet ne met pas le monde en pause et ne fait pas marcher le personnage.
    key(KEY_B)
    var temps: float = world.time_elapsed
    var place: Vector3 = world.actor().position
    Input.action_press("walk_forward")
    await frames(30)
    Input.action_release("walk_forward")
    check(ui.nom_ecran=="Carnet" and world.time_elapsed>temps and world.actor().position.distance_to(place)<.3,"carnet ouvert : le monde continue, le personnage attend")
    key(KEY_D)
    check(ui.ecran.page.vue=="situation" and ui.etat.lire("demarches").size()>0,"démarches proposées")
    # Même au maximum et sans argent, un chemin existe jusqu'au calme.
    var pas := 0
    while world.standing.police.level>0 and pas<8:
        pas += 1
        if ui.ecran==null:
            key(KEY_B)
            key(KEY_D)
        world.update_hud()
        var liste: Array = ui.etat.lire("demarches")
        var choix := liste.find_custom(func(d): return d.possible)
        if choix<0:
            world.clock_anchor_minute += 60
            await frames(3)
            continue
        ui.ecran.page.choix = choix
        var h: int = world.game_minute()
        key(KEY_SPACE)
        check(world.game_minute()>h,"démarche %d : le temps passe, niveau %d" % [pas,world.standing.police.level])
        await frames(2)
    check(world.standing.police.level==0 and world.poche(world.player_index)==0,"retour à la normale depuis le niveau 5, sans argent")
    key(KEY_ESCAPE)
    await press("switch_person")
    check(ui.etat.lire("police").niveau==0 and ui.etat.lire("nom")==world.actor().identity,"chaque protagoniste a sa situation")
    key(KEY_M)
    await frames(2)
    check(ui.nom_ecran=="Carte" and ui.etat.lire("trajet").moyens.size()==3,"carte : prix calculés par le jeu")
    await press("configure_game")
    check(ui.ecran==null and not ui.visible and world.config_editor.is_visible_in_tree(),"F2 ferme le menu et passe devant")
    world.close_config_editor()
    check(ui.visible and not world.menu_open,"retour à la rue")
