extends SceneTree
## Tenues : qui porte quoi, stabilité, voisins différents, réglages F2 et modèles habillés.
## godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_tenues.gd
const GardeRobe = preload("res://apparence/garde_robe.gd")
const Matieres = preload("res://apparence/matieres.gd")
const Visuels = preload("res://reglages_visuels.gd")
const Realiste = preload("res://personnage_realiste.gd")
const Cast = preload("res://residents/street_cast.gd")
## Pièces attendues, propres à chaque silhouette.
const PIECES := {"ngo_vendeuse":["_jupe","_tablier","_foulard","_sandale_l"],"eboa_notable":["_jupe","_sandale_l"],"passant_joel":["_casquette","_sandale_l"],
    "lyceenne_aicha":["_jupe","_sac"],"mireille_ecoliere":["_jupe","_sac"],"lyceen_boris":["_sac"],"junior_ecolier":["_sac"],"passante_nadine":["_sac","_nattes"],
    "passante_claudine":["_kaba"],"mami_rose":["_kaba","_foulard"],"passant_armand":["worksuit01"],"passante_sandrine":["elegantsuit01"],"rodrigue_bendskineur":["_sandale_l"]}
var controles := 0
var echecs := 0

func _init() -> void:
    call_deferred("run")

func check(vrai: bool, quoi: String) -> void:
    controles += 1
    if not vrai:
        echecs += 1
        print("ÉCHEC : ",quoi)

func run() -> void:
    _regles()
    _modeles()
    await _rue()
    print("Tenues : %d contrôles, %d échec(s)" % [controles,echecs])
    quit(1 if echecs>0 else 0)

func _qui(corps: String, age: int, metier: String, id: int) -> Dictionary:
    return {"id":id,"corps":corps,"age":age,"niveau":1,"mineur":age<18,"metier":metier}

func _regles() -> void:
    var tenues := GardeRobe.defaults()
    check(tenues.size()==GardeRobe.METIERS.size(),"une ligne par métier")
    for ligne: Dictionary in tenues:
        for champ: String in GardeRobe.CHAMPS:
            check(Visuels.ADULTES.has(ligne[champ]),"%s, %s : tenue connue" % [ligne.id,champ])
    var routines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://residents/data/routines.json"))
    for metier: String in routines.metiers:
        if not metier in ["eleve","retraite"]:
            check(GardeRobe.METIERS.has(metier),"métier habillé : "+metier)
    for age in range(6,18):
        for corps in ["f","h"]:
            check(GardeRobe.choisir(_qui(corps,age,"eleve",age),tenues,true,1.0) in ["mireille_ecoliere","junior_ecolier","lyceenne_aicha","lyceen_boris"],"un mineur garde un modèle de son âge")
    check(GardeRobe.choisir(_qui("h",35,"mecanicien",4),tenues)=="passant_armand","le mécanicien porte sa salopette")
    check(GardeRobe.choisir(_qui("h",50,"mototaxi",4),tenues)!="rodrigue_bendskineur","visage de son âge")
    check(GardeRobe.choisir(_qui("h",35,"mecanicien",4),tenues,true,1.0)!="passant_armand","le dimanche, pas la tenue d'atelier")
    check(GardeRobe.choisir(_qui("h",35,"mecanicien",4),tenues,true,0.0)=="passant_armand","part du dimanche réglable")
    tenues[tenues.find_custom(func(l): return l.id=="mecanicien")].homme_1 = "passant_joel"
    check(GardeRobe.choisir(_qui("h",35,"mecanicien",4),tenues)=="passant_joel","tableau modifiable par métier")

func _modeles() -> void:
    for modele: String in PIECES:
        var p: Node3D = Realiste.new()
        root.add_child(p)
        check(p.installer(modele),modele+" chargé")
        var noms: Array = p.squelette.find_children("*","MeshInstance3D",true,false).map(func(m): return String(m.name))
        for piece: String in PIECES[modele]:
            check(noms.any(func(n): return n.ends_with(piece)),"%s porte %s" % [modele,piece])
        for maille: MeshInstance3D in p.squelette.find_children("*","MeshInstance3D",true,false):
            for fin in ["_jupe","_pagne_ourlet","_tablier","_foulard","_sac","_casquette","_kaba","suit01","suit03","suit04","suit06"]:
                if String(maille.name).ends_with(fin):
                    check(maille.get_surface_override_material(0) is ShaderMaterial,"%s : tissu détaillé sur %s" % [modele,maille.name])
        check(p.allegee,modele+" : figure éloignée")
        p.free()

