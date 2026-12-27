extends "res://world.gd"
## Relie le jeu à l'interface de res://interface. Aucune règle ici : on lit les
## systèmes, on affiche, et on leur transmet les demandes du joueur.
## L'ancien affichage reste calculé (ses tests le lisent) mais n'est plus visible.
const Interface = preload("res://interface/interface.gd")
const ORIGINE_CARTE := Vector2(-277,-553)   ## où la rue d'essai se place sur la vraie carte, en mètres
const QUARTIER := "akwa"                     ## seul quartier praticable aujourd'hui
const DEMARCHES := {"excuses":"M'excuser","dedommagement":"Dédommager","mediation":"Demander à un aîné","se_presenter":"Aller au poste"}
const ObjetsRue = preload("res://objets_rue.gd")
const Manette = preload("res://reglages/manette.gd")
const COURTS := {"bas":["A","Croix"],"droite":["B","Rond"],"gauche":["X","Carré"],"haut":["Y","Triangle"],"lb":["LB","L1"],"rb":["RB","R1"],"lt":["LT","L2"],"rt":["RT","R2"],
    "l3":["Stick G","L3"],"r3":["Stick D","R3"],"croix_bas":["Bas","Bas"],"start":["Start","Options"],"select":["Select","Partage"],"aucun":["F2","F2"]}
const PHYSIQUES := {"bas":JOY_BUTTON_A,"droite":JOY_BUTTON_B,"gauche":JOY_BUTTON_X,"haut":JOY_BUTTON_Y,"lb":JOY_BUTTON_LEFT_SHOULDER,"rb":JOY_BUTTON_RIGHT_SHOULDER,
    "l3":JOY_BUTTON_LEFT_STICK,"r3":JOY_BUTTON_RIGHT_STICK,"croix_bas":JOY_BUTTON_DPAD_DOWN,"start":JOY_BUTTON_START,"select":JOY_BUTTON_BACK}
const TOUCHES := {"interact":"E","greet":"G","phone":"Tab","later":"R","switch_person":"C","encounter_accept":"H","encounter_decline":"N","carte":"M","carnet":"B","configure_game":"F2"}
## Tout mouvement d'argent passe par ici : (protagoniste, FCFA, motif). Le futur
## portefeuille n'a qu'à écouter ce signal et à remplacer poche().
signal argent(qui: int, montant: int, motif: String)
var ui
var objets_rue: Node3D
var _manette_id := 0
var _repit := 0                  ## images à ignorer après un menu, pour ne pas agir avec la même touche
var _but_perso := ""             ## personne que l'on veut rejoindre, clé de relations.gd
var _finies := {}                ## missions terminées déjà comptées
var depenses := [0,0,0]          ## FCFA déjà payés par chaque protagoniste
var _vu := [null,null,null]      ## position sur la carte au dernier signalement
var _alertes := [0,0,0]
var _libelles := ["","",""]
var _annonce := {}
var _annonce_reste := 0.0

func setup_hud() -> void:
    super()
    # L'atelier F2 vit dans l'ancien calque : on masque ses voisins, pas lui.
    for enfant in hud.get_child(0).get_children():
        if enfant!=config_editor:
            enfant.modulate.a = 0.0
    hud.layer = 5
    ui = Interface.new()
    ui.layer = 2
    add_child(ui)
    ui.demande.connect(_demande)
    objets_rue = ObjetsRue.new()
    add_child(objets_rue)
    missions.relier({"sac":inventaire,"localiser":func(id): return pedestrians.par_id[id].global_position if pedestrians.par_id.has(id) else Vector3.INF,
        "nommer":func(id): return pedestrians.par_id[id].identity if pedestrians.par_id.has(id) else ""})
    relations.existe = _existe
    ui.etat.definir({"onglets":Interface.ORDRE.duplicate(),"commandes":["demarche","suivre","poser","rejoindre","atelier"]})

func setup_inputs() -> void:
    super()
    for a in ["manette_carte","manette_carnet","cam_gauche","cam_droite","cam_haut","cam_bas"]:
        if not InputMap.has_action(a):
            InputMap.add_action(a)

