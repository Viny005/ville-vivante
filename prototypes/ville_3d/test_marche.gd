extends SceneTree
## Marché d'Akwa : emplacements, passage à pied, horaires, pluie, réglages F2.
## godot --headless --path prototypes/ville_3d --script test_marche.gd -- --verify
const Reglages = preload("res://reglages/marche.gd")
const Affichage = preload("res://reglages/affichage.gd")
const Marche = preload("res://marche/marche.gd")
const Foyer = preload("res://marche/foyer.gd")
const PASSAGE := 1.5
var faits := 0
var fautes := 0

func check(ok: bool, quoi: String) -> void:
	faits += 1
	if not ok:
		fautes += 1
		printerr("ÉCHEC : ",quoi)

func _initialize() -> void:
	tester.call_deferred()

func etal(marche: Node3D, id: String) -> Dictionary:
	for e in marche.etals:
		if e.id==id:
			return e
	return {}

func regler_heure(monde: Node3D, minute: int) -> void:
	monde.clock_anchor_minute = minute
	monde.clock_anchor_elapsed = monde.time_elapsed
	monde.lighting_minute = -1
	monde.update_daylight()

## Un joueur debout tient-il ici ? Seules les collisions du marché comptent.
func libre(marche: Node3D, point: Vector3) -> bool:
	for corps: StaticBody3D in marche.find_children("*","StaticBody3D",true,false):
		for forme: CollisionShape3D in corps.get_children():
			var ici := forme.global_transform.affine_inverse()*point
			var demi: Vector3 = forme.shape.size*.5 if forme.shape is BoxShape3D else Vector3.ONE*forme.shape.radius
			if absf(ici.x)<demi.x and absf(ici.z)<demi.z:
				return false
	return true

