extends RefCounted
## Avancement du tutoriel, sans affichage ni touches. On lui dit ce que le
## joueur vient de faire ; un geste fait en avance compte aussi.
const ETAPES := ["marche","telephone","carte","rencontre"]
const REPONDU := ["accepted","joined","declined"]   ## la personne a parlé, même pour dire non
const OCCUPE := ["ignored","cooldown"]

var actives: Array = ETAPES.duplicate()
var metres := 6.0
var en_cours := false
var faites: Dictionary = {}            ## étape -> vrai si apprise, faux si passée
var parcouru := 0.0
var sorti := false                     ## téléphone sorti, pas encore rangé
var refus := false                     ## la dernière personne saluée était occupée

func commencer() -> void:
	faites.clear()
	parcouru = 0.0
	sorti = false
	refus = false
	en_cours = true

func arreter() -> void:
	en_cours = false

## Première étape qui reste à faire, ou "" quand tout est vu.
func courante() -> String:
	for id: String in ETAPES:
		if id in actives and not faites.has(id):
			return id
	return ""

## Numéro de l'étape affichée, à partir de 1.
func rang() -> int:
	return actives.filter(func(id): return faites.has(id)).size()+1

## Vrai quand le conseil doit passer à sa deuxième phrase.
func suite() -> bool:
	match courante():
		"telephone": return sorti
		"rencontre": return refus
	return false

## o : {"pas": mètres, "telephone": bool, "carte": bool, "rencontre": issue du salut}
## Retourne les étapes apprises à cet instant.
func observer(o: Dictionary) -> Array:
	var apprises := []
	if not en_cours:
		return apprises
	parcouru += float(o.pas)
	if parcouru>=metres:
		_apprendre("marche",apprises)
	if o.telephone:
		sorti = true
	elif sorti:
		sorti = false
		_apprendre("telephone",apprises)
	if o.carte:
		_apprendre("carte",apprises)
	if o.rencontre in REPONDU:
		_apprendre("rencontre",apprises)
	elif o.rencontre in OCCUPE:
		refus = true
	return apprises

func passer() -> void:
	var id := courante()
	if en_cours and not id.is_empty():
		faites[id] = false

func _apprendre(id: String, apprises: Array) -> void:
	if id in actives and not faites.has(id):
		faites[id] = true
		apprises.append(id)
