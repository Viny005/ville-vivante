extends SceneTree
## Motos 125 de modeles/motos : pièces, taille, conducteur, client, feux, plaque, version éloignée,
## puis leur partage dans la circulation.
const Vehicule = preload("res://traffic_vehicle.gd")
const Gabarits = preload("res://gabarits.gd")
const Circulation = preload("res://traffic.gd")
const Caracteres = preload("res://reglages/modeles_vehicules.gd")
const Visuels = preload("res://reglages_visuels.gd")
const MOTOS := Gabarits.MOTOS
const PIECES := ["direction","guidon","poignees","roue_avant","roue_arriere","roue_avant_jante","phare_verre","selle",
    "reservoir","moteur","echappement","reposepieds","bequille","plaque","feu_arriere"]
const MATIERES := ["peinture_moto","plaque_moto","reflecteur","feu_rouge","clignotant","pneu"]
const EQUIPEMENTS := ["parasol_toile","parasol_armature","parejambes","arceaux_arriere","porte_bagages","bavette_avant"]
const ATTENDU := ["peinture","plaque","feux"]
var reussis := 0
var echecs := 0

func _init() -> void:
    call_deferred("tout")

func check(vrai: bool, quoi: String) -> void:
    if vrai:
        reussis += 1
    else:
        echecs += 1
        push_error("ÉCHEC : "+quoi)

func tout() -> void:
    var oeil := Camera3D.new()
    root.add_child(oeil)
    oeil.make_current()
    for nom: String in MOTOS:
        var pres: PackedScene = load("res://modeles/motos/%s.glb" % nom)
        var loin: Mesh = load("res://modeles/motos/%s.res" % nom)
        modele(nom,pres,loin)
        await en_jeu(nom,pres,loin,oeil)
    await circulation()
    print("BILAN MOTOS %d réussis / %d échecs" % [reussis,echecs])
    quit(1 if echecs else 0)

func boite(noeud: MeshInstance3D) -> AABB:
    return noeud.global_transform*noeud.get_aabb()

func triangles(maille: Mesh) -> int:
    var total := 0
    for s in maille.get_surface_count():
        total += maille.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
    return total

func modele(nom: String, pres: PackedScene, loin: Mesh) -> void:
    var racine: Node3D = pres.instantiate()
    root.add_child(racine)
    for piece: String in PIECES:
        check(racine.find_child(piece,true,false)!=null,"pièce %s : %s" % [piece,nom])
    var equipee := EQUIPEMENTS.all(func(p): return racine.find_child(p,true,false)!=null)
    check(equipee==(nom=="moto_taxi_125"),"équipement de moto-taxi sur la moto-taxi seulement : "+nom)
    check(racine.find_child("roue_avant",true,false).get_parent().name=="direction","la roue avant suit le guidon : "+nom)
    var mailles := racine.find_children("*","MeshInstance3D",true,false)
    var matieres := mailles.map(func(m): return m.mesh.surface_get_material(0).resource_name)
    check(MATIERES.all(func(m): return m in matieres),"matières lues par le jeu : "+nom)
    check(mailles.all(func(m): return m.mesh.get_surface_count()==1),"une matière par pièce : "+nom)
    var total := 0
    var tout_ := boite(mailles[0])
    for m: MeshInstance3D in mailles:
        total += triangles(m.mesh)
        if not String(m.name).begins_with("parasol"):
            tout_ = tout_.merge(boite(m))
    var gabarit := Gabarits.de("moto_taxi")
    check(absf(tout_.position.y)<.02,"posée au sol : "+nom)
    check(tout_.size.x<=2.0*float(gabarit.large)+.02 and tout_.position.z>-float(gabarit.long)-.18 and tout_.end.z<float(gabarit.long)+.03,"dans la place d'une moto-taxi : "+nom)
    for roue: String in ["roue_avant","roue_arriere"]:
        var r := boite(racine.find_child(roue,true,false))
        check(absf(r.size.y*.5-float(gabarit.rayon))<.02 and absf(r.get_center().y-r.size.y*.5)<.02,"%s de la bonne taille : %s" % [roue,nom])
    check(total<90000,"pas plus de 90 000 triangles de près : "+nom)
    check(loin.get_surface_count()<=2 and triangles(loin)<20000,"une pièce, moins de 20 000 triangles de loin : "+nom)
    racine.free()

