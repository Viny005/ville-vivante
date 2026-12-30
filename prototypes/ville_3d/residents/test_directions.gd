extends SceneTree
## --script res://residents/test_directions.gd -- --jouer pour essayer avec P.
const Guide = preload("res://residents/directions.gd")
const Registre = preload("res://reglages/registre.gd")
var erreurs := 0

func verifier(ok: bool, detail: String) -> void:
    if not ok:
        erreurs += 1
        push_error(detail)

func _initialize() -> void:
    lancer.call_deferred()

func lancer() -> void:
    Guide.Reglages.inscrire()
    var ville = preload("res://main.tscn").instantiate()
    root.add_child(ville)
    current_scene = ville
    var guide := Guide.new()
    ville.add_child(guide)
    if "--jouer" in OS.get_cmdline_user_args():
        return
    await physics_frame
    await physics_frame
    var modules := Registre.defaults()
    modules.directions.refus = "Pas aujourd’hui."
    verifier(Registre.valider(modules) == "", "Validation F2")
    var t: Dictionary = Registre.normaliser(JSON.parse_string(JSON.stringify(modules))).directions
    modules.directions.gauche = "Sans destination"
    verifier(Registre.valider(modules) != "", "Balise manquante")
    var sim := Guide.Simulation.new()
    verifier(sim.setup(100), "Population")
    var id := 0
    while id < sim.size() and sim.approach(id,720).issue != "accepted":
        id += 1
    verifier(id < sim.size(),"Interlocuteur disponible")
    sim.remember(id,"aide",30,0,"vu",0,1)
    sim.remember(id,"incident",-30,0,"vu",0,2)
    for cote in [-1,1]:
        for sens in [-1,1]:
            var ici := Vector3(cote*Guide.Rue.WALK_X,0.12,sens*65.0)
            var but := guide.destination(ici)
            verifier(but != null,"Enseigne sur le trottoir")
            if not but:
                continue
            var simple := Guide.repondre(sim,id,720,0,ici,but,guide.panneaux,t)
            var ami := Guide.repondre(sim,id,720,1,ici,but,guide.panneaux,t)
            var refus := Guide.repondre(sim,id,720,2,ici,but,guide.panneaux,t)
            print(ici, " ",ami)
            verifier(simple.accord and but.text in simple.texte and "mètres" not in simple.texte,"Réponse neutre")
            verifier(ami.accord and "mètres" in ami.texte and "devant" in ami.texte,"Ami")
            verifier(not refus.accord and "Pas aujourd’hui." in refus.texte,"Refus F2")
            var direction: int = -cote if "gauche" in simple.texte else cote
            var arrivee := Vector3(ici.x,ici.y,but.global_position.z)
            verifier((arrivee.z-ici.z)*direction > 0,"Sens de marche")
            var forme := CapsuleShape3D.new()
            forme.radius = 0.35
            forme.height = 1.8
            var requete := PhysicsShapeQueryParameters3D.new()
            requete.shape = forme
            requete.transform.origin = ici + Vector3.UP*0.9
            requete.motion = arrivee-ici
            for corps in ville.characters+ville.pedestrians.people+ville.residents.people+ville.traffic.vehicles:
                var exclusions := requete.exclude
                exclusions.append(corps.get_rid())
                requete.exclude = exclusions
            verifier(ville.get_world_3d().direct_space_state.cast_motion(requete)[0] == 1.0,"Trottoir praticable")
            ville.actor().global_position = ici
            ville.configuration.data.modules.affichage.mini_carte = sens > 0
            guide.cible = but
            guide.joueur = ville.player_index
            guide._process(0.01)
            verifier(not ville.ui.etat.lire("indications"),"Mini-carte masquée")
            ville.actor().global_position = arrivee
            guide._process(0.01)
            var attendu: bool = sens > 0 and ville.ui.etat.lire("reglages").reperes == 0
            verifier(ville.ui.etat.lire("indications") == attendu,"Restauration carte")
            verifier(guide.cible == null and but.text in guide.message.text,"Arrivée")
    print("T-180 erreurs = ",erreurs)
    quit(1 if erreurs else 0)


