extends Node3D
## Montre les objets posés dans la rue. L'inventaire décide, ce nœud affiche.
const Objets = preload("res://interface/composants/objets.gd")
const ECHELLE := .1          ## les modèles du sac sont en décimètres
const SOL := .14             ## dessus du trottoir
var _noeuds := {}            ## "id" -> [forme, nœud]

func actualiser(inventaire) -> void:
    var vus := {}
    for p in inventaire.au_sol:
        var cle: String = "%s@%.2f@%.2f" % [p.id,p.x,p.z]
        var forme: String = inventaire.catalogue[p.id].forme
        vus[cle] = true
        if _noeuds.has(cle) and _noeuds[cle][0]==forme:
            continue
        if _noeuds.has(cle):
            _noeuds[cle][1].queue_free()
        var n := Node3D.new()
        add_child(n)
        n.add_child(Objets.objet(forme,n))
        n.scale = Vector3.ONE*ECHELLE
        n.position = Vector3(p.x,SOL,p.z)
        n.rotation.y = float(hash(cle)%628)/100.0
        _noeuds[cle] = [forme,n]
    for cle in _noeuds.keys():
        if not vus.has(cle):
            _noeuds[cle][1].queue_free()
            _noeuds.erase(cle)