## Branche les boutons choisis dans F2. Les touches du clavier restent actives.
func _relier_manette(m: Dictionary) -> void:
    for a in InputMap.get_actions():
        if String(a).begins_with("ui_"):
            continue
        for e in InputMap.action_get_events(a):
            if e is InputEventJoypadButton or e is InputEventJoypadMotion:
                InputMap.action_erase_event(a,e)
    var glyphes := {}
    var marque := 1 if ["ps","dualsense","dualshock","sony"].any(func(k): return Input.get_joy_name(_manette_id).to_lower().contains(k)) else 0
    for a in Manette.ACTIONS:
        if TOUCHES.has(a):
            glyphes[TOUCHES[a]] = COURTS[m[a]][marque] if m[a]!="aucun" else TOUCHES[a]
    for i in 3:
        glyphes[str(i+1)] = ["Gauche","Haut","Droite"][i]
    Interface.VV.boutons_rue = glyphes
    if not m.active:
        Interface.VV.manette = false
        return
    for a in Manette.ACTIONS:
        _bouton_pour({"carte":"manette_carte","carnet":"manette_carnet"}.get(a,a),m[a])
    for paire in [["choice_one",JOY_BUTTON_DPAD_LEFT],["choice_two",JOY_BUTTON_DPAD_UP],["choice_three",JOY_BUTTON_DPAD_RIGHT]]:
        _evenement_bouton(paire[0],paire[1])
    for q in [["walk_left",JOY_AXIS_LEFT_X,-1.0],["walk_right",JOY_AXIS_LEFT_X,1.0],["walk_forward",JOY_AXIS_LEFT_Y,-1.0],["walk_back",JOY_AXIS_LEFT_Y,1.0],
            ["cam_gauche",JOY_AXIS_RIGHT_X,-1.0],["cam_droite",JOY_AXIS_RIGHT_X,1.0],["cam_haut",JOY_AXIS_RIGHT_Y,-1.0],["cam_bas",JOY_AXIS_RIGHT_Y,1.0]]:
        _evenement_axe(q[0],q[1],q[2])
        InputMap.action_set_deadzone(q[0],maxf(.01,m.zone_morte))

func _bouton_pour(action: StringName, bouton: String) -> void:
    if bouton in ["lt","rt"]:
        _evenement_axe(action,JOY_AXIS_TRIGGER_LEFT if bouton=="lt" else JOY_AXIS_TRIGGER_RIGHT,1.0)
    elif PHYSIQUES.has(bouton):
        _evenement_bouton(action,PHYSIQUES[bouton])

func _evenement_bouton(action: StringName, bouton: JoyButton) -> void:
    var e := InputEventJoypadButton.new()
    e.device = -1
    e.button_index = bouton
    InputMap.action_add_event(action,e)

func _evenement_axe(action: StringName, axe: JoyAxis, sens: float) -> void:
    var e := InputEventJoypadMotion.new()
    e.device = -1
    e.axis = axe
    e.axis_value = sens
    InputMap.action_add_event(action,e)

## L'affichage suit ce que le joueur a en main : noms de boutons ou de touches.
func _input(event: InputEvent) -> void:
    var active: bool = configuration.data.modules.manette.active
    if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
        if active and not Interface.VV.manette:
            Interface.VV.manette = true
            _manette_id = event.device
            _relier_manette(configuration.data.modules.manette)
    elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length()>6.0):
        Interface.VV.manette = false

func _unhandled_input(event: InputEvent) -> void:
    if not config_editor.visible:
        if event is InputEventJoypadButton and not configuration.data.modules.manette.active:
            return
        if ui.traiter(event):
            menu_open = ui.ecran!=null
            _repit = 2
            get_viewport().set_input_as_handled()
            return
        if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M,KEY_B]:
            ouvrir_menu("Carte" if event.keycode==KEY_M else "Carnet")
            return
    super(event)

func ouvrir_menu(nom: String) -> void:
    phone_open = false
    ui.etat.definir({"trajet":_trajet(game_minute())})   # le ruban est construit à l'ouverture
    ui.ouvrir(nom)
    menu_open = true
    update_hud()

func toggle_config_editor() -> void:
    ui.fermer()
    menu_open = false
    super()
    ui.visible = not config_editor.visible

func close_config_editor() -> void:
    super()
    ui.visible = true
    _repit = 2

