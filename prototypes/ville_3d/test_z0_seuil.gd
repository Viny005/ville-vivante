extends SceneTree
## Akwa Z0 : passer de la rue à un intérieur et revenir, une seule action par appui sur E.
## godot --headless --fixed-fps 60 --quit-after 9000 --path prototypes/ville_3d --script test_z0_seuil.gd -- --verify
## Sans ligne « BILAN SEUILS » à la fin, le test s'est arrêté trop tôt : c'est un échec.
##
## Si la scène du jeu ne contient aucun accès, le test l'écrit (« AUCUN ACCÈS »), puis
## essaie la boutique de interieurs/ en l'ajoutant lui-même. Ce second résultat ne
## prouve rien sur le jeu. Avec « --acces-requis », l'absence d'accès est un échec.
const Commerce = preload("res://interieurs/commerce.gd")
const Mission = preload("res://mission.gd")

enum Touche {RIEN, APPUI, REPETITION, RELACHE}

const RUE := Vector3(-.7,.12,2.2)
const COMPTOIR := Vector3(-.3,.12,-3)
const DEVANT_COUR := Vector3(1.2,.12,-6.2)
## Assez loin du rideau pour ne pas le retenir, trop loin du comptoir pour parler.
const DERRIERE_RIDEAU := Vector3(-.7,.12,-1)

var passed := 0
var failed := 0
var world
var commerce
var branche := false

## Effets constatés depuis le dernier remettre().
var portes := 0
var sorties := 0
var paroles := 0
var eaux := 0
var lieux: Array[String] = []
var _porte := false
var _sortie := 0.0
var _geste := 0.0
var _jet := 0.0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await images(12)
    await touche_dans_la_scene()
    var acces := chercher_acces()
    branche = not acces.is_empty()
    if branche:
        print("ACCÈS TROUVÉS DANS LA SCÈNE : ",acces.size())
        for noeud: Node in acces:
            check(noeud.get_script()==Commerce,"accès connu de ce test : "+str(noeud.get_path()))
            if noeud.get_script()==Commerce:
                commerce = noeud
    else:
        print("AUCUN ACCÈS : la scène main.tscn ne propose aucun intérieur où entrer.")
        print("La suite essaie la boutique ajoutée par le test, pas le jeu tel qu'il est.")
        if "--acces-requis" in OS.get_cmdline_user_args():
            check(false,"accès intérieur présent dans la scène")
        commerce = Commerce.new()
        world.add_child(commerce)
        commerce.installer(world.conditions)
    if commerce!=null:
        world.conditions.events.clear()
        await aller_retour()
        await comptoir()
        await porte_de_la_cour()
        await rideau_ferme()
        if branche:
            await mission_prioritaire()
    print("BILAN SEUILS ",passed," réussis / ",failed," échecs",
        "" if branche else " (AUCUN ACCÈS dans la scène, boutique essayée à part)")
    quit(1 if failed>0 else 0)

## Un accès est un nœud qui sait dire si l'on est dedans et répondre à E.
func chercher_acces() -> Array[Node]:
    var trouves: Array[Node] = []
    for noeud: Node in world.find_children("*","",true,false):
        if noeud.has_method("interagir") and noeud.has_method("dedans"):
            trouves.append(noeud)
    return trouves

# --- Avancer et compter -------------------------------------------------------

## Une image physique. L'événement clavier part avant la lecture des touches par le jeu.
func image(touche := Touche.RIEN) -> void:
    await physics_frame
    observer()
    if touche!=Touche.RIEN:
        clavier(touche)
    if commerce!=null and not branche:
        # Même ordre que le branchement décrit dans interieurs/README.md.
        if Input.is_action_just_pressed("interact"):
            commerce.interagir(ici())
        commerce.tick(1.0/60.0,world.game_minute(),world.actor(),world.characters)

func images(nombre: int) -> void:
    for _i in nombre:
        await image()

## Vraie touche E, avec les répétitions que le système envoie quand on la garde enfoncée.
func clavier(touche: Touche) -> void:
    var evenement := InputEventKey.new()
    evenement.keycode = KEY_E
    evenement.pressed = touche!=Touche.RELACHE
    evenement.echo = touche==Touche.REPETITION
    Input.parse_input_event(evenement)
    Input.flush_buffered_events()

