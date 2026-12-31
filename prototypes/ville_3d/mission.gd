extends RefCounted
## Mission indépendante du rendu. Le téléphone constitue une vue de cet état.

const TARGETS := {
    "tour": Vector3(-6.7,0,-30),
    "portail": Vector3(6.7,0,12),
    "boutique": Vector3(6.7,0,-18)
}
const Reglages = preload("res://reglages/mission.gd")
var textes: Dictionary = Reglages.defaults()   ## réglages F2, voir reglages/mission.gd
var lieux: Dictionary = {}
var stage := "incoming"
var owner := -1
var reward := 0
var outcome := ""
var note := ""
var identifiant := "origine"
var reportee := false   ## « Plus tard » : le contact attend qu'on le rappelle
var comptee := false    ## fin déjà payée et annoncée ; une partie reprise ne recompte rien
var replique := {}      ## {qui, texte} : ce que vient de dire quelqu'un

func _init() -> void:
    regler(textes)

## Applique de nouveaux textes, lieux et récompense sans changer l'avancement.
## Une récompense déjà versée n'est jamais recalculée.
func regler(donnees: Dictionary) -> void:
    textes = donnees.duplicate(true)
    lieux.clear()
    for l in textes.lieux:
        lieux[l.id] = l
    match stage:
        "incoming": note = textes.appel
        "choice": note = textes.texte_choix
        "completed": pass
        _: note = lieux[stage].texte

func accept(character: int) -> bool:
    if stage != "incoming":
        return false
    owner = character
    reportee = false
    stage = "tour"
    note = lieux.tour.texte
    return true

func later() -> bool:
    if stage != "incoming":
        return false
    note = textes.manque
    reportee = true
    return true

## Le contact rappelle : l'appel reporté redevient un appel qui sonne.
func rappeler() -> void:
    if stage=="incoming" and reportee:
        reportee = false
        note = textes.appel

func target_position() -> Vector3:
    if not lieux.has(stage):
        return Vector3.INF
    return Vector3(lieux[stage].x,0,lieux[stage].z)

func interact(character: int, position: Vector3) -> bool:
    if character != owner or not TARGETS.has(stage):
        return false
    var here := Vector2(position.x, position.z)
    var target := target_position()
    if here.distance_to(Vector2(target.x,target.z)) > float(textes.rayon):
        return false
    match stage:
        "tour":
            stage = "portail"
            note = lieux.portail.texte
        "portail":
            stage = "choice"
            note = textes.texte_choix
        "boutique":
            finish("tickets")
    return true

func choose(character: int, option: int) -> bool:
    if stage != "choice" or character != owner:
        return false
    match option:
        1:
            stage = "boutique"
            note = lieux.boutique.texte
        2:
            finish("photo")
        _:
            return false
    return true

func finish(result: String) -> void:
    if stage == "completed":
        return
    stage = "completed"
    outcome = result
    reward = int(textes.recompense)
    note = str(textes.fin_tickets if result == "tickets" else textes.fin_photo)+(" + "+montant(reward) if reward>0 else "")

func reponses() -> Array:
    return [textes.choix_1,textes.choix_2] if stage=="choice" else []

## Pour le carnet : [[ce qu'il faut faire, déjà fait]].
func etapes() -> Array:
    var rang: int = 9 if stage=="completed" else ["tour","portail","choice","boutique"].find(stage)
    var res := [[lieux.tour.but,rang>0],[lieux.portail.but,rang>1],["Choisir quoi proposer",rang>2]]
    if stage=="boutique" or outcome=="tickets":
        res.append([lieux.boutique.but,rang>3])
    return res

## Point de branchement pour la sauvegarde : tout l'état, sans les textes.
func snapshot() -> Dictionary:
    return {"id":identifiant,"stage":stage,"owner":owner,"reward":reward,"outcome":outcome,"note":note,"reportee":reportee}

func restore(d: Dictionary) -> bool:
    if not d.get("stage") in ["incoming","tour","portail","choice","boutique","completed"] or not _etat_lisible(d):
        return false
    _reprendre(d)
    return true

static func _etat_lisible(d: Dictionary) -> bool:
    var nombre := func(v): return (v is int or v is float) and is_finite(float(v))
    return nombre.call(d.get("owner")) and int(d.owner)>=-1 and int(d.owner)<=2 and nombre.call(d.get("reward")) and int(d.reward)>=0 \
        and d.get("outcome") is String and d.get("note") is String and d.get("reportee") is bool and (d.stage=="incoming")==(int(d.owner)<0)

func _reprendre(d: Dictionary) -> void:
    stage = d.stage
    comptee = stage=="completed"
    owner = int(d.owner)
    reward = int(d.reward)
    outcome = d.outcome
    note = d.note
    reportee = d.reportee

static func montant(valeur: int) -> String:
    var chiffres := str(valeur)
    for i in range(chiffres.length()-3,0,-3):
        chiffres = chiffres.insert(i," ")
    return chiffres+" FCFA"