func tester() -> void:
	var page := Affichage.defaults()
	check(Affichage.coherence(page).is_empty(),"réglages par défaut cohérents : "+Affichage.coherence(page))
	for genre in Reglages.GENRES:
		check(Marche.GENRES.has(genre) and ResourceLoader.exists(Marche.MODELES % genre),"modèle de l'étal "+genre)
		for modele in Marche.GENRES[genre].vendeur[3]:
			check(ResourceLoader.exists(Marche.LOINTAINS % [modele,Marche.GENRES[genre].vendeur[2]]) and Marche.Personnage.disponible(modele),"figure de "+modele)
	var foyer: Node3D = Foyer.creer()
	var fut: MeshInstance3D = foyer.find_children("*","MeshInstance3D",true,false)[0]
	var taille := (foyer.transform*fut.transform*fut.get_aabb()).size
	check(taille.z>.8 and taille.z<1.1 and taille.x<.6 and taille.y<.8,"le foyer tient à la place de la table : %s" % taille)
	check(fut.material_override is ShaderMaterial and fut.material_override.get_shader_parameter("couleur")!=null,"le foyer a la matière des étals")
	foyer.free()
	for faux: Array in [["place d'un arbre",func(p): p.marche_etals[4].z = -2.0],["deux étals superposés",func(p): p.marche_etals[1].z = p.marche_etals[0].z+1.0],
			["départ avant installation",func(p): p.marche_etals[0].fermeture = 60],["interdiction sur chevalet",func(p): p.marche_panneaux[5].pose = "chevalet"]]:
		var p := Affichage.defaults()
		faux[1].call(p)
		check(not Affichage.coherence(p).is_empty(),"refusé : "+faux[0])

	var monde = load("res://main.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	var marche: Node3D = monde.rendu.marche
	check(marche.etals.size()==Reglages.defaults().marche_etals.size(),"tous les étals sont posés")
	for p in Reglages.defaults().marche_panneaux:
		check(marche.has_node("Enseigne_"+p.id),"enseigne posée : "+p.id)

	# Passage : une bande de 1,5 m reste libre d'un bout à l'autre des deux trottoirs.
	for cote in [1.0,-1.0]:
		var z := -80.0
		var pire := 9.0
		while z<=80.0:
			var suite := 0.0
			var mieux := 0.0
			for i in 86:
				suite = suite+.05 if libre(marche,Vector3(cote*(4.75+i*.05),.5,z)) else 0.0
				mieux = maxf(mieux,suite)
			pire = minf(pire,mieux)
			for x in [6.2,6.35,6.7,7.1,7.55]:
				if not libre(marche,Vector3(cote*x,.5,z)):
					check(false,"trajet des passants bloqué en x=%.2f z=%.1f" % [cote*x,z])
			z += .25
		check(pire>=PASSAGE,"passage libre de %.2f m" % pire)
	for lieu in monde.mission.lieux.values():
		check(libre(marche,Vector3(lieu.x,.5,lieu.z)),"lieu de mission accessible")
	for corps in monde.characters:
		check(libre(marche,corps.position),"départ d'un protagoniste libre")

	# Horaires : changement loin du joueur seulement.
	monde.set_physics_process(false)
	monde.configuration.data.weather.mode = "clear"
	monde.actor().position = Vector3(6.5,.12,-70)
	regler_heure(monde,600)
	check(etal(marche,"beignets_1").ouvert and not etal(marche,"braise_1").ouvert,"matin : beignets, pas encore de braise")
	regler_heure(monde,1170)
	check(not etal(marche,"beignets_1").ouvert and etal(marche,"braise_1").ouvert,"soir : braise, plus de beignets")
	check(marche.lampes_allumees>0,"lampes des étals le soir")
	check(etal(marche,"kiosque_1").noeud.visible,"kiosque en place le soir")
	regler_heure(monde,120)
	check(marche.etals.all(func(e): return not e.ouvert) and etal(marche,"kiosque_1").noeud.visible and not etal(marche,"fruits_1").noeud.visible,"nuit : seuls les kiosques fermés restent")
	await physics_frame
	check(etal(marche,"fruits_1").murs.get_child(0).disabled and not etal(marche,"kiosque_1").murs.get_child(0).disabled,"collisions suivies")
	monde.actor().position = Vector3(6.5,.12,7)
	regler_heure(monde,600)
	check(not etal(marche,"fruits_1").ouvert and etal(marche,"beignets_1").ouvert,"rien n'apparaît sous les yeux du joueur")
	monde.actor().position = Vector3(6.5,.12,-70)
	regler_heure(monde,601)
	check(etal(marche,"fruits_1").ouvert,"l'étal s'installe une fois le joueur éloigné")
	monde.weather_state = monde.weather_state.duplicate()
	monde.weather_state["rain"] = .9
	marche.actualiser(602)
	check(not etal(marche,"vivres_1").ouvert and etal(marche,"fruits_1").ouvert,"forte pluie : les bâches sont remballées")
	regler_heure(monde,603)

	# Personnages animés de près, figure simple de loin.
	marche._process(1.0)
	check(marche.etals.all(func(e): return e.personne==null),"figures simples au loin")
	monde.actor().position = etal(marche,"fruits_1").vendeur.global_position+Vector3(1.5,0,0)
	marche._process(1.0)
	var e := etal(marche,"fruits_1")
	check(e.personne!=null and not e.vendeur.get_node("Loin").visible,"vendeur animé de près")
	monde.actor().position = Vector3(6.5,.12,-70)
	marche._process(1.0)
	check(e.personne==null and e.vendeur.get_node("Loin").visible,"retour à la figure simple")

	# F2 : effet immédiat, sans redémarrer.
	var d: Dictionary = monde.configuration.data.duplicate(true)
	d.modules.affichage.marche_etals[0].z = 14.0
	d.modules.affichage.marche_etals.remove_at(1)
	d.modules.affichage.marche_vendeurs = false
	monde.apply_configuration(d)
	check(is_equal_approx(etal(marche,"fruits_1").noeud.position.z,14.0) and etal(marche,"telephone_1").is_empty(),"étal déplacé et étal retiré dans F2")
	check(not etal(marche,"fruits_1").vendeur.has_node("Loin"),"vendeurs masqués dans F2")
	d = monde.configuration.data.duplicate(true)
	d.modules.affichage.marche_actif = false
	monde.apply_configuration(d)
	check(marche.etals.is_empty() and marche.get_child_count()==0,"marché retiré dans F2")
	print("Marché : %d contrôles, %d échec(s)" % [faits,fautes])
	quit(1 if fautes>0 else 0)
