extends SceneTree
## Contrôles des trois corrections demandées par la relecture de T-018.
## Demande la scène de la pull request 18. Lancement :
##   godot --headless --path prototypes/ville_3d --script quartiers/test_corrections.gd -- --verify
const SCENE := "res://quartiers/bepanda.tscn"

## Retient l'état du courant au moment où les habitants sont calculés. Le lire
## après l'image ne suffit pas : l'ancien code le rétablissait trop tard.
class Espion extends "res://residents/resident_sim.gd":
	var quartier := ""
	var coupure_vue := false

	func advance(minute: int) -> void:
		coupure_vue = _power_cut.has(quartier)
		super(minute)

var passed := 0
var failed := 0
var world

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists(SCENE):
		push_error("Scène absente : ce test demande la branche de la pull request 18")
		quit(1)
		return
	world = load(SCENE).instantiate()
	root.add_child(world)
	await frames(10)
	await courant()
	await carte()
	await habitants()
	print("BILAN CORRECTIONS ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

## Une coupure « Habitat » atteint les habitants, une coupure « Commerces » non.
func courant() -> void:
	var espion := Espion.new()
	check(espion.setup(),"population de contrôle créée")
	espion.quartier = world.residents.district
	world.residents.sim = espion
	for cas in [["commerces",false],["cour",true]]:
		world.conditions.events.clear()
		check(world.conditions.schedule_event(cas[0],"power",maxi(0,world.game_minute()-5),240),"coupure programmée : "+cas[0])
		await frames(3)
		check(espion.coupure_vue==cas[1],"coupure %s %s par les habitants" % [cas[0],"subie" if cas[1] else "ignorée"])
	world.conditions.events.clear()
	await frames(3)
	check(not espion.coupure_vue,"courant rétabli")

## Sans la correction de carte.gd, Godot écrit SCRIPT ERROR ici :
## verifier-ville.sh le cherche dans le journal et fait échouer la suite.
func carte() -> void:
	var touche := InputEventKey.new()
	touche.keycode = KEY_M
	touche.pressed = true
	world._unhandled_input(touche)
	await frames(5)
	var ui = world.ui
	check(ui.nom_ecran=="Carte","la touche M ouvre la carte")
	var trajet: Dictionary = ui.etat.lire("trajet")
	check(not trajet.is_empty() and trajet.moyens.size()>0,"les prix des trajets restent affichables")
	ui.fermer()
	world.menu_open = false

func _en_trop() -> Array:
	var camera: Camera3D = world.camera
	var ici: Vector3 = world.actor().global_position
	var restes := []
	for b in world.residents.people:
		var visible := [Vector3.ZERO,camera.global_basis.x,-camera.global_basis.x].any(func(e): return camera.is_position_in_frustum(b.global_position+Vector3.UP+e))
		if b.condition.mobility()>0.0 and b.global_position.distance_to(ici)>world.residents.HIDE_DISTANCE+1.0 and not visible:
			restes.append(b.get_instance_id())   # un corps retiré n'est plus lisible
	return restes

## Baisser la limite retire les habitants hors de vue, jamais sous les yeux du joueur.
func habitants() -> void:
	# apply_modules() affecte cette même valeur quand F2 est enregistré.
	world.residents.limit = 0
	for sens in 2:
		await frames(30)
		# Seul compte celui qui reste en trop, pas celui qui sort juste du champ.
		var avant := _en_trop()
		await frames(3)
		var apres := _en_trop()
		check(not avant.any(func(b): return b in apres),"limite à 0 : personne ne reste hors de vue (sens %d)" % (sens+1))
		world.heading += PI
	check(world.residents.people.size()==world.residents.cast.size(),"liste des corps cohérente")
	world.residents.limit = 3
	await frames(300)
	var visibles: int = world.residents.cast.size()
	check(visibles>0,"la rue se repeuple quand la limite remonte")
