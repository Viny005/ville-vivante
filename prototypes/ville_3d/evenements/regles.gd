extends RefCounted
## Quand un événement a lieu et ce qui s'y passe, sans nœud ni affichage.
## Tout dépend de la graine et du jour : même réglage, même calendrier, même score.
## Minute 0 = lundi 00:00, comme world.game_minute().
const Population = preload("res://residents/population.gd")
const JOUR := 1440
const RANGS := {"match_rue":1,"soir_match":2,"fete":3,"marche":4}
## Parts de la durée d'un match : première période, pause, seconde période.
const DEBUT_PAUSE := .43
const FIN_PAUSE := .57

static func fiche(reglages: Dictionary, id: String) -> Dictionary:
	for e: Dictionary in reglages.evenements:
		if e.id==id:
			return e
	return {}

## Le tirage du jour, avant la météo.
static func prevu(reglages: Dictionary, id: String, jour: int) -> bool:
	var f := fiche(reglages,id)
	if jour<0 or f.is_empty() or not bool(reglages.actifs) or not bool(f.actif) or not f.jours.has(jour%7):
		return false
	return Population.roll(int(reglages.graine),jour,int(RANGS[id]),41)<float(f.frequence)

## « pluie » : fonction qui donne la pluie (0 à 1) à une minute quelconque.
## etat : aucun, annule (pluie au début), pause (pluie en cours de route), actif.
static func etat(reglages: Dictionary, id: String, minute: int, pluie: Callable) -> Dictionary:
	var jour := floori(float(minute)/JOUR)
	var res := {"etat":"aucun","jour":jour,"debut":0,"ecoule":0}
	if not prevu(reglages,id,jour):
		return res
	var f := fiche(reglages,id)
	var debut := jour*JOUR+int(f.debut)
	res.debut = debut
	res.ecoule = minute-debut
	if minute<debut or minute>=debut+int(f.duree):
		return res
	if float(pluie.call(debut))>float(f.pluie_max):
		res.etat = "annule"
	elif float(pluie.call(minute))>float(f.pluie_max):
		res.etat = "pause"
	else:
		res.etat = "actif"
	return res

## Buts du soir, dans l'ordre : [{"ecoule": minute depuis le début, "camp": "nous" ou "eux"}].
static func buts(reglages: Dictionary, jour: int) -> Array:
	var graine := int(reglages.graine)
	var duree := float(fiche(reglages,"soir_match").duree)
	var nombre := int(Population.roll(graine,jour,51)*(int(reglages.buts_max)+1))
	var res: Array = []
	for i: int in nombre:
		var part := .04+Population.roll(graine,jour,52,i)*.79
		if part>=DEBUT_PAUSE:
			part += FIN_PAUSE-DEBUT_PAUSE
		var camp := "nous" if Population.roll(graine,jour,53,i)<float(reglages.avantage) else "eux"
		# Arrondi vers le jeu : jamais une minute de la pause.
		var ecoule := int(part*duree) if part<DEBUT_PAUSE else ceili(part*duree)
		res.append({"ecoule":ecoule,"camp":camp,"rang":i})
	res.sort_custom(func(a,b): return a.ecoule<b.ecoule if a.ecoule!=b.ecoule else a.rang<b.rang)
	return res

static func score(liste: Array, nombre: int) -> Array[int]:
	var res: Array[int] = [0,0]
	for i: int in mini(nombre,liste.size()):
		res[0 if liste[i].camp=="nous" else 1] += 1
	return res

static func marques(liste: Array, ecoule: int) -> int:
	var nombre := 0
	for but: Dictionary in liste:
		if int(but.ecoule)<=ecoule:
			nombre += 1
	return nombre

static func mi_temps(reglages: Dictionary, ecoule: int) -> bool:
	var part := float(ecoule)/float(fiche(reglages,"soir_match").duree)
	return part>=DEBUT_PAUSE and part<FIN_PAUSE

## Comment le snack suit le match : tele, groupe, telephone ou rien.
static func image(reglages: Dictionary, courant: bool, minutes_sans_courant: int) -> String:
	if courant:
		return "tele"
	match str(reglages.coupure):
		"telephone": return "telephone"
		"groupe":
			if minutes_sans_courant>=int(reglages.groupe_delai):
				return "groupe"
	return "rien"
