extends RefCounted
## Ce que le chapitre d'Akwa change autour de ses missions : le délestage de
## « Avant la nuit », le temps de la couture et l'annonce de fin. L'avancement
## appartient aux missions : rien à sauvegarder ici, tout se retrouve à la reprise.
const Akwa = preload("res://chapitre/akwa.gd")
const NUIT := "promesse_chambre"
const SECTEUR := "commerces"        ## le portail, le snack et la boutique
const COUTURE := ["paul","sylvie"]  ## étapes où quelqu'un coud pendant qu'on attend
var reglages: Dictionary = preload("res://reglages/chapitre.gd").defaults()
var _delestage := {}                ## événement en cours dans city_conditions.gd

func regler(donnees: Dictionary) -> void:
    reglages = donnees.duplicate(true)

## Missions à donner au jeu. Chapitre fermé dans F2 : ses appels ne sonnent plus,
## mais l'avancement reste.
func proposer(creees: Dictionary) -> Dictionary:
    if reglages.actif:
        return creees
    var res := creees.duplicate(true)
    var siennes: Array = Akwa.missions().map(func(m): return m.id)
    for m in res.missions:
        if m.id in siennes:
            m.active = false
    return res

## Le courant manque dès que Béa appelle, et revient quand les promesses sont tenues.
func suivre(missions, actuelle, conditions, minute: int) -> void:
    var m = missions.trouver(NUIT)
    var coupe: bool = reglages.coupure and m!=null and m.stage!="completed" and (m.owner>=0 or (actuelle==m and not m.reportee))
    if coupe:
        if _delestage.is_empty() and conditions.schedule_event(SECTEUR,"power",minute,1):
            _delestage = conditions.events[-1]
        _delestage.end = minute+2
    elif not _delestage.is_empty():
        conditions.events.erase(_delestage)
        _delestage = {}

## Minutes de jeu qui passent quand cette étape vient d'être faite.
func attente(m, etape: String) -> int:
    return int(reglages.couture) if m.identifiant==NUIT and etape in COUTURE else 0

## Annonce à la fin d'une mission : [titre, détail], ou rien.
func annonce(m) -> Array:
    return ["Fin du chapitre d'Akwa","Tu as ta chambre. La ville reste ouverte."] if m.identifiant==NUIT and m.stage=="completed" else []
