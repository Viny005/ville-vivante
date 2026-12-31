extends "res://test_parcours_joueur.gd"
## Missions 1 à 3 du chapitre d'Akwa jouées au clavier depuis une nouvelle
## partie : chaque trajet est marché, chaque objet vient d'une étape ou du sol.
## Seule l'heure est avancée, une fois, pour atteindre l'appel du soir.
## La partie est écrite sur disque, la scène fermée puis rouverte, deux fois. Il
## n'existe pas encore de sauvegarde du jeu complet : le test réunit les points de
## branchement existants, l'heure et la position.
const ETAT := "user://essai_chapitre_marche.json"
const REUNIES := ["missions","inventaire","relations"]
var versements := []

func run() -> void:
    var saved := profile()
    await ouvrir()
    check(world.game_minute()==702 and world.mission.identifiant=="origine","nouvelle partie, premier appel")
    await decrocher()
    var m = world.mission
    await etape("tour")
    await etape("portail")
    if not world.phone_open:
        await press(KEY_TAB)
    await press(KEY_2)
    await ranger()
    check(m.stage=="completed" and versements==[[0,1500]],"mission 1 finie à pied, payée une fois")

    await sonnerie("promesse_fermetures")
    await decrocher()
    m = world.mission
    await etape("commande",KEY_1)
    await etape("mercerie",KEY_2)
    await etape("ambulante")
    await etape("rendre_noires")
    check(m.stage=="completed" and m.outcome=="noires","mission 2 finie à pied, avec les fermetures de Claudine")

    await at_hour(940)
    await sonnerie("promesse_chambre")
    await decrocher()
    await etape("atelier",KEY_2)
    await etape("isaac")
    m = world.mission
    check(m.stage=="sylvie" and world.inventaire.possede(0,"rallonge") and not courant(),"rallonge empruntée, courant coupé")
    await poser("rallonge")
    var depot: Vector3 = world.actor().global_position
    var avant := [world.inventaire.snapshot(),m.parcours.duplicate()]
    var minute: int = world.game_minute()
    check(await go(m.target_position,1.9),"arrivée chez Sylvie sans la rallonge")
    var arrivee: int = world.game_minute()
    await press(KEY_E)
    check(m.stage=="sylvie" and avant==[world.inventaire.snapshot(),m.parcours] and world.game_minute()-arrivee<=1 and m.note.contains("Rallonge d'Isaac"),"sans rallonge, Sylvie ne coud pas : étape, objets et heure inchangés")

    await relancer("en cours de mission 3")
    m = world.mission
    check(m.identifiant=="promesse_chambre" and m.stage=="sylvie" and world.game_minute()>=minute and not courant(),"mission 3 reprise au même point, courant toujours coupé")
    check(world.inventaire.au_sol.any(func(o): return o.id=="rallonge"),"la rallonge attend au sol")
    check(await go(func(): return depot,1.0),"retour à la rallonge")
    await press(KEY_E)
    check(world.inventaire.possede(0,"rallonge"),"rallonge ramassée")
    await etape("sylvie")
    check(world.inventaire.possede(0,"rallonge") and world.inventaire.possede(0,"costumes_finis"),"costumes cousus, rallonge gardée pour Isaac")
    await etape("rendre")
    await etape("livrer")
    await etape("chambre",KEY_2)
    await etape("cle")
    check(m.stage=="completed" and m.outcome=="cahier" and world.inventaire.sacs[0].count("cle_chambre")==1,"clé reçue de Samuel, mission 3 finie à pied")
    await frames(4)
    check(courant() and world.poche(0)==1500 and versements.is_empty(),"courant revenu, montants du chapitre à zéro")

    await relancer("après la remise de la clé")
    await frames(30)
    check(world.missions.trouver("promesse_chambre").stage=="completed" and world.inventaire.sacs[0].count("cle_chambre")==1 and courant(),"chapitre toujours fini, une seule clé, courant présent")
    check(versements.is_empty() and world._annonce.get("titre","")!="Fin du chapitre d'Akwa","rien n'est versé ni annoncé une seconde fois")
    DirAccess.remove_absolute(ETAT)
    check(profile()==saved,"profil enregistré du joueur intact")
    world.queue_free()
    await frames(4)
    fini = true
    check(temoin.erreurs.is_empty(),"aucune erreur du moteur ni des scripts")
    bilan()

