extends RefCounted
## Page F2 des événements de quartier. Même contrat que les modules de reglages/.
## Équipes fictives ; horaires et fréquences sont des valeurs de jeu, pas des statistiques.
const CLE := "evenements"
const TITRE := "Événements de quartier"
const COUPURES := {"attendre":"Attendre le retour du courant","telephone":"Suivre au téléphone","groupe":"Démarrer un groupe électrogène"}

static func defaults() -> Dictionary:
	return {"actifs":true,"graine":1971,"distance":55,"personnes_max":12,"volume":.7,
		"equipe":"Étoile du Wouri","visiteurs":"Visiteurs","buts_max":4,"avantage":.6,
		"klaxons":.8,"vuvuzelas":true,"coupure":"attendre","groupe_delai":12,
		"evenements":[
			{"id":"match_rue","nom":"Match de rue","actif":true,"jours":[2,5,6],"debut":960,"duree":105,"frequence":.7,"pluie_max":.2,"monde":8},
			{"id":"soir_match","nom":"Soir de match","actif":true,"jours":[2,3,5,6],"debut":1200,"duree":105,"frequence":.5,"pluie_max":1.0,"monde":8},
			{"id":"fete","nom":"Fête","actif":true,"jours":[5],"debut":1230,"duree":200,"frequence":.5,"pluie_max":.35,"monde":9},
			{"id":"marche","nom":"Marché du matin","actif":true,"jours":[0,1,2,3,4,5],"debut":345,"duree":225,"frequence":.95,"pluie_max":.6,"monde":7}]}

static func schema() -> Array:
	return [
		{"id":"actifs","titre":"Événements de quartier","type":"bool","aide":"Tous facultatifs, aucune mission n'en dépend"},
		{"id":"evenements","titre":"Quand et combien","type":"liste","nom":"nom","champs":[
			{"id":"nom","titre":"Nom affiché","type":"texte","max":40},
			{"id":"actif","titre":"Activer","type":"bool"},
			{"id":"jours","titre":"Jours possibles","type":"jours"},
			{"id":"debut","titre":"Début","type":"heure"},
			{"id":"duree","titre":"Durée (minutes du jeu)","type":"nombre","min":30,"max":600,"pas":5},
			{"id":"frequence","titre":"Fréquence, un jour possible","type":"pourcent"},
			{"id":"pluie_max","titre":"Pluie supportée","type":"pourcent","aide":"Au-delà : annulé, ou interrompu s'il a commencé"},
			{"id":"monde","titre":"Personnes par lieu","type":"nombre","min":3,"max":12,"pas":1}]},
		{"id":"personnes_max","titre":"Personnes affichées en tout","type":"nombre","min":3,"max":24,"pas":1,"aide":"Baisser si l'image ralentit"},
		{"id":"distance","titre":"Lieux animés à moins de (m)","type":"nombre","min":30,"max":120,"pas":5},
		{"id":"volume","titre":"Volume des événements","type":"pourcent"},
		{"id":"equipe","titre":"Équipe soutenue","type":"texte","max":24},
		{"id":"visiteurs","titre":"Équipe adverse","type":"texte","max":24},
		{"id":"buts_max","titre":"Buts au plus dans un match","type":"nombre","min":0,"max":9,"pas":1},
		{"id":"avantage","titre":"Part des buts pour l'équipe soutenue","type":"pourcent"},
		{"id":"klaxons","titre":"Voitures qui klaxonnent après un but","type":"pourcent"},
		{"id":"vuvuzelas","titre":"Vuvuzelas","type":"bool"},
		{"id":"coupure","titre":"Snack pendant une coupure de courant","type":"choix","choix":COUPURES},
		{"id":"groupe_delai","titre":"Démarrage du groupe (minutes du jeu)","type":"nombre","min":1,"max":60,"pas":1},
		{"id":"graine","titre":"Graine des tirages","type":"nombre","min":0,"max":1000000,"pas":1,"aide":"Même graine : mêmes jours et mêmes buts"}
	]

static func coherence(v: Dictionary) -> String:
	for e: Dictionary in v.get("evenements",[]):
		if int(e.get("debut",0))+int(e.get("duree",0))>1440:
			return "%s : la fin doit rester avant minuit." % str(e.get("nom",e.id))
	return ""
