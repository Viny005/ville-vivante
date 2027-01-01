extends SceneTree
## Modèles détaillés : contenu des GLB, branchement au jeu et réglages F2.
const Personnage = preload("res://personnage_realiste.gd")
const Vehicule = preload("res://vehicule_realiste.gd")
const Visuels = preload("res://reglages_visuels.gd")
const Config = preload("res://game_config.gd")
const ANIMATIONS := ["Marche_1m05","Marche_1m40","Trot_3m20","Course_5m60","Marche_blesse","Repos","Conversation",
    "Salut","Telephone_main_droite","Danse","Conduite_voiture","Conduite_moto","Nage_crawl","Escalade",
    "Chute_arriere","Se_relever","Besoin_de_secours","Impact_leger","Conduite_velo","Marche_charge_tete",
    "Appel_telephone","Negociation","Rire","Assis","S_asseoir","Reparer","Pousser",
    "Passager_moto","Arret_moto","Arret_velo"]
var passed := 0
var failed := 0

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

func run() -> void:
    for modele: String in Visuels.ADULTES.keys()+Visuels.AGENTS.keys()+Visuels.HABITANTS.keys():
        var essai: Node3D = Personnage.new()
        root.add_child(essai)
        var complet: bool = Personnage.disponible(modele) and essai.installer(modele)
        if complet:
            for nom in ANIMATIONS:
                complet = complet and essai.lecteur.has_animation(nom)
            complet = complet and essai._visages.size()>=3 and essai.squelette.find_bone("hand_r")>=0 and essai.bras_telephone._poses.size()>=15
        check(complet,"modèle humain complet : "+modele)
        if modele in Visuels.AGENTS:
            var pieces := ["insigne","cocarde","matricule","ecusson_l","ecusson_r","casquette","ceinturon"].filter(func(nom):
                return essai.squelette.find_children("*_"+{"casquette":"calotte"}.get(nom,nom)+"*","MeshInstance3D",true,false).is_empty())
            check(pieces.is_empty(),"uniforme et insigne fictifs complets : "+modele)
        essai.free()
    test_vehicules()
    test_reglages()
    await test_monde()
    print("RÉSULTAT • ",passed," réussis, ",failed," échecs")
    quit(1 if failed>0 else 0)

func test_vehicules() -> void:
    for modele: String in Visuels.VEHICULES:
        var essai: Node3D = Vehicule.new()
        root.add_child(essai)
        check(essai.installer(modele,Color("#7a1f2b"),"VV 0007"),"véhicule détaillé : "+modele)
        var deux_roues: bool = essai.genre in ["moto_taxi","velo"]
        check(essai._roues.size()==(2 if deux_roues else 4) and essai._stop!=null and (essai._phare!=null or modele=="velo"),"roues et feux : "+modele)
        check(essai.asseoir("passant_joel") and essai.conducteur.lecteur.current_animation==essai.gabarit.pose,"conducteur dans la bonne pose : "+modele)
        if essai.gabarit.has("plafond"):
            check(essai._place.y+essai.conducteur.hauteur_tete()<=essai.gabarit.plafond+.01,"tête du conducteur sous le toit : "+modele)
        if modele=="velo":
            essai.rouler(Vehicule.Gabarits.DEVELOPPEMENT_VELO*.25)
            check(is_equal_approx(essai.piece("pedalier").rotation.x,TAU*.25) and absf(essai.conducteur.lecteur.current_animation_position-.3)<.01,"jambes et pédalier synchronisés")
        if not deux_roues:
            var arriere: bool = essai.piece("lunette")!=null
            essai.appliquer_degats(&"front",.4)
            check(not essai.vitre_cassee(&"front") and essai.piece("parebrise").material_override==null,"pare-brise intact sous le seuil : "+modele)
            essai.appliquer_degats(&"front",.9)
            check(essai.piece("parebrise").material_override!=null and (not arriere or essai.piece("lunette").material_override==null),"bris localisé : "+modele)
            essai.regler_feux(false,true)
            check(essai._phare.emission_energy_multiplier==0.0 and not essai._faisceau.visible,"phares éteints après un choc avant : "+modele)
            essai.appliquer_degats(&"front",0.0)
            check(essai.piece("parebrise").material_override==null,"réparation visible : "+modele)
        essai.appliquer_degats(&"right",.5)
        check(essai._peintures.size()>0 and essai._peintures[0].material_overlay!=null,"rayures visibles : "+modele)
        essai.appliquer_degats(&"right",0.0)
        check(essai._peintures[0].material_overlay==null,"rayures effacées après réparation : "+modele)
        essai.signaler_panne(true,true)
        essai.descendre(Vector3(-1.5,0,0),0.0,&"Appel_telephone",true)
        check(essai._triangle.visible and essai._fumee.emitting and essai.conducteur.telephone.visible,"panne signalée : "+modele)
        essai.signaler_panne(false,false)
        essai.remonter()
        check(not essai._triangle.visible and essai.conducteur.position==essai._place,"conducteur remonté : "+modele)
        if modele=="moto_taxi":
            check(essai.prendre_passager("passante_estelle") and essai.passager.lecteur.current_animation==&"Passager_moto","client à l'arrière de la moto-taxi")
        if modele!="velo":
            essai.regler_feux(false,true)
            check(essai._faisceau.visible,"faisceau de nuit : "+modele)
        essai.free()

