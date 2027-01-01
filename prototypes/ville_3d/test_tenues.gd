extends SceneTree
## Tenues : qui porte quoi, stabilité, voisins différents, réglages F2 et modèles habillés.
## godot --headless --fixed-fps 60 --path prototypes/ville_3d --script test_tenues.gd
const GardeRobe = preload("res://apparence/garde_robe.gd")
const Accessoires = preload("res://apparence/accessoires.gd")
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
    _accessoires()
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

func _accessoires() -> void:
    var tenues := GardeRobe.defaults()
    for metier in ["macon","docker","mototaxi"]:
        for corps in ["f","h"]:
            for id in 2:
                var modele := GardeRobe.choisir(_qui(corps,30,metier,id),tenues)
                var pieces: Array = ["blouson"] if metier=="mototaxi" else ["gilet","casque","bottes"]
                check(pieces.all(func(p): return Accessoires.existe(modele,p)),"%s : pièces taillées pour %s" % [metier,modele])
    for modele in ["passant_armand","passant_joel","rodrigue_bendskineur","barthelemy_taximan","tchoumi_affaires","passante_nadine","passante_estelle"]:
        check(Accessoires.existe(modele,"impermeable"),"imperméable taillé pour "+modele)
    var macon := _qui("h",30,"macon",4)
    check(Accessoires.choisir(macon,false,false)==["gilet","casque","bottes"],"chantier équipé en semaine")
    check(Accessoires.choisir(macon,true,false).is_empty(),"pas de casque le dimanche")
    check(range(40).all(func(i): return not "impermeable" in Accessoires.choisir(_qui("h",30,"macon",i),false,false)),"pas d'imperméable au sec")
    var couverts := range(100).filter(func(i): return "impermeable" in Accessoires.choisir(_qui("h",30,"taxi",i),false,true)).size()
    check(couverts>50 and couverts<90,"sous la pluie, beaucoup d'imperméables mais pas tous : %d" % couverts)
    check(Accessoires.choisir(_qui("f",12,"eleve",3),false,true).is_empty(),"aucune pièce d'adulte sur un mineur")
    for fichier in DirAccess.get_files_at("res://apparence/accessoires"):
        var maille: ArrayMesh = load("res://apparence/accessoires/"+fichier)
        var attaches: Skin = maille.get_meta("attaches")
        check(attaches!=null and attaches.get_bind_count()>0 and maille.get_aabb().size.y<2.2,"pièce attachée au squelette : "+fichier)
    var p: Node3D = Realiste.new()
    root.add_child(p)
    p.installer("passante_nadine")
    p.varier(3)
    var sac: MeshInstance3D = p.squelette.find_children("*_sac","MeshInstance3D",true,false)[0]
    p.equiper(["gilet","casque","bottes"])
    check(p.accessoires==["gilet","casque","bottes"] and sac.layers==0,"équipée, sac posé")
    p.equiper(["impermeable"])
    check(p.squelette.get_children().filter(func(n): return n.has_meta("accessoire")).size()==1,"l'imperméable remplace le reste")
    p.equiper([])
    check(p.accessoires.is_empty() and sac.layers==1,"tenue d'origine retrouvée")
    p.free()

## L'averse commence puis s'arrête : on met l'imperméable, puis on l'enlève.
func _averse(rue: Node) -> void:
    var portent := func() -> int: return rue.cast.values().filter(func(a): return "impermeable" in a.body.realiste.accessoires).size()
    var passer := func(pluie: float) -> void:
        rue.sim.set_rain(pluie)
        for id in rue.cast:
            rue._show_props(id,true)
    passer.call(0.0)
    check(portent.call()==0,"rue sèche, aucun imperméable")
    passer.call(.9)
    var mouilles: int = portent.call()
    check(mouilles>0,"averse : %d imperméables" % mouilles)
    for id in rue.cast:
        check(not (rue._umbrella_open(id) and "impermeable" in rue.cast[id].body.realiste.accessoires),"parapluie ou imperméable, pas les deux")
    passer.call(.1)
    check(portent.call()==mouilles,"on le garde tant qu'il bruine")
    passer.call(0.0)
    check(portent.call()==0,"la pluie finie, on l'enlève")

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
    var plus := 0
    for jour in 7:
        rue._minute = jour*1440+600
        for id in rue.cast.keys():
            rue._release(id)
        rue._present.clear()
        for id in rue.sim.size():
            rue._watch(id)
        while rue.cast.size()<rue.limit:
            var suivants: Array = rue._candidates()
            if suivants.is_empty():
                break
            rue._embody(suivants[0],true)
        var compte := {}
        for present: Dictionary in rue.cast.values():
            compte[present.tenue] = compte.get(present.tenue,0)+1
            vues[present.tenue] = true
        plus = maxi(plus,compte.values().max() if not compte.is_empty() else 0)
        print("  jour %d : %s" % [jour,compte])
    check(vues.size()>=9,"au moins neuf tenues vues dans la semaine (%d)" % vues.size())
    check(plus<=4,"jamais plus de quatre fois la même tenue (%d)" % plus)
    _averse(rue)
    world.free()
    # Le mélangeur audio, en temps réel, doit rendre les moteurs qui tournaient avant la fermeture.
    for _i in 10:
        await process_frame
        OS.delay_msec(30)
