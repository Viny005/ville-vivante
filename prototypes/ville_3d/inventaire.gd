extends RefCounted
## Ce que chaque protagoniste porte et ce qui est posé dans la rue. Ne connaît ni
## l'argent ni les prix : un achat passera par recevoir() une fois payé.
const Passants = preload("res://reglages/passants.gd")
const Reglages = preload("res://reglages/objets.gd")
var catalogue := {}               ## id -> fiche F2
var sacs := [[],[],[]]            ## identifiants, dans l'ordre d'arrivée
var au_sol: Array[Dictionary] = []   ## [{id, x, z}]
var places := 11
var poids_course := 12.0
var poids_max := 25.0
var _distribues := {}             ## objets déjà mis en jeu : jamais redonnés

func _init() -> void:
    regler(Reglages.defaults())

## Modifier un objet ne le déplace pas. Un nouvel objet apparaît à son point de
## départ, un objet supprimé disparaît partout.
func regler(d: Dictionary) -> void:
    places = d.places
    poids_course = d.poids_course
    poids_max = d.poids_max
    catalogue.clear()
    for o in d.objets:
        catalogue[o.id] = o.duplicate(true)
    for i in 3:
        sacs[i] = sacs[i].filter(func(id): return catalogue.has(id))
    au_sol = au_sol.filter(func(p): return catalogue.has(p.id))
    for id in _distribues.keys():
        if not catalogue.has(id):
            _distribues.erase(id)
    for o in d.objets:
        if _distribues.has(o.id):
            continue
        _distribues[o.id] = true
        match o.depart:
            "nulle_part": pass
            "sol": au_sol.append({"id":o.id,"x":Passants.x_de(o.trottoir,o.cote),"z":o.z})
            _:
                for i in 3:
                    if o.depart in ["tous",str(i)]:
                        recevoir(i,o.id)

func nom(id: String) -> String:
    return catalogue[id].nom if catalogue.has(id) else "objet inconnu"

func possede(qui: int, id: String) -> bool:
    return id in sacs[qui]

func poids(qui: int) -> float:
    var total := 0.0
    for id in sacs[qui]:
        total += catalogue[id].poids
    return total

func peut_courir(qui: int) -> bool:
    return poids(qui)<=poids_course

func peut_prendre(qui: int, id: String) -> bool:
    return catalogue.has(id) and not possede(qui,id) and sacs[qui].size()<places and poids(qui)+float(catalogue[id].poids)<=poids_max+.0001

func recevoir(qui: int, id: String) -> bool:
    if not peut_prendre(qui,id):
        return false
    sacs[qui].append(id)
    return true

func retirer(qui: int, id: String) -> bool:
    if not possede(qui,id):
        return false
    sacs[qui].erase(id)
    return true

func poser(qui: int, id: String, ou: Vector3) -> bool:
    if not retirer(qui,id):
        return false
    au_sol.append({"id":id,"x":ou.x,"z":ou.z})
    return true

## Objet posé le plus proche, ou un dictionnaire vide.
func proche(ou: Vector3, distance: float = 1.6) -> Dictionary:
    var res := {}
    for p in au_sol:
        var d := Vector2(p.x-ou.x,p.z-ou.z).length()
        if d<=distance:
            distance = d
            res = p
    return res

func ramasser(qui: int, ou: Vector3) -> String:
    var p := proche(ou)
    if p.is_empty() or not recevoir(qui,p.id):
        return ""
    au_sol.erase(p)
    return p.id

## Point de branchement pour la sauvegarde.
func snapshot() -> Dictionary:
    return {"sacs":sacs.duplicate(true),"au_sol":au_sol.duplicate(true),"distribues":_distribues.keys()}

func restore(d: Dictionary) -> bool:
    if not d.get("sacs") is Array or d.sacs.size()!=3 or not d.sacs.all(func(s): return s is Array) or not d.get("au_sol") is Array or not d.get("distribues") is Array:
        return false
    var nombre := func(v): return (v is int or v is float) and is_finite(float(v))
    for p in d.au_sol:
        if not p is Dictionary or not p.get("id") is String or not nombre.call(p.get("x")) or not nombre.call(p.get("z")):
            return false
    for i in 3:
        sacs[i] = []
        for id in d.sacs[i]:
            if id is String and catalogue.has(id) and not id in sacs[i]:
                sacs[i].append(id)
    au_sol.clear()
    for p in d.au_sol:
        if catalogue.has(p.id):
            au_sol.append({"id":p.id,"x":float(p.x),"z":float(p.z)})
    _distribues.clear()
    for id in d.distribues:
        if catalogue.has(id):
            _distribues[id] = true
    return true
