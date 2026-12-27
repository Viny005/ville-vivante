extends "res://marche/assembler_vendeurs.gd"
## Figures lointaines des clients assis, sans tabouret : la chaise est dans le décor.
## À relancer si un personnage change :
## xvfb-run -a godot --path prototypes/ville_3d --script res://maquis/assembler_clients.gd

func fabriquer() -> void:
	var maquis: GDScript = load("res://maquis/maquis.gd")
	DirAccess.make_dir_recursive_absolute("res://maquis/clients")
	for modele: String in maquis.ADULTES:
		await _figer(modele,"Assis",maquis.CLIENTS % modele)
	quit()

func _figer(modele: String, geste: String, sortie: String) -> void:
	sans_tabouret = true
	await super(modele,geste,sortie)
