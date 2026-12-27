extends RefCounted
## Page F2 du mode photo. Même contrat que les modules de reglages/.
const CLE := "mode_photo"
const TITRE := "Mode photo"
const FORMATS := {"png":"PNG, sans perte","jpg":"JPEG, plus léger"}
const DOSSIERS := {"jeu":"Dossier du jeu","images":"Mes images, dossier Ville Vivante"}

static func defaults() -> Dictionary:
	return {"actif":true,"figer":true,"personnage":true,"distance":12,"hauteur":6,
		"vitesse":3.0,"regard":100,"format":"png","qualite":90,"dossier":"jeu"}

static func schema() -> Array:
	return [
		{"id":"actif","titre":"Mode photo","type":"bool","aide":"P au clavier, les deux sticks enfoncés à la manette"},
		{"id":"figer","titre":"Figer la ville pendant la photo","type":"bool","aide":"Non : la ville continue, le personnage attend"},
		{"id":"personnage","titre":"Montrer mon personnage","type":"bool"},
		{"id":"distance","titre":"Éloignement maximal (m)","type":"nombre","min":3,"max":30,"pas":1},
		{"id":"hauteur","titre":"Hauteur maximale (m)","type":"nombre","min":2,"max":15,"pas":1},
		{"id":"vitesse","titre":"Vitesse de la caméra (m/s)","type":"nombre","min":0.5,"max":10,"pas":0.5,"entier":false},
		{"id":"regard","titre":"Sensibilité du regard (%)","type":"nombre","min":20,"max":300,"pas":5},
		{"id":"format","titre":"Format de l'image","type":"choix","choix":FORMATS},
		{"id":"qualite","titre":"Qualité JPEG (%)","type":"nombre","min":50,"max":100,"pas":1},
		{"id":"dossier","titre":"Enregistrer dans","type":"choix","choix":DOSSIERS,"aide":"Aucune image n'est envoyée en ligne"}
	]
