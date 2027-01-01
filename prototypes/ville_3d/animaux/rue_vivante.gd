extends Node3D
## Scène d'essai : la vraie rue d'Akwa, inchangée, avec ses animaux. Elle montre aussi
## les trois lignes à ajouter dans world.gd (voir docs/ANIMAUX_DE_RUE.md).
## godot --path prototypes/ville_3d res://animaux/rue_vivante.tscn
const Faune = preload("res://animaux/faune.gd")
var monde: Node3D
var faune: Node3D

func _ready() -> void:
    monde = load("res://main.tscn").instantiate()
    add_child(monde)
    faune = Faune.new()
    add_child(faune)

func _physics_process(delta: float) -> void:
    if monde.characters.is_empty() or monde.config_editor.visible:
        return
    if faune.betes.is_empty() and faune.milans.is_empty():
        faune.setup()   # après la première frame : la rue a alors ses collisions
    faune.tick(delta,monde.actor().global_position,monde.characters+monde.pedestrians.people+monde.residents.people,
        monde.traffic.vehicles,monde.game_minute(),monde.weather_state)
