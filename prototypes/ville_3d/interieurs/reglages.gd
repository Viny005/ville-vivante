extends RefCounted
## Page F2 du commerce accessible. Même contrat que les modules de reglages/.
## Personnes, enseigne et textes sont fictifs.
const CLE := "interieurs"
const TITRE := "Commerce avec intérieur"
const COUPURES := {"lampe":"Ouvert, avec une lampe de secours","noir":"Ouvert, sans lumière","ferme":"Fermé"}

static func defaults() -> Dictionary:
	return {"enseigne":"BOUTIQUE DU PASSAGE","vendeuse":"Solange",
		"suivre_secteur":true,"ouverture":420,"fermeture":1260,"jours":[0,1,2,3,4,5,6],
		"coupure":"lampe","lumiere":1.0,"distance":45,
		"accueil":"Bonjour ! Entre, regarde tranquillement.",
		"texte_coupure":"Le courant est parti. J'ai ma lampe, on continue.",
		"texte_fermeture":"Je vais fermer. Tu peux finir ton tour."}

static func schema() -> Array:
	return [
		{"id":"enseigne","titre":"Enseigne","type":"texte","max":28,"majuscules":true},
		{"id":"vendeuse","titre":"Nom de la vendeuse","type":"texte","max":30},
		{"id":"suivre_secteur","titre":"Suivre les horaires du secteur Commerces","type":"bool","aide":"Sinon, les deux heures ci-dessous s'appliquent"},
		{"id":"ouverture","titre":"Ouverture propre","type":"heure"},
		{"id":"fermeture","titre":"Fermeture propre","type":"heure"},
		{"id":"jours","titre":"Jours d'ouverture","type":"jours"},
		{"id":"coupure","titre":"Pendant une coupure de courant","type":"choix","choix":COUPURES},
		{"id":"lumiere","titre":"Puissance de l'éclairage intérieur","type":"pourcent"},
		{"id":"distance","titre":"Intérieur affiché à moins de (m)","type":"nombre","min":15,"max":120,"pas":5},
		{"id":"accueil","titre":"Accueil","type":"texte","max":140},
		{"id":"texte_coupure","titre":"Phrase pendant une coupure","type":"texte","max":140},
		{"id":"texte_fermeture","titre":"Phrase avant la fermeture","type":"texte","max":140}
	]

static func coherence(v: Dictionary) -> String:
	if not bool(v.get("suivre_secteur",true)) and int(v.get("ouverture",0))>=int(v.get("fermeture",1439)):
		return "L'ouverture propre doit précéder la fermeture propre."
	return ""
