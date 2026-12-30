extends SceneTree
## Trajets simultanés depuis le trottoir. À z=36, passer à côté de la poubelle.

const City = preload("res://city.gd")
const Player = preload("res://player.gd")
const DROITE := [-66.5, -46.0, -28.5, -8.0, 36.625, 50.75, 68.75]
const GAUCHE := [-65.25, -42.25, -20.25, 0.0, 19.0, 40.0, 60.75]
const OUVERTURE := (24.15 + 25.0) / 2.0
var erreurs := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ville := City.new()
	root.add_child(ville)
	ville.build()
	var joueurs: Array[Player] = []
	for cote: float in [1.0, -1.0]:
		for z: float in (DROITE + [OUVERTURE] if cote > 0 else GAUCHE):
			var joueur := Player.new()
			joueur.configure("Idriss", Color.WHITE, Color.BLUE, Color.BROWN)
			joueur.active = true
			joueur.position = Vector3(cote * 8.5, 0.05, z)
			ville.add_child(joueur)
			joueurs.append(joueur)

	await physics_frame
	for sens: float in [1.0, -1.0]:
		# Une demi-seconde supplémentaire pour freiner et repartir au retour.
		var duree := 2.0 if sens > 0 else 2.5
		for pas in roundi(Engine.physics_ticks_per_second * duree):
			await physics_frame
			for joueur in joueurs:
				var axe := signf(joueur.position.x) * sens
				joueur.drive(Vector2(axe, 0), 0, false, joueur.get_physics_process_delta_time(), false)
		for joueur in joueurs:
			var distance := absf(joueur.position.x)
			if joueur == joueurs[DROITE.size()]:
				if sens > 0 and not (distance > 9.0 and distance < 9.85 and joueur.is_on_wall()):
					_echec("Muret sud du portail noir", joueur)
			elif sens > 0 and distance < 14.0:
				_echec("Entrée impossible", joueur)
			elif sens < 0 and distance > 9.0:
				_echec("Retour impossible", joueur)
	print("Passages Akwa, erreurs = ", erreurs)
	quit(1 if erreurs else 0)


func _echec(message: String, joueur: Player) -> void:
	erreurs += 1
	push_error("%s en %s" % [message, joueur.position])