func test_reglages() -> void:
    var config := Config.new()
    var ancien := config.data.duplicate(true)
    ancien.erase("visuals")
    check(config.apply(ancien) and config.data.visuals==Visuels.defaults(),"ancien profil complété sans perte")
    var brouillon := config.data.duplicate(true)
    brouillon.modules.vehicules.flotte[1].plaque = "DLA 12 A"
    check(config.apply(brouillon) and config.data.modules.vehicules.flotte[1].plaque=="DLA 12 A","plaque fictive modifiable")
    brouillon = config.data.duplicate(true)
    brouillon.modules.vehicules.flotte[1].erase("modele")
    check(config.apply(brouillon) and config.data.modules.vehicules.flotte[1].modele=="voiture","ancienne flotte sans genre acceptée")
    brouillon.modules.vehicules.flotte[1].modele = "avion"
    check(not config.apply(brouillon),"genre de véhicule inconnu refusé")
    var valide := config.data.duplicate(true)
    for cas in [["distance",-1],["glass_threshold",2],["protagonists",["maya","idriss","junior_ecolier"]],["people","oui"]]:
        brouillon = valide.duplicate(true)
        brouillon.visuals[cas[0]] = cas[1]
        check(not config.apply(brouillon) and config.data==valide,"réglage invalide refusé : "+cas[0])
    brouillon = valide.duplicate(true)
    brouillon.modules.vehicules.flotte[0].plaque = "ÉCOLE"
    check(not config.apply(brouillon),"plaque avec accent refusée")