func en_jeu(nom: String, pres: PackedScene, loin: Mesh, oeil: Camera3D) -> void:
    var v := Vehicule.new()
    v.configure("VV 0219",Color("#375d68"),false,0.0,1.0,"moto_taxi")
    root.add_child(v)
    v.habiller(nom,Color("#375d68"),"VV 0219","rodrigue_bendskineur",true)
    var realiste: Node3D = v.realiste
    check(realiste!=null and realiste.racine.scene_file_path==pres.resource_path and realiste.figure.mesh==loin,"c'est bien ce modèle qui est monté : "+nom)
    check(realiste.genre=="moto_taxi" and realiste.conducteur!=null,"une moto, avec son conducteur : "+nom)
    check((realiste.passager!=null)==(nom==Gabarits.MOTO_TAXI),"un client sur la moto-taxi seulement : "+nom)
    for i in 40:
        v.animate(.05,false)
        await process_frame
    # Les mains tiennent les poignées, les têtes passent sous le parasol.
    var poignees := boite(realiste.piece("poignees"))
    for main: String in ["hand_l","hand_r"]:
        var ou := os_monde(realiste.conducteur,main)
        check(poignees.grow(.13).has_point(ou),"%s sur la poignée (%.2f, %.2f, %.2f) : %s" % [main,ou.x,ou.y,ou.z,nom])
    var toile: MeshInstance3D = realiste.piece("parasol_toile")
    if toile!=null:
        var abri := boite(toile)
        for qui: Node3D in [realiste.conducteur,realiste.passager]:
            var tete := os_monde(qui,"head")
            check(tete.y+.22<abri.end.y-.05 and tete.z>abri.position.z and tete.z<abri.end.z,"tête sous le parasol (%.2f) : %s" % [tete.y,nom])
    # Peinture, plaque et feux réglés par le jeu.
    var peinte := false
    for m: MeshInstance3D in realiste.racine.find_children("*","MeshInstance3D",true,false):
        var matiere := m.get_active_material(0) as StandardMaterial3D
        if matiere.resource_name=="peinture_moto":
            peinte = matiere.albedo_color==Color("#375d68")
    check(peinte,"peinture choisie dans F2 : "+nom)
    check((realiste.piece("plaque") as MeshInstance3D).get_active_material(0).albedo_texture is ImageTexture,"plaque du véhicule : "+nom)
    realiste.regler_feux(true,true)
    check(realiste._stop.emission_energy_multiplier>1.0 and realiste._phare.emission_energy_multiplier>1.0,"feu stop et phare : "+nom)
    check(not realiste._roues[0].basis.is_equal_approx(realiste._roues_repos[0]),"roues qui tournent : "+nom)
    # De loin : une seule pièce, puis retour au détail.
    oeil.position = Vector3(0,1.6,17)
    realiste.figure.actualiser()
    check(realiste.figure.entiere and not realiste.racine.visible,"une seule pièce de loin : "+nom)
    var corps := realiste.figure.get_surface_override_material(0) as ShaderMaterial
    check(ATTENDU.all(func(p): return corps.get_shader_parameter(p)!=null) and corps.get_shader_parameter("peinture")==Color("#375d68"),"mêmes couleurs et feux de loin : "+nom)
    oeil.position = Vector3(0,1.6,5)
    realiste.figure.actualiser()
    check(not realiste.figure.entiere and realiste.racine.visible,"détail de près : "+nom)
    # Ce contrôle garde le maillage en mémoire : le détacher d'abord évite un message du rendu sans écran.
    realiste.figure.mesh = null
    v.free()
    await process_frame

## Dans la rue : la moto-taxi reste la plus fréquente, et F2 règle le partage.
func circulation() -> void:
    var rue := Circulation.new()
    root.add_child(rue)
    var donnees: Dictionary = Circulation.Reglages.defaults()
    var modele_moto: Dictionary = donnees.flotte.filter(func(f): return f.get("modele")=="moto_taxi")[0]
    donnees.flotte = []
    for i in 8:
        var fiche := modele_moto.duplicate()
        fiche.merge({"id":"moto_%d" % i,"plaque":"VV 80%d" % i,"sens":"nord" if i%2==0 else "sud"},true)
        donnees.flotte.append(fiche)
    rue.regler(donnees)
    rue.configurer(Visuels.defaults())
    var particulieres := func() -> int: return rue.vehicles.filter(func(v): return v.aspect.modele==Gabarits.MOTO_PARTICULIERE).size()
    check(rue.vehicles.size()==8 and particulieres.call()==2,"deux motos particulières sur huit d'origine")
    check(rue.vehicles.all(func(v): return v.realiste.racine.scene_file_path=="res://modeles/motos/%s.glb" % v.aspect.modele),"les nouvelles motos roulent dans la rue")
    check(rue.vehicles.all(func(v): return (v.realiste.passager!=null)==(v.aspect.modele==Gabarits.MOTO_TAXI and v.direction>0)),"aucun client sur une moto particulière")
    var reglage: Dictionary = Caracteres.defaults()
    var place: Vector3 = rue.vehicles[0].position
    for couple in [[100,8],[50,4],[0,0]]:
        reglage.motos_particulieres = couple[0]
        rue.regler_modeles(reglage)
        check(particulieres.call()==couple[1],"part réglée dans F2 : %d %%" % couple[0])
    check(rue.vehicles[0].position==place,"changer de moto ne déplace personne")
    check(rue.caractere(3)==rue.caracteres[Gabarits.MOTO_TAXI],"chaque moto suit le caractère du modèle affiché")
    var ancien: Dictionary = Caracteres.facteurs({"modeles":[]})
    check(MOTOS.all(func(m): return ancien.has(m)),"un réglage enregistré avant les motos reste utilisable")
    # Maillages gardés par ce script : les détacher évite un message du rendu sans écran.
    await process_frame
    for v in rue.vehicles:
        v.realiste.figure.mesh = null
    rue.free()
    await process_frame

func os_monde(qui: Node3D, nom: String) -> Vector3:
    var squelette := qui.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
    var rang := squelette.find_bone(nom)
    if rang<0:
        push_error("os introuvable : "+nom)
        return Vector3.INF
    return squelette.global_transform*squelette.get_bone_global_pose(rang).origin
