extends SceneTree
## Maquis du soir : horaires, clients adultes, passage à pied, pluie, courant, F2.
## godot --headless --path prototypes/ville_3d --script test_maquis.gd -- --verify
const Reglages = preload("res://reglages/maquis.gd")
const Maquis = preload("res://maquis/maquis.gd")
const Personnage = preload("res://personnage_realiste.gd")
const PASSAGE := .9
var faits := 0
var fautes := 0

func check(ok: bool, quoi: String) -> void:
	faits += 1
	if not ok:
		fautes += 1
		printerr("ÉCHEC : ",quoi)

func _initialize() -> void:
	tester.call_deferred()

func assis(maquis: Node3D) -> Array:
	return maquis.places.filter(func(p): return p.occupe)

## Largeur libre la plus grande en travers du passage, à la profondeur z.
func largeur(maquis: Node3D, z: float, murs: StaticBody3D) -> float:
	var suite := 0.0
	var mieux := 0.0
	for i in 100:
		var point: Vector3 = maquis.to_global(Vector3(-2.475+i*.05,.5,z))
		var pris := false
		for forme: CollisionShape3D in murs.get_children():
			var ici := forme.global_transform.affine_inverse()*point
			pris = pris or not forme.disabled and absf(ici.x)<forme.shape.size.x*.5 and absf(ici.y)<forme.shape.size.y*.5 and absf(ici.z)<forme.shape.size.z*.5
		suite = 0.0 if pris else suite+.05
		mieux = maxf(mieux,suite)
	return mieux