func apply_modules() -> void:
    super()
    for i in 3:   # une personne supprimée dans l'atelier n'est plus une connaissance
        for cle in relations.connus[i].keys():
            if not _existe(cle):
                relations.oublier(cle)
    objets_rue.actualiser(inventaire)
    _relier_manette(configuration.data.modules.manette)
    var a: Dictionary = configuration.data.modules.affichage
    ui.etat.definir({"indications":a.mini_carte and ui.etat.lire("reglages").reperes==0,"zoom":a.zoom_carte,"rue":a.rue,"quartier":a.quartier,"montrer_retour":a.afficher_retour})

func _physics_process(delta: float) -> void:
    _annonce_reste = maxf(0.0,_annonce_reste-delta)
    if not config_editor.visible and configuration.data.modules.manette.active:
        _jouer_manette(delta)
    if not test_mode:
        actualiser_missions()
    super(delta)

func _jouer_manette(delta: float) -> void:
    var m: Dictionary = configuration.data.modules.manette
    if menu_open:
        ui.incliner(Input.get_vector("walk_left","walk_right","walk_forward","walk_back"),delta)
        return
    if Input.is_action_just_pressed("manette_carte") and _repit==0:
        ouvrir_menu("Carte")
    elif Input.is_action_just_pressed("manette_carnet") and _repit==0:
        ouvrir_menu("Carnet")
    var c := Input.get_vector("cam_gauche","cam_droite","cam_haut","cam_bas")
    c *= c.length()*m.camera/100.0   # précis au centre, rapide au bord
    heading -= c.x*delta*3.0
    pitch = clampf(pitch-c.y*delta*1.8*(-1.0 if m.inverser else 1.0),-.88,.18)

## Fait sonner l'appel suivant quand le protagoniste est libre.
func actualiser_missions() -> void:
    chapitre.suivre(missions,mission,conditions,game_minute())
    var perdu: bool = mission.stage=="incoming" and not missions.ouverte(mission,player_index,game_minute())
    if (phone_open or _annonce_reste>0.0) and not perdu:
        return
    var manque: bool = mission.reportee
    var suivante = missions.choisir(mission,player_index,game_minute())
    if suivante!=mission or (manque and not mission.reportee):
        mission = suivante
        if mission.stage=="incoming":
            _annoncer("Appel de "+str(mission.textes.contact),"%s pour décrocher" % Interface.VV.nom_touche("Tab"),true)
            _vibrer(.25,.5)

func _vibrer(force: float, duree: float) -> void:
    if Interface.VV.manette and configuration.data.modules.manette.vibrations:
        Input.start_joy_vibration(_manette_id,force,force*.6,duree)

## Argent de poche connu du prototype : récompenses moins démarches payées.
func poche(qui: int) -> int:
    var hors_liste: int = mission.reward if mission.owner==qui and not missions.liste.has(mission) else 0
    return maxi(0,missions.gains(qui)+hors_liste-depenses[qui])

func read_actions() -> void:
    if _repit>0:
        _repit -= 1
        return
    var salue := Input.is_action_just_pressed("greet")
    var voisin := _voisin() if salue else ""
    if salue:
        pedestrians.last_social_outcome = "none"
        residents.last_social_outcome = "none"
    super()
    if salue and not voisin.is_empty():
        var issue: String = pedestrians.last_social_outcome if voisin.begins_with("p:") else residents.last_social_outcome
        if issue in ["accepted","joined"]:
            relations.noter(player_index,voisin,"salut" if issue=="accepted" else "discussion",_jour())
    _compter_mission()

func _jour() -> int:
    return int(game_minute()/1440.0)

## Clé de la personne à qui l'on parlerait maintenant.
func _voisin() -> String:
    var corps := person_nearby()
    if corps==null or patrol.people.has(corps):
        return ""   # un agent en patrouille ne devient pas une connaissance
    if pedestrians.people.has(corps):
        return "p:"+str(pedestrians.par_id.find_key(corps))
    return "h:%d" % residents.resident_of(corps)

## Cette clé désigne-t-elle encore quelqu'un de la rue ou de la ville ?
func _existe(cle: String) -> bool:
    if cle.begins_with("p:"):
        return pedestrians.par_id.has(cle.substr(2))
    var id := cle.substr(2)
    return cle.begins_with("h:") and id.is_valid_int() and not residents.sim.resident(int(id)).is_empty()

