extends RefCounted
## Domaines présentés dans l'atelier F2, dans l'ordre des pages. Un module
## absent du projet est ignoré : chaque chantier peut livrer le sien.
const Schema = preload("res://reglages/schema.gd")
const Akwa = preload("res://chapitre/akwa.gd")
const DOMAINES := ["joueur","manette","passants","relations","mission","chapitre","missions","objets","secteurs","vehicules","modeles_vehicules","tarifs","consequences","patrouilles","vie_rue","metiers","langues","apparence","affichage","maquis","sons","interieurs","zones_sonores"]
static var _modules: Array = []

static func modules() -> Array:
    if _modules.is_empty():
        for domaine in DOMAINES:
            var chemin := "res://reglages/%s.gd" % domaine
            if not ResourceLoader.exists(chemin):
                chemin = "res://%s/reglages.gd" % domaine
            if ResourceLoader.exists(chemin):
                _modules.append(load(chemin))
    return _modules

static func defaults() -> Dictionary:
    var res := {}
    for m in modules():
        res[m.CLE] = Schema.normaliser(m.schema(),livres(m),livres(m))
    return res

## Valeurs livrées d'une page, avec ce que le chapitre d'Akwa y ajoute.
static func livres(m) -> Dictionary:
    return Akwa.completer(m.CLE,m.defaults())

## Donne le chapitre à un profil enregistré avant lui.
static func _reprendre(valeurs: Dictionary) -> Dictionary:
    if valeurs.has("chapitre"):
        return valeurs
    var tout := {}
    var places := {}
    for m in modules():
        if m.CLE in ["passants","objets","missions"]:
            tout[m.CLE] = livres(m)
            places[m.CLE] = m.schema().filter(func(c): return c.id in ["personnes","objets","missions"])[0].max_lignes
    return Akwa.reprendre(valeurs,tout,places)

## « ou » reçoit le chemin du premier réglage refusé, module en tête.
static func valider(valeurs: Variant, ou: Array = []) -> String:
    if not valeurs is Dictionary:
        return "Réglages des modules illisibles."
    valeurs = _reprendre(valeurs)
    for m in modules():
        if not valeurs.has(m.CLE):
            continue
        var faute := Schema.valider(m.schema(),valeurs[m.CLE],ou)
        if faute.is_empty() and m.has_method("coherence"):
            # Sur les valeurs telles qu'elles seront enregistrées : deux textes qui ne
            # diffèrent que par une espace deviennent identiques.
            faute = m.coherence(Schema.normaliser(m.schema(),livres(m),valeurs[m.CLE]))
        if not faute.is_empty():
            ou.push_front(m.CLE)
            return "%s. %s" % [m.TITRE,faute]
    # Une fois tout valide : personne ne désigne une ligne supprimée ailleurs.
    var propres := normaliser(valeurs)
    for m in modules():
        var faute := Schema.references(m.schema(),propres[m.CLE],[],propres,ou)
        if not faute.is_empty():
            ou.push_front(m.CLE)
            return "%s. %s" % [m.TITRE,faute]
    return ""

static func normaliser(valeurs: Dictionary) -> Dictionary:
    var res := {}
    valeurs = _reprendre(valeurs)
    for m in modules():
        res[m.CLE] = Schema.normaliser(m.schema(),livres(m),valeurs.get(m.CLE,{}))
    return res
