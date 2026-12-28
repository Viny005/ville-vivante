extends RefCounted

## Prépare les valeurs à enregistrer avec les conséquences, sans modifier la rue.
static func preparer(depenses: Array, qui: int, poche: int, ancre: int, offre: Dictionary) -> Dictionary:
    if qui < 0 or qui >= depenses.size() or poche < 0 or ancre < 0:
        return {}
    if not (offre.get("possible") is bool) or not offre.possible:
        return {}
    for valeur in [depenses[qui], offre.get("cout_fcfa"), offre.get("duree_min")]:
        if not (valeur is int) or valeur < 0:
            return {}
    var cout: int = offre.cout_fcfa
    var duree: int = offre.duree_min
    if cout > poche or ancre + duree < ancre or depenses[qui] + cout < depenses[qui]:
        return {}
    var suite := depenses.duplicate()
    suite[qui] += cout
    return {"depenses": suite, "clock_anchor_minute": ancre + duree,
            "argent": {"poche": poche - cout}}
