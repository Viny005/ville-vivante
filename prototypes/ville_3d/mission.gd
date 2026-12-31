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
    stage = "tour"
    note = lieux.tour.texte
    return true

func later() -> bool:
    if stage != "incoming":
        return false
    note = textes.manque
    return true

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

static func montant(valeur: int) -> String:
    var chiffres := str(valeur)
    for i in range(chiffres.length()-3,0,-3):
        chiffres = chiffres.insert(i," ")
    return chiffres+" FCFA"
