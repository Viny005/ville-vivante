extends SceneTree
## Gestes du quotidien : variété, décalage, appuis, outils et visages à l'ombre.
const Personnage = preload("res://personnage_realiste.gd")
const Gestuelle = preload("res://apparence/gestuelle.gd")
const Matieres = preload("res://apparence/matieres.gd")
const Reglages = preload("res://reglages/apparence.gd")
const Rue = preload("res://residents/street_cast.gd")
const NOUVEAUX := ["Repos_hanche","Repos_bras_croises","Repos_mains_devant","Repos_mains_dos","S_essuyer",
    "Conversation_hanche","Etal_ranger","Etal_appeler","Etal_servir","Eventer","Balayer"]
var total := 0
var echecs := 0

func _init() -> void:
    call_deferred("run")

func check(juste: bool, quoi: String) -> void:
    total += 1
    if not juste:
        echecs += 1
        print("ÉCHEC • ",quoi)

func run() -> void:
    Matieres.regler(Reglages.defaults())
    modeles()
    await vendeurs()
    await activites()
    eclairage()
    print("Gestes : %d contrôles, %d échec(s)" % [total,echecs])
    quit(1 if echecs>0 else 0)

func creer(modele: String, graine: int) -> Node3D:
    var p := Personnage.new()
    root.add_child(p)
    p.installer(modele)
    p.varier(graine)
    return p

func os(p: Node3D, nom: String) -> Vector3:
    return p.squelette.get_bone_global_pose(p.squelette.find_bone(nom)).origin

## Chaque modèle connaît chaque geste, et ses pieds restent au sol.
func modeles() -> void:
    for fichier in DirAccess.get_files_at("res://modeles/personnages"):
        if fichier.get_extension()!="glb":
            continue
        var modele := fichier.get_basename()
        var p := creer(modele,0)
        check(NOUVEAUX.all(func(nom): return p.lecteur.has_animation(nom)),"tous les gestes : "+modele)
        for famille: Dictionary in Gestuelle.FAMILLES.values():
            check(famille.keys().all(func(nom): return p.lecteur.has_animation(nom)),"gestes des activités : "+modele)
        p.lecteur.play(&"Repos")
        p.lecteur.seek(0.0,true)
        var sol := minf(os(p,"foot_l").y,os(p,"foot_r").y)
        var pires := []
        var mains := []
        for nom: String in NOUVEAUX:
            p.lecteur.play(nom)
            for i in 8:
                p.lecteur.seek(p.lecteur.current_animation_length*i/8.0,true)
                for cote in ["foot_l","foot_r"]:
                    if absf(os(p,cote).y-sol)>.03:
                        pires.append(nom)
                if nom=="Etal_ranger":
                    # Avant du modèle : -Z. Le plateau est à 64 cm du sol.
                    for cote in ["hand_l","hand_r"]:
                        var main := os(p,cote)
                        if main.y<.66 or main.y>1.05 or main.z>-.25:
                            mains.append(main)
        check(pires.is_empty(),"pieds au sol : %s %s" % [modele,pires])
        check(mains.is_empty(),"mains au-dessus de l'étal : %s %s" % [modele,mains])
        p.free()

