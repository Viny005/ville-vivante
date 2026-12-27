extends SceneTree
## godot --headless --path . --script test_interface.gd
const VV = preload("style.gd")
const Interface = preload("interface.gd")
const Exemples = preload("exemples.gd")
const Reglages = preload("ecrans/reglages.gd")
var essais := 0
var echecs := 0

func verifier(condition: bool, nom: String) -> void:
    essais += 1
    if not condition:
        echecs += 1
        printerr("ÉCHEC : ",nom)

func touche(ui, code: int) -> bool:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = true
    return ui.traiter(e)

func _sans_decor(dossier: String) -> bool:
    for f in DirAccess.get_files_at(dossier):
        if f.ends_with(".gd") and not f in ["demo.gd","test_interface.gd"] and (FileAccess.get_file_as_string(dossier.path_join(f)).contains("decor/") or FileAccess.get_file_as_string(dossier.path_join(f)).contains("akwa_jour")):
            return false
    for d in DirAccess.get_directories_at(dossier):
        if d!="decor" and not _sans_decor(dossier.path_join(d)):
            return false
    return true

func _initialize() -> void:
    _suite()

func _suite() -> void:
    for f in ["demo","ecrans/niveaux","ecrans/planche_telephone"]:
        var script: GDScript = load(VV.dossier()+"/%s.gd" % f)
        verifier(script!=null and script.can_instantiate(),"script valide : "+f)
    var esp := "\u00a0"
    verifier(VV.montant(0)=="0"+esp+"F","montant nul")
    verifier(VV.montant(1500,true)=="+1"+esp+"500"+esp+"F","montant signé")
    verifier(VV.montant(-126000)=="−126"+esp+"000"+esp+"F","montant négatif")
    verifier(VV.POPULATION.size()==6 and VV.RECHERCHES.size()==6,"six niveaux, de 0 à 5, pour les gens et pour la police")
    verifier(VV.reputation(-100)=="Rejeté" and VV.reputation(0)=="Peu connu" and VV.reputation(100)=="Respecté","réputation dite en mots")
    verifier(VV.attente(-1)=="" and VV.attente(0)=="encore 1 min" and VV.attente(180)=="encore 3 h" and VV.attente(1440)=="encore 1 jour" and VV.attente(4320)=="encore 3 jours","attente lisible")
    var ui = Interface.new()
    root.add_child(ui)
    await process_frame
    verifier(ui.etat.lire("onglets")==["Carte","Carnet","Réglages"] and ui.etat.lire("gens").is_empty() and ui.etat.lire("argent").poche==0,"aucune donnée inventée sans le jeu")
    for nom in ui.etat.lire("onglets"):
        ui.ouvrir(nom)
        await process_frame
        await process_frame
    ui.fermer()
    ui.etat.definir({"police":{"niveau":9,"motif":"Plainte"},"population":{"niveau":-2},"reputation":{"valeur":-300}})
    verifier(ui.etat.lire("police").niveau==5 and ui.etat.lire("population").niveau==0 and ui.etat.lire("reputation").valeur==-100,"niveaux et réputation bornés")
    ui.etat.definir({"police":{"niveau":1}})
    verifier(ui.etat.lire("police").motif=="Plainte" and ui.etat.lire("population").niveau==0,"police et population indépendantes")
    ui.etat.definir({"police":{"niveau":0}})
    ui.etat.definir(Exemples.partie())
    var recus := []
    ui.etat.change.connect(func(c): recus.append_array(c))
    ui.etat.definir({"argent":{"poche":700}})
    verifier(ui.etat.lire("argent").mobile==18400 and ui.etat.lire("argent").poche==700,"argent fusionné, autres poches gardées")
    verifier(recus==["argent"],"signal de changement")
    ui.ouvrir_telephone("messages")
    verifier(not paused,"le téléphone ne met pas le jeu en pause")
    verifier(not touche(ui,KEY_Z),"téléphone ouvert : le joueur garde ses touches de marche")
    ui.ranger_telephone()
    for nom in Interface.ORDRE:
        ui.ouvrir(nom)
        await process_frame
        verifier(ui.nom_ecran==nom and not ui.affichage.visible,"ouverture "+nom)
    touche(ui,KEY_E)
    verifier(ui.nom_ecran=="Carte","les onglets bouclent")
    touche(ui,KEY_A)
    verifier(ui.nom_ecran=="Réglages","onglet précédent")
    ui.ecran.choix = 1
    touche(ui,KEY_D)
    verifier(is_equal_approx(VV.echelle_texte,1.2),"taille du texte appliquée")
    Reglages.appliquer(ui.etat,ui.etat.lire("reglages").merged({"clavier":1,"texte":0,"reperes":1},true))
    verifier(not ui.etat.lire("indications"),"indications masquables")
    touche(ui,KEY_Q)
    verifier(ui.nom_ecran=="Sac","onglet précédent en QWERTY")
    await process_frame
    var avant: int = ui.ecran.choix
    touche(ui,KEY_A)
    verifier(ui.ecran.choix!=avant,"sélection à gauche dans le sac en QWERTY")
    var voulu := []
    ui.demande.connect(func(a,v): voulu.append([a,v]))
    touche(ui,KEY_SPACE)
    verifier(voulu.size()==1 and voulu[0][0]=="Sac","demande transmise au jeu")
    ui.ouvrir("Carnet")
    await process_frame
    for vue in ["situation","comptes","missions"]:
        touche(ui,KEY_D)
        verifier(ui.ecran.page.vue==vue,"page du carnet : "+vue)
        await process_frame
    var solde: int = ui.etat.lire("carnet").comptes[0][3]
    var juste := true
    for c in ui.etat.lire("carnet").comptes.slice(1):
        solde += c[2]
        juste = juste and solde==c[3]
    verifier(juste,"chaque reste du carnet suit le mouvement")
    verifier(_sans_decor(VV.dossier()),"aucun fichier du jeu n'utilise l'image akwa.png")
    touche(ui,KEY_ESCAPE)
    verifier(ui.ecran==null and ui.affichage.visible,"retour à la rue")
    _sous_titres(ui)
    print("%d contrôles, %d échec(s)" % [essais,echecs])
    quit(1 if echecs>0 else 0)

