extends RefCounted
## Objets qu'une étape de mission demande d'avoir sur soi (T-190, refus de Codex sur la PR 66).
## « donne » : objets remis, donc retirés du sac par la mission.
## « exige » : objets à montrer ou à utiliser, jamais retirés. Exemple : la rallonge chez Sylvie.
## Chaque champ accepte un identifiant seul ou une liste.
## Ces fonctions ne modifient ni l'étape ni le sac : les appeler avant tout effet de l'étape.
const TEXTE := "Il te manque : {objets}."

## Identifiants absents du sac. Vide : l'étape peut avancer. « sac » : identifiants portés.
static func manquants(etape: Dictionary, sac: Array) -> Array[String]:
	var reste := liste(sac)
	var absents: Array[String] = []
	for objet: String in requis(etape):
		if reste.has(objet):
			reste.erase(objet)
		else:
			absents.append(objet)
	return absents

## Un objet à la fois remis et exigé n'est demandé qu'une fois.
static func requis(etape: Dictionary) -> Array[String]:
	var objets := liste(etape.get("donne", ""))
	for objet: String in liste(etape.get("exige", "")):
		if not objets.has(objet):
			objets.append(objet)
	return objets

## Phrase pour le joueur. « noms » : identifiant vers nom affiché ; « modele » vient de F2.
static func message(absents: Array, noms: Dictionary = {}, modele: String = TEXTE) -> String:
	if absents.is_empty():
		return ""
	var mots := PackedStringArray()
	for objet: String in absents:
		mots.append(str(noms.get(objet, objet)))
	return modele.replace("{objets}", ", ".join(mots))

## Message pour F2, vide si chaque objet exigé peut être obtenu quelque part.
## Ne vérifie pas l'ordre des étapes ni les branches.
static func coherence(etapes: Array, obtenables: Array) -> String:
	var connus := liste(obtenables)
	for etape: Dictionary in etapes:
		for objet: String in liste(etape.get("exige", "")):
			if not connus.has(objet):
				return "Étape « %s » : l'objet exigé « %s » ne s'obtient nulle part." % [etape.get("id", "?"), objet]
	return ""

static func liste(valeur: Variant) -> Array[String]:
	var objets: Array[String] = []
	for objet: Variant in (valeur if valeur is Array else [valeur]):
		var id := str(objet)
		if objet != null and not id.is_empty():
			objets.append(id)
	return objets
