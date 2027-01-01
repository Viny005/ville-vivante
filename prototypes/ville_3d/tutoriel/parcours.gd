extends RefCounted
## Machine d'états pure du tutoriel de départ sans menu bloquant (T-133).
## Aucune dépendance à la scène ni au rendu : entièrement déterministe et testable.

signal etape_terminee(id_etape: String)
signal tutoriel_termine()
signal tutoriel_passe()
signal tutoriel_rejoue()
signal etat_change(nouvel_etat: String)

const Schema = preload("res://reglages/schema.gd")
const Reglages = preload("res://tutoriel/reglages.gd")

const ETAT_INACTIF := "inactif"
const ETAT_ACTIF := "actif"
const ETAT_TRANSITION := "transition"
const ETAT_TERMINE := "termine"
const ETAT_PASSE := "passe"
const ORDRE := ["marche", "telephone", "carte", "rencontre"]
const SAUT_MAX_TRAME := 5.0   ## au-delà (changement de personnage ou téléportation), on ne compte pas comme de la marche

var config: Dictionary = {}
var etat: String = ETAT_ACTIF
var index: int = 0
var acquis: Dictionary = {}
var distance_parcourue: float = 0.0
var chrono_message: float = 0.0
var etape_confirmee: String = ""
var _position_precedente: Vector3 = Vector3.ZERO
var _position_initialisee: bool = false
var _dernier_protagoniste: int = -1

func _init(reglages_initiaux: Dictionary = {}) -> void:
	_reinitialiser_acquis()
	config = _normaliser(reglages_initiaux)
	etat = ETAT_ACTIF if bool(config.actif) else ETAT_INACTIF

static func _normaliser(brut: Dictionary) -> Dictionary:
	var defauts: Dictionary = Reglages.defaults()
	var champs: Array = Reglages.schema()
	var valide: Dictionary = brut if Schema.valider(champs, brut).is_empty() else defauts
	var norm: Dictionary = Schema.normaliser(champs, defauts, valide)
	if not Reglages.coherence(norm).is_empty():
		return Schema.normaliser(champs, defauts, defauts)
	return norm

func _reinitialiser_acquis() -> void:
	acquis = {}
	for id in ORDRE:
		acquis[id] = false

## Applique les réglages F2 à chaud sans perdre l'avancement courant.
func regler(nouveaux_reglages: Dictionary) -> void:
	config = _normaliser(nouveaux_reglages)
	if not bool(config.actif):
		if etat in [ETAT_ACTIF, ETAT_TRANSITION]:
			_changer_etat(ETAT_INACTIF)
			chrono_message = 0.0
			etape_confirmee = ""
	elif etat == ETAT_INACTIF:
		var suivant := _prochaine_etape_non_acquise(0)
		if suivant < 0:
			_changer_etat(ETAT_TERMINE)
		else:
			index = suivant
			_changer_etat(ETAT_ACTIF)
	# Si le seuil de marche a été abaissé sous la distance déjà parcourue, valider aussitôt.
	if etat in [ETAT_ACTIF, ETAT_TRANSITION] and not acquis.marche and distance_parcourue >= float(config.distance_marche):
		_valider("marche")

func est_en_cours() -> bool:
	return etat in [ETAT_ACTIF, ETAT_TRANSITION]

func doit_afficher_bandeau() -> bool:
	if etat in [ETAT_ACTIF, ETAT_TRANSITION]:
		return true
	if etat in [ETAT_TERMINE, ETAT_PASSE] and chrono_message > 0.0:
		return true
	return false

func id_etape_courante() -> String:
	if etat == ETAT_TRANSITION and not etape_confirmee.is_empty():
		return etape_confirmee
	if etat == ETAT_ACTIF and index >= 0 and index < ORDRE.size():
		return ORDRE[index]
	return ""

func fiche_etape(id_etape: String) -> Dictionary:
	for e in config.etapes:
		if str(e.id) == id_etape:
			return e
	return {}

func etape_courante() -> Dictionary:
	var id := id_etape_courante()
	return fiche_etape(id) if not id.is_empty() else {}

