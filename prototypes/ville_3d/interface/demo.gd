extends Node
## Visionneuse. Page préc./suiv. : changer de situation. Tab : téléphone.
## Capture : godot --path prototypes/ville_3d res://interface/demo.tscn -- --capture /tmp/sortie [--seul 03]
const VV = preload("style.gd")
const Interface = preload("interface.gd")
const Niveaux = preload("ecrans/niveaux.gd")
const Planche = preload("ecrans/planche_telephone.gd")
const Exemples = preload("exemples.gd")
var ui
var fond: TextureRect
var planche: Control
var index := 0
var situations := [
    {"code":"01-a-pied","fond":"akwa_jour","cap":-.72,"iti":true,"etat":{"objectif":{"titre":"« Je suis devant. »","detail":"Demander à Samuel, au portail noir","metres":12,"ecran":Vector2(724,300)},"actions":[{"touche":"E","verbe":"Parler à Samuel","ecran":Vector2(462,372)},{"touche":"G","verbe":"Saluer","ecran":Vector2(462,322)}],"courant":false,"retour_courant":"12:35"}},
    {"code":"02-heler-un-taxi","fond":"akwa_jour","cap":-.72,"etat":{"taxi":{"destination":"Bonapriso","prix":300,"usuel":"350 F","verbe":"Monter","duree":"environ 18 min","reponse":"Il klaxonne : il accepte","ecran":Vector2(1489,440)}}},
    {"code":"03-telephone-messages","fond":"akwa_jour","cap":-.72,"iti":true,"telephone":"messages","etat":{"courant":false,"retour_courant":"12:35"}},
    {"code":"04-gens-et-police","fond":"akwa_soir","cap":-.72,"etat":{"heure":"18:47","population":Exemples.POPULATION,"police":Exemples.POLICE,"actions":[{"touche":"E","verbe":"T'expliquer avec Samuel","note":"Il peut parler pour toi","ecran":Vector2(760,330)}]}},
    {"code":"05-telephone-kongossa","fond":"akwa_soir","cap":-.72,"telephone":"kongossa","etat":{"heure":"18:49","population":Exemples.POPULATION}},
    {"code":"06-au-volant","fond":"akwa_vehicule","cap":-.72,"zoom":.8,"iti":true,"etat":{"vehicule":{"vitesse":34,"rapport":2,"carburant":4.5,"avaries":{"arriere":.8,"gauche":.3},"notes":["Pare-chocs arrière plié","Aile gauche rayée"]},"gps":{"icone":"arrow-elbow-up-right","rue":"Boulevard Ahmadou Ahidjo","detail":"dans 180 m, à la tour bleue"},"variation":{}}},
    {"code":"07-carte-gps","ecran":"Carte"},
    {"code":"08-carnet-missions","ecran":"Carnet"},
    {"code":"09-carnet-comptes","ecran":"Carnet","page":"comptes"},
    {"code":"16-carnet-situation","ecran":"Carnet","page":"situation","choix":1,"etat":{"heure":"18:55","reputation":Exemples.REPUTATION,"reputations":Exemples.REPUTATIONS,"demarches":Exemples.DEMARCHES,"population":Exemples.POPULATION,"police":Exemples.POLICE}},
    {"code":"10-gens","ecran":"Gens","etat":{"heure":"18:55"}},
    {"code":"11-sac","ecran":"Sac"},
    {"code":"12-reglages","ecran":"Réglages"},
    {"code":"13-planche-telephone","planche":Planche},
    {"code":"14-planche-trois-systemes","planche":Niveaux}
]

func _ready() -> void:
    fond = TextureRect.new()
    fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(fond)
    fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui = Interface.new()
    add_child(ui)
    var args := OS.get_cmdline_user_args()
    if "--texte" in args:
        VV.echelle_texte = float(args[args.find("--texte")+1])
    if "--capture" in args:
        _capturer(args[args.find("--capture")+1],args[args.find("--seul")+1].split(",") if "--seul" in args else PackedStringArray())
    else:
        afficher(0)

