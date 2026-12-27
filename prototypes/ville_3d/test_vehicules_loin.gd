extends SceneTree
## Véhicules vus de loin : une seule pièce, mêmes couleurs, feux, dégâts et occupants que le modèle détaillé.
const Vehicule = preload("res://traffic_vehicle.gd")
const Realiste = preload("res://vehicule_realiste.gd")
const Figure = preload("res://vehicules_loin/figure_vehicule.gd")
const Gabarits = preload("res://gabarits.gd")
const Circulation = preload("res://traffic.gd")
const OMBRE_SEULE := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
var echecs := 0
var controles := 0
var oeil: Camera3D

func _init() -> void:
    call_deferred("tout")

func check(vrai: bool, quoi: String) -> void:
    controles += 1
    if not vrai:
        echecs += 1
        push_error("ÉCHEC : "+quoi)

func creer(genre: String, taxi: bool, conducteur: String) -> CharacterBody3D:
    var v := Vehicule.new()
    v.configure("VV 0123",Color("#375d68"),taxi,0.0,1.0,genre)
    root.add_child(v)
    v.habiller(Gabarits.modele(genre,taxi),Color("#375d68"),"VV 0123",conducteur,true)
    return v

func reculer(distance: float) -> void:
    oeil.position = Vector3(0,1.6,distance)

func reglage(figure: MeshInstance3D, surface: int, nom: String) -> Variant:
    return (figure.get_surface_override_material(surface) as ShaderMaterial).get_shader_parameter(nom)

func triangles(maille: Mesh) -> int:
    var total := 0
    for s in maille.get_surface_count():
        total += maille.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
    return total

## Triangles de chaque niveau choisi par le moteur selon la distance, du plus fin au plus léger.
func niveaux(maille: Mesh) -> Array:
    var res := [0,0,0,0]
    for s in maille.get_surface_count():
        var donnees := RenderingServer.mesh_get_surface(maille.get_rid(),s)
        res[0] += donnees.index_count/3
        var octets := 2 if donnees.vertex_count<=65536 else 4
        for n in donnees.get("lods",[]).size():
            res[n+1] += donnees.lods[n].index_data.size()/octets/3
    return res

func tout() -> void:
    oeil = Camera3D.new()
    root.add_child(oeil)
    oeil.make_current()
    for genre: String in Gabarits.TOUS:
        for taxi in ([true,false] if genre==Gabarits.DEFAUT else [false]):
            await un_vehicule(genre,taxi)
    occupants()
    print("Véhicules éloignés : %d contrôles, %d échec(s)" % [controles,echecs])
    quit(1 if echecs else 0)