func _corps(cle: String) -> Node3D:
    if cle.begins_with("p:"):
        return pedestrians.par_id.get(cle.substr(2))
    var id := int(cle.substr(2))
    return residents.cast[id].body if residents.cast.has(id) else null

## Examiner d'abord ce que demande la mission, sinon ramasser.
func action_use() -> void:
    if phone_open and mission.stage=="incoming" and not missions.ouverte(mission,player_index,game_minute()):
        actualiser_missions()   # l'appel d'un autre, ou hors des heures prévues
        return
    var avant: String = mission.stage
    var pas: int = mission.parcours.size() if "parcours" in mission else 0
    super()
    var agi: bool = mission.stage!=avant or ("parcours" in mission and mission.parcours.size()!=pas)
    if agi:
        if not mission.replique.is_empty():
            social_reply = "%s : %s" % [mission.replique.qui,mission.replique.texte]
            social_time = 5.0
            var corps = pedestrians.par_id.get(mission.replique.id)
            if corps!=null:
                pedestrians.begin_callout(corps,actor().global_position,4.0)
        mission.replique = {}
        if "parcours" in mission and mission.parcours.size()!=pas:
            var attente: int = chapitre.attente(mission,mission.parcours[-1])
            if attente>0:
                _passer_le_temps(attente)
                _annoncer("%d minutes plus tard" % attente,"Les costumes sont finis.",true)
        # Une mission créée montre ses réponses ; « Je suis devant » laisse ouvrir le téléphone.
        if mission.stage=="choice" and "parcours" in mission:
            phone_open = true
    elif not phone_open:
        var id: String = inventaire.ramasser(player_index,actor().global_position)
        if not id.is_empty():
            _annoncer(inventaire.nom(id),"Dans ton sac",true)
            objets_rue.actualiser(inventaire)
        elif not inventaire.proche(actor().global_position).is_empty():
            _annoncer("Pas de place","Pose quelque chose d'abord.",false)
    _compter_mission()

## Une mission qui vient de finir rapporte son argent et rapproche les gens aidés.
func _compter_mission() -> void:
    if mission.stage!="completed" or _finies.has(mission):
        return
    _finies[mission] = true
    var fin: Array = chapitre.annonce(mission)
    if not fin.is_empty():
        _annoncer(fin[0],fin[1],true)
    if mission.reward>0:
        argent.emit(mission.owner,mission.reward,mission.textes.titre)
    var aides := {}
    if "parcours" in mission:
        for id in mission.parcours:
            var qui: String = mission.etape(id).get("personne","")
            if not qui.is_empty():
                aides["p:"+qui] = true
    for cle in aides:
        relations.noter(mission.owner,cle,"service",_jour(),mission.textes.titre)

## Une démarche choisie dans le carnet : le système des conséquences décide,
## ici on paie et on fait passer le temps.
func _demande(action: String, valeur: Variant) -> void:
    match action:
        "suivre": _suivre_mission(str(valeur))
        "poser":
            var p := actor().global_position
            var devant := Vector3(-sin(actor().direction),0,-cos(actor().direction))*.6
            if inventaire.poser(player_index,str(valeur),Vector3(p.x+devant.x,0,p.z+devant.z)):
                objets_rue.actualiser(inventaire)
        "offrir": _offrir(str(valeur))
        "rejoindre":
            _but_perso = str(valeur)
            _fermer_menu()
        "atelier": toggle_config_editor()
    if action!="demarche":
        update_hud()
        return
    var offre: Dictionary = standing.resolve(str(valeur),poche(player_index),QUARTIER,game_minute())
    if not offre.possible:
        return
    depenses[player_index] += int(offre.cout_fcfa)
    if int(offre.cout_fcfa)>0:
        argent.emit(player_index,-int(offre.cout_fcfa),DEMARCHES[valeur])
    _passer_le_temps(int(offre.duree_min))
    _annoncer("C'est réglé" if int(offre.niveau_final)==0 else "Tu as fait un pas","%s. %s" % [DEMARCHES[valeur],"Tu peux repartir." if int(offre.niveau_final)==0 else "Reste calme pour la suite."],true)
    _fermer_menu()
    update_hud()