func nombre_acquis() -> int:
	var n := 0
	for id in ORDRE:
		if bool(acquis.get(id, false)):
			n += 1
	return n

func progression_marche() -> float:
	var cible := maxf(0.1, float(config.distance_marche))
	return clampf(distance_parcourue / cible, 0.0, 1.0)

## Observe la position 3D du personnage actif ; ignore les sauts de changement de personnage.
func observer_position(pos: Vector3, protagoniste: int = 0) -> void:
	if not est_en_cours() or bool(acquis.get("marche", false)):
		_position_precedente = pos
		_position_initialisee = true
		_dernier_protagoniste = protagoniste
		return
	if not _position_initialisee or protagoniste != _dernier_protagoniste:
		_position_precedente = pos
		_position_initialisee = true
		_dernier_protagoniste = protagoniste
		return
	var d := Vector2(pos.x - _position_precedente.x, pos.z - _position_precedente.z).length()
	_position_precedente = pos
	if d > 0.001 and d <= SAUT_MAX_TRAME:
		signaler_marche(d)

func signaler_marche(metres: float) -> void:
	if not est_en_cours() or bool(acquis.get("marche", false)):
		return
	if metres <= 0.0 or not is_finite(metres):
		return
	distance_parcourue += metres
	if distance_parcourue >= float(config.distance_marche):
		_valider("marche")

func signaler_telephone() -> void:
	if est_en_cours():
		_valider("telephone")

func signaler_carte() -> void:
	if est_en_cours():
		_valider("carte")

func signaler_rencontre() -> void:
	if est_en_cours():
		_valider("rencontre")

func _valider(id_etape: String) -> void:
	if not id_etape in ORDRE or bool(acquis.get(id_etape, false)):
		return
	acquis[id_etape] = true
	etape_terminee.emit(id_etape)
	# Si l'étape validée est celle affichée actuellement, montrer sa confirmation brièvement.
	if etat == ETAT_ACTIF and index < ORDRE.size() and ORDRE[index] == id_etape:
		etape_confirmee = id_etape
		chrono_message = float(config.delai_validation)
		_changer_etat(ETAT_TRANSITION)
	elif etat == ETAT_ACTIF and _prochaine_etape_non_acquise(0) < 0:
		_terminer()

