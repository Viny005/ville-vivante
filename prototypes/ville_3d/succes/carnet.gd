extends RefCounted

const Textes = preload("res://succes/textes.gd")
const ETAPES := ["incoming", "tour", "portail", "choice", "boutique", "completed"]
const JALONS := ["appel", "tour", "portail"]
var _acquis := {}
var _chemin: String

var _memoire: ConfigFile

func _init(chemin := "user://souvenirs_v1.cfg", memoire: ConfigFile = null) -> void:
    _memoire = memoire
    _chemin = chemin
    var fichier := memoire if memoire != null else ConfigFile.new()
    var erreur := OK if memoire != null else fichier.load(chemin)
    if erreur == ERR_FILE_NOT_FOUND:
        return
    if erreur != OK:
        push_error(error_string(erreur))
        _chemin = ""
        return
    if memoire != null and fichier.get_sections().is_empty():
        return
    # Un carnet inconnu reste intact, même lors de la prochaine découverte.
    if not fichier.has_section_key("carnet", "ordre"):
        _chemin = ""
        return
    var ordre: Variant = fichier.get_value("carnet", "ordre")
    if not ordre is Array:
        _chemin = ""
        return
    for id in ordre:
        if not (id is String and Textes.TITRES.has(id)):
            _chemin = ""
            continue
        _acquis[id] = true

func observer(mission) -> Array:
    var rang := ETAPES.find(mission.stage)
    var ordre := _acquis.duplicate()
    for i in range(mini(rang, JALONS.size())):
        ordre[JALONS[i]] = true
    if mission.stage == "completed" and mission.outcome in ["photo", "tickets"]:
        ordre[mission.outcome] = true
    if ordre.size() == _acquis.size() or _chemin.is_empty():
        return []
    var fichier := ConfigFile.new()
    fichier.set_value("carnet", "ordre", ordre.keys())
    var erreur := OK
    if _memoire != null:
        erreur = _memoire.parse(fichier.encode_to_text())
    else:
        erreur = fichier.save(_chemin + ".tmp")
    if _memoire == null and erreur == OK:
        erreur = DirAccess.rename_absolute(_chemin + ".tmp", _chemin)
    if erreur != OK:
        push_error(error_string(erreur))
        return []
    var nouveaux := ordre.keys().slice(_acquis.size())
    _acquis = ordre
    return nouveaux

func afficher(textes: Dictionary) -> String:
    var lignes := PackedStringArray(["%s   %d/%d" % [textes.titre, _acquis.size(), Textes.TITRES.size()]])
    for id in _acquis:
        lignes.append("✓  " + textes["titre_" + id] + "\n" + textes[id])
    for id in Textes.TITRES:
        if not _acquis.has(id):
            lignes.append("○  " + textes["titre_" + id])
    return "\n\n".join(lignes)