## Le téléphone et les annonces ne cachent jamais la fin d'une phrase.
func _sous_titres(ui) -> void:
    var a = ui.affichage
    var phrase := "Huit costumes, dont deux pour ce soir. Et toi, la mère Odile veut ta réponse avant la nuit. On s'aide ?"
    ui.telephone.ouvert = false
    ui.telephone.sortie = 0.0
    for taille in [1.0,1.4]:
        VV.echelle_texte = taille
        for ecran in [Vector2(1920,1080),Vector2(1440,1080),Vector2(2560,1080)]:
            a.size = ecran
            var cas := "%d x %d, texte %d %%" % [ecran.x,ecran.y,roundi(taille*100)]
            ui.etat.definir({"indications":true,"variation":{},"annonce":{},"sous_titre":{"qui":"Béa","texte":phrase}})
            var seul: Rect2 = a.zone_sous_titre()
            verifier(ecran.x<1920 or is_equal_approx(seul.get_center().x,ecran.x*.5),"sous-titre au milieu quand rien ne gêne : "+cas)
            ui.telephone.ouvert = true
            var tel: Rect2 = a.zone_sous_titre()
            verifier(tel.end.x<=ecran.x-560 and tel.position.x>=464 and tel.size.y>=seul.size.y and is_equal_approx(tel.end.y,ecran.y-40),"sous-titre entre la carte et le téléphone : "+cas)
            ui.telephone.ouvert = false
            var titre := "Fin du chapitre d'Akwa"
            var detail := "Tu as ta chambre. La ville reste ouverte."
            ui.etat.definir({"annonce":{"titre":titre,"detail":detail,"bien":true}})
            var occupe := maxf(VV.largeur(titre,"enseigne",42),VV.largeur(detail,"texte",24))
            var place: Rect2 = a.zone_sous_titre()
            verifier(place.end.x<ecran.x-64-occupe or place.end.y<ecran.y-84-42*taille,"sous-titre sans toucher le message de fin : "+cas)
    VV.echelle_texte = 1.0