func un_vehicule(genre: String, taxi: bool) -> void:
    var nom := Gabarits.modele(genre,taxi)
    var pilote: String = Circulation.CONDUCTEURS_PAR_GENRE.get(genre,Circulation.CONDUCTEURS)[0]
    var v := creer(genre,taxi,pilote)
    var realiste: Node3D = v.realiste
    var figure: MeshInstance3D = realiste.figure
    check(figure!=null and figure.mesh.get_surface_count()<=2,"une pièce, deux surfaces au plus : "+nom)
    if figure==null:
        v.free()
        return
    var pieces: Array = realiste.racine.find_children("*","MeshInstance3D",true,false)
    var avant := 0
    for piece: MeshInstance3D in pieces:
        avant += triangles(piece.mesh)
    check(triangles(figure.mesh)<avant*.45,"moins de la moitié des triangles : "+nom)
    var paliers := niveaux(figure.mesh)
    check(paliers.size()==4 and paliers[0]<40000 and paliers[1]<paliers[0]*.75 and paliers[2]<paliers[1]*.65 and paliers[3]<7500,"de plus en plus légère avec la distance : %s %s" % [nom,paliers])
    formes(nom,realiste,figure)
    # De près : le modèle détaillé, dont la figure porte l'ombre.
    reculer(6.0)
    figure.actualiser()
    check(realiste.racine.visible and figure.cast_shadow==OMBRE_SEULE and pieces.all(func(p): return p.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"modèle détaillé de près : "+nom)
    check(realiste.conducteur.visible,"conducteur animé de près : "+nom)
    # Plus loin : la figure seule. Une marge évite les allers-retours à la limite.
    reculer(17.0)
    figure.actualiser()
    check(not realiste.racine.visible and figure.is_visible_in_tree() and figure.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"figure seule de loin : "+nom)
    reculer(Figure.SEUIL-Figure.MARGE*.5)
    figure.actualiser()
    check(figure.entiere,"pas de clignotement à la limite : "+nom)
    # Couleur, plaque et feux du véhicule réglé dans F2.
    var peinte: Color = Color.WHITE
    for piece: MeshInstance3D in pieces:
        var matiere := piece.get_active_material(0) as StandardMaterial3D
        if matiere.resource_name in ["peinture","peinture_moto"]:
            peinte = matiere.albedo_color
    check(reglage(figure,0,"peinture")==peinte and (taxi or peinte==Color("#375d68")),"même peinture : "+nom)
    check(genre=="velo" or reglage(figure,0,"plaque") is ImageTexture,"même plaque : "+nom)
    v.animate(.4,true)
    figure.actualiser()
    check(is_equal_approx(reglage(figure,0,"feux").x,2.2),"feux de stop : "+nom)
    check(is_equal_approx(reglage(figure,0,"angle_roues"),realiste._angle) and realiste._angle>0.0,"roues qui tournent : "+nom)
    var immobile: Basis = realiste._roues[0].basis
    v.animate(.3,true)
    figure.actualiser()
    check(realiste._roues[0].basis==immobile and is_equal_approx(reglage(figure,0,"angle_roues"),realiste._angle),"aucun travail sur les roues cachées : "+nom)
    realiste.regler_feux(false,true)
    check(is_equal_approx(reglage(figure,0,"feux").x,.6) and (genre=="velo" or reglage(figure,0,"feux").y==5.0),"feux de nuit : "+nom)
    # Un peu plus loin, le conducteur se fige ; pas un cycliste, ni quelqu'un qui pose le pied à moto.
    reculer(27.0)
    v.animate(.4,false)
    figure.actualiser()
    check(figure.figes==(genre!="velo"),"conducteur figé à 27 m en roulant : "+nom)
    v.animate(0.0,true)
    figure.actualiser()
    check(figure.figes==(not Gabarits.deux_roues(genre)),"pied posé visible à l'arrêt : "+nom)
    v.animate(.4,false)
    reculer(17.0)
    figure.actualiser()
    # Au-delà de la distance F2 : même figure, occupants figés, rien d'autre.
    v.montrer_detail(false)
    check(not realiste.visible and figure.is_visible_in_tree() and figure.entiere,"figure au bout de la rue : "+nom)
    check(figure.occupants[0].visible and figure.occupants[0].mesh!=null and not realiste.conducteur.visible,"conducteur figé au loin : "+nom)
    check((figure.occupants[1].mesh!=null)==(realiste.passager!=null),"client figé au loin : "+nom)
    var visibles := v.find_children("*","GeometryInstance3D",true,false).filter(func(n): return n.is_visible_in_tree() and n.layers!=0 and (not n is MeshInstance3D or n.mesh!=null))
    check(visibles.size()<=3,"trois objets dessinés au plus au loin : "+nom)
    check(v.animate(.4,false)==null and reglage(figure,0,"feux").x<1.0,"feux suivis au loin : "+nom)
    v.apply_impact(Vector3(0,.6,v.demi_longueur),1.0)
    check(is_equal_approx(reglage(figure,0,"zones").x,v.damage.level(&"front")) and v.damage.level(&"front")>.5,"choc reçu au loin : "+nom)
    if figure.mesh.get_blend_shape_count()>0:
        check(is_equal_approx(figure.get_blend_shape_value(figure.find_blend_shape_by_name(&"degat_avant")),v.damage.level(&"front")),"tôle enfoncée au loin : "+nom)
        check(reglage(figure,1,"bris").x==1.0,"pare-brise cassé au loin : "+nom)
    v.repair_damage()
    check(reglage(figure,0,"zones")==Vector4.ZERO,"réparation visible au loin : "+nom)
    v.montrer_detail(true)
    reculer(6.0)
    figure.actualiser()
    check(realiste.visible and realiste.racine.visible and realiste.conducteur.visible and not figure.occupants[0].visible,"retour au détail : "+nom)
    var tournee: Basis = (realiste._roues_repos[0] if Gabarits.deux_roues(genre) else Basis.IDENTITY)*Basis(Vector3.RIGHT,realiste._angle)
    check(realiste._roues[0].basis!=immobile and realiste._roues[0].basis.is_equal_approx(tournee),"roues à leur angle au retour : "+nom)
    if genre=="velo":
        var lecteur: AnimationPlayer = realiste.conducteur.lecteur
        check(is_equal_approx(realiste._pieces["pedalier"].rotation.x,realiste._pedalage*TAU) and absf(lecteur.current_animation_position-realiste._pedalage*lecteur.current_animation_length)<.001,"jambes et pédales ensemble au retour")
    # Panne : capot ouvert, donc pièces détaillées et leur propre ombre ; feux de détresse.
    reculer(17.0)
    realiste.signaler_panne(true,false)
    figure.actualiser()
    check(reglage(figure,0,"detresse")==1.0,"feux de détresse au loin : "+nom)
    if realiste.piece("capot")!=null:
        check(realiste.racine.visible and not figure.visible and pieces[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"capot ouvert visible : "+nom)
    realiste.signaler_panne(false,false)
    figure.actualiser()
    check(figure.entiere and figure.visible,"capot refermé : "+nom)
    if Gabarits.deux_roues(genre):
        realiste.descendre(Vector3(.8,0,0),0.0,&"Chute_arriere")
        realiste.coucher(1.0)
        v.montrer_detail(false)
        figure.actualiser()
        check(realiste.conducteur.visible and realiste.visible,"conducteur tombé toujours montré : "+nom)
        check(absf(figure.rotation.z-1.36)<.01,"deux-roues couché de loin : "+nom)
    # Désactivé dans F2 : silhouettes simples, sans reste de la figure.
    v.habiller(nom,Color.RED,"VV 0123","",false)
    await process_frame
    check(v.realiste==null and not is_instance_valid(figure) and v.find_children("*","GeometryInstance3D",true,false).any(func(n): return n.layers==1),"retour aux silhouettes simples : "+nom)
    v.free()

## Chaque sommet de la figure vient du modèle, et se déforme exactement comme lui.
func formes(nom: String, realiste: Node3D, figure: MeshInstance3D) -> void:
    if figure.mesh.get_blend_shape_count()==0:
        check(realiste._mailles.is_empty(),"déformations conservées : "+nom)
        return
    var piece: MeshInstance3D = realiste.piece("parechoc_avant")
    var rang := piece.find_blend_shape_by_name(&"degat_avant")
    var repos: PackedVector3Array = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var plie: PackedVector3Array = piece.mesh.surface_get_blend_shape_arrays(0)[rang][Mesh.ARRAY_VERTEX]
    var attendus := {}
    for i in repos.size():
        attendus[((piece.position+repos[i])*2000.0).round()] = piece.position+plie[i]
    var f := figure.find_blend_shape_by_name(&"degat_avant")
    var points: PackedVector3Array = figure.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var plies: PackedVector3Array = figure.mesh.surface_get_blend_shape_arrays(0)[f][Mesh.ARRAY_VERTEX]
    var trouves := 0
    var pire := 0.0
    for i in points.size():
        var cle := (points[i]*2000.0).round()
        if attendus.has(cle):
            trouves += 1
            pire = maxf(pire,plies[i].distance_to(attendus[cle]))
    check(trouves>50 and pire<.02,"mêmes tôles pliées (%d sommets, écart %.3f m) : %s" % [trouves,pire,nom])

## Toute personne que la circulation peut faire monter a sa version figée.
func occupants() -> void:
    var manquants := []
    for i in Circulation.CONDUCTEURS:
        manquants.append(i+"_conduite_voiture")
    for genre: String in Circulation.CONDUCTEURS_PAR_GENRE:
        for i in Circulation.CONDUCTEURS_PAR_GENRE[genre]:
            manquants.append(i+"_"+String(Gabarits.de(genre).pose).to_lower())
    for i in Vehicule.CLIENTS:
        manquants.append(i+"_passager_moto")
    manquants = manquants.filter(func(n): return not Figure.disponible(n))
    check(manquants.is_empty(),"occupants à préparer : "+str(manquants))
