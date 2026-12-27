extends SceneTree
## Chapitre d'Akwa joué depuis une nouvelle partie, dans la vraie scène, avec les
## vraies touches. Deux parties couvrent tous les choix ; la seconde enregistre et
## reprend à chaque étape. Le joueur est déposé près de chaque personne : la
## marche elle-même est contrôlée par test_parcours_joueur.gd.
const Akwa = preload("res://chapitre/akwa.gd")
const Config = preload("res://game_config.gd")
const Registre = preload("res://reglages/registre.gd")
const PARTIES := [
    {"nom":"blanches, pédale, acompte","mission_1":"choice_one","choix":[["choice_one","choice_one"],["choice_one","choice_one"],["choice_one"],["choice_one"]],"fins":["blanches","acompte","sylvie","petrole"],"reprise":false},
    {"nom":"noires, groupe, cahier","mission_1":"choice_two","choix":[["choice_two","choice_two"],["choice_two","choice_two"],["choice_two"],["choice_two"]],"fins":["noires","cahier","marcel","rechaud"],"reprise":true}]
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

func run() -> void:
    profils()
    for partie in PARTIES:
        await jouer(partie)
    await fermer()
    print("BILAN CHAPITRE ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)

func neuve() -> void:
    if world!=null:
        world.queue_free()
        await frames(3)
    world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(30)

## Avance l'horloge jusqu'à cette heure, sans jamais revenir en arrière.
func attendre(heure: int) -> void:
    world.clock_anchor_minute += posmod(heure-world.game_minute()%1440,1440)

## Laisse sonner le téléphone et rend la mission qui appelle.
func sonner():
    world._annonce_reste = 0.0
    world.actualiser_missions()
    return world.mission

func decrocher(m, qui: int = 0) -> void:
    await press("phone")
    await press("interact")
    check(m.owner==qui and m.stage!="incoming","appel décroché : "+m.textes.titre)
    if world.phone_open:
        await press("phone")

## Dépose le joueur à côté du but, côté chaussée.
func aller(m) -> void:
    var t: Vector3 = m.target_position()
    if not t.is_finite():
        check(false,"aucun but à rejoindre : "+m.stage)
        return
    world.actor().position = Vector3(t.x-signf(t.x)*.9,world.actor().position.y,t.z)
    await frames(2)

func finir(m, choix: Array, reprise: bool) -> void:
    var reponses := choix.duplicate()
    for _garde in 30:
        if m.stage=="completed":
            break
        if reprise:
            var etat = JSON.parse_string(JSON.stringify([world.missions.snapshot(),world.inventaire.snapshot()]))
            var avant := [m.stage,world.inventaire.sacs[0].duplicate()]
            if not world.missions.restore(etat[0]) or not world.inventaire.restore(etat[1]) or avant!=[m.stage,world.inventaire.sacs[0]]:
                check(false,"reprise à l'étape "+str(avant[0]))
                return
        if m.stage=="choice":
            if not world.phone_open or m.reponses().size()!=2 or reponses.is_empty():
                check(false,"deux réponses au téléphone")
                return
            await press(reponses.pop_front())
            if world.phone_open:
                await press("phone")
            continue
        var etape: String = m.stage
        var minute: int = world.game_minute()
        await aller(m)
        await press("interact")
        if m.stage==etape:
            check(false,"bloqué à %s : %s" % [etape,m.note])
            return
        if m.identifiant=="promesse_chambre" and etape in ["paul","sylvie"]:
            check(world.game_minute()-minute in range(20,23),"la couture prend vingt minutes")
    check(m.stage=="completed","mission finie : "+m.textes.titre)

func jouer(partie: Dictionary) -> void:
    print("--- Nouvelle partie : ",partie.nom)
    await neuve()
    var p = world.pedestrians
    var inv = world.inventaire
    var missions = world.missions
    for f in Akwa.passants():
        var corps = p.par_id.get(f.id)
        check(corps!=null and corps.is_on_floor() and absf(corps.position.z-f.debut)<.3 and absf(absf(corps.position.x)-(7.1 if f.cote=="facades" else 6.2))<.3,f.nom+" tient sa place")
    check(world.game_minute()==702 and world.mission.identifiant=="origine" and not inv.possede(0,"cle_chambre") and inv.catalogue.cles.etat==Akwa.CLES_AU_DEPART,"nouvelle partie : pas encore de chambre")
    var m1 = sonner()
    await decrocher(m1)
    await finir_origine(m1,partie.mission_1)

    var m2 = sonner()
    check(m2.identifiant=="promesse_fermetures" and world._annonce.titre=="Appel de Béa","Béa rappelle après la mission 1")
    check(not missions.ouverte(m2,1,world.game_minute()) and not missions.ouverte(missions.trouver("promesse_chambre"),0,1440+1000),"mission 2 pour Maya seulement, mission 3 pas encore")
    # Refuser n'enferme pas : l'appel revient trois heures plus tard.
    await press("phone")
    await press("later")
    check(m2.reportee and m2.stage=="incoming","« Plus tard » accepté")
    var autre = sonner()
    check(autre.identifiant=="objet_egare","pendant ce temps, Nadine peut appeler")
    world.clock_anchor_minute += 181
    await press("phone")
    await press("later")
    check(sonner()==m2 and not m2.reportee,"trois heures après, Béa rappelle")
    await decrocher(m2)
    # Sans l'enveloppe, impossible de payer : la mission attend sans se casser.
    await aller(m2)
    await press("interact")
    check(m2.stage=="choice" and inv.possede(0,"argent_bea") and world.social_reply.begins_with("Béa : "),"Béa parle et donne l'enveloppe")
    await press(partie.choix[0][0])
    await press("phone")
    await aller(m2)
    await press("interact")
    await press(partie.choix[0][1])
    await press("phone")
    inv.poser(0,"argent_bea",Vector3(0,0,50))
    var achat: String = m2.stage
    await aller(m2)
    await press("interact")
    check(achat in ["payer","ambulante"] and m2.stage==achat and m2.note.contains("Enveloppe de Béa"),"sans l'argent, pas d'achat, et le jeu dit pourquoi")
    inv.au_sol = inv.au_sol.filter(func(o): return o.id!="argent_bea")
    inv.recevoir(0,"argent_bea")
    await finir(m2,[],partie.reprise)
    check(m2.outcome==partie.fins[0] and world.poche(0)==m1.reward+m2.reward and m2.reward==0,"fin « %s », montant laissé à zéro" % m2.outcome)
    check(world.relations.lien(0,"p:bea",world._jour())>0,"Béa se souvient du service")

    var m3 = missions.trouver("promesse_chambre")
    attendre(900)
    check(sonner()!=m3 and world.conditions.conditions("commerces",world.game_minute()).power,"à 15 h, courant présent et pas encore d'appel")
    attendre(940)
    check(sonner()==m3,"à 15 h 40, Béa appelle pour la mission 3")
    sonner()
    check(not world.conditions.conditions("commerces",world.game_minute()).power,"le courant est coupé")
    await decrocher(m3)
    await finir(m3,partie.choix[1],partie.reprise)
    check(m3.outcome==partie.fins[1] and inv.possede(0,"cle_chambre") and world._annonce.titre=="Fin du chapitre d'Akwa","fin « %s », clé reçue, fin de chapitre annoncée" % m3.outcome)
    world.actualiser_missions()
    check(world.conditions.conditions("commerces",world.game_minute()).power,"le courant est revenu")

    # Vie libre : les secondaires s'ouvrent, y compris pour un autre protagoniste.
    attendre(1100)
    var soir = sonner()
    check(soir.identifiant=="table_du_soir","le soir, Tantine Rose appelle")
    await decrocher(soir)
    await finir(soir,partie.choix[3],partie.reprise)
    attendre(600)
    var jour = sonner()
    check(jour.identifiant=="monsieur_grace" and missions.ouverte(jour,2,world.game_minute()),"le lendemain, Sylvie appelle, ouvert à tous")
    await decrocher(jour)
    await finir(jour,partie.choix[2],partie.reprise)
    check(jour.outcome==partie.fins[2] and soir.outcome==partie.fins[3],"les deux secondaires gardent leur choix")
    var restes: Array = inv.sacs[0].filter(func(id): return id!="cle_chambre" and Akwa.objets().any(func(o): return o.id==id))
    check(restes.is_empty(),"aucun objet de mission oublié dans le sac "+str(restes))
    check(sonner().identifiant=="objet_egare","la vie libre continue avec Nadine")

func finir_origine(m, choix: String) -> void:
    while m.stage in ["tour","portail"]:
        await aller(m)
        await press("interact")
    if not world.phone_open:
        await press("phone")
    await press(choix)
    if world.phone_open:
        await press("phone")
    if m.stage=="boutique":
        await aller(m)
        await press("interact")
    check(m.stage=="completed" and world.poche(0)==1500,"mission 1 finie et payée comme avant")

## Fermer le chapitre dans F2 fait taire ses appels sans perdre l'avancement.
func fermer() -> void:
    await neuve()
    var m1 = world.missions.liste[0]
    m1.accept(0)
    for _i in 2:
        m1.interact(0,m1.target_position())
    m1.choose(0,2)
    await press("configure_game")
    var d: Dictionary = world.config_editor.collect()
    d.modules.chapitre.actif = false
    world.config_editor._remplir(d)
    world.config_editor._submit()
    await frames(2)
    check(not world.config_editor.visible and sonner().identifiant=="objet_egare","chapitre fermé dans F2 : Nadine appelle directement")

## Les réglages déjà enregistrés par le joueur survivent à l'arrivée du chapitre.
func profils() -> void:
    var c := Config.new()
    var modules: Array = Akwa.missions().map(func(m): return m.id)
    check(c.data.modules.missions.missions.slice(0,modules.size()).map(func(m): return m.id)==modules and c.validate(c.data).is_empty(),"les missions du chapitre viennent d'abord, réglages valides")
    var ancien: Dictionary = Config.defaults()
    ancien.modules = Akwa.sans(ancien.modules)
    ancien.modules.erase("chapitre")
    ancien.modules.passants.personnes[0].nom = "Didier"
    # Une personne utile au chapitre avait été supprimée, avec sa conversation.
    ancien.modules.passants.personnes = ancien.modules.passants.personnes.filter(func(p): return p.id!="paul")
    ancien.modules.passants.conversations = ancien.modules.passants.conversations.filter(func(q): return q.a!="paul")
    ancien = JSON.parse_string(JSON.stringify(ancien))
    check(c.apply(ancien),"profil d'avant accepté "+c.last_error)
    var ids: Array = c.data.modules.passants.personnes.map(func(p): return p.id)
    check(c.data.modules.passants.personnes[0].nom=="Didier" and ids.has("bea") and ids.has("paul") and c.data.modules.missions.missions.size()==5,"profil d'avant : ses choix gardés, chapitre ajouté")
    var d: Dictionary = JSON.parse_string(JSON.stringify(c.data))
    d.modules.missions.missions = d.modules.missions.missions.filter(func(m): return m.id!="table_du_soir")
    check(c.apply(d) and c.data.modules.missions.missions.size()==4,"une mission du chapitre supprimée reste supprimée")
    var plein: Dictionary = ancien.duplicate(true)
    while plein.modules.passants.personnes.size()<24:
        var copie: Dictionary = plein.modules.passants.personnes[0].duplicate()
        copie.id = "foule_%d" % plein.modules.passants.personnes.size()
        plein.modules.passants.personnes.append(copie)
    check(c.apply(plein) and c.data.modules.passants.personnes.size()==24 and c.data.modules.missions.missions.size()==1,"rue déjà pleine : profil gardé tel quel, sans chapitre "+c.last_error)
    check(Registre.modules().any(func(m): return m.CLE=="chapitre"),"page « Chapitre d'Akwa » dans F2")