func test_monde() -> void:
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(3)
    var maya = world.actor()
    check(maya.realiste!=null and maya.realiste.visible and not maya.hips.visible,"protagoniste affiché avec le modèle détaillé")
    # Le monde conduit aussi le protagoniste ; le suspendre pendant la mesure.
    world.set_physics_process(false)
    var allure := {}
    for cas in [["walk",false,&"Trot_3m20"],["run",true,&"Course_5m60"]]:
        for _i in 40:
            await physics_frame
            maya.drive(Vector2(0,1),0.0,cas[1],1.0/60.0,false)
        allure[cas[0]] = maya.realiste.lecteur.current_animation==cas[2]
    check(allure.walk and allure.run,"allure choisie selon la vitesse")
    maya.apply_incident(3)
    maya.drive(Vector2.ZERO,0.0,false,1.0/60.0,false)
    check(maya.realiste.lecteur.current_animation==&"Besoin_de_secours","besoin de secours visible")
    maya.condition.receive_care()
    maya.drive(Vector2.ZERO,0.0,false,1.0/60.0,true)
    check(maya.realiste.telephone.visible and maya.realiste.bras_telephone.cible==1.0,"téléphone tenu en main")
    var car = world.traffic.vehicles[0]
    check(car.realiste!=null and car.realiste.conducteur!=null and car.realiste.scale==Vector3.ONE,"taxi détaillé avec conducteur")
    car.apply_impact(Vector3(0,.6,2.1),1.0)
    check(car.realiste.niveaux[&"front"]>.5,"les dégâts du jeu déforment le modèle détaillé")
    car.repair_damage()
    check(car.realiste.niveaux[&"front"]==0.0,"la réparation du jeu restaure le modèle détaillé")
    car.position = maya.position+Vector3(0,0,70)
    world.update_detail()
    check(not car.realiste.visible,"silhouette simple au loin")
    var passant = world.pedestrians.people[0]
    passant.global_position = maya.global_position+Vector3(0,0,-1.8)
    passant.montrer_detail(true)
    world.croiser_regards()
    check(maya.realiste.regard.cible!=null and passant.realiste.regard.cible!=null,"regards croisés entre personnes proches")
    var assis = world.pedestrians.par_id.nadine
    assis.montrer_detail(true)
    var porteuse = world.pedestrians.par_id.claudine
    porteuse.montrer_detail(true)
    for _i in 5:
        await physics_frame
        world.pedestrians.tick(1.0/60.0)
    check(assis.realiste.lecteur.current_animation==&"Assis" and assis.realiste.tabouret.visible,"conversation assise sur un tabouret")
    check(porteuse.realiste.bassine!=null and porteuse.realiste.bassine.visible,"bassine portée sur la tête")
    world.toggle_config_editor()
    world.config_editor.visual_fields.people.button_pressed = false
    var choix: Dictionary = world.config_editor.collect()
    choix.modules.vehicules.flotte[1].vitesse = 36.0
    choix.modules.vehicules.flotte[1].plaque = "VV 777"
    world.apply_configuration(choix)
    check(maya.realiste==null and maya.hips.visible,"retour aux silhouettes depuis l'atelier F2")
    var voiture = world.traffic.vehicles[1]
    check(is_equal_approx(world.traffic.reglages.flotte[1].vitesse,36.0) and voiture.plate_labels[0].text=="VV 777","vitesse et plaque modifiées depuis l'atelier")
    check(voiture.realiste!=null and world.traffic.vehicles.size()==world.traffic.reglages.flotte.size(),"nouvelle flotte habillée avec les modèles détaillés")
    # Matières détaillées : posées sur chaque personnage, dosées et coupées depuis F2.
    var Matieres = preload("res://apparence/matieres.gd")
    var apparence: Dictionary = Matieres.Reglages.defaults()
    var portees := func(corps: Node3D) -> Dictionary:
        var vues := {}
        for maille: MeshInstance3D in corps.find_children("*","MeshInstance3D",true,false):
            for i in maille.get_surface_override_material_count():
                var m := maille.get_surface_override_material(i) as ShaderMaterial
                if m!=null:
                    vues[m.shader] = m
        return vues
    maya = world.characters[0]
    maya.habiller("maya")
    var vues: Dictionary = portees.call(maya.realiste)
    check([Matieres.PEAU,Matieres.OEIL,Matieres.CHEVEUX,Matieres.TISSU].all(func(s): return vues.has(s)),"peau, yeux, sourcils et tissu détaillés")
    var Cast = preload("res://residents/street_cast.gd")
    var qui := func(corps: String, age: int) -> String: return Cast.modele_pour({"id":1,"corps":corps,"age":age,"niveau":1,"mineur":age<18})
    check([qui.call("f",10),qui.call("h",10),qui.call("f",16),qui.call("h",16),qui.call("f",70)]==["mireille_ecoliere","junior_ecolier","lyceenne_aicha","lyceen_boris","mami_rose"],"un modèle de son âge pour chaque habitant")
    var jumeaux: Array = []
    for i in 3:
        var p: Node3D = preload("res://personnage_realiste.gd").new()
        world.add_child(p)
        p.installer("lyceen_boris" if i==2 else "passant_joel")
        p.varier(5+i)
        jumeaux.append(p)
    var vu := func(p: Node3D, quoi: StringName) -> float: return p.squelette.find_children("*","MeshInstance3D",true,false)[0].get_instance_shader_parameter(quoi)
    check(vu.call(jumeaux[0],&"virage")!=vu.call(jumeaux[1],&"virage") and jumeaux[0].scale!=jumeaux[1].scale,"deux habitants du même modèle se distinguent")
    check([vu.call(jumeaux[2],&"virage"),vu.call(jumeaux[2],&"passe"),vu.call(jumeaux[2],&"clarte")]==[0.0,0.0,1.0],"l'uniforme scolaire garde ses couleurs")
    check([13,14].map(func(a): return qui.call("f",a))==["mireille_ecoliere","lyceenne_aicha"] and [61,62].map(func(a): return qui.call("f",a))==["ngo_vendeuse","mami_rose"],"âges limites entre deux modèles")
    # Par le vrai chemin : deux habitants incarnés dans la rue, puis un enfant.
    var rue = world.residents
    rue.habiller(true)
    var choisis: Array = []
    var petit := -1
    for id in rue.sim.size():
        var r: Dictionary = rue.sim.resident(id)
        if not r.mineur and choisis.size()<2 and (choisis.is_empty() or Cast.modele_pour(r)==Cast.modele_pour(rue.sim.resident(choisis[0]))):
            choisis.append(id)
        elif r.mineur and int(r.age)<=8 and petit<0:
            petit = id
    var corps: Array = []
    for id in choisis+[petit]:
        if not rue.cast.has(id):
            var etat: Dictionary = rue.sim.state_at(id,world.game_minute())
            etat.merge({"id":id,"activite":"trajet","pose":"aucune","dehors":true,"lieu":"akwa/rue/1","avec":[],"raison":""},true)
            rue._present[id] = etat
            rue._embody(id,true)
        corps.append(rue.cast[id].body)
    check(vu.call(corps[0].realiste,&"virage")!=vu.call(corps[1].realiste,&"virage") and vu.call(corps[0].realiste,&"carnation")!=vu.call(corps[1].realiste,&"carnation") and corps[0].realiste.scale!=corps[1].realiste.scale,"deux habitants de la rue, même modèle, apparences différentes")
    check(corps[2].realiste.scale.y<.95,"un jeune enfant est plus petit que le modèle de son âge")
    var cadences: Array = []
    for echelle in [1.0,.8]:
        jumeaux[0].scale = Vector3.ONE*echelle
        jumeaux[0].suivre(1.05,&"",false,false,false)
        cadences.append(jumeaux[0].lecteur.speed_scale)
    check(is_equal_approx(cadences[1],cadences[0]/.8),"une personne plus petite fait des pas plus rapides")
    jumeaux[0].varier(5)
    var pareils: Dictionary = Matieres.Reglages.defaults()
    pareils.variete = 0.0
    Matieres.regler(pareils,world.get_tree())
    check(vu.call(corps[0].realiste,&"virage")==0.0 and vu.call(corps[0].realiste,&"carnation")==1.0 and corps[0].realiste.scale.is_equal_approx(Vector3.ONE*corps[0].stature),"différences coupées aussitôt depuis les réglages")
    Matieres.regler(Matieres.Reglages.defaults(),world.get_tree())
    check(vu.call(corps[0].realiste,&"virage")!=0.0,"différences remises aussitôt")
    # Deux amis qui se croisent se parlent l'un à l'autre, et pas au passant voisin.
    corps[1].position = corps[0].position+Vector3(0,0,1.4)
    for i in 2:
        rue._react(choisis[i],"discuter",9.0,corps[1-i].global_position)
        rue.cast[choisis[i]].ami = choisis[1-i]
    for _k in 2:
        for i in 2:
            corps[i].montrer_detail(true)
            rue._drive(choisis[i],1.0/60.0,Vector3.INF)
    check(corps[0].interlocuteur==corps[1] and corps[0].realiste.partenaire==corps[1].realiste and corps[0].realiste.a_la_parole()!=corps[1].realiste.a_la_parole(),"deux amis croisés dans la rue se répondent")
    var bouches: Array = [jumeaux[0],jumeaux[1]]
    bouches[1].position = Vector3(1.2,0,0)
    var instants := range(0,44).map(func(i): return i*.5)   # 22 s, soit quatre tours
    var parole := func() -> Array: return instants.map(func(t): return [bouches[0].a_la_parole(t),bouches[1].a_la_parole(t)])
    for i in 2:
        bouches[i].partenaire = bouches[1-i]
        bouches[i].suivre(0.0,&"Conversation",false,false,false)
        # Un tiers plus proche attire le regard : les rôles n'en dépendent pas.
        bouches[i].regarder(Vector3(.3+i,1.6,.4))
    var roles: Array = parole.call()
    check(roles.all(func(r): return r[0]!=r[1]) and [true,false] in roles and [false,true] in roles,"chacun parle à son tour, même quand un tiers est plus proche")
    for i in 2:
        bouches[i].suivre(0.0,&"Conversation",false,false,false)
    var muet: Node3D = bouches[0] if not bouches[0].a_la_parole() else bouches[1]
    check(muet._demande==&"Repos" and muet._ecoute>0.0 and bouches.filter(func(b): return b._demande==&"Conversation").size()==1,"celui qui écoute repose ses mains et réagit")
    bouches[1].suivre(0.0,&"Repos",false,false,false)
    check(parole.call().all(func(r): return r[0]),"face à quelqu'un qui ne converse pas, la personne garde la parole")
    bouches[0].suivre(0.0,&"Repos",false,false,true)
    bouches[0].regarder(Vector3(9,1,9))
    check(bouches[0].regard.cible.distance_to(bouches[0].global_position)<2.0,"téléphone en main, le regard descend vers l'écran")
    bouches[0].suivre(0.0,&"Repos",false,true,true)
    bouches[0].regarder(Vector3(9,1,9))
    check(bouches[0].regard.cible==Vector3(9,1,9),"en attente de secours, le regard quitte l'écran")
    for p in jumeaux:
        p.free()
    # Eau sur la peau : chaleur, effort et pluie, puis séchage.
    var peau: Node3D = preload("res://personnage_realiste.gd").new()
    world.add_child(peau)
    peau.installer("passant_joel")
    var vivre := func(secondes: int, allure: float, chaleur: float, pluie: float) -> float:
        for _s in secondes*4:
            peau.transpirer(.25,allure,chaleur,pluie)
        return peau.moiteur
    var frais: float = vivre.call(5,0.0,.35,0.0)
    var chaud: float = vivre.call(5,0.0,1.0,0.0)
    check(frais>0.0 and chaud>frais+.1 and chaud<.4,"à 14 h la peau brille plus que la nuit, sans gouttes")
    var course: float = vivre.call(30,4.0,1.0,0.0)
    check(course>.8 and is_equal_approx(peau._peaux[0].get_instance_shader_parameter(&"moiteur"),course),"une course fait transpirer, et la matière le montre")
    check(vivre.call(20,1.05,1.0,0.0)>chaud+.3 and absf(vivre.call(180,1.05,1.0,0.0)-chaud)<.02,"la sueur sèche peu à peu en marchant")
    check(vivre.call(20,0.0,.35,1.0)>.8 and vivre.call(60,0.0,.35,0.0)>.4 and absf(vivre.call(200,0.0,.35,0.0)-frais)<.02,"la pluie mouille vite et sèche lentement")
    var au_sec: Dictionary = Matieres.Reglages.defaults()
    au_sec.moiteur = 0.0
    Matieres.regler(au_sec,world.get_tree())
    check(vivre.call(1,4.0,1.0,1.0)==0.0 and peau._peaux[0].get_instance_shader_parameter(&"moiteur")==0.0,"sueur coupée depuis les réglages")
    Matieres.regler(Matieres.Reglages.defaults(),world.get_tree())
    peau.free()
    var abritee = world.characters[0]
    abritee.montrer_detail(true)
    abritee.velocity = Vector3.ZERO
    abritee.a_l_abri = true
    for _s in 80:
        abritee.transpirer(.25,.35,1.0)
    var sous_abri: float = abritee.realiste.moiteur
    abritee.a_l_abri = false
    for _s in 80:
        abritee.transpirer(.25,.35,1.0)
    check(sous_abri<.4 and abritee.realiste.moiteur>.8,"sous un parapluie, la pluie ne mouille pas")
    var barbu: Node3D = preload("res://personnage_realiste.gd").new()
    world.add_child(barbu)
    barbu.installer("idriss")
    var bornes := func() -> Array:
        var pres := barbu.find_children("*_barbe","MeshInstance3D",true,false)
        var loin := barbu.find_children("*_barbe_loin","MeshInstance3D",true,false)
        return [pres[0].visibility_range_end,loin[0].visibility_range_begin] if pres.size()==1 and loin.size()==1 else []
    check(bornes.call()==[8.0,8.0],"de loin, une barbe allégée remplace la barbe complète")
    apparence.distance_details = 12.0
    apparence.distance_figure = 30.0
    Matieres.regler(apparence,world.get_tree())
    check(bornes.call()==[12.0,12.0],"distance des détails réglable dans F2")
    barbu.free()
    apparence.grain_peau = 1.5
    Matieres.regler(apparence,world.get_tree())
    check(is_equal_approx(vues[Matieres.PEAU].get_shader_parameter("grain"),1.5),"grain de peau réglable")
    # Chaque matière reçoit ses images et chaque réglage arrive par le vrai chemin de F2.
    var images := {Matieres.PEAU:["couleur","relief","orm","pores","gouttes"],Matieres.OEIL:["couleur"],Matieres.CHEVEUX:["couleur"],Matieres.TISSU:["couleur","relief","trame"]}
    for shader: Shader in images:
        check(images[shader].all(func(i): return vues[shader].get_shader_parameter(i) is Texture2D),"%s : toutes les images transmises" % shader.resource_path.get_file())
    var cornee: ShaderMaterial = vues[Matieres.OEIL].next_pass
    check(cornee!=null and cornee.shader==Matieres.CORNEE and cornee.get_shader_parameter("couleur") is Texture2D,"cornée posée sur l'œil")
    var f2 := func(voulu: Dictionary) -> void:
        var profil: Dictionary = world.configuration.data.duplicate(true)
        profil.visuals.people = true
        profil.modules.apparence.merge(voulu,true)
        world.apply_configuration(profil)
    var lus := func() -> Array:
        return [vues[Matieres.PEAU].get_shader_parameter("grain"),vues[Matieres.PEAU].get_shader_parameter("brillance"),vues[Matieres.OEIL].get_shader_parameter("eclat"),
            cornee.get_shader_parameter("eclat"),vues[Matieres.CHEVEUX].get_shader_parameter("eclat"),vues[Matieres.TISSU].get_shader_parameter("grain")]
    f2.call({"grain_peau":.3,"brillance_peau":.4,"eclat_yeux":.5,"eclat_cheveux":.6,"grain_tissu":.7,"distance_details":17.0,"distance_figure":30.0})
    var attendus := [.3,.4,.5,.5,.6,.7]
    check(range(6).all(func(i): return is_equal_approx(lus.call()[i],attendus[i])),"les cinq dosages de F2 arrivent aux matières, cornée comprise")
    for piece in ["_teeth_base","_tongue01","_eyelashes"]:
        var mailles: Array = maya.realiste.find_children("*"+piece+"*","MeshInstance3D",true,false)
        check(not mailles.is_empty() and mailles.all(func(m): return is_equal_approx(m.visibility_range_end,17.0)),"%s : invisible au-delà de la distance choisie dans F2" % piece)
    f2.call({"actif":false})
    check(portees.call(maya.realiste).is_empty(),"matières détaillées coupées depuis F2")
    f2.call(Matieres.Reglages.defaults())
    check(portees.call(maya.realiste).size()==vues.size(),"matières détaillées remises depuis F2")
    var afro := StandardMaterial3D.new()
    afro.resource_name = "essai_afro_cheveux"
    check(Matieres._pour(afro)==null,"les coques des cheveux crépus gardent leur matière d'origine")
    # Boucles de près, coques de loin : jamais les deux, jamais aucune.
    var sans := []
    for modele: String in Visuels.ADULTES.keys()+Visuels.HABITANTS.keys():
        var essai: Node3D = Personnage.new()
        root.add_child(essai)
        essai.installer(modele)
        var mailles := essai.find_children("*","MeshInstance3D",true,false).filter(func(m): return String(m.name).ends_with("_afro") or String(m.name).ends_with("_nattes"))
        var boucles := essai.find_child("Boucles",true,false) as MultiMeshInstance3D
        if not mailles.is_empty():
            var coque: MeshInstance3D = mailles[0]
            var crepu := String(coque.name).ends_with("_afro")
            var bien: bool = boucles!=null and boucles.get_parent().bone_name=="head" and boucles.multimesh.instance_count>=4000
            if bien:
                # Mêmes places que la coiffure d'origine, à deux centimètres près.
                var pose: Transform3D = essai.squelette.get_bone_global_rest(essai.squelette.find_bone("head"))*boucles.transform
                var tete := coque.mesh.get_aabb().grow(.02)
                var donnees := boucles.multimesh.buffer
                for i in range(0,donnees.size(),16):
                    bien = bien and tete.has_point(pose*Vector3(donnees[i+3],donnees[i+7],donnees[i+11]))
                bien = bien and is_equal_approx(boucles.visibility_range_end,Matieres.valeurs.distance_details)
                bien = bien and is_equal_approx(coque.visibility_range_begin,Matieres.valeurs.distance_details if crepu else 0.0)
                f2.call({"actif":false})
                bien = bien and not boucles.visible and coque.visibility_range_begin==0.0
                f2.call(Matieres.Reglages.defaults())
                bien = bien and boucles.visible and essai.find_children("Boucles","",true,false).size()==1
            if not bien:
                sans.append(modele)
        essai.free()
    # Chaque chevelure a son ombre : pleine au sommet du crâne, nulle au bout des doigts.
    var mal_ombres := []
    for fichier in DirAccess.get_files_at("res://modeles/coiffures"):
        var nom_coiffe := fichier.trim_suffix(".remap").get_basename()
        if nom_coiffe.ends_with("_ombre"):
            continue
        var porteur: Node3D = Personnage.new()
        root.add_child(porteur)
        porteur.installer(nom_coiffe)
        var corps_nu: MeshInstance3D = porteur.find_children(nom_coiffe+"_corps","MeshInstance3D",true,false)[0]
        var voile: Texture2D = (corps_nu.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("ombre_cheveux")
        var juste := voile!=null
        if juste:
            var points: Array = corps_nu.mesh.surface_get_arrays(0)
            var sommets: PackedVector3Array = points[Mesh.ARRAY_VERTEX]
            var plan: PackedVector2Array = points[Mesh.ARRAY_TEX_UV]
            var dessin := voile.get_image()
            var haut := 0
            var bout := 0
            for i in sommets.size():
                if sommets[i].y>sommets[haut].y:
                    haut = i
                if absf(sommets[i].x)>absf(sommets[bout].x):
                    bout = i
            var ton := func(i: int) -> float: return dessin.get_pixelv(Vector2i((plan[i]*Vector2(dessin.get_size())).clamp(Vector2.ZERO,Vector2(dessin.get_size()-Vector2i.ONE)))).r
            juste = ton.call(haut)>.4 and ton.call(bout)==0.0
        if not juste:
            mal_ombres.append(nom_coiffe)
        porteur.free()
    check(mal_ombres.is_empty(),"les cheveux ombrent la peau du crâne et rien d'autre "+str(mal_ombres))
    # Compatibility reçoit des couleurs déjà converties pour l'écran : sans conversion, costumes et peaux y changent de teinte.
    check([Matieres.PEAU,Matieres.TISSU,Matieres.FIGURE,Matieres.OEIL].all(func(s): return "couleurs.gdshaderinc" in s.code and s.code.count("OUTPUT_IS_SRGB")>=2),"peau, tissu, yeux et figure éloignée : mêmes couleurs dans les deux rendus")
    check(sans.is_empty(),"cheveux crépus et nattes : boucles posées sur le crâne, relais au loin et retour depuis F2 "+str(sans))
    # Les nattes suivent le crâne puis pendent : aucune arche dressée au sommet.
    var dressees := []
    for modele: String in ["maya","passante_estelle","passante_sandrine","mireille_ecoliere","lyceenne_aicha"]:
        var essai: Node3D = Personnage.new()
        root.add_child(essai)
        essai.installer(modele)
        var nattes: MeshInstance3D = essai.find_children("*_nattes","MeshInstance3D",true,false)[0]
        var crane: MeshInstance3D = essai.find_children("*_corps","MeshInstance3D",true,false)[0]
        if nattes.mesh.get_aabb().end.y-crane.mesh.get_aabb().end.y>.032:
            dressees.append(modele)
        essai.free()
    check(dressees.is_empty(),"nattes couchées sur le crâne "+str(dressees))
    # Balancement : retard à la marche, retour au repos, arrêt depuis F2, rien au loin.
    var tressee: Node3D = Personnage.new()
    root.add_child(tressee)
    tressee.installer("maya")
    tressee.process_mode = Node.PROCESS_MODE_DISABLED
    var place := (root.get_viewport().get_camera_3d().global_position if root.get_viewport().get_camera_3d()!=null else Vector3.ZERO)
    var avancer := func(vitesse: float, secondes: float) -> Vector3:
        for i in roundi(secondes*60.0):
            tressee.position += Vector3(0,0,-vitesse/60.0)
            tressee.balancer(1.0/60.0)
        return tressee._nattes[0].get_instance_shader_parameter(&"balancement") if tressee._nattes[0].get_instance_shader_parameter(&"balancement")!=null else Vector3.ZERO
    tressee.position = place
    var arret: Vector3 = avancer.call(0.0,1.0)
    var marche: Vector3 = avancer.call(1.4,2.0)
    var pointe: Vector3 = avancer.call(5.6,.5)
    var freinage: Vector3 = avancer.call(0.0,.22)
    var repos: Vector3 = avancer.call(0.0,4.0)
    check(arret.length()<.002 and marche.z>.01 and pointe.z>marche.z and pointe.length()<=Personnage.ECART_MAX+.001 and freinage.z>=-.0121 and freinage.z<0.0 and repos.length()<.003,"tresses en retard sur la marche, puis au repos")
    f2.call({"balancement":0.0})
    check(avancer.call(1.4,1.0)==Vector3.ZERO,"tresses immobiles depuis F2")
    f2.call(Matieres.Reglages.defaults())
    tressee.position = place+Vector3(60,0,0)
    check(avancer.call(1.4,1.0)==Vector3.ZERO,"tresses au repos loin de la caméra")
    tressee.free()
    # Figure éloignée : une pièce par personne, relais exact, réglage F2, poses espacées au loin.
    var lourdes := []
    for modele: String in Visuels.ADULTES.keys()+Visuels.AGENTS.keys()+Visuels.HABITANTS.keys():
        var essai: Node3D = Personnage.new()
        root.add_child(essai)
        essai.installer(modele)
        f2.call({"distance_figure":25.0})
        var pieces: Array = essai.squelette.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.skin!=null)
        var au_loin: Array = pieces.filter(func(m): return m.visible and m.visibility_range_end==0.0)
        var ici: Array = pieces.filter(func(m): return m.visible and m.visibility_range_begin==0.0)
        var figure: MeshInstance3D = essai.find_child("Figure_eloignee",true,false)
        var bien: bool = essai.allegee and au_loin==[figure] and figure.visibility_range_begin==25.0 and not figure in ici and ici.size()>=6
        bien = bien and ici.all(func(m): return m.visibility_range_end<=25.0) and figure.mesh.get_surface_count()==1
        bien = bien and figure.mesh.surface_get_array_index_len(0)/3<9000 and figure.material_override.get_shader_parameter("couleur").get_image().has_mipmaps()
        # Même taille que le modèle complet, à trois centimètres près.
        bien = bien and absf(figure.mesh.get_aabb().size.y-pieces.reduce(func(a,m): return a if m==figure else a.merge(m.mesh.get_aabb()),figure.mesh.get_aabb()).size.y)<.03
        if not bien:
            lourdes.append(modele)
        essai.free()
    f2.call(Matieres.Reglages.defaults())
    check(lourdes.is_empty(),"au loin, une seule pièce par personnage "+str(lourdes))
    var lointain = world.pedestrians.people[0]
    lointain.global_position = maya.global_position+Vector3(0,0,90)
    world.update_detail()
    check(lointain.realiste.visible and not lointain.hips.visible,"au bout de la rue, la figure allégée remplace la silhouette simple")
    var vue := Camera3D.new()
    root.add_child(vue)
    vue.make_current()
    var marcheur: Node3D = Personnage.new()
    root.add_child(marcheur)
    marcheur.installer("passant_armand")
    marcheur.process_mode = Node.PROCESS_MODE_DISABLED
    var poses := func(ecart: float) -> int:
        marcheur.global_position = vue.global_position+Vector3(0,0,ecart)
        marcheur.jouer(&"Marche_1m40",0.0)
        var n := 0
        for i in 60:
            var instant: float = marcheur.lecteur.current_animation_position
            marcheur._loin(1.0/60.0)
            n += int(marcheur.lecteur.current_animation_position!=instant)
        return n
    var rares: int = poses.call(60.0)
    var moyennes: int = poses.call(30.0)
    check(rares in range(6,9) and moyennes in range(11,16) and marcheur._loin(0.0),"poses espacées au loin (%d et %d par seconde)" % [rares,moyennes])
    check(poses.call(3.0)==0 and marcheur.lecteur.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE and not marcheur._loin(0.0),"de près, l'animation reprend à chaque image")
    marcheur.free()
    vue.free()
    f2.call({"eclat_cheveux":.6})
    check(is_equal_approx(Matieres._boucles.get_shader_parameter("eclat"),.6),"le reflet des cheveux de F2 atteint les boucles")
    f2.call(Matieres.Reglages.defaults())
    apparence.actif = false
    Matieres.regler(apparence,world.get_tree())
    check(portees.call(maya.realiste).is_empty(),"matières d'origine rendues quand l'option est coupée")
    Matieres.regler(Matieres.Reglages.defaults(),world.get_tree())
    check(portees.call(maya.realiste).size()==vues.size(),"matières détaillées remises")
    # « Conducteurs visibles » : le client de la moto-taxi suit l'option, dans les deux sens.
    var visuels: Dictionary = world.configuration.data.visuals.duplicate(true)
    var moto = world.traffic.vehicles.filter(func(v): return v.genre=="moto_taxi" and v.direction>0)[0]
    var suivi := []
    for visible in [true,false,true]:
        visuels.drivers = visible
        world.traffic.configurer(visuels)
        suivi.append(moto.realiste.passager!=null and moto.realiste.conducteur!=null if visible else moto.realiste.passager==null and moto.realiste.conducteur!=null)
    check(suivi==[true,true,true],"client de moto-taxi retiré puis remis avec l'option F2")
    world.queue_free()
    await frames(2)
