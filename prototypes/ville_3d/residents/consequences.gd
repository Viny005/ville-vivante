extends RefCounted
## Attention publique portée au joueur, de 0 à 5. Règles fictives de jeu.
## Rien ne monte sans témoin : un incident devient une alerte en attente, que
## le joueur peut encore désamorcer avant qu'elle ne soit transmise.
const LEVELS := [
    {"nom":"Normal", "rue":"Les gens vaquent à leurs occupations.", "patrouilles":0, "controles":false, "taxis":true, "commerces":true},
    {"nom":"Remarqué", "rue":"On te regarde, on commente à voix basse.", "patrouilles":0, "controles":false, "taxis":true, "commerces":true},
    {"nom":"Signalé", "rue":"Un agent vient poser des questions.", "patrouilles":1, "controles":false, "taxis":true, "commerces":true},
    {"nom":"Recherché dans le quartier", "rue":"Des commerçants baissent le rideau à ton passage.", "patrouilles":2, "controles":false, "taxis":true, "commerces":false},
    {"nom":"Recherché en ville", "rue":"Contrôles aux carrefours, les taxis refusent la course.", "patrouilles":3, "controles":true, "taxis":false, "commerces":false},
    {"nom":"Recherche générale", "rue":"Ta photo circule, les proches t'appellent, inquiets.", "patrouilles":5, "controles":true, "taxis":false, "commerces":false}
]
## Minutes de jeu sans nouvel incident avant de redescendre d'un niveau.
## Les niveaux 4 et 5 ne s'effacent pas seuls : il faut une démarche.
const CALM := {1:45, 2:180, 3:1440}
const COMPENSATION := {1:2000, 2:10000}
const SURRENDER := {
    2:{"cout":5000, "duree":120, "reste":0}, 3:{"cout":25000, "duree":360, "reste":0},
    4:{"cout":75000, "duree":1440, "reste":1}, 5:{"cout":150000, "duree":4320, "reste":2}
}
const MEDIATION_REPUTATION := 10.0

var level := 0
var last_change := 0
var pending: Array[Dictionary] = []

func info() -> Dictionary:
    return LEVELS[level]

## Un témoin appelle : l'alerte part après un délai en minutes de jeu.
func report(kind: String, gravity: int, witness: int, minute: int, delay: int = 8) -> bool:
    if gravity < 1 or gravity > 4 or minute < 0 or delay < 0:
        return false
    pending.append({"type":kind, "gravite":gravity, "temoin":witness, "echeance":minute+delay})
    return true

## Les faits légers plafonnent bas : bousculer dix personnes ne mène jamais à 5.
func escalate(gravity: int, minute: int) -> void:
    var cap := mini(5, gravity+1)
    if level < cap:
        level = mini(cap, maxi(gravity, level+1))
    last_change = minute

func tick(minute: int) -> void:
    pending.sort_custom(func(a, b): return a.echeance < b.echeance)
    while not pending.is_empty() and int(pending[0].echeance) <= minute:
        var alert: Dictionary = pending.pop_front()
        escalate(int(alert.gravite), int(alert.echeance))
    while CALM.has(level) and minute-last_change >= int(CALM[level]):
        last_change += int(CALM[level])
        level -= 1

## Ce qu'une démarche coûterait, sans rien appliquer. L'interface l'affiche
## avant tout choix. Méthodes : excuses, dedommagement, mediation, se_presenter.
func quote(method: String, wallet: int = 0, reputation: float = 0.0) -> Dictionary:
    var offer := {"possible":false, "raison":"", "cout_fcfa":0, "duree_min":0, "niveau_final":level}
    match method:
        "excuses":
            offer.possible = level == 1 or (level == 0 and _light_pending())
            offer.raison = "" if offer.possible else "Des excuses ne suffisent plus." if level > 1 else "Rien à régler."
            offer.niveau_final = 0
            offer.duree_min = 2
        "dedommagement":
            # Avant l'alerte, on dédommage selon le fait le plus grave en attente.
            var weight := maxi(level, _worst_pending())
            offer.cout_fcfa = int(COMPENSATION.get(weight, 0))
            offer.possible = COMPENSATION.has(weight) and wallet >= int(offer.cout_fcfa)
            offer.raison = "" if offer.possible else "Argent insuffisant." if COMPENSATION.has(weight) else "Pas de dédommagement possible à ce niveau."
            offer.niveau_final = 0
            offer.duree_min = 10
        "mediation":
            offer.possible = level in [2, 3] and reputation >= MEDIATION_REPUTATION
            offer.raison = "" if offer.possible else "Personne dans le quartier ne se porte garant de toi." if level in [2, 3] else "La médiation ne s'applique pas."
            offer.niveau_final = level-2
            offer.duree_min = 240
        "se_presenter":
            offer.possible = SURRENDER.has(level)
            if offer.possible:
                var terms: Dictionary = SURRENDER[level]
                # Sans argent, la démarche reste ouverte : elle prend plus de temps.
                var can_pay: bool = wallet >= int(terms.cout)
                offer.cout_fcfa = int(terms.cout) if can_pay else 0
                offer.duree_min = int(terms.duree)*(1 if can_pay else 2)
                offer.niveau_final = int(terms.reste)
            else:
                offer.raison = "Personne ne te cherche."
        _:
            offer.raison = "Démarche inconnue."
    return offer

## Applique la démarche. L'appelant débite cout_fcfa et avance l'horloge.
func resolve(method: String, minute: int, wallet: int = 0, reputation: float = 0.0) -> Dictionary:
    var offer := quote(method, wallet, reputation)
    if not offer.possible:
        return offer
    if method == "excuses":
        pending = pending.filter(func(a): return int(a.gravite) > 1)
    else:
        pending.clear()
    level = int(offer.niveau_final)
    last_change = minute+int(offer.duree_min)
    return offer

func _light_pending() -> bool:
    return pending.any(func(a): return int(a.gravite) == 1)

func _worst_pending() -> int:
    var worst := 0
    for alert in pending:
        worst = maxi(worst, int(alert.gravite))
    return worst

func snapshot() -> Dictionary:
    return {"niveau":level, "depuis":last_change, "alertes":pending.duplicate(true)}

func restore(data: Dictionary) -> bool:
    if not _number(data.get("niveau")) or not _number(data.get("depuis")) or not data.get("alertes") is Array:
        return false
    if int(data.niveau) < 0 or int(data.niveau) > 5 or int(data.depuis) < 0 or data.alertes.size() > 200:
        return false
    var alerts: Array[Dictionary] = []
    for item in data.alertes:
        if not item is Dictionary or not item.get("type") is String or not _number(item.get("gravite")) or not _number(item.get("temoin")) or not _number(item.get("echeance")):
            return false
        if int(item.gravite) < 1 or int(item.gravite) > 4:
            return false
        alerts.append({"type":item.type, "gravite":int(item.gravite), "temoin":int(item.temoin), "echeance":int(item.echeance)})
    level = int(data.niveau)
    last_change = int(data.depuis)
    pending = alerts
    return true

static func _number(value) -> bool:
    return (value is int or value is float) and is_finite(value)
