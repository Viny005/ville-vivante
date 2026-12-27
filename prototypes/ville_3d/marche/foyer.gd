extends RefCounted
## Foyer à braise d'une personne de la rue : demi-fût, grille, plantains et safous.
## Longueur le long de Z, comme la table de residents/street_props.gd. Sans collision.
const MODELE := "res://marche/modeles/foyer_braise.glb"
const MATIERE := "res://marche/etal.tres"

static func creer() -> Node3D:
	var foyer: Node3D = load(MODELE).instantiate()
	foyer.name = "Foyer"
	foyer.rotation.y = PI*.5
	for maille: MeshInstance3D in foyer.find_children("*","MeshInstance3D",true,false):
		maille.material_override = load(MATIERE)
	return foyer