func _rue() -> void:
    var world: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
    root.add_child(world)
    for i in 3:
        await physics_frame
    var rue = world.residents
    rue.habiller(true)
    for id in rue.cast:
        check(rue.cast[id].body.realiste._nom==rue.cast[id].tenue,"la personne porte la tenue prévue")
        check(rue.cast[id].tenue==rue._tenue(id),"même tenue à chaque lecture")
    # Dans l'ordre d'arrivée, une tenue déjà vue passe après toutes les tenues nouvelles.
    var attente: Array = rue._candidates().filter(func(id): return rue._mate(id)<0)
    var pareil := false
    for id in attente:
        check(not pareil or rue._meme_tenue(id),"tenues nouvelles d'abord")
        pareil = pareil or rue._meme_tenue(id)
    var reglages: Dictionary = Matieres.valeurs
    for champ: Dictionary in Matieres.Reglages.schema():
        check(reglages.has(champ.id),"réglage F2 présent : "+champ.id)
    # Sur une semaine de matinées, la rue reste variée.
    var vues := {}
    var total := 0
    for jour in 7:
        rue._minute = jour*1440+600
        for id in rue.cast.keys():
            rue._release(id)
        rue._present.clear()
        for id in rue.sim.size():
            rue._watch(id)
        while rue.cast.size()<rue.limit:
            if not rue._admit(true):
                break
        _paires(rue)
        var compte := {}
        for present: Dictionary in rue.cast.values():
            compte[present.tenue] = compte.get(present.tenue,0)+1
            vues[present.tenue] = true
        total += rue.cast.size()
        print("  jour %d : %s" % [jour,compte])
    check(vues.size()>=9,"au moins neuf tenues vues dans la semaine (%d)" % vues.size())
    check(total >= 7, "rue peuplée sur la semaine")
    _mecaniciens(rue)
    world.free()
    # Le mélangeur audio, en temps réel, doit rendre les moteurs avant la fermeture.
    for _i in 10:
        await process_frame
        OS.delay_msec(30)

func _paires(rue: Cast) -> void:
    var ids := rue.cast.keys()
    for i in ids.size():
        var a = rue.cast[ids[i]].body
        check(a.is_visible_in_tree() and a.realiste._nom == rue.cast[ids[i]].tenue, "modèle porté")
        for j in i:
            var b = rue.cast[ids[j]].body
            if Cast._flat(a.position, b.position) <= Matieres.valeurs.rayon_tenues:
                check(a.realiste._nom != b.realiste._nom, "tenues distinctes à proximité")

func _mecaniciens(rue: Cast) -> void:
    var avant := Matieres.valeurs
    Matieres.valeurs = Matieres.Reglages.defaults()
    Matieres.valeurs.variete = 0.0
    rue._minute = 600
    rue.limit = 5
    for id in rue.cast.keys():
        rue._release(id)
    rue._present.clear()
    for id in 2:
        rue.sim.resident(id).merge(_qui("h",35,"mecanicien",id),true)
    rue._present[0] = {"lieu":"akwa/atelier","activite":"travail","avec":[]}
    if not rue._admit(true):
        Matieres.valeurs = avant
        check(false,"arrivée du premier mécanicien")
        return
    var premier = rue.cast[0].body
    check(premier.realiste._nom == "passant_armand","salopette visible")
    rue._present[1] = rue._present[0].duplicate(true)
    for partenaire in [false,true]:
        rue._present[1].avec = [0] if partenaire else []
        rue._present[0].avec = [1] if partenaire else []
        check(rue._candidates() == [1],"seul candidat admissible")
        check(not rue._admit(true) and rue.cast.size() == 1,"entrée différée même avec partenaire")
        _paires(rue)
    rue._present[1].avec = []
    var loin: Vector3 = rue.anchor("akwa/atelier",1) + Vector3(0,0,10)
    premier.position = loin
    rue.cast[0].but = loin
    rue._present[1].activite = "trajet"
    check(not rue._admit(true),"un marcheur n'entre pas s'il peut croiser son double")
    rue._present[1].activite = "travail"
    if rue._admit(true):
        var second = rue.cast[1].body
        rue._separate_outfits()
        check(rue.cast.size() == 2 and second.realiste._nom == premier.realiste._nom,"répétition à dix mètres")
        _paires(rue)
        second.position = loin + Vector3(0,0,6)
        Matieres.valeurs.tenues_voisines = false
        rue._separate_outfits()
        check(rue.cast.size() == 2,"option désactivée")
        Matieres.valeurs.tenues_voisines = true
        Matieres.valeurs.rayon_tenues = 5.5
        rue._separate_outfits()
        check(rue.cast.size() == 2,"rayon réduit")
        Matieres.valeurs.rayon_tenues = 6.0
        rue._separate_outfits()
        check(rue.cast.keys() == [0] and not second.visible,"rapprochement à la limite du rayon")
        _paires(rue)
    else:
        check(false,"arrivée distante")
    Matieres.valeurs = avant