func ouvrir() -> void:
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(12)
    # Le profil du joueur n'a pas été lu ; à partir d'ici le téléphone sonne seul.
    world.test_mode = false
    versements.clear()
    world.argent.connect(func(qui,montant,_motif): versements.append([qui,montant]))

func courant() -> bool:
    return world.conditions.conditions("commerces",world.game_minute()).power

func ranger() -> void:
    if world.phone_open:
        await press(KEY_TAB)

func decrocher() -> void:
    await press(KEY_TAB)
    await press(KEY_E)
    check(world.mission.owner==0 and world.mission.stage!="incoming","appel décroché : "+world.mission.textes.titre)
    await ranger()

## Attend que le téléphone sonne de lui-même. Un autre appel est remis à plus tard.
func sonnerie(id: String) -> void:
    for _i in 900:
        if world.mission.identifiant==id:
            break
        if world.mission.stage=="incoming" and not world.mission.reportee:
            await press(KEY_TAB)
            await press(KEY_R)
            await ranger()
        await physics_frame
    check(world.mission.identifiant==id and world.mission.stage=="incoming","le téléphone sonne : "+world.mission.textes.titre)

## Marche jusqu'au but de l'étape, agit avec E, puis répond si on le demande.
func etape(id: String, reponse := KEY_NONE) -> void:
    var m = world.mission
    if m.stage!=id:
        check(false,"étape attendue %s, en cours %s" % [id,m.stage])
        return
    var arrive := await go(m.target_position,1.9,90.0)
    await press(KEY_E)
    if reponse!=KEY_NONE and m.stage=="choice":
        await press(reponse)
        await ranger()
    check(arrive and m.stage!=id and m.stage!="choice" or id=="portail" and m.stage=="choice","à pied : %s" % m.lieux[id].but)

## Carnet, deux onglets à droite, flèches jusqu'à l'objet, X, Échap.
func poser(id: String) -> void:
    await press(KEY_B)
    await press(KEY_E)
    await press(KEY_E)
    await frames(4)
    check(world.ui.nom_ecran=="Sac","sac ouvert au clavier")
    var hasard := RandomNumberGenerator.new()
    hasard.seed = 190   # toujours le même chemin d'essai
    for _i in 80:
        if world.ui.ecran.fiche().get("id","")==id:
            break
        await press([KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP][hasard.randi()%4])
    if world.ui.ecran.fiche().get("id","")==id:
        await press(KEY_X)
    await press(KEY_ESCAPE)
    check(not world.inventaire.possede(0,id) and world.inventaire.au_sol.any(func(o): return o.id==id),"objet posé depuis le sac : "+world.inventaire.nom(id))

func relancer(quand: String) -> void:
    var p: Vector3 = world.actor().position
    var etat := {"minute":world.game_minute(),"position":[p.x,p.y,p.z]}
    for cle in REUNIES:
        etat[cle] = world.get(cle).snapshot()
    var fichier := FileAccess.open(ETAT,FileAccess.WRITE)
    fichier.store_string(JSON.stringify(etat))
    fichier.close()
    var ecrit := FileAccess.get_file_as_string(ETAT)
    var poche: int = world.poche(0)
    world.queue_free()
    await frames(4)
    await ouvrir()
    var lu: Dictionary = JSON.parse_string(ecrit)
    world.test_mode = true   # rien ne sonne pendant la lecture
    world.clock_anchor_minute = int(lu.minute)
    world.clock_anchor_elapsed = world.time_elapsed
    world.actor().position = Vector3(lu.position[0],lu.position[1],lu.position[2])
    var bon := true
    for cle in REUNIES:
        bon = world.get(cle).restore(lu[cle]) and bon
    versements.clear()
    world.test_mode = false
    await frames(4)
    var apres := {}
    for cle in REUNIES:
        apres[cle] = world.get(cle).snapshot()
    check(bon and REUNIES.all(func(cle): return JSON.parse_string(JSON.stringify(apres[cle]))==lu[cle]) and world.poche(0)==poche,"partie rouverte %s : missions, sac, relations et argent identiques" % quand)
