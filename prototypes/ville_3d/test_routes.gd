extends SceneTree
## Routes d'Akwa : réglages par secteur, réversibilité, sol physique inchangé.
const Config = preload("res://game_config.gd")
const Reglages = preload("res://reglages/routes.gd")
const Conditions = preload("res://city_conditions.gd")
const Routes = preload("res://routes/chaussee.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func compter(noeud: Node, type: String) -> int:
	var total := 1 if noeud.is_class(type) else 0
	for enfant in noeud.get_children():
		total += compter(enfant,type)
	return total

func hauteur_sol(world: Node3D, x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x,1.0,z),Vector3(x,-2,z),1)
	var choc := world.get_world_3d().direct_space_state.intersect_ray(q)
	return NAN if choc.is_empty() else float(choc.position.y)

func ouvertes(routes: Node3D) -> int:
	var n := 0
	for i in Routes.RANGS:
		for cote in [-1.0,1.0]:
			n += 1 if routes.dalle_ouverte(cote,-Routes.TROTTOIR+(i+.5)*Routes.DALLE) else 0
	return n

func run() -> void:
	# Configuration : ancien profil, valeurs refusées, secteurs identiques au reste du jeu.
	var config := Config.new()
	check(config.data.modules.secteurs.routes==Reglages.defaults(),"trois tronçons réglables par défaut")
	var ancien := Config.defaults()
	ancien.modules.secteurs.erase("routes")
	ancien.modules.secteurs.nuit = .4
	check(config.apply(ancien) and config.data.modules.secteurs.routes==Reglages.defaults() and is_equal_approx(config.data.modules.secteurs.nuit,.4),"ancien profil complété sans perte")
	var refus := 0
	for champ in ["usure","trous","sable","marquage","dalles","dechets"]:
		for valeur in [-.1,1.1,NAN,"x"]:
			var faux := Config.defaults()
			faux.modules.secteurs.routes[1][champ] = valeur
			refus += 0 if config.apply(faux) else 1
	check(refus==24,"24 valeurs impossibles refusées")
	var conditions := Conditions.new()
	var suivis: bool = Reglages.defaults().map(func(s): return s.id)==Routes.SECTEURS
	for paire in [[-60.0,0],[0.0,1],[60.0,2]]:
		suivis = suivis and conditions.sector(Vector3(0,0,paire[0]))==Routes.SECTEURS[paire[1]]
	check(suivis,"mêmes secteurs que la circulation et les habitants")

	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	for _i in 5:
		await physics_frame
	var ville: Node3D = world.city
	var routes: Node3D = ville.routes
	check(routes.visible and ville.anciennes_routes.size()>5 and ville.anciennes_routes.all(func(n): return not n.visible),"nouvelle rue affichée, %d anciens lots masqués" % ville.anciennes_routes.size())
	check(compter(routes,"GeometryInstance3D")==4 and compter(routes,"CollisionObject3D")==0 and compter(routes,"Light3D")==0,"quatre objets à dessiner, aucune collision ni lumière")
	var plat := true
	for x in [-6.35,-5.63,-3.0,0.0,2.2,5.63,6.35]:
		for z in range(-78,79,6):
			plat = plat and absf(hauteur_sol(world,x,z))<.001
	check(plat,"sol physique plat sur la chaussée, le caniveau et les trottoirs")
	var limites: AABB = AABB()
	for noeud in routes.get_children():
		if noeud is MeshInstance3D:
			limites = limites.merge(noeud.get_aabb())
	check(limites.position.y>=0.0 and limites.end.y<=.11 and limites.end.x<=29.1,"relief compris entre le sol physique et onze centimètres")
	var passages := true
	for p in Routes.PASSAGES:
		for d in range(-2,3):
			passages = passages and not routes.dalle_ouverte(1.0,p+d) and not routes.dalle_ouverte(-1.0,p+d)
	check(passages,"aucune dalle manquante devant un passage piéton")

	# Réglages appliqués en cours de partie, secteur par secteur.
	var avant := ouvertes(routes)
	var dechets: int = routes.dechets.multimesh.instance_count
	var valeurs: Dictionary = world.configuration.data.duplicate(true)
	for s in valeurs.modules.secteurs.routes:
		s.dalles = 1.0 if s.id=="cour" else 0.0
		s.dechets = 0.0
	valeurs.modules.secteurs.routes[0].usure = .9
	world.apply_configuration(valeurs)
	var etat: PackedVector4Array = routes.matieres[0].get_shader_parameter("etat")
	check(is_equal_approx(etat[0].x,.9) and is_equal_approx(etat[1].x,.52),"usure réglée pour un seul secteur")
	check(avant>0 and ouvertes(routes)>avant and not routes.dalle_ouverte(1.0,0.0) and routes.dalle_ouverte(1.0,50.0),"dalles manquantes réglées par secteur")
	var usure: Image = load("res://routes/etat_chaussee.webp").get_image()
	check(usure!=null and usure.has_mipmaps(),"carte d'usure lisible de loin sans scintiller")
	check(routes.dechets.multimesh.instance_count<dechets,"déchets retirés")
	# Aux deux passages entre secteurs, réglages opposés dans les deux sens.
	var ciment: ShaderMaterial = routes.matieres[1]
	var melange := [0,0]
	var entieres := true
	var identiques := true
	for milieu in [0.0,1.0]:
		valeurs = world.configuration.data.duplicate(true)
		for s in valeurs.modules.secteurs.routes:
			s.dalles = milieu if s.id=="commerces" else 1.0-milieu
		world.apply_configuration(valeurs)
		var masque: Image = ciment.get_shader_parameter("dalles_tex").get_image()
		for i in Routes.RANGS:
			var debut := -Routes.TROTTOIR+i*Routes.DALLE
			var z := debut+Routes.DALLE*.5
			for ligne in 2:
				var cote := -1.0 if ligne==1 else 1.0
				var attendu: bool = routes.rangs_dalles.get_pixel(i,ligne).r<routes.valeur("dalles",z)-.0001
				for p in [debut+.01,z,debut+Routes.DALLE-.01]:
					entieres = entieres and routes.dalle_ouverte(cote,p)==attendu
				identiques = identiques and (masque.get_pixel(i,ligne).r>.5)==attendu
				if attendu and z>-34.0 and z<-22.0:
					melange[0] += 1
				if attendu and z>21.0 and z<33.0:
					melange[1] += 1
	check(entieres,"dalles entières d'un bout à l'autre, aux deux passages entre secteurs")
	check(identiques and melange.min()>0,"image envoyée au shader identique au jeu (%d et %d dalles ouvertes aux passages)" % melange)
	valeurs = world.configuration.data.duplicate(true)
	valeurs.graphics.qualite = 0
	world.apply_configuration(valeurs)
	check(not routes.detail and routes.matieres[0].get_shader_parameter("detail")==false,"qualité basse : textures en moins")
	valeurs = world.configuration.data.duplicate(true)
	valeurs.graphics.actif = false
	world.apply_configuration(valeurs)
	check(not routes.visible and ville.anciennes_routes.all(func(n): return n.visible),"rendu réaliste coupé : ancienne rue retrouvée")
	valeurs = world.configuration.data.duplicate(true)
	valeurs.graphics.actif = true
	world.apply_configuration(valeurs)
	check(routes.visible,"rendu réaliste rétabli")
	print("BILAN ROUTES ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)
