extends SceneTree
## godot --headless --fixed-fps 60 --path prototypes/ville_3d --script res://animaux/test_animaux.gd
const Faune = preload("res://animaux/faune.gd")
const Animal = preload("res://animaux/animal.gd")
const Reglages = preload("res://animaux/reglages_animaux.gd")
const Schema = preload("res://reglages/schema.gd")
const City = preload("res://city.gd")
const Traffic = preload("res://traffic.gd")
const Pedestrians = preload("res://pedestrians.gd")
const Conditions = preload("res://city_conditions.gd")
const PAS := 1.0/60.0
var faune
var traffic
var passants
var meteo = Conditions.new()
var passed := 0
var failed := 0
## Marges réelles les plus faibles : du bord de l'animal au bord de la personne ou du véhicule.
## Une valeur négative est un chevauchement. "de" garde l'espèce, "pas" le numéro du pas depuis remettre().
var marge_personne := {"m":9.0,"de":"-","pas":0}
var marge_vehicule := {"m":9.0,"de":"-","pas":0}
var pas := 0
var dehors := 0
var saut := 0.0

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

## Fait vivre la rue, et relève à chaque pas les pires distances.
func vivre(secondes: float, minute: int, gens: Array, voitures: Array, ciel := {}, rue := true) -> void:
    for i in roundi(secondes/PAS):
        if i%2==0:
            await physics_frame
        if rue:
            passants.tick(PAS)
            traffic.tick(PAS,Vector3(6.5,0,0),gens,meteo,minute)
        pas += 1
        var avant := {}
        for b in faune.betes:
            avant[b.corps] = b.corps.position
        faune.tick(PAS,Vector3(6.5,1.6,0),gens,voitures,minute,ciel)
        for b in faune.betes:
            var c = b.corps
            saut = maxf(saut,c.position.distance_to(avant[c]))
            if not faune.praticable(c.position,c.rayon):
                dehors += 1
            for g in gens:
                noter(marge_personne,Vector2(c.position.x-g.global_position.x,c.position.z-g.global_position.z).length()-Faune.PERSONNE-c.rayon,c.espece)
            for v in faune._voitures:
                noter(marge_vehicule,faune._au_vehicule(c.position,v,0.0)-c.rayon,c.espece)

func noter(pire: Dictionary, marge: float, espece: String) -> void:
    if marge<pire.m:
        pire.m = marge
        pire.de = espece
        pire.pas = pas

func dire(pire: Dictionary) -> String:
    return "%.2f m, %s, pas %d" % [pire.m,pire.de,pire.pas]

func remettre() -> void:
    marge_personne = {"m":9.0,"de":"-","pas":0}
    marge_vehicule = {"m":9.0,"de":"-","pas":0}
    pas = 0
    dehors = 0
    saut = 0.0

func gestes(espece: String) -> Array:
    var liste := []
    for b in faune.betes:
        if b.corps.espece==espece:
            liste.append(b.corps.geste)
    return liste

func isoler(espece: String, ou: Vector3) -> Dictionary:
    for b in faune.betes:
        if b.corps.espece==espece:
            b.corps.position = ou
            b.but = ou
            b.etat = "arret"
            b.reste = 30.0
            b.peur = 0.0
            b.corps.allure = 0.0
            return b
    return {}

