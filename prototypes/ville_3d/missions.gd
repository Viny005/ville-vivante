extends RefCounted
## Toutes les missions de la partie : celle d'origine, puis celles de l'atelier.
## Chaque protagoniste en suit une à la fois ; les autres attendent dans le carnet.
const Origine = preload("res://mission.gd")
const Libre = preload("res://mission_libre.gd")
const RAPPEL := 180          ## minutes de jeu avant qu'un appel reporté sonne à nouveau
var liste: Array = [Origine.new()]
var gains_archives := [0,0,0]   ## récompenses de missions terminées puis supprimées de l'atelier
var _rappel := {}               ## id -> minute où l'appel peut sonner à nouveau
var _outils := {}

## localiser, nommer, sac : voir mission_libre.gd.
func relier(outils: Dictionary) -> void:
    _outils = outils
    for m in liste.slice(1):
        _equiper(m)

func _equiper(m) -> void:
    for cle in _outils:
        m.set(cle,_outils[cle])

func regler(origine: Dictionary, creees: Dictionary) -> void:
    liste[0].regler(origine)
    var avant := {}
    for m in liste.slice(1):
        avant[m.identifiant] = m
    liste = [liste[0]]
    for f in creees.missions:
        var m = avant.get(f.id)
        if m==null:
            m = Libre.new(f)
        else:
            m.regler(f)
            avant.erase(f.id)
        _equiper(m)
        liste.append(m)
    # Une récompense gagnée reste gagnée, même si la mission disparaît.
    for m in avant.values():
        if m.stage=="completed":
            gains_archives[m.owner] += m.reward

func trouver(id: String):
    for m in liste:
        if m.identifiant==id:
            return m
    return null

func gains(qui: int) -> int:
    var total: int = gains_archives[qui]
    for m in liste:
        if m.owner==qui:
            total += m.reward
    return total

## L'appel de cette mission peut-il sonner maintenant pour ce protagoniste ?
func ouverte(m, qui: int, minute: int) -> bool:
    if m.stage!="incoming":
        return false
    if m==liste[0]:
        return true
    var f: Dictionary = m.fiche
    if not f.active or not m.pour(qui) or not int(minute/1440.0)%7 in f.jours:
        return false
    var t := minute%1440
    if f.debut!=f.fin and not (t>=f.debut and t<f.fin if f.debut<f.fin else t>=f.debut or t<f.fin):
        return false
    var avant = trouver(f.apres)
    return f.apres.is_empty() or (avant!=null and avant.stage=="completed")

## Mission montrée par le téléphone. Une mission en cours n'est jamais remplacée.
## Un appel reporté dont le délai est passé sonne à nouveau. Un appel qui n'est
## pas ou plus pour ce protagoniste quitte son téléphone.
func choisir(actuelle, qui: int, minute: int):
    if liste.has(actuelle) and actuelle.owner==qui and actuelle.stage!="completed":
        return actuelle
    for m in liste:
        if m.owner==qui and m.stage!="completed":
            return m
    for m in liste:
        if m.reportee and not _rappel.has(m.identifiant):
            _rappel[m.identifiant] = minute+RAPPEL
        elif not m.reportee:
            _rappel.erase(m.identifiant)
    var sonne := func(m): return ouverte(m,qui,minute) and minute>=int(_rappel.get(m.identifiant,0))
    for m in ([actuelle] if liste.has(actuelle) else [])+liste:
        if sonne.call(m):
            m.rappeler()
            _rappel.erase(m.identifiant)
            return m
    if not liste.has(actuelle) or (actuelle.stage=="incoming" and not ouverte(actuelle,qui,minute)):
        return liste[0]
    return actuelle

## Ce que le protagoniste a dans son carnet : en cours, à rappeler, terminées.
func du_carnet(qui: int, minute: int) -> Array:
    var rang := func(m): return 2 if m.stage=="completed" else 1 if m.stage=="incoming" else 0
    var res := liste.filter(func(m): return m.owner==qui or (m.reportee and ouverte(m,qui,minute)))
    var ordre := liste.duplicate()
    res.sort_custom(func(a,b): return rang.call(a)*100+ordre.find(a)<rang.call(b)*100+ordre.find(b))
    return res

func snapshot() -> Dictionary:
    return {"missions":liste.map(func(m): return m.snapshot()),"gains_archives":gains_archives.duplicate(),"rappel":_rappel.duplicate()}

## Une mission inconnue ou illisible est ignorée ; les autres sont reprises.
func restore(d: Dictionary) -> bool:
    if not d.get("missions") is Array or not d.get("gains_archives") is Array or d.gains_archives.size()!=3 or not d.get("rappel",{}) is Dictionary:
        return false
    if not d.gains_archives.all(func(v): return (v is int or v is float) and v>=0):
        return false
    for e in d.missions:
        var m = trouver(str(e.get("id",""))) if e is Dictionary else null
        if m!=null:
            m.restore(e)
    gains_archives = d.gains_archives.map(func(v): return int(v))
    _rappel = d.get("rappel",{}).duplicate()
    return true
