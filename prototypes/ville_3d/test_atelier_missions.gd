extends SceneTree
## Missions et passants créés dans F2, manette, gens et sac, dans la vraie scène.
const Schema = preload("res://reglages/schema.gd")
const Config = preload("res://game_config.gd")
const Akwa = preload("res://chapitre/akwa.gd")
const VV = preload("res://interface/style.gd")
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
    await process_frame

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

## Vrai chemin d'un bouton : file d'événements de Godot, puis _input et InputMap.
func pad(bouton: JoyButton) -> void:
    for etat in [true,false]:
        var e := InputEventJoypadButton.new()
        e.button_index = bouton
        e.pressed = etat
        Input.parse_input_event(e)
        await frames(3)

func axe(a: JoyAxis, valeur: float) -> void:
    var e := InputEventJoypadMotion.new()
    e.axis = a
    e.axis_value = valeur
    Input.parse_input_event(e)
    await frames(1)

func aller(p: Vector3) -> void:
    world.actor().position = Vector3(p.x,world.actor().position.y,p.z)
    await frames(2)

func edit(change: Callable) -> bool:
    await press("configure_game")
    var d: Dictionary = world.config_editor.collect()
    change.call(d)
    world.config_editor._remplir(d)
    world.config_editor._submit()
    await frames(2)
    var bon: bool = not world.config_editor.visible
    if not bon:
        print("   refus : ",world.config_editor.feedback.text)
        world.close_config_editor()
    return bon