func _passer_le_temps(minutes: int) -> void:
    if minutes>0:
        clock_anchor_minute += minutes
        lighting_minute = -1
        update_daylight()

func _fermer_menu() -> void:
    ui.fermer()
    menu_open = false
    _repit = 2

## Depuis le carnet : reprendre une mission en cours ou rappeler quelqu'un.
func _suivre_mission(id: String) -> void:
    var m = missions.trouver(id)
    if m==null or m.stage=="completed":
        return
    mission = m
    _fermer_menu()
    phone_open = m.stage in ["incoming","choice"]

func _offrir(id: String) -> void:
    var cle := _voisin()
    if cle.is_empty() or not inventaire.catalogue[id].donner or not inventaire.retirer(player_index,id):
        return
    relations.noter(player_index,cle,"cadeau",_jour(),inventaire.nom(id).to_lower())
    var corps := _corps(cle)
    if cle.begins_with("p:"):
        pedestrians.begin_callout(corps,actor().global_position,3.0)
    _annoncer("Offert à "+str(corps.identity),inventaire.nom(id),true)
    _fermer_menu()

func _annoncer(titre: String, detail: String, bien: bool) -> void:
    _annonce = {"titre":titre,"detail":detail,"bien":bien}
    _annonce_reste = 5.0

func update_hud() -> void:
    super()
    if ui==null or not ui.is_node_ready():
        return
    var minute := game_minute()
    var p := actor().global_position
    var ici := ORIGINE_CARTE+Vector2(p.x,p.z)
    var local: Dictionary = conditions.conditions(conditions.sector(p),minute)
    var donnees := {
        "heure":"%02d:%02d" % [int(minute/60.0)%24,minute%60],"nom":actor().identity,
        "jour":["lundi","mardi","mercredi","jeudi","vendredi","samedi","dimanche"][int(minute/1440.0)%7],
        "courant":local.power,"eau":local.water,"sante":actor().condition.status_text(),
        "retour_courant":_heure(conditions.event_end(conditions.sector(p),"power",minute)),
        "position":ici,"cap":-heading,"argent":{"poche":poche(player_index)},
        "appel":{"qui":mission.textes.contact,"etat":"Appel entrant","rappel":""},
        "objectif":{},"actions":[],"sous_titre":{},"annonce":_annonce if _annonce_reste>0 else {}}
    _situation(donnees,minute,ici)
    _mission(donnees,p)
    _rejoindre(donnees,p)
    var au_sol: Dictionary = inventaire.proche(p)
    if not au_sol.is_empty() and donnees.actions.is_empty():
        var la := Vector3(au_sol.x,.35,au_sol.z)
        if not camera.is_position_behind(la):
            donnees.actions.append({"touche":"E","verbe":"Ramasser : "+inventaire.nom(au_sol.id),"ecran":_ecran(la)})
    _rencontre(donnees,p)
    _commerce(donnees,p)
    if ui.ecran!=null:
        _carnet(donnees,minute)
        donnees["trajet"] = _trajet(minute)
        donnees["en_ce_moment"] = _faits(local,minute)
        donnees["sac"] = _sac()
        if ui.nom_ecran=="Gens":
            _gens(donnees,minute,ici)
    ui.etat.definir(donnees)
    var ecran = ui.telephone.ecran
    ecran.contact = mission.textes.contact
    ecran.fil = [{"de":"elle","texte":mission.note,"heure":donnees.heure}]
    ecran.reponses = mission.reponses() if mission.owner==player_index else []
    if phone_open:
        ui.ouvrir_telephone("appel" if mission.stage=="incoming" else "messages")
    else:
        ui.ranger_telephone()

func _heure(minute: int) -> String:
    return "" if minute<0 else "%02d:%02d" % [int(minute/60.0)%24,minute%60]