func tenir(nombre: int) -> void:
    await image(Touche.APPUI)
    for i in nombre:
        await image(Touche.REPETITION if i%2==1 else Touche.RIEN)

func relacher() -> void:
    await image(Touche.RELACHE)
    await images(3)

func appuyer() -> void:
    await tenir(2)
    await relacher()

func marcher(action: StringName, nombre: int) -> void:
    Input.action_press(action)
    await images(nombre)
    Input.action_release(action)
    await images(8)

## Marcher en gardant E enfoncée.
func marcher_en_tenant(action: StringName, nombre: int) -> void:
    Input.action_press(action)
    await tenir(nombre)
    Input.action_release(action)
    await images(8)
    await relacher()

func ici() -> Vector3:
    return world.actor().global_position

func lieu() -> String:
    if commerce.dans_boutique(ici()):
        return "boutique"
    return "cour" if commerce.dans_cour(ici()) else "rue"

func placer(local: Vector3) -> void:
    world.actor().global_position = commerce.to_global(local)
    world.actor().velocity = Vector3.ZERO
    await images(10)

func heure(minute: int) -> void:
    world.clock_anchor_minute = minute
    world.clock_anchor_elapsed = world.time_elapsed

func remettre() -> void:
    portes = 0
    sorties = 0
    paroles = 0
    eaux = 0
    lieux = [lieu()]
    memoriser()
    # Un minuteur déjà en cours ne compte pas : la première image sert de départ.
    _sortie = INF
    _geste = INF
    _jet = INF

func memoriser() -> void:
    _porte = commerce.arriere_ouverte
    _sortie = commerce._sortie_reste
    _geste = commerce.vendeuse._geste_reste
    _jet = commerce._jet_reste

## Un minuteur qui ne baisse pas vient d'être relancé, même à la même valeur.
func relance(avant: float, maintenant: float) -> bool:
    return maintenant>0.0 and maintenant>avant-.005

func observer() -> void:
    if commerce==null or lieux.is_empty():
        return
    if commerce.arriere_ouverte!=_porte:
        portes += 1
    if relance(_sortie,commerce._sortie_reste):
        sorties += 1
    # Hors de vue, la vendeuse est figée et son geste ne baisse plus.
    if commerce.vendeuse.visible and relance(_geste,commerce.vendeuse._geste_reste):
        paroles += 1
    if relance(_jet,commerce._jet_reste):
        eaux += 1
    if lieux.back()!=lieu():
        lieux.append(lieu())
    memoriser()

func actions() -> int:
    return portes+sorties+paroles+eaux

# --- Scène du jeu, sans rien ajouter ------------------------------------------

func touche_dans_la_scene() -> void:
    # Deux étapes au même endroit : une action en trop se verrait aussitôt.
    world.mission = Mission.new()
    world.mission.accept(world.player_index)
    for etape: String in ["tour","portail"]:
        world.mission.lieux[etape].x = ici().x
        world.mission.lieux[etape].z = ici().z
    await tenir(60)
    check(world.mission.stage=="portail","scène du jeu : E gardée enfoncée ne valide qu'une étape")
    await relacher()
    check(world.mission.stage=="portail","scène du jeu : relâcher E ne valide rien")
    await appuyer()
    check(world.mission.stage=="choice","scène du jeu : un nouvel appui valide l'étape suivante")
    world.mission = Mission.new()

# --- Boutique -----------------------------------------------------------------

