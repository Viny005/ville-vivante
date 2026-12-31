extends Node3D
## Scène d'essai : îlot réel d'Akwa, atmosphere et caméra libre.
## Déplacement ZQSD/WASD + souris, T avance l'heure, P déclenche la pluie, F change la qualité.

var atmosphere: AtmosphereDouala
var ilot: IlotDouala
var camera: Camera3D

func _ready() -> void:
	var bruit := AtmosphereDouala.creer_bruit()
	atmosphere = AtmosphereDouala.new()
	atmosphere.bruit = bruit
	add_child(atmosphere)
	ilot = IlotDouala.new()
	ilot.bruit = bruit
	add_child(ilot)
	if ilot.charger("res://donnees/akwa.json"):
		ilot.construire()
	camera = Camera3D.new()
	camera.fov = 60.0
	camera.near = 0.1
	camera.far = 1200.0
	add_child(camera)
	camera.position = Vector3(0, 1.7, 0)

func _process(delta: float) -> void:
	ilot.eclairer(atmosphere.direction_soleil().y < 0.02)
	var avant := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var cote := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var vitesse := 14.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.0
	camera.translate(Vector3(cote, 0, -avant) * vitesse * delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		camera.rotation.y -= event.relative.x * 0.003
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.4, 1.4)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_T:
				atmosphere.heure += 1.0
			KEY_P:
				atmosphere.pluie = 0.0 if atmosphere.pluie > 0.0 else 0.85
			KEY_F:
				atmosphere.appliquer_qualite((atmosphere.qualite + 1) % 3 as AtmosphereDouala.Qualite)