func tick(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if etat == ETAT_TRANSITION:
		chrono_message = maxf(0.0, chrono_message - delta)
		if chrono_message <= 0.0:
			etape_confirmee = ""
			var suivant := _prochaine_etape_non_acquise(index + 1)
			if suivant < 0:
				suivant = _prochaine_etape_non_acquise(0)
			if suivant < 0:
				_terminer()
			else:
				index = suivant
				_changer_etat(ETAT_ACTIF)
	elif etat in [ETAT_TERMINE, ETAT_PASSE] and chrono_message > 0.0:
		chrono_message = maxf(0.0, chrono_message - delta)

func _prochaine_etape_non_acquise(depart: int) -> int:
	for i in range(maxi(0, depart), ORDRE.size()):
		if not bool(acquis.get(ORDRE[i], false)):
			return i
	return -1

func _terminer() -> void:
	etape_confirmee = ""
	chrono_message = float(config.delai_fin)
	_changer_etat(ETAT_TERMINE)
	tutoriel_termine.emit()

## Passer le tutoriel sans jamais bloquer la partie.
func passer() -> bool:
	if not est_en_cours():
		return false
	etape_confirmee = ""
	chrono_message = float(config.delai_fin)
	_changer_etat(ETAT_PASSE)
	tutoriel_passe.emit()
	return true

## Relancer les quatre étapes depuis le début (même après l'avoir passé, terminé ou désactivé).
func rejouer() -> void:
	_reinitialiser_acquis()
	distance_parcourue = 0.0
	index = 0
	chrono_message = 0.0
	etape_confirmee = ""
	_position_initialisee = false
	_dernier_protagoniste = -1
	_changer_etat(ETAT_ACTIF)
	tutoriel_rejoue.emit()

func _changer_etat(nouvel_etat: String) -> void:
	if etat == nouvel_etat:
		return
	etat = nouvel_etat
	etat_change.emit(etat)

## Donnée prête pour l'affichage HUD, sans aucune logique d'interface ici.
func donnees_affichage(mode_manette: bool = false, clavier_qwerty: bool = false) -> Dictionary:
	if not doit_afficher_bandeau():
		return {}
	var res := {
		"etat": etat,
		"etapes": ORDRE.duplicate(),
		"acquis": acquis.duplicate(),
		"acquis_total": nombre_acquis(),
		"total": ORDRE.size(),
		"libelle_passer": str(config.libelle_passer),
		"libelle_rejouer": str(config.libelle_rejouer),
		"mode_manette": mode_manette,
	}
	if etat == ETAT_ACTIF:
		var fiche := etape_courante()
		var touche_str: String = str(fiche.aide_manette) if mode_manette else _adapter_clavier(str(fiche.aide_clavier), clavier_qwerty)
		res["id"] = str(fiche.id)
		res["numero"] = index + 1
		res["titre"] = str(fiche.titre)
		res["texte"] = str(fiche.consigne)
		res["touche"] = touche_str
		res["progression"] = progression_marche() if str(fiche.id) == "marche" else -1.0
	elif etat == ETAT_TRANSITION:
		var fiche := fiche_etape(etape_confirmee)
		res["id"] = etape_confirmee
		res["numero"] = ORDRE.find(etape_confirmee) + 1
		res["titre"] = str(fiche.get("titre", ""))
		res["texte"] = str(fiche.get("confirmation", ""))
		res["touche"] = ""
		res["progression"] = 1.0
	elif etat == ETAT_TERMINE:
		res["id"] = "termine"
		res["numero"] = ORDRE.size()
		res["titre"] = Reglages.TITRE
		res["texte"] = str(config.message_termine)
		res["touche"] = ""
		res["progression"] = 1.0
	elif etat == ETAT_PASSE:
		res["id"] = "passe"
		res["numero"] = nombre_acquis()
		res["titre"] = Reglages.TITRE
		res["texte"] = str(config.message_passe)
		res["touche"] = ""
		res["progression"] = -1.0
	return res

static func _adapter_clavier(libelle: String, qwerty: bool) -> String:
	if qwerty and libelle == "ZQSD / WASD":
		return "WASD / ZQSD"
	return libelle

## Sérialisation JSON-compatible pour la sauvegarde de partie.
func instantane() -> Dictionary:
	return {
		"version": 1,
		"etat": etat,
		"index": index,
		"acquis": acquis.duplicate(),
		"distance_parcourue": snappedf(distance_parcourue, 0.01),
	}

func restaurer(donnees: Variant) -> bool:
	if not donnees is Dictionary:
		return false
	var e: String = str(donnees.get("etat", ""))
	if not e in [ETAT_INACTIF, ETAT_ACTIF, ETAT_TRANSITION, ETAT_TERMINE, ETAT_PASSE]:
		return false
	_reinitialiser_acquis()
	var a: Variant = donnees.get("acquis", {})
	if a is Dictionary:
		for id in ORDRE:
			acquis[id] = bool(a.get(id, false))
	var d: Variant = donnees.get("distance_parcourue", 0.0)
	distance_parcourue = maxf(0.0, float(d)) if (d is int or d is float) and is_finite(float(d)) else 0.0
	chrono_message = 0.0
	etape_confirmee = ""
	_position_initialisee = false
	_dernier_protagoniste = -1
	if e == ETAT_TRANSITION:
		e = ETAT_ACTIF
	if e == ETAT_ACTIF:
		var idx: int = clampi(int(donnees.get("index", 0)), 0, ORDRE.size() - 1)
		if bool(acquis.get(ORDRE[idx], false)):
			var suivant := _prochaine_etape_non_acquise(0)
			if suivant < 0:
				e = ETAT_TERMINE
			else:
				index = suivant
		else:
			index = idx
		if not bool(config.actif) and e == ETAT_ACTIF:
			e = ETAT_INACTIF
	else:
		index = clampi(int(donnees.get("index", 0)), 0, ORDRE.size() - 1)
	_changer_etat(e)
	return true
