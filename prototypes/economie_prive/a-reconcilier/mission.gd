extends RefCounted
## Mission indépendante du rendu. Le téléphone constitue une vue de cet état.

const TARGETS := {
    "tour": Vector3(-6.7,0,-30),
    "portail": Vector3(6.7,0,12),
    "boutique": Vector3(6.7,0,-18)
}
var stage := "incoming"
var owner := -1
var reward := 0
var reward_amount := 1500
var outcome := ""
var note := "Béa essaie de joindre une cliente. Tu peux répondre quand tu veux."

func accept(character: int) -> bool:
    if stage != "incoming" or character<0 or character>2:
        return false
    owner = character
    stage = "tour"
    note = "Lise cherche l’immeuble vitré. Vérifie le repère sur le trottoir opposé."
    return true

func later() -> bool:
    if stage != "incoming":
        return false
    note = "Appel manqué de Béa. Rappelle-la quand tu seras disponible."
    return true

func target_position() -> Vector3:
    return TARGETS.get(stage, Vector3.INF)

func interact(character: int, position: Vector3) -> bool:
    if character != owner or not TARGETS.has(stage):
        return false
    var here := Vector2(position.x, position.z)
    var target: Vector3 = TARGETS[stage]
    if here.distance_to(Vector2(target.x,target.z)) > 2.4:
        return false
    match stage:
        "tour":
            stage = "portail"
            note = "La tour bleue est bien celle de Lise. Vérifie l’entrée auprès de Samuel."
        "portail":
            stage = "choice"
            note = "La cliente a trouvé l’atelier. Béa veut éviter la même erreur. Que proposes-tu ?"
        "boutique":
            finish("tickets")
    return true

func choose(character: int, option: int) -> bool:
    if stage != "choice" or character != owner:
        return false
    match option:
        1:
            stage = "boutique"
            note = "Passe à la boutique pour proposer de corriger les tickets."
        2:
            finish("photo")
        _:
            return false
    return true

func finish(result: String) -> void:
    if stage == "completed" or result not in ["tickets","photo"] or owner<0:
        return
    stage = "completed"
    outcome = result
    reward = reward_amount
    note = completed_note(result,reward)

func completed_note(result: String, amount: int) -> String:
    return ("Béa a de nouveaux tickets." if result=="tickets" else "Lise transmet la photo du portail à sa troupe.")+" + "+str(amount)+" FCFA"

func snapshot() -> Dictionary:
    return {"stage":stage,"owner":owner,"reward":reward,"reward_amount":reward_amount,"outcome":outcome,"note":note}

func _integer(value: Variant, lo: int, hi: int) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and float(value)>=lo and float(value)<=hi

func restore(state: Dictionary) -> bool:
    var step: Variant = state.get("stage")
    var holder: Variant = state.get("owner")
    var amount: Variant = state.get("reward_amount")
    var paid: Variant = state.get("reward")
    var result: Variant = state.get("outcome")
    var text: Variant = state.get("note")
    if step not in ["incoming","tour","portail","choice","boutique","completed"] or not _integer(holder,-1,2) or not _integer(amount,0,100000000) or not _integer(paid,0,100000000):
        return false
    if (step=="incoming" and holder!=-1) or (step!="incoming" and holder<0):
        return false
    if step=="completed":
        if result not in ["tickets","photo"] or paid!=amount or text!=completed_note(result,int(paid)):
            return false
    else:
        if paid!=0 or result!="":
            return false
        var allowed := {
            "incoming":["Béa essaie de joindre une cliente. Tu peux répondre quand tu veux.","Appel manqué de Béa. Rappelle-la quand tu seras disponible."],
            "tour":["Lise cherche l’immeuble vitré. Vérifie le repère sur le trottoir opposé."],
            "portail":["La tour bleue est bien celle de Lise. Vérifie l’entrée auprès de Samuel."],
            "choice":["La cliente a trouvé l’atelier. Béa veut éviter la même erreur. Que proposes-tu ?"],
            "boutique":["Passe à la boutique pour proposer de corriger les tickets."]}
        if text not in allowed[step]:
            return false
    stage = step
    owner = int(holder)
    reward_amount = int(amount)
    reward = int(paid)
    outcome = result
    note = text
    return true