func afficher(i: int) -> void:
    index = posmod(i,situations.size())
    var s: Dictionary = situations[index]
    ui.fermer()
    if planche!=null:
        planche.queue_free()
        planche = null
    var neutre := {"objectif":{},"actions":[],"taxi":{},"vehicule":{},"gps":{},"sous_titre":{},"variation":{},"population":{"niveau":0},"police":{"niveau":0},"annonce":{},"courant":true,"heure":"11:42","itineraire":[]}
    var iti := (JSON.parse_string(FileAccess.get_file_as_string(VV.dossier()+"/carte/carte.json")) as Dictionary).itineraires.akwa_bonapriso.points as Array
    var pts := iti.map(func(p): return Vector2(p[0],p[1]))
    neutre["photos"] = _photos()
    neutre["position"] = pts[0]
    neutre["cap"] = s.get("cap",0.0)
    neutre["zoom"] = s.get("zoom",1.05)
    if s.get("iti",false):
        neutre["itineraire"] = pts
        var v: Vector2 = (pts[1] as Vector2)-(pts[0] as Vector2)
        neutre["cap"] = atan2(v.x,-v.y)+.12
    if s.get("ecran","")=="Réglages":
        fond.texture = _decor("akwa_jour")
        neutre["reglages"] = ui.etat.lire("reglages").merged({"texte":1,"sous_titres":1,"secousses":1},true)
    if s.has("fond"):
        fond.texture = _decor(s.fond)
    ui.etat.definir(Exemples.partie())
    ui.etat.definir(neutre.merged(s.get("etat",{}),true))
    ui.telephone.ecran.fil = Exemples.FIL
    ui.telephone.ecran.reponses = ["Regarde le portail noir, en face.","Attends, je lui envoie une photo."]
    ui.telephone.ecran.publications = Exemples.RAGOTS
    if s.has("telephone"):
        ui.ouvrir_telephone(s.telephone)
    else:
        ui.ranger_telephone()
    if s.has("ecran"):
        ui.ouvrir(s.ecran)
        if s.has("page"):
            ui.ecran.page.vue = s.page
            ui.ecran._aides(s.page)
            ui.ecran.page.choix = s.get("choix",0)
    if s.has("planche"):
        planche = s.planche.new()
        planche.etat = ui.etat
        ui.racine.add_child(planche)
        for t in planche.get("appareils") if planche.get("appareils")!=null else []:
            t.ecran.publications = Exemples.RAGOTS.map(func(r): return r.merged({"quand":"hier soir"},true))
    ui.affichage.visible = not (s.has("planche") or s.has("ecran"))

## Les décors dérivent de prototypes/akwa/preview/akwa.png, dont la provenance
## reste à confirmer : ils ne sont ni versionnés, ni utilisés par le jeu.
## outils/generer_textures.py --decors les recrée sur place. Sans eux, fond uni.
func _decor(nom: String) -> Texture2D:
    var chemin := VV.dossier()+"/decor/%s.webp" % nom
    return load(chemin) if ResourceLoader.exists(chemin) else null

func _photos() -> Dictionary:
    var res := {}
    for q in [["Samuel","akwa_jour",Rect2(500,398,320,152)],["le portail noir","akwa_jour",Rect2(590,325,235,248)],["pare-brise","akwa_soir",Rect2(1330,480,560,256)]]:
        var source := _decor(q[1])
        if source!=null:
            var a := AtlasTexture.new()
            a.atlas = source
            a.region = q[2]
            res[q[0]] = a
    return res

func _unhandled_input(event: InputEvent) -> void:
    if ui.traiter(event) or not event is InputEventKey or not event.pressed:
        return
    match event.keycode:
        KEY_PAGEDOWN: afficher(index+1)
        KEY_PAGEUP: afficher(index-1)
        KEY_TAB: ui.ranger_telephone() if ui.telephone.ouvert else ui.ouvrir_telephone("messages")

func _capturer(dossier: String, seuls: PackedStringArray) -> void:
    DirAccess.make_dir_recursive_absolute(dossier)
    for i in situations.size():
        var code: String = situations[i].code
        if not seuls.is_empty() and not code.left(2) in seuls:
            continue
        afficher(i)
        ui.telephone.sortie = 1.0 if situations[i].has("telephone") else 0.0
        for k in 14:
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png(dossier.path_join(code+".png"))
        print("capture ",code)
    get_tree().quit()