## Réputation, réactions des gens et police, telles que le jeu les calcule.
func _situation(donnees: Dictionary, minute: int, ici: Vector2) -> void:
    var s: Dictionary = standing.etat(QUARTIER,minute)
    var a: Dictionary = configuration.data.modules.affichage
    # La police cherche là où l'on t'a vu : la zone ne suit pas le joueur.
    var signaux: int = s.police.niveau*10+standing.police.pending.size()
    if signaux>_alertes[player_index]:
        _vu[player_index] = ici
        _vibrer(.6,.35)
    _alertes[player_index] = signaux
    s.police["zone"] = _vu[player_index] if s.police.niveau>0 else null
    s.police["rayon"] = 60.0+s.police.niveau*45.0
    if not a.afficher_police:
        s.police = {"niveau":0,"alerte_dans_min":-1}
    if not a.afficher_population:
        s.population = {"niveau":0}
    donnees.merge(s)
    var libelle: String = s.reputation.libelle
    var avant: String = _libelles[player_index]
    if not avant.is_empty() and avant!=libelle:
        _annoncer("%s à %s" % [libelle,ui.etat.lire("quartier")],"Avant : %s" % avant.to_lower(),s.reputation.valeur>float(ui.etat.lire("reputation").valeur))
    _libelles[player_index] = libelle

func _mission(donnees: Dictionary, p: Vector3) -> void:
    if mission.owner!=player_index or not mission.lieux.has(mission.stage):
        return
    var but: Vector3 = mission.target_position()
    var metres := Vector2(p.x-but.x,p.z-but.z).length()
    donnees.objectif = {"titre":mission.textes.titre,"detail":mission.lieux[mission.stage].but,"metres":roundi(metres)}
    if camera.is_position_behind(but):
        return
    marker.visible = marker.visible and _interlocuteur()==null   # pas d'anneau sous les pieds de quelqu'un
    donnees.objectif["ecran"] = _ecran(but+Vector3(0,2.6,0))
    if metres<=float(mission.textes.rayon):
        var qui = _interlocuteur()
        var verbe: String = "Parler à "+qui.identity if qui!=null else "Examiner"
        donnees.actions.append({"touche":"E","verbe":verbe,"ecran":_ecran(but+Vector3(0,1.4,0))})

## Corps de la personne que l'étape en cours demande de voir, sinon null.
func _interlocuteur():
    if mission.owner!=player_index or not "parcours" in mission or not mission.lieux.has(mission.stage):
        return null
    return pedestrians.par_id.get(mission.etape(mission.stage).personne)

## Point du monde vers l'écran, gardé dans le cadre.
func _ecran(point: Vector3) -> Vector2:
    var cadre: Vector2 = ui.racine.size
    return camera.unproject_position(point).clamp(Vector2(60,150),cadre-Vector2(420,220))

func _rencontre(donnees: Dictionary, p: Vector3) -> void:
    if not encounters.pending.is_empty() and not phone_open:
        donnees.sous_titre = {"qui":str(encounters.pending.speaker),"texte":str(encounters.pending.line)}
        if is_instance_valid(encounter_speaker) and not camera.is_position_behind(encounter_speaker.global_position):
            var la := _ecran(encounter_speaker.global_position+Vector3(.35,1.7,0))
            donnees.actions.append({"touche":"H","verbe":"Répondre","ecran":la})
            donnees.actions.append({"touche":"N","verbe":"Décliner","ecran":la+Vector2(0,50)})
        return
    var parole: String = social_reply if social_time>0.0 else pedestrians.overheard(p)
    if parole.contains(" : "):
        donnees.sous_titre = {"qui":parole.get_slice(" : ",0),"texte":parole.substr(parole.find(" : ")+3)}
    elif not parole.is_empty():
        donnees.sous_titre = {"qui":"","texte":parole}
    var proche := person_nearby()
    if proche!=null and proche!=_interlocuteur() and social_time<=0.0 and not camera.is_position_behind(proche.global_position):
        donnees.actions.append({"touche":"G","verbe":"Saluer "+str(proche.identity),"ecran":_ecran(proche.global_position+Vector3(.3,1.7,0))})

## La mission garde la touche E quand son repère est à portée.
func _commerce(donnees: Dictionary, p: Vector3) -> void:
    if commerce==null or phone_open or donnees.actions.any(func(a: Dictionary) -> bool: return a.touche=="E"):
        return
    var aide: Dictionary = commerce.indication(p)
    if not aide.is_empty() and not camera.is_position_behind(aide.point):
        donnees.actions.append({"touche":"E","verbe":aide.verbe,"ecran":_ecran(aide.point)})