## Douze vendeuses au même endroit : le défaut signalé était un geste unique, au même instant.
func vendeurs() -> void:
    var gens := range(12).map(func(i): return creer(["ngo_vendeuse","mami_rose","passante_claudine"][i%3],i+1))
    var vus := {}
    var communs := 0
    var ensemble := 0
    var mesures := 0
    for tour in 40:
        for _i in 30:
            await physics_frame
            for p in gens:
                p.suivre(0.0,&"Vendre",false,false,false)
        var compte := {}
        var phases := {}
        for p in gens:
            var nom := StringName(p.lecteur.current_animation)
            compte[nom] = compte.get(nom,0)+1
            vus[nom] = true
            phases.get_or_add(nom,[]).append(p.lecteur.current_animation_position/p.lecteur.current_animation_length)
        communs = maxi(communs,compte.values().max())
        for liste: Array in phases.values():
            for i in liste.size():
                for j in i:
                    mesures += 1
                    ensemble += int(absf(liste[i]-liste[j])<.02)
    check(vus.size()>=6,"au moins six gestes de vente vus en vingt secondes : %s" % [vus.keys()])
    check(communs<=8,"jamais plus de huit vendeuses sur douze au même geste : %d" % communs)
    check(float(ensemble)/maxi(mesures,1)<.12,"même geste, moments différents : %d sur %d" % [ensemble,mesures])
    check(gens.all(func(p): return p._demande==&"Vendre"),"l'activité demandée reste la même")
    # Variété coupée dans F2 : tout le monde range son étal.
    var sans := Reglages.defaults()
    sans.gestes_varies = 0.0
    Matieres.regler(sans)
    for p in gens:
        p._choix.clear()
        p.suivre(0.0,&"Vendre",false,false,false)
    check(gens.all(func(p): return p._choix[&"Vendre"].nom==&"Etal_ranger"),"variété réglable dans F2")
    Matieres.regler(Reglages.defaults())
    for p in gens:
        p.free()
    var habitudes := range(1,31).map(func(i):
        var gouts := Gestuelle.habitudes(i)
        return Gestuelle.FAMILLES[&"Repos"].keys().reduce(func(a,b): return a if gouts[a]>=gouts[b] else b))
    check(habitudes.reduce(func(a,b): a[b]=true; return a,{}).size()>=4,"chacun a son attitude préférée")

func activites() -> void:
    for activite: String in Rue.METIERS:
        check(Gestuelle.FAMILLES.has(Rue.METIERS[activite]),"geste connu : "+activite)
    var p := creer("ngo_vendeuse",3)
    p.lecteur.play(&"Balayer")
    p.lecteur.seek(.5,true)
    p.squelette.force_update_all_bone_transforms()
    p._outiller(&"Balayer")
    check(p.balai.visible,"balai en main")
    var bout: Vector3 = p.balai.to_global(Vector3(0,.6,0))
    check(bout.y<p.balai.global_position.y-.3,"le balai descend vers le sol")
    p._outiller(&"Eventer")
    check(p.eventail.visible and not p.balai.visible,"éventail à la place du balai")
    p.suivre(1.2,&"",false,false,false)
    check(not p.eventail.visible and not p.balai.visible,"rien en main en marchant")
    # Un bras pris par le téléphone, une charge ou un parapluie : pas de bras croisés.
    for _i in 40:
        await process_frame
        p.suivre(0.0,&"Attendre",false,false,true)
    check(p._choix[&"Attendre"].nom==&"Repos","bras pris, attente simple")
    p.porter(true)
    for i in 60:
        p._choix.clear()
        p.suivre(0.0,&"Vendre",false,false,false)
        if p._choix[&"Vendre"].nom!=&"Repos":
            break
    check(p._choix[&"Vendre"].nom==&"Repos","charge sur la tête, attente simple")
    p.free()

func eclairage() -> void:
    var p := creer("maya",0)
    var monde := World3D.new()
    monde.environment = Environment.new()
    var valeurs := []
    for cas in [[.66,10.0],[.46,20.0],[.20,30.0]]:   # midi, pluie, nuit
        monde.environment.ambient_light_energy = cas[0]
        Matieres.eclairer(monde,cas[1])
        valeurs.append(peau().get_shader_parameter("renvoi"))
    check(valeurs[0]>.2 and valeurs[1]>0.0 and valeurs[1]<valeurs[0] and valeurs[2]==0.0,"visages éclairés par le sol le jour, pas la nuit : %s" % [valeurs])
    var sombre := Reglages.defaults()
    sombre.visages_ombre = 0.0
    monde.environment.ambient_light_energy = .66
    Matieres.eclairer(monde,40.0)
    Matieres.regler(sombre)
    check(peau().get_shader_parameter("renvoi")==0.0,"clarté des visages réglable dans F2")
    Matieres.regler(Reglages.defaults())
    p.free()

func peau() -> ShaderMaterial:
    for matiere: ShaderMaterial in Matieres._faites.values():
        if matiere.shader==Matieres.PEAU:
            return matiere
    return null
