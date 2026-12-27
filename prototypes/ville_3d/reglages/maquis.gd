extends RefCounted
## Maquis du soir : horaires, affluence et ambiance, page de l'atelier F2.
## Lieu fictif. Sources et choix : docs/MAQUIS_DU_SOIR.md.
const CLE := "maquis"
const TITRE := "Maquis du soir"
const JOUR := 1440

static func defaults() -> Dictionary:
	return {"actif":true,"nom":"LE PASSAGE","annonce":"Snack-bar · Poisson braisé · Boissons fraîches",
		"jours":[0,1,2,3,4,5,6],"ouverture":1080,"fermeture":0,
		"jours_longs":[4,5],"ouverture_longue":1080,"fermeture_longue":120,
		"affluence":.75,"habitants":true,"lumiere":1.0,"fumee":.7}

static func schema() -> Array:
	return [
		{"id":"actif","titre":"Maquis présent dans la rue","type":"bool"},
		{"id":"nom","titre":"Nom peint sur l'enseigne","type":"texte","max":22},
		{"id":"annonce","titre":"Ligne sous le nom","type":"texte","max":60},
		{"id":"jours","titre":"Soirs d'ouverture","type":"jours"},
		{"id":"ouverture","titre":"Ouverture","type":"heure"},
		{"id":"fermeture","titre":"Fermeture (après minuit : le lendemain)","type":"heure"},
		{"id":"jours_longs","titre":"Grands soirs","type":"jours"},
		{"id":"ouverture_longue","titre":"Ouverture des grands soirs","type":"heure"},
		{"id":"fermeture_longue","titre":"Fermeture des grands soirs","type":"heure"},
		{"id":"affluence","titre":"Tables occupées au plus fort de la soirée","type":"pourcent"},
		{"id":"habitants","titre":"Les habitants qui sortent à Akwa s'y assoient","type":"bool"},
		{"id":"lumiere","titre":"Force des lampes","type":"nombre","min":0,"max":2,"pas":.1,"entier":false},
		{"id":"fumee","titre":"Fumée du gril","type":"pourcent"}]

static func coherence(v: Dictionary) -> String:
	for paire in [["ouverture","fermeture"],["ouverture_longue","fermeture_longue"]]:
		var debut := int(v[paire[0]])
		if debut<960:
			return "Le maquis est un lieu du soir : ouverture à partir de 16:00."
		var duree := posmod(int(v[paire[1]])-debut,JOUR)
		if duree<60 or duree>720:
			return "La soirée doit durer entre 1 et 12 heures."
	return ""

## Part de la soirée déjà passée, de 0 à 1, ou -1 si c'est fermé.
## La nuit après minuit appartient au soir de la veille.
static func avancement(v: Dictionary, minute: int) -> float:
	var jour := floori(float(minute)/JOUR)
	for d in [jour,jour-1]:
		var semaine := posmod(d,7)
		if not _contient(v.jours,semaine):
			continue
		var long := _contient(v.jours_longs,semaine)
		var debut: int = d*JOUR+int(v.ouverture_longue if long else v.ouverture)
		var duree := posmod(int(v.fermeture_longue if long else v.fermeture)-debut,JOUR)
		if minute>=debut and minute<debut+duree:
			return float(minute-debut)/duree
	return -1.0

## Le profil enregistré rend parfois des nombres à virgule.
static func _contient(jours: Array, jour: int) -> bool:
	return jours.any(func(j): return int(j)==jour)
