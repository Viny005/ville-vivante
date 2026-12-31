extends RefCounted
## Situation d'un protagoniste : trois systèmes distincts, reliés ici.
##   réputation : ce que des habitants précis se rappellent (lente, resident_sim.gd)
##   population : ce que la rue ressent maintenant (rapide, par quartier)
##   police     : ce qui a été signalé (0 à 5, toute la ville)
const Police = preload("res://residents/consequences.gd")
const Mood = preload("res://residents/street_mood.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const DAY := 1440
const METHODS := ["excuses", "dedommagement", "mediation", "se_presenter"]

var sim: Simulation
var who := 0
var settings: Dictionary
var police := Police.new()
var population := Mood.new()
var _last_minute := -1

func setup(simulation: Simulation, index: int, values: Dictionary = {}) -> void:
    sim = simulation
    who = index
    configure(values if not values.is_empty() else Police.Settings.defaults())

func configure(values: Dictionary) -> void:
    settings = values
    police.settings = values
    population.settings = values

func reputation(district: String, minute: int) -> float:
    return sim.reputation(district, floori(float(minute)/DAY), who)

func _liked(district: String, minute: int) -> bool:
    return reputation(district, minute) >= float(settings.mediation_reputation)

func _ease(district: String, minute: int) -> float:
    return float(settings.calme_bonne_reputation) if _liked(district, minute) else 1.0

# --- Ce qui fait monter --------------------------------------------------

## calls : [{"temoin", "delai"}], témoins qui appellent (délai en minutes).
## Un quartier qui t'apprécie laisse un sursis avant d'appeler.
func incident(kind: String, district: String, minute: int, calls: Array) -> void:
    var info := _incident(kind)
    if info.is_empty():
        return
    if float(info.memoire) > 0.0:
        population.soothe(district, 1, minute)
        return
    population.stir(district, int(info.agitation), kind, minute)
    var gravity := int(info.gravite)
    if gravity < 1:
        return
    var grace := int(settings.alerte_sursis) if _liked(district, minute) else 0
    for call in calls:
        police.report(kind, gravity, int(call.temoin), minute, int(call.delai)+int(settings.alerte_delai)+grace)
    # Une rue très agitée finit par appeler, même sans témoin décidé.
    if calls.is_empty() and population.level(district) >= int(settings.foule_seuil):
        police.report(kind, mini(gravity, 2), -1, minute, int(settings.foule_delai)+grace)

func _incident(kind: String) -> Dictionary:
    for item in settings.incidents:
        if item.id == kind:
            return item
    return {}

# --- Ce qui fait redescendre ---------------------------------------------

func tick(minute: int, district: String) -> void:
    if minute == _last_minute:
        return
    _last_minute = minute
    police.tick(minute, _ease(district, minute))
    # Être recherché rend toute la ville prudente ; être détesté, le quartier.
    var floors := {}
    var eases := {}
    for name in population.districts.keys()+[district]:
        var opinion := reputation(name, minute)
        floors[name] = maxi(maxi(0, police.level-2), 1 if opinion <= -40.0 else 0)
        eases[name] = _ease(name, minute)
    population.tick(minute, eases, floors, "recherche" if police.level >= 3 else "reputation")

## Ce qu'une démarche coûterait, sans rien appliquer.
func quote(method: String, wallet: int, district: String, minute: int) -> Dictionary:
    var offer := {"methode":method, "possible":false, "raison":"", "cout_fcfa":0, "duree_min":0, "niveau_final":police.level}
    if method not in METHODS:
        offer.raison = "Démarche inconnue."
        return offer
    var at_level := maxi(police.level, police.worst_pending())
    if method in ["excuses", "dedommagement"] and at_level == 0:
        at_level = 1 if population.level(district) > 0 else 0
    if at_level == 0:
        offer.raison = "Rien à régler."
        return offer
    var terms := police.step(method, at_level)
    if terms.is_empty():
        offer.raison = "Cette démarche ne suffit plus." if method in ["excuses", "dedommagement"] else "Cette démarche ne s'applique pas ici."
        return offer
    offer.cout_fcfa = int(terms.cout_fcfa)
    offer.duree_min = int(terms.duree_min)
    offer.niveau_final = mini(police.level, int(terms.reste))
    if method == "mediation" and not _liked(district, minute):
        offer.raison = "Personne dans le quartier ne se porte garant de toi."
        return offer
    if wallet < offer.cout_fcfa:
        if method != "se_presenter":
            offer.raison = "Argent insuffisant."
            return offer
        # Sans argent, la démarche reste ouverte : elle prend plus de temps.
        offer.cout_fcfa = 0
        offer.duree_min *= 2
    offer.possible = true
    return offer

## Applique la démarche. L'appelant débite cout_fcfa et avance l'horloge.
func resolve(method: String, wallet: int, district: String, minute: int) -> Dictionary:
    var offer := quote(method, wallet, district, minute)
    if not offer.possible:
        return offer
    var done: int = minute+int(offer.duree_min)
    police.settle(int(offer.niveau_final), done, 1 if method == "excuses" else 4)
    population.soothe(district, 1 if method == "se_presenter" else 2, done)
    # Réparer se sait aussi : ceux qui t'en voulaient en tiennent compte.
    sim.make_amends(who, district, float(settings.reparation_souvenir), floori(float(minute)/DAY))
    return offer

# --- Lecture par l'interface et les autres systèmes ----------------------

func effects(district: String) -> Dictionary:
    var mood := population.info(district)
    var search := police.info()
    return {"commerces":bool(mood.commerces), "hausse_prix":float(mood.hausse_prix), "taxis":bool(search.taxis),
        "patrouilles":int(search.patrouilles), "controles":bool(search.controles)}

static func reputation_label(value: float) -> String:
    if value >= 40.0:
        return "Respecté"
    if value >= 10.0:
        return "Apprécié"
    if value > -10.0:
        return "Peu connu"
    return "Mal vu" if value > -40.0 else "Rejeté"

func etat(district: String, minute: int) -> Dictionary:
    var opinion := reputation(district, minute)
    var strongest := sim.strongest_memory(district, floori(float(minute)/DAY), who)
    var mood := population.info(district)
    var mood_level := population.level(district)
    var search := police.info()
    var mood_left := -1
    var held: bool = mood_level <= maxi(maxi(0, police.level-2), 1 if opinion <= -40.0 else 0)
    if mood_level > 0 and not held:
        mood_left = maxi(0, int(population.districts[district].depuis)+population.calm_needed(district, _ease(district, minute))-minute)
    var alert := -1
    for item in police.pending:
        var left := maxi(0, int(item.echeance)-minute)
        alert = left if alert < 0 else mini(alert, left)
    return {
        "reputation":{"valeur":roundi(opinion), "libelle":reputation_label(opinion), "motif":_title(strongest),
            "retour":"Aider, rendre service, laisser passer les jours." if opinion < 0.0 else "", "reste_min":-1},
        "population":{"niveau":mood_level, "nom":mood.nom, "rue":mood.rue,
            "motif":_title(str(population.districts[district].motif)) if mood_level > 0 else "",
            "retour":"" if mood_level == 0 else "Régler d'abord les recherches ou ta réputation ici." if held else "T'excuser, aider quelqu'un, ou t'éloigner un moment.",
            "reste_min":mood_left},
        "police":{"niveau":police.level, "nom":search.nom, "rue":search.rue, "motif":_title(police.motive),
            "retour":_way_out(district, minute),
            "reste_min":-1 if police.level == 0 else maxi(0, police.last_change+police.calm_needed(_ease(district, minute))-minute),
            "alerte_dans_min":alert}
    }

func _title(kind: String) -> String:
    if kind == "recherche":
        return "Avis de recherche"
    if kind == "reputation":
        return "Mauvaise réputation"
    return str(_incident(kind).get("nom", ""))

func _way_out(district: String, minute: int) -> String:
    if police.level == 0 and police.pending.is_empty():
        return ""
    var names := {"excuses":"t'excuser", "dedommagement":"dédommager", "mediation":"demander une médiation", "se_presenter":"te présenter au poste"}
    var ways: Array[String] = []
    for method in METHODS:
        if quote(method, 100000000, district, minute).possible:
            ways.append(names[method])
    ways.append("éviter tout nouvel incident")
    return _sentence(" ou ".join(ways))

static func _sentence(text: String) -> String:
    return text.left(1).to_upper()+text.substr(1)+"."

func snapshot() -> Dictionary:
    return {"version":1, "police":police.snapshot(), "population":population.snapshot()}

func restore(data: Dictionary) -> bool:
    if int(data.get("version", 0)) != 1 or not data.get("police") is Dictionary or not Police.readable(data.police) or not Mood.readable(data.get("population")):
        return false
    _last_minute = -1
    return police.restore(data.police) and population.restore(data.population)