func _carnet(donnees: Dictionary, minute: int) -> void:
    var carnet := {"missions":[],"suivie":{},"comptes":[],"dettes":[],"njangi":{}}
    for m in missions.du_carnet(player_index,minute)+([] if missions.liste.has(mission) or mission.owner!=player_index else [mission]):
        var ou: String = "%s, %s" % [m.textes.contact,"à rappeler" if m.stage=="incoming" else "terminée" if m.stage=="completed" else ui.etat.lire("quartier")]
        carnet.missions.append({"id":m.identifiant,"titre":m.textes.titre,"lieu":ou,"gain":m.reward if m.stage=="completed" else m.textes.recompense,"suivie":m==mission and m.stage!="completed","faite":m.stage=="completed"})
    if mission.stage!="incoming" and mission.owner==player_index:
        carnet.suivie = {"titre":mission.textes.contact,"etapes":mission.etapes(),"note":mission.note}
    var solde: int = missions.gains_archives[player_index]
    if solde>0:
        carnet.comptes.append(["","Anciennes missions",solde,solde])
    for m in missions.liste:
        if m.owner==player_index and m.reward>0:
            solde += m.reward
            carnet.comptes.append(["",m.textes.contact,m.reward,solde])
    if depenses[player_index]>0:
        carnet.comptes.append(["","Démarches",-depenses[player_index],poche(player_index)])
    donnees["carnet"] = carnet
    var noms := {}
    var quartiers: Dictionary = residents.sim.town.routines.quartiers
    for q in quartiers:
        var v: float = standing.reputation(q,minute)
        if q==QUARTIER or absf(v)>=1.0:
            noms[ui.etat.lire("quartier") if q==QUARTIER else quartiers[q].nom] = v
    donnees["reputations"] = noms
    var liste := []
    for methode in DEMARCHES:
        var o: Dictionary = standing.quote(methode,poche(player_index),QUARTIER,minute)
        if o.raison!="Rien à régler.":
            liste.append({"id":methode,"nom":DEMARCHES[methode],"cout":o.cout_fcfa,"duree":o.duree_min,"possible":o.possible,"raison":o.raison})
    donnees["demarches"] = liste

## Prix calculés par residents/pricing.gd : distance, heure, pluie, relation.
func _trajet(minute: int) -> Dictionary:
    var avis: float = standing.reputation(QUARTIER,minute)
    var moyens := []
    for q in [["taxi_ramassage","taxi"],["moto","motorcycle"],["taxi_depot","car-profile"]]:
        var t: Dictionary = residents.pricing.ride(q[0],QUARTIER,"bonapriso",minute,avis)
        if t.is_empty():
            continue
        # Les montants sont arrondis : on dit ce qui joue, pas un détail au franc près.
        var motifs: Array = t.details.slice(1).map(func(d): return d.motif.to_lower())
        var note := "Prix habituel, à discuter." if motifs.is_empty() else "Tient compte de : %s." % ", ".join(motifs)
        moyens.append([t.nom.get_slice(" (",0),"%d min" % t.minutes,Interface.VV.montant(t.prix),q[1],note])
    return {"itineraire":"akwa_bonapriso","arrivee":"Bonapriso","detail":"Depuis Akwa, par Bonanjo","moyens":moyens}

func _faits(local: Dictionary, minute: int) -> Array:
    var res := []
    if not local.power:
        res.append(["lightning-slash","Délestage jusqu'à "+_heure(conditions.event_end(conditions.sector(actor().global_position),"power",minute))])
    if not local.water:
        res.append(["drop","Eau coupée"])
    if float(weather_state.get("rain",0.0))>.05:
        res.append(["cloud-rain",str(weather_state.label)])
    if local.rush:
        res.append(["users-three","Heure de pointe"])
    return res

