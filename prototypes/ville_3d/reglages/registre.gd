extends RefCounted
## Pages de l'atelier F2, triées par nom de fichier, y compris après export.
const Schema = preload("res://reglages/schema.gd")
const DOSSIER := "res://reglages/"
static var _modules: Array = []

static func modules() -> Array:
    if _modules.is_empty():
        var fichiers := ResourceLoader.list_directory(DOSSIER)
        fichiers.sort()
        var cles := {}
        for fichier in fichiers:
            if not fichier.ends_with(".gd") or fichier == "registre.gd":
                continue
            var module := load(DOSSIER + fichier) as Script
            if module == null or not module.has_method("schema") or not module.has_method("defaults"):
                continue
            var constantes := module.get_script_constant_map()
            if not constantes.has_all(["CLE", "TITRE"]):
                continue
            if cles.has(module.CLE):
                push_error("Clé F2 en double dans %s et %s" % [cles[module.CLE], fichier])
                continue
            cles[module.CLE] = fichier
            _modules.append(module)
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
    return ""

static func normaliser(valeurs: Dictionary) -> Dictionary:
    var res := {}
    for m in modules():
        res[m.CLE] = Schema.normaliser(m.schema(),m.defaults(),valeurs.get(m.CLE,{}))
    return res