func run() -> void:
    modeles()
    reglages()
    var ville = City.new()
    root.add_child(ville)
    ville.build()
    traffic = Traffic.new()
    root.add_child(traffic)
    traffic.setup()
    passants = Pedestrians.new()
    root.add_child(passants)
    passants.setup()
    faune = Faune.new()
    root.add_child(faune)
    await physics_frame
    await physics_frame
    faune.setup()
    check(faune.betes.size()==11 and faune.milans.size()==2,"trois chiens, trois chèvres, cinq poules, deux milans")
    check(faune.betes.all(func(b): return faune.praticable(b.corps.position,b.corps.rayon)),"chacun naît sur un trottoir, hors du mobilier")
    check(faune.betes.all(func(b): return faune.praticable(b.gite,b.corps.rayon) and absf(b.gite.x)>5.5),"les places de nuit sont loin de la chaussée")
    # Mêmes données, même rue : la faune est reproductible.
    var places: Array = faune.betes.map(func(b): return b.corps.position)
    faune.setup()
    check(places==faune.betes.map(func(b): return b.corps.position),"même point de départ à chaque lancement")
    var gens: Array = passants.people
    # Matinée ordinaire.
    remettre()
    var depart: Array = faune.betes.map(func(b): return b.corps.position)
    var vus := {}
    for i in 12:
        await vivre(5.0,480,gens,traffic.vehicles)
        for b in faune.betes:
            vus[b.corps.espece+" "+b.corps.geste] = true
    var bouge := 0
    for i in depart.size():
        bouge += int(depart[i].distance_to(faune.betes[i].corps.position)>.5)
    print("Matinée, marges : personne %s ; véhicule %s ; gestes %s" % [dire(marge_personne),dire(marge_vehicule),vus.keys()])
    check(bouge>=8,"la plupart se déplacent en une minute (%d sur 11)" % bouge)
    check(vus.has("poule picore") and vus.has("chevre broute") and vus.has("chien marche"),"les poules picorent, les chèvres broutent, les chiens marchent")
    check(dehors==0,"jamais sur la chaussée, dans un mur ou dans un arbre")
    check(marge_personne.m>0,"aucun passant touché (%s)" % dire(marge_personne))
    check(marge_vehicule.m>0,"aucun véhicule touché (%s)" % dire(marge_vehicule))
    check(saut<.06,"aucun saut brusque")
    # Une personne marche droit sur l'animal, puis une autre court.
    var essai := Node3D.new()
    root.add_child(essai)
    for espece in ["chien","chevre","poule"]:
        for vitesse in [1.1,4.0]:
            var b := isoler(espece,Vector3(6.9,Faune.SOL,14.0))
            essai.position = Vector3(6.9,0,6.0)
            remettre()
            var trot := false
            for i in 480:
                essai.position.z += vitesse*PAS
                await vivre(PAS,480,[essai],[],{},false)
                trot = trot or b.corps.geste=="trot"
            check(Vector2(b.corps.position.x-6.9,0).length()>.3 or b.corps.position.z>14.5,"%s : s'écarte d'une personne à %.1f m/s" % [espece,vitesse])
            check(marge_personne.m>0,"%s : pas de contact à %.1f m/s (%s)" % [espece,vitesse,dire(marge_personne)])
            if vitesse>3:
                check(trot,"%s : part au trot devant une personne qui court" % espece)
    # Un véhicule monte sur le trottoir.
    var voiture = traffic.vehicles[0]
    for espece in ["chien","chevre","poule"]:
        var b := isoler(espece,Vector3(6.2,Faune.SOL,14.0))
        remettre()
        for v in traffic.vehicles:
            v.position = Vector3(0,.035,-300)
        voiture.position = Vector3(5.2,.035,-6.0)
        voiture.rotation.y = 0.0
        voiture.speed = 5.0
        for i in 420:
            voiture.position.z += voiture.speed*PAS
            await vivre(PAS,480,[],[voiture],{},false)
        check(marge_vehicule.m>0,"%s : évite un véhicule monté sur le trottoir (%s)" % [espece,dire(marge_vehicule)])
        check(dehors==0,"%s : ne fuit pas vers la chaussée" % espece)
    voiture.speed = 0.0
    traffic.setup()
    # Heures du jour.
    faune.setup()
    await vivre(100.0,1380,[],[],{},false)
    print("Nuit : ",faune.betes.map(func(b): return b.corps.espece+" "+b.corps.geste))
    check(gestes("poule").all(func(g): return g=="dort") and gestes("chevre").all(func(g): return g=="dort"),"la nuit, poules et chèvres dorment")
    check(faune.betes.all(func(b): return b.corps.espece=="chien" or b.corps.position.distance_to(b.gite)<1.2),"elles dorment à leur place, contre les façades")
    var actifs := {}
    for i in 20:
        await vivre(2.0,1380,[],[],{},false)
        for b in faune.betes:
            if b.corps.espece=="chien" and b.corps.geste not in ["dort","couche"]:
                actifs[b.corps] = true
    check(actifs.size()>=1,"des chiens restent actifs la nuit (%d)" % actifs.size())
    check(faune.milans.all(func(m): return m.corps.finesse==-1),"aucun milan dans le ciel la nuit")
    await vivre(45.0,540,[],[],{},false)
    check(gestes("poule").all(func(g): return g!="dort"),"au matin, les poules se réveillent")
    check(faune.milans.all(func(m): return m.corps.finesse>=0 and m.corps.position.y>30),"les milans planent de nouveau, au-dessus des toits")
    await vivre(45.0,540,[],[],{"rain":.8,"wetness":1.0},false)
    check(faune.betes.all(func(b): return b.corps.geste in ["dort","couche"]),"sous l'averse, tous s'abritent contre les façades")
    check(faune.betes[0].corps.matiere.get_shader_parameter("mouille")>.9,"pelage et plumage mouillés")
    affichage()
    # Réglages appliqués en cours de partie.
    var donnees: Dictionary = Reglages.defaults()
    donnees.poules = 9
    donnees.chiens = 0
    donnees.robes[0].dos = "#112233"
    faune.regler(donnees)
    check(gestes("poule").size()==9 and gestes("chien").is_empty(),"les nombres choisis dans F2 s'appliquent")
    donnees = donnees.duplicate(true)
    donnees.robes = donnees.robes.filter(func(r): return r.espece!="poule")
    faune.regler(donnees)
    check(gestes("poule").size()==9,"une espèce sans pelage dans la liste garde ceux d'origine")
    print("Animaux : %d contrôles réussis, %d échecs" % [passed,failed])
    quit(1 if failed else 0)