## Personne à rejoindre, choisie sur l'écran Gens. La mission suivie passe avant.
func _rejoindre(donnees: Dictionary, p: Vector3) -> void:
    if _but_perso.is_empty():
        return
    var corps := _corps(_but_perso)
    if corps==null or corps.global_position.distance_to(p)<2.2:
        if corps==null:
            _annoncer("Déjà parti","Cette personne n'est plus dans la rue.",false)
        _but_perso = ""
        return
    if not donnees.objectif.is_empty():
        return
    var la := corps.global_position
    donnees.objectif = {"titre":str(corps.identity),"detail":"Rejoindre","metres":roundi(Vector2(p.x-la.x,p.z-la.z).length())}
    if not camera.is_position_behind(la):
        donnees.objectif["ecran"] = _ecran(la+Vector3(0,2.3,0))

func _sac() -> Dictionary:
    var cle := _voisin()
    return {"objets":inventaire.sacs[player_index].map(func(id): return inventaire.catalogue[id]),"poids_course":inventaire.poids_course,
        "pres":"" if cle.is_empty() else str(_corps(cle).identity)}

## Les gens que ce protagoniste connaît, là où leur journée les a menés.
func _gens(donnees: Dictionary, minute: int, ici: Vector2) -> void:
    var sim = residents.sim
    var jour := _jour()
    var gens := [{"nom":"Toi","x":ici.x,"z":ici.y}]
    var cles := [""]
    for cle in relations.proches(player_index,jour).filter(_existe).slice(0,int(relations.regles.affiches)):
        var corps := _corps(cle)
        var g := {"id":cle,"lien":relations.lien(player_index,cle,jour),"present":corps!=null,"memoire":relations.souvenirs(player_index,cle,jour)}
        if corps!=null:
            g.merge({"x":ORIGINE_CARTE.x+corps.global_position.x,"z":ORIGINE_CARTE.y+corps.global_position.z})
        if cle.begins_with("p:"):
            g.merge({"nom":str(corps.identity),"role":"Dans ta rue","ou":ui.etat.lire("rue")})
        else:
            var id := int(cle.substr(2))
            var r: Dictionary = sim.resident(id)
            var e: Dictionary = sim.state_at(id,minute)
            var q: Dictionary = sim.town.routines.quartiers[str(e.lieu).get_slice("/",0)]
            g.merge({"nom":r.prenom,"role":sim.town.routines.metiers[r.metier].nom,"ou":"%s, %s" % [q.nom,e.nom]})
            if corps==null:   # même origine que la carte : 9,70° E, 4,045° N
                g.merge({"x":(q.lon-9.70)*111320.0*cos(deg_to_rad(4.045)),"z":-(q.lat-4.045)*110574.0})
            g["mefiant"] = sim.opinion(id,jour,player_index)<=float(relations.regles.mefiance)
            var dits := []
            for souvenir in sim.memories(id):
                if int(souvenir.qui)!=player_index:
                    continue
                var fait: String = standing._title(souvenir.type)
                if souvenir.source=="entendu":
                    dits.append(fait)
                elif not fait.is_empty() and g.memoire.size()<4:
                    g.memoire.append("Présent ce jour-là : %s." % fait.to_lower())
            if not dits.is_empty():
                g["rumeur"] = ", ".join(dits)+"."
        gens.append(g)
        cles.append(cle)
    donnees["gens"] = gens
    donnees["liens"] = _liens(gens,cles)

## Fils entre les gens : le joueur, les habitants liés entre eux, les causeurs.
func _liens(gens: Array, cles: Array) -> Dictionary:
    var fils := []
    var rumeur := []
    for i in range(1,cles.size()):
        fils.append([0,i,gens[i].lien])
        for j in range(i+1,cles.size()):
            if cles[i].begins_with("h:") and cles[j].begins_with("h:"):
                var liens: Dictionary = residents.sim.town.links[int(cles[i].substr(2))]
                var autre := int(cles[j].substr(2))
                if liens.has(autre):
                    var amis: bool = liens[autre].affinite>=residents.sim.FRIEND
                    fils.append([i,j,2 if amis else 1])
                    if amis and gens[i].has("rumeur")!=gens[j].has("rumeur"):
                        continue
                    if amis and gens[i].has("rumeur"):
                        rumeur.append([i,j])
            elif pedestrians.conversations.any(func(c): return _corps(cles[i]) in [c.a,c.b] and _corps(cles[j]) in [c.a,c.b]):
                fils.append([i,j,2])
    return {"fils":fils,"rumeur":rumeur}
