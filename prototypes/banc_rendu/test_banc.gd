extends SceneTree
## Contrôles sans affichage du banc de rendu.
var reussis := 0
var echecs := 0

func _initialize() -> void:
	_verifier.call_deferred()

func controle(condition: bool, nom: String) -> void:
	if condition:
		reussis += 1
		print("OK • ", nom)
	else:
		echecs += 1
		push_error("ÉCHEC • " + nom)

func _verifier() -> void:
	var banc: Node3D = load("res://banc.tscn").instantiate()
	root.add_child(banc)
	await physics_frame
	await physics_frame
	var a: AtmosphereDouala = banc.atmosphere
	controle(banc.ilot.nombre_batiments == banc.ilot.donnees.batiments.size() and banc.ilot.nombre_batiments > 900, "tous les bâtiments de l'îlot sont construits")
	controle("OpenStreetMap" in banc.ilot.donnees.attribution, "attribution des données cartographiques présente")
	a.heure = 7.5
	controle(a.direction_soleil().x > 0.0 and a.direction_soleil().y > 0.0, "soleil à l'est le matin")
	a.heure = 16.5
	controle(a.direction_soleil().x < 0.0, "soleil à l'ouest l'après-midi")
	controle(a.direction_soleil().z > 0.0, "soleil au sud fin décembre")
	a.heure = 12.0
	a.actualiser()
	var midi := a.soleil.light_energy
	a.heure = 23.0
	a.actualiser()
	controle(midi > 2.0 and not a.soleil.visible, "soleil éteint la nuit")
	a.heure = 12.0
	a.pluie = 1.0
	for i in 60:
		a._process(1.0)
	controle(a.humidite > 0.95 and a.flaques > 0.3, "une averse mouille le sol en une minute")
	a.pluie = 0.0
	for i in 60:
		a._process(1.0)
	controle(a.humidite < 0.95 and a.flaques > 0.2, "les flaques restent après l'averse")
	var espace := root.get_world_3d().direct_space_state
	var c: Array = banc.ilot.donnees.voies[0].axe[0]
	var sol := espace.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c[0], 60, c[1]), Vector3(c[0], -5, c[1])))
	controle(not sol.is_empty() and absf(sol.position.y) < 0.2, "la chaussée porte le joueur")
	var facade := false
	for b in banc.ilot.donnees.batiments:
		var p := Vector3(b.contour[0][0], 1.5, b.contour[0][1]).lerp(Vector3(b.contour[1][0], 1.5, b.contour[1][1]), 0.5)
		var d := Vector3(b.contour[1][0] - b.contour[0][0], 0, b.contour[1][1] - b.contour[0][1]).normalized()
		var dehors := Vector3(d.z, 0, -d.x)
		var choc := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + dehors * 0.4, p - dehors * 0.4))
		facade = not choc.is_empty() and choc.normal.dot(dehors) > 0.9
		if not facade:
			break
	controle(facade, "chaque bâtiment a un mur solide tourné vers l'extérieur")
	print("BILAN ", reussis, " réussis / ", echecs, " échecs")
	quit(1 if echecs > 0 else 0)
