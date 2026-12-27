extends RefCounted
## Les gens que chaque protagoniste connaît, et ce qu'ils ont vécu ensemble.
## Clé d'une personne : "p:<id de passant>" ou "h:<numéro d'habitant>".
## L'avis d'un habitant sur un incident reste dans residents/resident_sim.gd.
const Reglages = preload("res://reglages/relations.gd")
const FAITS := {"salut":"Vous vous êtes salués","discussion":"Vous avez parlé","cadeau":"Tu lui as offert","service":"Tu lui as rendu service"}
const FAITS_MAX := 6
const CONNUS_MAX := 200
var regles: Dictionary = Reglages.defaults()
var existe := Callable()     ## (clé) -> bool ; relié par le monde, sinon toute clé bien formée est admise
var connus := [{},{},{}]     ## clé -> {points, jour, faits:[{type, jour, detail}]}

func regler(d: Dictionary) -> void:
    regles = d.duplicate(true)

## Un salut ou une discussion ne compte qu'une fois par jour et par personne.
func noter(qui: int, cle: String, type: String, jour: int, detail: String = "") -> void:
    var c: Dictionary = connus[qui].get_or_add(cle,{"points":0.0,"jour":jour,"faits":[]})
    if type in ["salut","discussion"] and c.faits.any(func(f): return f.type==type and f.jour==jour):
        return
    c.points = points(qui,cle,jour)+float(regles[type])
    c.jour = jour
    c.faits.push_front({"type":type,"jour":jour,"detail":detail})
    if c.faits.size()>FAITS_MAX:
        c.faits.resize(FAITS_MAX)
    if connus[qui].size()>CONNUS_MAX:
        var faible: String = connus[qui].keys().filter(func(k): return k!=cle).reduce(func(a,b): return a if points(qui,a,jour)<=points(qui,b,jour) else b)
        connus[qui].erase(faible)

func points(qui: int, cle: String, jour: int) -> float:
    var c: Dictionary = connus[qui].get(cle,{})
    return 0.0 if c.is_empty() else float(c.points)*pow(.5,maxf(0.0,jour-int(c.jour))/float(regles.oubli_jours))

## 0 de vue, 1 on se salue, 2 on se parle, 3 on se confie.
func lien(qui: int, cle: String, jour: int) -> int:
    var p := points(qui,cle,jour)
    return 3 if p>=regles.seuil_confie else 2 if p>=regles.seuil_parle else 1 if p>=regles.seuil_salue else 0

func proches(qui: int, jour: int) -> Array:
    var cles: Array = connus[qui].keys()
    cles.sort_custom(func(a,b): return points(qui,a,jour)>points(qui,b,jour))
    return cles

static func quand(jour: int, aujourdhui: int) -> String:
    match aujourdhui-jour:
        0: return "aujourd'hui"
        1: return "hier"
        var n: return "il y a %d jours" % n

func souvenirs(qui: int, cle: String, jour: int) -> Array:
    return connus[qui].get(cle,{"faits":[]}).faits.slice(0,3).map(func(f):
        return FAITS[f.type]+(" : "+f.detail if not f.detail.is_empty() else "")+", "+quand(f.jour,jour)+".")

func oublier(cle: String) -> void:
    for c in connus:
        c.erase(cle)

## Point de branchement pour la sauvegarde.
func snapshot() -> Dictionary:
    return {"connus":connus.duplicate(true)}

## Un état illisible est refusé ; une personne qui n'existe plus est ignorée.
func restore(d: Dictionary) -> bool:
    if not d.get("connus") is Array or d.connus.size()!=3:
        return false
    var nombre := func(v): return (v is int or v is float) and is_finite(float(v))
    var neuf := [{},{},{}]
    for i in 3:
        if not d.connus[i] is Dictionary:
            return false
        for cle in d.connus[i]:
            var c: Variant = d.connus[i][cle]
            if not cle is String or not c is Dictionary or not nombre.call(c.get("points")) or not nombre.call(c.get("jour")) or not c.get("faits") is Array:
                return false
            var faits := []
            for f in c.faits:
                if not f is Dictionary or not FAITS.has(f.get("type")) or not nombre.call(f.get("jour")) or not f.get("detail") is String:
                    return false
                faits.append({"type":f.type,"jour":int(f.jour),"detail":f.detail})
            if not (cle.begins_with("p:") or cle.begins_with("h:")) or (existe.is_valid() and not existe.call(cle)):
                continue
            neuf[i][cle] = {"points":float(c.points),"jour":int(c.jour),"faits":faits}
    connus = neuf
    return true
