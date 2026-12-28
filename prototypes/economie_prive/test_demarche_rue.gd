extends SceneTree

const Rue = preload("demarche_rue.gd")

func _init() -> void:
    quit(verifier())

func verifier() -> int:
    var avant := [10, 30, 0]
    var offre := {"possible": true, "cout_fcfa": 70, "duree_min": 15}
    var achat := Rue.preparer(avant, 1, 70, 1435, offre)
    if achat != {"depenses": [10, 100, 0], "clock_anchor_minute": 1450, "argent": {"poche": 0}}:
        return echec("paiement exact et passage de minuit")
    if not Rue.preparer(avant, 1, 69, 0, offre).is_empty():
        return echec("fonds insuffisants")
    for modification in [{"possible": false}, {"cout_fcfa": -1}, {"cout_fcfa": 1.5},
            {"duree_min": -1}, {"cout_fcfa": true}, {"possible": 1}]:
        if not Rue.preparer(avant, 1, 70, 0, offre.merged(modification, true)).is_empty():
            return echec("offre invalide")
    if not Rue.preparer(avant, -1, 70, 0, offre).is_empty():
        return echec("index négatif")
    offre.cout_fcfa = 0
    offre.duree_min = 30
    var gratuit := Rue.preparer(avant, 1, 0, 100, offre)
    if gratuit.get("clock_anchor_minute") != 130 or gratuit.get("depenses") != avant or avant != [10, 30, 0]:
        return echec("démarche gratuite ou mutation prématurée")
    print("OK démarches de rue")
    return 0

func echec(motif: String) -> int:
    push_error(motif)
    return 1
