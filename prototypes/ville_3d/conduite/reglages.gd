extends RefCounted
## Page F2 de la conduite. Même contrat que les modules de reglages/.
const Visuels = preload("res://reglages_visuels.gd")
const CLE := "conduite"
const TITRE := "Conduire"
const BOUTONS := {"y":"Y","x":"X","b":"B"}

static func defaults() -> Dictionary:
	return {"actif":true,"vitesse":50,"reprise":3.0,"freinage":7.0,"marche_arriere":15,"maniabilite":100,
		"adherence_pluie":.7,"degats":true,"solidite":150,"camera_distance":6.5,"camera_hauteur":1.0,
		"aide":true,"bouton":"y","couleur":"#7a2f2a","plaque":"VV 0100"}

static func schema() -> Array:
	return [
		{"id":"actif","titre":"Voiture à conduire dans la rue","type":"bool","aide":"F au clavier pour monter et descendre"},
		{"id":"vitesse","titre":"Vitesse maximale (km/h)","type":"nombre","min":10,"max":90,"pas":5},
		{"id":"reprise","titre":"Accélération (m/s²)","type":"nombre","min":1.0,"max":8.0,"pas":.1,"entier":false},
		{"id":"freinage","titre":"Freinage (m/s²)","type":"nombre","min":3.0,"max":12.0,"pas":.1,"entier":false},
		{"id":"marche_arriere","titre":"Marche arrière (km/h)","type":"nombre","min":5,"max":30,"pas":1},
		{"id":"maniabilite","titre":"Rapidité du volant (%)","type":"nombre","min":50,"max":200,"pas":5},
		{"id":"adherence_pluie","titre":"Adhérence restante sous la pluie","type":"pourcent","aide":"Jamais moins de 30 %"},
		{"id":"degats","titre":"La voiture s'abîme","type":"bool"},
		{"id":"solidite","titre":"Solidité de la carrosserie (%)","type":"nombre","min":25,"max":400,"pas":5,"aide":"200 % : deux fois moins de dégâts"},
		{"id":"camera_distance","titre":"Recul de la caméra (m)","type":"nombre","min":4.0,"max":10.0,"pas":.5,"entier":false},
		{"id":"camera_hauteur","titre":"Hauteur de la caméra (m)","type":"nombre","min":.5,"max":3.0,"pas":.1,"entier":false},
		{"id":"aide","titre":"Afficher les commandes en montant","type":"bool"},
		{"id":"bouton","titre":"Bouton pour monter et descendre","type":"choix","choix":BOUTONS,"aide":"Manette"},
		{"id":"couleur","titre":"Peinture","type":"couleur"},
		{"id":"plaque","titre":"Plaque fictive","type":"texte","max":10,"majuscules":true,"aide":"Lettres sans accent, chiffres et espaces"}
	]

static func coherence(v: Dictionary) -> String:
	return "" if Visuels.plaque_valide(v.get("plaque")) else "Plaque %s : lettres sans accent, chiffres ou espaces." % v.get("plaque")
