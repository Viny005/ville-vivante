extends RefCounted
## Domaines présentés dans l'atelier F2, dans l'ordre des pages. Un module
## absent du projet est ignoré : chaque chantier peut livrer le sien.
const Schema = preload("res://reglages/schema.gd")
const DOMAINES := ["joueur","manette","passants","relations","mission","missions","objets","secteurs","vehicules","modeles_vehicules","tarifs","consequences","patrouilles","vie_rue","metiers","langues","apparence","affichage","maquis","sons","interieurs","zones_sonores"]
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
        res[m.CLE] = Schema.normaliser(m.schema(),m.defaults(),m.defaults())
    return res

## « ou » reçoit le chemin du premier réglage refusé, module en tête.
static func valider(valeurs: Variant, ou: Array = []) -> String:
    if not valeurs is Dictionary:
        return "Réglages des modules illisibles."
    for m in modules():
        if not valeurs.has(m.CLE):
            continue
        var faute := Schema.valider(m.schema(),valeurs[m.CLE],ou)
        if faute.is_empty() and m.has_method("coherence"):
            # Sur les valeurs telles qu'elles seront enregistrées : deux textes qui ne
            # diffèrent que par une espace deviennent identiques.
            faute = m.coherence(Schema.normaliser(m.schema(),m.defaults(),valeurs[m.CLE]))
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
    for m in modules():
        res[m.CLE] = Schema.normaliser(m.schema(),m.defaults(),valeurs.get(m.CLE,{}))
    return res