func tester() -> void:
	# Réglages seuls.
	var v := Reglages.defaults()
	check(Reglages.coherence(v).is_empty(),"réglages par défaut cohérents")
	for cas: Array in [[1079,false],[1080,true],[1439,true],[1440,false],[600,false],[4*1440+1080,true],[5*1440+119,true],[5*1440+120,false],[7*1440+60,false]]:
		check((Reglages.avancement(v,cas[0])>=0.0)==cas[1],"ouvert à la minute %d : %s" % cas)
	v.jours = [5.0]
	check(Reglages.avancement(v,5*1440+1200)>=0.0 and Reglages.avancement(v,4*1440+1200)<0.0,"soirs d'ouverture respectés, nombres à virgule compris")
	for faux: Array in [["ouverture",600],["fermeture",1090],["fermeture_longue",1000],["ouverture_longue",300]]:
		var p := Reglages.defaults()
		p[faux[0]] = faux[1]
		check(not Reglages.coherence(p).is_empty(),"refusé : %s à %d" % faux)
	for modele: String in Maquis.ADULTES:
		check(Personnage.disponible(modele) and ResourceLoader.exists(Maquis.CLIENTS % modele),"figure assise de "+modele)
	check(not "junior_ecolier" in Maquis.ADULTES,"aucun modèle d'enfant")

	var monde = load("res://main.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	monde.set_physics_process(false)
	monde.configuration.data.weather.mode = "clear"
	var maquis: Node3D = monde.get_node("Maquis")
	maquis.set_process(false)
	monde.weather_state = monde.weather_state.duplicate()
	monde.weather_state["rain"] = 0.0
	var joueur: Node3D = monde.actor()

	# Fermé le jour, plein le soir.
	joueur.position = Vector3(6.5,.12,-60)
	maquis.actualiser(600)
	check(not maquis.ouvert and assis(maquis).is_empty() and not maquis._lampes[0].visible and not maquis._fumee.emitting,"fermé le matin : ni clients, ni lampes, ni fumée")
	await physics_frame
	await physics_frame
	var murs: StaticBody3D = maquis._murs
	var pire := INF
	for i in 48:
		pire = minf(pire,largeur(maquis,.2-i*.2,murs) if .2-i*.2>-8.5 else INF)
	check(pire>=PASSAGE,"passage de jour : %.2f m" % pire)
	maquis._minute = 1260
	maquis._recenser(600)
	maquis.actualiser(1260)
	await physics_frame
	await physics_frame
	check(maquis.ouvert and assis(maquis).size()>=8 and maquis._lampes[0].visible and maquis._fumee.emitting,"ouvert à 21 h : %d clients, lampes et fumée" % assis(maquis).size())
	check(maquis.musique().joue,"point de musique actif")
	pire = INF
	for i in 44:
		pire = minf(pire,largeur(maquis,.2-i*.2,murs) if .2-i*.2>-8.0 else INF)
	check(pire>=PASSAGE,"allée libre le soir : %.2f m" % pire)

	# Habitants de la simulation : adultes, sortis à Akwa, une seule place chacun.
	check(maquis.sortis.size()>0,"%d habitants sortis à Akwa" % maquis.sortis.size())
	var vus := {}
	for p in assis(maquis):
		check(p.modele in Maquis.ADULTES,"client adulte : "+p.modele)
		if p.habitant>=0:
			check(not vus.has(p.habitant),"un habitant n'a qu'une chaise")
			vus[p.habitant] = true
	check(vus.size()==mini(maquis.sortis.size(),maquis.places.size()),"tous les habitants sortis sont assis")
	var majeurs := true
	for heure in range(1080,1560,60):
		maquis._minute = heure
		maquis._recenser(600)
		for id in maquis.sortis:
			var r: Dictionary = monde.residents.sim.resident(id)
			majeurs = majeurs and not r.mineur and int(r.age)>=Maquis.AGE_MINIMUM and not monde.residents.cast.has(id)
	check(majeurs,"aucun mineur, et personne à deux endroits à la fois")
	maquis.sortis.clear()

	# Rien ne change sous les yeux du joueur.
	joueur.position = maquis.to_global(Vector3(0,.12,-3))
	maquis._reglages.affluence = .75
	var avant := assis(maquis).size()
	maquis.actualiser(1441)
	check(maquis.ouvert and not maquis._lampes[0].visible,"minuit devant le joueur : lampes éteintes, tables encore là")
	joueur.position = Vector3(6.5,.12,-60)
	maquis.actualiser(1442)
	check(avant>0 and not maquis.ouvert and assis(maquis).is_empty(),"joueur parti : le maquis se range")
	check(not maquis.musique().joue,"plus de musique après la fermeture")

	# Animation limitée aux personnes proches.
	maquis.actualiser(1260,true)
	maquis._animer()
	check((maquis.places+maquis.personnel).all(func(p): return p.personne==null),"figures simples au loin")
	joueur.position = maquis.to_global(Vector3(0,.12,-4.5))
	maquis._animer()
	var animes: Array = (maquis.places+maquis.personnel).filter(func(p): return p.personne!=null)
	check(animes.size()>0 and animes.size()<=Maquis.ANIMES_MAX,"%d personnes animées au plus près" % animes.size())
	check(animes.all(func(p): return not p.loin.visible and (p.personne.tabouret==null or not p.personne.tabouret.visible)),"ni double, ni tabouret dans la chaise")
	var en_robe: Array = animes.filter(func(p): return p.pagne>=0)
	check(en_robe.size()>0,"des clientes en pagne sont animées")
	for p in en_robe:
		var pagne: Texture2D = load(Maquis.Marche.PAGNES % p.pagne)
		for maille: MeshInstance3D in p.personne.find_children("*","MeshInstance3D",true,false):
			if Maquis.Marche.en_pagne(maille.mesh.surface_get_material(0)):
				var matiere := maille.get_active_material(0) as BaseMaterial3D
				check(matiere!=null and matiere.albedo_texture==pagne and p.loin.get_surface_override_material(1).albedo_texture==pagne,"même pagne de près et de loin : "+maille.name)
	joueur.position = Vector3(6.5,.12,-60)

	# Pluie et coupure de courant.
	monde.weather_state["rain"] = .9
	var sec := assis(maquis).size()
	maquis.actualiser(1262)
	check(assis(maquis).size()<sec and not maquis._fumee.emitting,"forte pluie : moins de monde, gril éteint")
	monde.weather_state["rain"] = 0.0
	monde.conditions.schedule_event("commerces","power",1260,40)
	maquis.actualiser(1265)
	check(not maquis._lampes[0].visible and not maquis._ampoules.emission_enabled and maquis._braise.visible and not maquis.musique().joue,"coupure : seules les braises éclairent")
	maquis.actualiser(1310)
	check(maquis._lampes[0].visible,"le courant revient")

	# F2 : effet immédiat.
	var d: Dictionary = monde.configuration.data.duplicate(true)
	d.modules.maquis.nom = "CHEZ TANTE ROSE"
	d.modules.maquis.affluence = 0.0
	d.modules.maquis.habitants = false
	monde.apply_configuration(d)
	maquis.actualiser(1260)
	check(maquis.find_children("*","Label3D",true,false).any(func(l): return l.text=="CHEZ TANTE ROSE"),"nom de l'enseigne changé dans F2")
	check(maquis.ouvert and assis(maquis).is_empty(),"affluence à zéro : tables vides")
	d = monde.configuration.data.duplicate(true)
	d.modules.maquis.actif = false
	monde.apply_configuration(d)
	maquis.actualiser(1261)
	check(maquis.get_child_count()==0 and not maquis.musique().joue,"maquis retiré dans F2")
	print("Maquis : %d contrôles, %d échec(s)" % [faits,fautes])
	quit(1 if fautes>0 else 0)
