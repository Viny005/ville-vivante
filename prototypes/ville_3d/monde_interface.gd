extends "res://world.gd"
## Relie le jeu à l'interface de res://interface. Aucune règle ici : on lit les
## systèmes, on affiche, et on leur transmet les demandes du joueur.
## L'ancien affichage reste calculé (ses tests le lisent) mais n'est plus visible.
const Interface = preload("res://interface/interface.gd")
const ORIGINE_CARTE := Vector2(-277,-553)   ## où la rue d'essai se place sur la vraie carte, en mètres
const QUARTIER := "akwa"                     ## seul quartier praticable aujourd'hui
const DEMARCHES := {"excuses":"M'excuser","dedommagement":"Dédommager","mediation":"Demander à un aîné","se_presenter":"Aller au poste"}
var ui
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

func _unhandled_input(event: InputEvent) -> void:
    if not config_editor.visible:
        if ui.traiter(event):
            menu_open = ui.ecran!=null
            get_viewport().set_input_as_handled()
            return
        if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M,KEY_B]:
            phone_open = false
            ui.etat.definir({"trajet":_trajet(game_minute())})   # le ruban est construit à l'ouverture
            ui.ouvrir("Carte" if event.keycode==KEY_M else "Carnet")
            menu_open = true
            update_hud()
            return
    super(event)

func toggle_config_editor() -> void:
    ui.fermer()
    menu_open = false
    super()
    ui.visible = not config_editor.visible

func close_config_editor() -> void:
    super()
    ui.visible = true

func apply_modules() -> void:
    super()
    var a: Dictionary = configuration.data.modules.affichage
    ui.etat.definir({"indications":a.mini_carte and ui.etat.lire("reglages").reperes==0,"zoom":a.zoom_carte,"rue":a.rue,"quartier":a.quartier,"montrer_retour":a.afficher_retour})

func _physics_process(delta: float) -> void:
    _annonce_reste = maxf(0.0,_annonce_reste-delta)
    super(delta)

func poche(qui: int) -> int:
    return maxi(0,(mission.reward if mission.owner==qui else 0)-depenses[qui])

## Une démarche choisie dans le carnet : le système des conséquences décide,
## ici on paie et on fait passer le temps.
func _demande(action: String, valeur: Variant) -> void:
    if action!="demarche":
        return
    var offre: Dictionary = standing.resolve(str(valeur),poche(player_index),QUARTIER,game_minute())
    if not offre.possible:
        return
    depenses[player_index] += int(offre.cout_fcfa)
    clock_anchor_minute += int(offre.duree_min)
    lighting_minute = -1
    update_daylight()
    _annoncer("C'est réglé" if int(offre.niveau_final)==0 else "Tu as fait un pas","%s. %s" % [DEMARCHES[valeur],"Tu peux repartir." if int(offre.niveau_final)==0 else "Reste calme pour la suite."],true)
    ui.fermer()
    menu_open = false
    update_hud()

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
    _rencontre(donnees,p)
    _commerce(donnees,p)
    if ui.ecran!=null:
        _carnet(donnees,minute)
        donnees["trajet"] = _trajet(minute)
        donnees["en_ce_moment"] = _faits(local,minute)
    ui.etat.definir(donnees)
    var ecran = ui.telephone.ecran
    ecran.contact = mission.textes.contact
    ecran.fil = [{"de":"elle","texte":mission.note,"heure":donnees.heure}]
    ecran.reponses = [mission.textes.choix_1,mission.textes.choix_2] if mission.stage=="choice" and mission.owner==player_index else []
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
    donnees.objectif["ecran"] = _ecran(but+Vector3(0,2.6,0))
    if metres<=float(mission.textes.rayon):
        donnees.actions.append({"touche":"E","verbe":"Examiner","ecran":_ecran(but+Vector3(0,1.4,0))})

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
    var proche = pedestrians.nearest(p,2.2)
    if proche==null:
        proche = residents.nearest(p,2.2)
    if proche!=null and social_time<=0.0 and not camera.is_position_behind(proche.global_position):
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
    if mission.stage!="incoming" and mission.owner==player_index:
        carnet.missions = [{"titre":mission.textes.titre,"lieu":"%s, %s" % [mission.textes.contact,ui.etat.lire("quartier")],"gain":mission.textes.recompense,"suivie":mission.stage!="completed"}]
        var ordre := ["tour","portail","choice","boutique"]
        var rang: int = 9 if mission.stage=="completed" else ordre.find(mission.stage)
        var etapes := [[mission.lieux.tour.but,rang>0],[mission.lieux.portail.but,rang>1],["Choisir quoi proposer",rang>2]]
        if mission.stage=="boutique" or mission.outcome=="tickets":
            etapes.append([mission.lieux.boutique.but,rang>3])
        carnet.suivie = {"titre":mission.textes.contact,"etapes":etapes,"note":mission.note}
    if mission.reward>0 and mission.owner==player_index:
        carnet.comptes.append(["",mission.textes.contact,mission.reward,mission.reward])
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