func aller_retour() -> void:
    heure(720)
    world.heading = PI*.5   # vers la façade
    await placer(RUE)
    await images(110)
    check(commerce.seuil_avant.disabled,"rideau levé en journée")
    remettre()
    for _tour in 2:
        await marcher(&"walk_forward",95)
        await marcher(&"walk_back",110)
    check(lieux==["rue","boutique","rue","boutique","rue"],"deux allers-retours à pied, chaque seuil franchi une fois : "+str(lieux))
    check(actions()==0,"franchir le seuil ne déclenche aucune action")
    await placer(RUE)
    remettre()
    await marcher_en_tenant(&"walk_forward",95)
    check(lieux==["rue","boutique"],"entrée avec E gardée enfoncée : "+str(lieux))
    await marcher_en_tenant(&"walk_back",110)
    check(lieux==["rue","boutique","rue"],"sortie avec E gardée enfoncée : "+str(lieux))
    # Le second appui part de l'intérieur, où la vendeuse peut répondre une fois.
    check(paroles<=1 and portes+sorties+eaux==0,"E gardée enfoncée au passage du seuil : pas d'action répétée")

func comptoir() -> void:
    await placer(COMPTOIR)
    remettre()
    await tenir(90)
    await relacher()
    check(paroles==1 and actions()==1,"comptoir : une réponse pour un appui long, compté "+str(paroles))
    await appuyer()
    check(paroles==2 and actions()==2,"comptoir : une réponse de plus au nouvel appui, compté "+str(paroles))

func porte_de_la_cour() -> void:
    await placer(DEVANT_COUR)
    check(not commerce.arriere_ouverte,"porte de la cour fermée au départ")
    remettre()
    await tenir(90)
    await relacher()
    check(portes==1 and commerce.arriere_ouverte,"appui long : la porte s'ouvre et ne se referme pas, mouvements "+str(portes))
    await appuyer()
    check(portes==2 and not commerce.arriere_ouverte,"nouvel appui : la porte se ferme")
    await placer(DEVANT_COUR)
    remettre()
    await marcher_en_tenant(&"walk_forward",60)
    check(lieux==["boutique","cour"] and commerce.arriere_ouverte,"ouvrir et passer dans la cour sans lâcher E : "+str(lieux))
    check(actions()==1,"arriver près du robinet avec E enfoncée ne l'ouvre pas, actions "+str(actions()))
    await marcher(&"walk_back",60)
    check(lieux==["boutique","cour","boutique"] and actions()==1,"retour de la cour sans action de plus : "+str(lieux))
    await placer(DEVANT_COUR)
    remettre()
    for _i in 3:
        await appuyer()
    check(portes==3 and not commerce.arriere_ouverte,"trois appuis courts : trois mouvements, compté "+str(portes))

func rideau_ferme() -> void:
    heure(1210)
    await placer(DERRIERE_RIDEAU)
    await images(130)
    check(not commerce.seuil_avant.disabled and lieu()=="boutique","rideau baissé après la fermeture, joueur à l'intérieur")
    remettre()
    # Plus long que l'ouverture (5 s) et la descente : le rideau revient en bas.
    await tenir(430)
    check(sorties==1 and actions()==1,"E gardée enfoncée : le rideau n'est relevé qu'une fois, compté "+str(sorties))
    check(not commerce.seuil_avant.disabled,"le rideau redescend même si E reste enfoncée")
    await relacher()
    await appuyer()
    check(sorties==2,"nouvel appui : le rideau se relève")
    await images(90)
    await marcher(&"walk_back",70)
    check(lieux==["boutique","rue"],"sortie à pied après la fermeture : "+str(lieux))
    await images(450)
    check(not commerce.seuil_avant.disabled,"rideau refermé derrière le joueur")
    await placer(Vector3(-.7,.12,1.4))
    remettre()
    await tenir(60)
    await relacher()
    await marcher(&"walk_forward",90)
    check(actions()==0 and lieux==["rue"],"depuis la rue, E n'ouvre pas une boutique fermée")

## Seulement si l'accès est branché : la mission et la porte répondent à la même touche.
func mission_prioritaire() -> void:
    heure(1440+600)   # le lendemain matin
    await placer(DEVANT_COUR)
    world.mission = Mission.new()
    world.mission.accept(world.player_index)
    world.mission.lieux["tour"].x = ici().x
    world.mission.lieux["tour"].z = ici().z
    remettre()
    await appuyer()
    check(world.mission.stage=="portail" and actions()==0,"repère de mission devant une porte : un appui ne fait que la mission")
    await appuyer()
    check(world.mission.stage=="portail" and portes==1,"appui suivant : la porte seulement")
    world.mission = Mission.new()