func run() -> void:
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(10)
    # Le chapitre d'Akwa a son propre test : ici, les missions de l'atelier seules.
    await edit(func(d): d.modules = Akwa.sans(d.modules))
    await livree()
    await passants()
    await creee()
    await refus()
    await sac()
    await gens()
    await manette()
    sauvegarde()
    print("BILAN MISSIONS ET MANETTE ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func livree() -> void:
    var origine = world.missions.liste[0]
    world.actualiser_missions()
    check(world.mission==origine and world.missions.liste.size()==2,"l'appel de Béa vient d'abord")
    origine.accept(0)
    for id in ["tour","portail"]:
        origine.interact(0,origine.target_position())
    origine.choose(0,2)
    world._compter_mission()
    check(origine.stage=="completed" and world.poche(0)==1500,"mission d'origine finie et payée")
    var recus := []
    world.argent.connect(func(qui,montant,motif): recus.append([qui,montant,motif]))
    world.actualiser_missions()
    var m = world.mission
    check(m.identifiant=="objet_egare" and m.stage=="incoming" and world._annonce.titre=="Appel de Nadine","l'appel suivant s'annonce")
    await press("phone")
    await press("later")
    check(m.reportee and not world.phone_open,"appel reporté")
    check(world.missions.choisir(m,0,world.game_minute())==m and world.missions.du_carnet(0,world.game_minute()).has(m),"un appel reporté reste à rappeler dans le carnet")
    # Personne d'autre n'appelle : le même contact doit pourtant rappeler, une seule fois.
    var report: int = world.game_minute()
    world._annonce = {}
    for attente in [170,185]:
        world.clock_anchor_minute += report+attente-world.game_minute()
        world._annonce_reste = 0.0
        world.actualiser_missions()
        check(world.mission==m and m.reportee==(attente<180) and world._annonce.is_empty()==(attente<180),"%d minutes après le report : %s" % [attente,"silence" if attente<180 else "l'appel sonne à nouveau"])
    check(m.note==m.textes.appel and world._annonce.get("titre","")=="Appel de Nadine","le rappel affiche de nouveau l'appel")
    world._annonce = {}
    world._annonce_reste = 0.0
    world.actualiser_missions()
    check(world._annonce.is_empty(),"le rappel ne s'annonce qu'une fois")
    await press("phone")
    await press("later")
    key(KEY_B)
    var choix: int = world.ui.etat.lire("carnet").missions.find_custom(func(x): return x.id=="objet_egare")
    world.ui.ecran.page.choix = choix
    key(KEY_SPACE)
    await frames(4)
    check(world.phone_open and world.mission==m,"rappeler depuis le carnet")
    await press("interact")
    check(m.stage=="chercher" and m.owner==0,"appel accepté")
    await press("phone")
    await aller(Vector3(-6,0,-50))
    await press("interact")
    check(m.stage=="chercher","une étape ne se valide pas de loin")
    await aller(m.target_position())
    await press("interact")
    check(m.stage=="demander" and world.inventaire.possede(0,"enveloppe"),"objet reçu dans le sac")
    var armand = world.pedestrians.par_id.armand
    await frames(30)
    check(Vector2(m.target_position().x-armand.global_position.x,m.target_position().z-armand.global_position.z).length()<.2,"le repère suit la personne à qui parler")
    await aller(armand.global_position+Vector3(-1,0,0))
    await press("interact")
    check(m.stage=="choice" and world.phone_open and m.reponses().size()==2 and world.social_reply.begins_with("Armand : "),"réplique puis choix au téléphone")
    await press("choice_one")
    check(m.stage=="rendre","le choix mène à l'étape prévue")
    await press("phone")
    world.inventaire.retirer(0,"enveloppe")
    await aller(m.target_position()+Vector3(1,0,0))
    await press("interact")
    check(m.stage=="rendre" and m.note.contains("Enveloppe"),"sans l'objet, l'étape attend et dit ce qui manque")
    world.inventaire.recevoir(0,"enveloppe")
    await press("interact")
    check(m.stage=="completed" and m.reward==1000 and not world.inventaire.possede(0,"enveloppe"),"objet remis, mission terminée")
    check(world.poche(0)==2500 and recus==[[0,1000,"L'objet égaré"]],"argent annoncé une seule fois au point de branchement")
    check(m.etapes().size()==3 and m.etapes().all(func(e): return e[1]),"le carnet garde les étapes faites")
    check(world.relations.lien(0,"p:nadine",world._jour())==2 and world.relations.lien(1,"p:nadine",world._jour())==0,"le service rapproche Nadine de ce protagoniste seulement")

func passants() -> void:
    var p = world.pedestrians
    var joel = p.par_id.joel
    var place: Vector3 = joel.position
    var ok: bool = await edit(func(d):
        var neuf := Schema.vierge(Schema_personnes())
        neuf.merge({"id":"ligne_11","nom":"Tantine Rose","modele":"ngo_vendeuse","trottoir":"ouest","cote":"facades","debut":-2.0,"fin":-2.0},true)
        d.modules.passants.personnes.append(neuf)
        d.modules.passants.personnes = d.modules.passants.personnes.filter(func(x): return x.id!="estelle"))
    check(ok and p.people.size()==10 and p.par_id.has("ligne_11") and not p.par_id.has("estelle"),"un passant créé, un passant supprimé")
    check(p.par_id.joel==joel and joel.position.distance_to(place)<1.0,"les autres ne bougent pas")
    var rose = p.par_id.ligne_11
    await frames(60)
    check(absf(rose.position.z+2.0)<.2 and absf(rose.position.x+7.1)<.2 and rose.is_on_floor() and rose.identity=="Tantine Rose","la nouvelle personne tient sa place")
    await edit(func(d):
        d.modules.passants.personnes[-1].debut = -8.0
        d.modules.passants.conversations[0].a = "ligne_11")
    var marcel = p.par_id.marcel
    check(rose.geste_continu==&"Negociation" and p.conversations[0].a==rose and rose.position.x>0,"elle prend part à une conversation, dans l'attitude réglée")
    check(rose.interlocuteur==marcel and marcel.interlocuteur==rose and p.par_id.sylvie.interlocuteur==null,"chacun regarde la personne à qui il parle")
    await edit(func(d):
        d.modules.passants.conversations[0].pose = "assis"
        d.modules.passants.personnes[-1].bassine = true)
    check(rose.geste_continu==&"Assis" and marcel.geste_continu==&"Assis" and rose.porte_charge,"attitude et bassine changent sans recréer la personne")
    check(p.walker_states.any(func(e): return e.id=="sylvie") and p.par_id.sylvie.geste_continu==&"Repos","la personne remplacée reprend sa marche")
    await frames(30)

func Schema_personnes() -> Array:
    return preload("res://reglages/passants.gd").schema()[1].champs

func creee() -> void:
    # Par les vrais boutons de l'atelier : ajouter une mission et une étape.
    await press("configure_game")
    var e = world.config_editor
    e.montrer("missions")
    var ajouter = func(titre): return e.pages.missions.find_children("*","Button",true,false).filter(func(b): return b.text=="Ajouter" and b.is_visible_in_tree())
    ajouter.call("")[-1].pressed.emit()
    await frames(2)
    var liste: Array = e.collect().modules.missions.missions
    check(liste.size()==2 and liste[1].id=="ligne_2" and liste[1].etapes.is_empty(),"bouton Ajouter : nouvelle mission")
    e._submit()
    check(e.visible and e.feedback.text.contains("ajouter une étape"),"une mission sans étape est refusée avec une explication")
    # La nouvelle mission est dépliée : son propre bouton « Ajouter » précède celui de la liste.
    ajouter.call("")[-2].pressed.emit()
    await frames(2)
    liste = e.collect().modules.missions.missions
    check(liste[1].etapes.size()==1,"bouton Ajouter : nouvelle étape")
    var refs: Array = e._references.filter(func(r): return is_instance_valid(r.noeud) and range(r.noeud.item_count).any(func(i): return r.noeud.get_item_text(i)=="Tantine Rose"))
    check(refs.size()>0,"un passant créé se choisit dans une étape")
    var d: Dictionary = e.collect()
    var m: Dictionary = d.modules.missions.missions[1]
    m.merge({"titre":"La course de Rose","contact":"Rose","qui":"1","recompense":700},true)
    m.etapes[0].merge({"but":"Voir Rose","personne":"ligne_11","replique":"Te voilà !"},true)
    e._remplir(d)
    e._submit()
    await frames(2)
    var neuve = world.missions.trouver("ligne_2")
    check(not e.visible and neuve!=null and neuve.stage=="incoming","mission enregistrée et prête")
    var minute: int = 1440*7+600
    check(not world.missions.ouverte(neuve,0,minute) and world.missions.ouverte(neuve,1,minute) and not world.missions.ouverte(neuve,1,1440*7+1300),"protagoniste et heures respectés")
    while world.player_index!=1:
        await press("switch_person")
    world.clock_anchor_minute += (minute-world.game_minute())
    world._annonce_reste = 0.0
    world.actualiser_missions()
    check(world.mission==neuve,"l'appel arrive au bon protagoniste")
    # Changer de personnage téléphone ouvert ne permet pas de prendre l'appel d'un autre.
    world._annonce_reste = 0.0
    await press("phone")
    while world.player_index!=0:
        await press("switch_person")
    check(world.phone_open and world.mission==neuve and not neuve.accept(0),"la mission refuse un protagoniste non prévu")
    await press("interact")
    check(neuve.stage=="incoming" and neuve.owner==-1 and world.mission!=neuve,"l'appel d'un autre ne se décroche pas et quitte le téléphone")
    while world.player_index!=1:
        await press("switch_person")
    await press("phone")
    world._annonce_reste = 0.0
    world.actualiser_missions()
    check(world.mission==neuve,"l'appel attend toujours la bonne personne")
    # Hors des heures prévues, l'appel ne se décroche plus.
    world.phone_open = true
    world.clock_anchor_minute += 700
    await press("interact")
    check(neuve.stage=="incoming" and world.mission!=neuve,"hors des heures prévues, l'appel ne se décroche pas")
    world.clock_anchor_minute -= 700
    world.phone_open = false
    world._annonce_reste = 0.0
    world.actualiser_missions()
    neuve.accept(1)
    await aller(world.pedestrians.par_id.ligne_11.global_position+Vector3(-1,0,0))
    world.update_hud()
    check(world.ui.etat.lire("actions").any(func(a): return a.verbe=="Parler à Tantine Rose"),"l'action nomme la personne")
    # Modifier une mission en cours : l'avancement reste, l'étape supprimée est sautée.
    await edit(func(x): x.modules.missions.missions[1].recompense = 900)
    check(world.mission==neuve and neuve.stage=="ligne_1","mission modifiée en cours de route")
    await press("interact")
    check(neuve.stage=="completed" and world.poche(1)==900 and world.poche(0)==2500,"récompense modifiée, argent de chacun séparé")
    await edit(func(x): x.modules.missions.missions.remove_at(1))
    check(world.missions.trouver("ligne_2")==null and world.poche(1)==900,"mission supprimée : l'argent gagné reste")

func refus() -> void:
    var c := Config.new()
    c.apply(world.configuration.data)
    var avant: Dictionary = c.data.duplicate(true)
    for faux in [["étape vers un passant supprimé",func(x): x.modules.passants.personnes = x.modules.passants.personnes.filter(func(p): return p.id!="armand"),["missions","missions","objet_egare","etapes","demander","personne"]],
            ["choix vers une étape absente",func(x): x.modules.missions.missions[0].etapes[1].choix[0].suite = "ailleurs",["missions","missions","objet_egare","etapes","demander","choix","lire","suite"]],
            ["objet supprimé encore demandé",func(x): x.modules.objets.objets = x.modules.objets.objets.filter(func(o): return o.id!="enveloppe"),["missions","missions","objet_egare","etapes","chercher","recoit"]],
            ["missions qui s'attendent",func(x): x.modules.missions.missions[0].apres = "objet_egare",[]],
            ["étape qui revient sur elle-même",func(x): x.modules.missions.missions[0].etapes[0].suite = "chercher",[]],
            ["deux étapes qui se renvoient l'une à l'autre",func(x):
                x.modules.missions.missions[0].etapes[2].suite = "deposer"
                x.modules.missions.missions[0].etapes[3].suite = "rendre",[]],
            ["toutes les réponses tournent en rond",func(x):
                for reponse in x.modules.missions.missions[0].etapes[1].choix:
                    reponse.suite = "chercher",[]],
            ["une seule des deux réponses mène à une boucle",func(x): x.modules.missions.missions[0].etapes[2].suite = "rendre",[]],
            ["une personne dans deux conversations",func(x): x.modules.passants.conversations[1].a = x.modules.passants.conversations[0].a,[]],
            ["conversation incomplète",func(x): x.modules.passants.conversations[1].a = "",[]],
            ["seuils de relation inversés",func(x): x.modules.relations.seuil_confie = 2.0,[]],
            ["même bouton deux fois",func(x): x.modules.manette.greet = x.modules.manette.phone,[]],
            ["sac trop plein au départ",func(x): x.modules.objets.places = 2,[]]]:
        var x: Dictionary = avant.duplicate(true)
        faux[1].call(x)
        var refuse: bool = not c.apply(x) and c.data==avant
        check(refuse and (faux[2].is_empty() or c.last_error_path==faux[2]),"refusé : "+faux[0]+" ("+c.last_error+")")
    # Un retour en arrière reste permis tant qu'une réponse mène à la fin.
    var retour: Dictionary = avant.duplicate(true)
    retour.modules.missions.missions[0].etapes[1].choix[0].merge({"suite":"chercher","bonus":100},true)
    check(c.apply(retour),"accepté : revenir en arrière avec une sortie "+c.last_error)
    check(c.apply(avant),"accepté : mission livrée "+c.last_error)
    boucles(retour.modules.missions.missions[0])
    var ancien: Dictionary = avant.duplicate(true)
    for cle in ["chapitre","missions","objets","relations","manette"]:
        ancien.modules.erase(cle)
    for p in ancien.modules.passants.personnes:
        for k in ["modele","trottoir","cote","debut","fin"]:
            p.erase(k)
    for q in ancien.modules.passants.conversations:
        for k in ["a","b","trottoir","z"]:
            q.erase(k)
    check(c.apply(ancien) and c.data.modules.passants.personnes[0].debut==-42.0 and c.data.modules.missions.missions.size()==1+Akwa.missions().size(),"un profil d'avant est repris, avec les nouveautés par défaut")

## Revenir en arrière ne multiplie ni l'argent, ni les objets, ni le carnet.
func boucles(fiche: Dictionary) -> void:
    var Libre = preload("res://mission_libre.gd")
    var tours := func(combien: int, reprise: bool):
        var m = Libre.new(fiche)
        m.sac = load("res://inventaire.gd").new()
        m.sac.regler(world.configuration.data.modules.objets)
        m.accept(0)
        for i in combien:
            m.interact(0,m.target_position())
            m.interact(0,m.target_position())
            if i<combien-1:
                m.choose(0,1)
                if reprise:
                    var copie = Libre.new(fiche)
                    copie.sac = m.sac
                    check(copie.restore(JSON.parse_string(JSON.stringify(m.snapshot()))),"partie reprise au milieu d'un retour")
                    m = copie
        return m
    for reprise in [false,true]:
        var m = tours.call(4,reprise)
        check(m.parcours==["chercher","demander"] and m.etapes().size()==3,"trois retours : le carnet ne s'allonge pas")
        m.choose(0,2)
        m.interact(0,m.target_position())
        check(m.stage=="completed" and m.reward==600,"trois retours : le supplément de 100 F compte une fois (%d)" % m.reward)
    var directe = tours.call(1,false)
    directe.choose(0,2)
    directe.interact(0,directe.target_position())
    check(directe.reward==500 and not directe.sac.possede(0,"enveloppe"),"sans retour, la récompense ne change pas")
    # Une étape déjà faite ne redemande pas l'objet qu'on y a remis.
    var remise: Dictionary = fiche.duplicate(true)
    remise.etapes[1].donne = "enveloppe"
    remise.etapes[1].choix[0].suite = "demander"
    remise.etapes[1].choix[1].suite = "fin"
    var n = Libre.new(remise)
    n.sac = load("res://inventaire.gd").new()
    n.sac.regler(world.configuration.data.modules.objets)
    n.accept(0)
    n.interact(0,n.target_position())
    n.interact(0,n.target_position())
    n.choose(0,1)
    check(n.interact(0,n.target_position()) and n.choose(0,2) and n.stage=="completed","revenir sur une étape ne redemande pas l'objet déjà remis")

func sac() -> void:
    while world.player_index!=0:
        await press("switch_person")
    var inv = world.inventaire
    await aller(Vector3(6.6,0,-4.0))
    var colis: Dictionary = inv.proche(world.actor().global_position)
    check(colis.get("id","")=="colis" and world.objets_rue._noeuds.size()==1,"un objet attend dans la rue")
    await press("interact")
    check(inv.possede(0,"colis") and inv.au_sol.is_empty() and world.objets_rue._noeuds.is_empty(),"objet ramassé")
    world.ouvrir_menu("Sac")
    await frames(3)
    check(world.ui.ecran.objets.size()==inv.sacs[0].size() and world.ui.etat.lire("sac").objets.size()==6,"le sac montre les vrais objets")
    world.ui.ecran.choix = inv.sacs[0].find("colis")
    key(KEY_X)
    await frames(3)
    check(not inv.possede(0,"colis") and inv.au_sol.size()==1 and world.ui.ecran.objets.size()==5,"objet posé au sol, sac à jour")
    key(KEY_ESCAPE)
    await frames(4)
    await aller(world.pedestrians.par_id.paul.global_position+Vector3(1.2,0,-.8))
    world.ouvrir_menu("Sac")
    await frames(3)
    world.ui.ecran.choix = inv.sacs[0].find("eau")
    var voisin: String = world._voisin()
    key(KEY_F)
    await frames(2)
    check(not inv.possede(0,"eau") and world.relations.connus[0][voisin].faits[0].type=="cadeau","objet offert, la personne s'en souvient")
    var lourd := {}
    await edit(func(d): d.modules.objets.poids_course = .1)
    await aller(Vector3(6.6,0,-10))
    Input.action_press("run")
    Input.action_press("walk_forward")
    await frames(60)
    var v: float = Vector2(world.actor().velocity.x,world.actor().velocity.z).length()
    Input.action_release("run")
    Input.action_release("walk_forward")
    check(v>2.5 and v<3.5,"trop chargé, on marche seulement")
    await edit(func(d): d.modules.objets.poids_course = 12.0)

func gens() -> void:
    world.relations.connus = [{},{},{}]
    world.ouvrir_menu("Gens")
    await frames(3)
    check(world.ui.etat.lire("gens").size()==1,"partie neuve : aucune connaissance inventée")
    key(KEY_ESCAPE)
    await frames(4)
    var claudine = world.pedestrians.par_id.claudine
    var issue := ""
    for _essai in 6:
        await aller(claudine.global_position+Vector3(1,0,0))
        await press("greet")
        await frames(180)
        if world.relations.connus[0].has("p:claudine"):
            break
    check(world.relations.lien(0,"p:claudine",world._jour())==1,"saluer fait connaissance")
    world.patrol._enter(world.actor().position)
    var agent: CharacterBody3D = world.patrol.people[0]
    agent.global_position = world.actor().global_position+Vector3(0,0,.3)
    check(world.person_nearby()==agent and world._voisin().is_empty(),"un agent en patrouille se salue sans devenir une connaissance")
    world.patrol._leave(world.patrol.agents[0])
    world.relations.noter(0,"p:claudine","salut",world._jour())
    check(world.relations.connus[0]["p:claudine"].faits.size()==1,"un seul salut compte par jour")
    # Sauvegarde plus ancienne que l'atelier : des gens cités n'existent plus.
    var ancienne: Dictionary = world.relations.snapshot()
    for cle in ["p:supprime","h:999999","h:-1","h:abc","x:1",""]:
        ancienne.connus[0][cle] = {"points":50.0,"jour":world._jour(),"faits":[]}
    check(world.relations.restore(JSON.parse_string(JSON.stringify(ancienne))) and world.relations.connus[0].keys()==["p:claudine"],"une sauvegarde ignore les personnes qui n'existent plus")
    world.relations.connus[0]["p:supprime"] = ancienne.connus[0]["p:supprime"]
    world.ouvrir_menu("Gens")
    await frames(3)
    check(world.ui.etat.lire("gens").size()==2,"l'écran Gens s'ouvre malgré une connaissance disparue")
    key(KEY_ESCAPE)
    await frames(4)
    var id: int = world.residents.cast.keys()[0]
    var jour: int = world._jour()
    world.relations.noter(0,"h:%d" % id,"discussion",jour)
    world.residents.sim.remember(id,"degradation",-40.0,jour,"entendu",1,0)
    await aller(Vector3(6,0,40))
    world.ouvrir_menu("Gens")
    await frames(3)
    var liste: Array = world.ui.etat.lire("gens")
    var g: Dictionary = liste.filter(func(x): return x.get("id","")=="h:%d" % id)[0]
    check(liste.size()==3 and g.nom==world.residents.sim.resident(id).prenom and g.mefiant and g.has("rumeur"),"l'écran dit qui c'est, sa méfiance et ce qu'on lui a dit")
    check(world.ui.etat.lire("liens").fils.size()>=2,"fils entre le joueur et les gens")
    world.ui.ecran.choix = liste.find_custom(func(x): return x.get("id","")=="p:claudine")
    key(KEY_SPACE)
    await frames(3)
    world.mission = world.missions.liste[0]
    check(world.ui.etat.lire("objectif").get("titre","")=="Claudine","rejoindre une connaissance")
    await aller(claudine.global_position+Vector3(1,0,0))
    await frames(2)
    check(world._but_perso.is_empty(),"arrivé, le repère s'efface")
    check(world.relations.points(0,"p:claudine",jour+30)<world.relations.points(0,"p:claudine",jour),"sans nouvelles, la relation s'efface peu à peu")

func manette() -> void:
    var ui = world.ui
    await pad(JOY_BUTTON_Y)
    check(world.phone_open and VV.manette and VV.nom_touche("E")=="A" and VV.nom_touche("Tab")=="Y","téléphone au bouton du haut, noms de boutons affichés")
    await pad(JOY_BUTTON_B)
    check(not world.phone_open,"ranger au bouton de droite")
    await aller(Vector3(6.6,0,-30))
    world.heading = 0.0
    var z: float = world.actor().position.z
    await axe(JOY_AXIS_LEFT_Y,-1.0)
    await frames(40)
    var marche: float = z-world.actor().position.z
    await axe(JOY_AXIS_TRIGGER_RIGHT,1.0)
    await frames(30)
    var v: float = absf(world.actor().velocity.z)
    await axe(JOY_AXIS_TRIGGER_RIGHT,0.0)
    await axe(JOY_AXIS_LEFT_Y,0.0)
    check(marche>1.0 and v>5.0,"marcher au stick, courir à la gâchette")
    await axe(JOY_AXIS_RIGHT_X,1.0)
    await frames(20)
    await axe(JOY_AXIS_RIGHT_X,.1)
    var h: float = world.heading
    await frames(10)
    check(h<-.3 and is_equal_approx(world.heading,h),"caméra au stick droit, zone neutre respectée")
    await axe(JOY_AXIS_RIGHT_X,0.0)
    await pad(JOY_BUTTON_START)
    check(ui.nom_ecran=="Carte" and world.menu_open,"carte au bouton Start")
    await pad(JOY_BUTTON_RIGHT_SHOULDER)
    check(ui.nom_ecran=="Carnet" and VV.nom_touche("Échap")=="B","onglet suivant avec RB")
    await pad(JOY_BUTTON_DPAD_RIGHT)
    check(ui.ecran.page.vue=="situation","la croix tourne la page")
    await axe(JOY_AXIS_LEFT_X,1.0)
    await frames(4)
    await axe(JOY_AXIS_LEFT_X,0.0)
    check(ui.ecran.page.vue=="comptes","le stick aussi, un pas à la fois")
    var avant: Vector3 = world.actor().position
    await pad(JOY_BUTTON_B)
    check(ui.ecran==null and not world.menu_open and not world.phone_open and world.actor().position.distance_to(avant)<.3,"B revient à la rue sans autre effet")
    world.ouvrir_menu("Réglages")
    await pad(JOY_BUTTON_Y)
    var e = world.config_editor
    check(e.visible,"atelier depuis les réglages")
    e.montrer("temps")
    await pad(JOY_BUTTON_RIGHT_SHOULDER)
    check(e.page=="meteo" and root.gui_get_focus_owner()!=null,"RB change de page et sélectionne un réglage")
    e.montrer("temps")
    e.duration_fields.day_minutes.get_line_edit().grab_focus()
    await pad(JOY_BUTTON_DPAD_RIGHT)
    check(e.duration_fields.day_minutes.value==61,"la croix change un nombre")
    await pad(JOY_BUTTON_START)
    check(not e.visible and world.configuration.data.day_minutes==61,"Start enregistre")
    await edit(func(d):
        d.modules.manette.phone = "gauche"
        d.modules.manette.greet = "haut")
    await pad(JOY_BUTTON_X)
    check(world.phone_open,"bouton changé dans F2")
    await pad(JOY_BUTTON_X)
    await edit(func(d): d.modules.manette.active = false)
    await pad(JOY_BUTTON_X)
    check(not world.phone_open and not VV.manette,"manette désactivée dans F2")
    var k := InputEventKey.new()
    k.keycode = KEY_T
    k.pressed = true
    VV.manette = true
    Input.parse_input_event(k)
    await frames(2)
    check(not VV.manette and VV.nom_touche("E")=="E","le clavier reprend la main")

func sauvegarde() -> void:
    for q in [["missions",world.missions],["inventaire",world.inventaire],["relations",world.relations]]:
        var texte := JSON.stringify(q[1].snapshot())
        var copie = load("res://%s.gd" % q[0]).new()
        if q[0]=="missions":
            copie.regler(world.configuration.data.modules.mission,world.configuration.data.modules.missions)
        elif q[0]=="inventaire":
            copie.regler(world.configuration.data.modules.objets)
        check(copie.restore(JSON.parse_string(texte)) and JSON.stringify(JSON.parse_string(JSON.stringify(copie.snapshot())))==JSON.stringify(JSON.parse_string(texte)),"état relu à l'identique : "+q[0])
        check(not copie.restore({"sacs":3,"missions":"x","connus":[1]}),"état illisible refusé : "+q[0])