func modeles() -> void:
    var bornes := {"chien":[80000,6000,2000],"chevre":[80000,6000,2000],"poule":[32000,7000,1500],"milan":[16000,6000]}
    var attendus := {"chien":["marche","trot","arret","renifle","couche","dort"],"chevre":["marche","trot","arret","broute","couche","dort"],
        "poule":["marche","trot","arret","picore","dort"],"milan":["plane","bat"]}
    for espece: String in bornes:
        var scene: Node3D = load("res://animaux/modeles/%s.scn" % espece).instantiate()
        var os: Skeleton3D = scene.get_node("squelette")
        var legers := true
        for i in bornes[espece].size():
            var maille: Mesh = os.get_node("finesse%d" % i).mesh
            legers = legers and maille.get_surface_count()==1 and maille.surface_get_array_index_len(0)/3<bornes[espece][i]
        check(legers,"%s : une seule surface par finesse, triangles bornés" % espece)
        var lecteur: AnimationPlayer = scene.get_node("gestes")
        check(attendus[espece].all(func(g): return lecteur.has_animation(g)),"%s : tous ses gestes" % espece)
        scene.free()

func reglages() -> void:
    var d := Reglages.defaults()
    check(Schema.valider(Reglages.schema(),d).is_empty() and Reglages.coherence(d).is_empty(),"réglages d'origine valides")
    check(Schema.normaliser(Reglages.schema(),d,d)==d,"réglages au format commun de F2")
    d.soir = d.matin
    check(not Reglages.coherence(d).is_empty(),"coucher avant le réveil refusé")
    d = Reglages.defaults()
    d.poules = 99
    check(not Schema.valider(Reglages.schema(),d).is_empty(),"nombre excessif refusé")

func affichage() -> void:
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.position = faune.betes[0].corps.position+Vector3(0,1,2)
    camera.make_current()
    faune._afficher(Vector3.ZERO,PAS)
    var complets := 0
    var surfaces := 0
    for b in faune.betes:
        complets += int(b.corps.finesse==0)
        surfaces += b.corps.mailles.filter(func(m): return m.visible).size()
    check(faune.betes[0].corps.finesse==0 and complets<=Faune.COMPLETS,"détail complet de près, trois animaux au plus (%d)" % complets)
    check(surfaces<=faune.betes.size(),"une surface affichée par animal")
    camera.position = Vector3(0,1,-400)
    faune._afficher(Vector3.ZERO,PAS)
    check(faune.betes.all(func(b): return b.corps.finesse==-1),"rien à afficher au loin")
    camera.queue_free()
