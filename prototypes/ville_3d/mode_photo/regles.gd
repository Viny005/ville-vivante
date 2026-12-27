extends RefCounted
## Règles du mode photo sans affichage : bornes de la caméra et noms de fichiers.
const HAUTEUR_MIN := .3
const INCLINAISON_MAX := 1.45          ## radians, juste avant la verticale
const CHAMP_MIN := 20.0
const CHAMP_MAX := 90.0
const ZONE_MORTE := .2

## Cylindre autour du personnage, coupé par les limites de la ville.
static func borner(point: Vector3, pieds: Vector3, distance: float, hauteur: float, limites: AABB) -> Vector3:
	var ecart := Vector2(point.x-pieds.x,point.z-pieds.z).limit_length(distance)
	var res := Vector3(pieds.x+ecart.x,clampf(point.y,pieds.y+HAUTEUR_MIN,pieds.y+hauteur),pieds.z+ecart.y)
	return res.clamp(limites.position,limites.end)

## Stick : rien au centre, puis une réponse progressive jusqu'au bord.
static func stick(v: Vector2) -> Vector2:
	var force := minf(v.length(),1.0)
	return Vector2.ZERO if force<=ZONE_MORTE else v.normalized()*(force-ZONE_MORTE)/(1.0-ZONE_MORTE)

static func nom_fichier(date: Dictionary) -> String:
	return "VilleVivante_%04d-%02d-%02d_%02d-%02d-%02d" % [date.year,date.month,date.day,date.hour,date.minute,date.second]

## Deux photos dans la même seconde ne s'écrasent pas.
static func chemin_libre(dossier: String, nom: String, extension: String) -> String:
	var chemin := dossier.path_join(nom+"."+extension)
	var n := 2
	while FileAccess.file_exists(chemin):
		chemin = dossier.path_join("%s_%d.%s" % [nom,n,extension])
		n += 1
	return chemin
