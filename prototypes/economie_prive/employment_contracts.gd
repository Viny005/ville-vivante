extends RefCounted
## Contrats de travail fictifs indépendants du moteur économique. Un adulte
## peut avoir un contrat par jour, avec poste dans la même journée (pas de
## nuit traversant minuit). La présence enregistrée détermine le salaire dû.
## pending_payroll() ne transfère aucun argent. Un futur coordinateur de paie
## doit effectuer le débit/crédit cohérents, puis acknowledge_payment() avec
## le même identifiant stable. Une rupture ne supprime pas les salaires acquis.
const W = preload("res://wallet.gd")
const Schema = preload("res://reglages/schema.gd")
const Rules = preload("res://reglages/emploi.gd")
const VERSION := 1
const MAX_DAY := 1000000
const MAX_WAGE := 1000000000
const MAX_CONTRACTS := 10000
const MAX_EVENTS := 100000
const MAX_ID := 55
const CONTRACT_KEYS := ["id","employee","employer","age","start","wage_day","shift_start","shift_duration","days"]
var _settings := Rules.defaults()
var _state := {"contracts":{},"attendance":{},"paid":{}}
var _journal: Array = []
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func _number(x: Variant,max_value: int,json: bool = false) -> bool:
    return W._whole_number(x,max_value,json)

static func _id(x: Variant) -> bool:
    return W._valid_id(x) and x.length()<=MAX_ID

func configure(settings: Dictionary) -> bool:
    var error := Schema.valider(Rules.schema(),settings)
    if not error.is_empty():
        return _fail(error)
    var normalized := Schema.normaliser(Rules.schema(),Rules.defaults(),settings)
    error = Rules.coherence(normalized)
    if not error.is_empty():
        return _fail(error)
    _settings = normalized
    return _ok()

func settings() -> Dictionary:
    return _settings.duplicate(true)

static func _normalize_contract(c: Variant,json: bool = false) -> Dictionary:
    if not W._exact_keys(c,CONTRACT_KEYS):
        return {}
    if not _id(c.id) or not W._valid_id(c.employee) or not W._valid_id(c.employer) or c.employee==c.employer:
        return {}
    if not _number(c.age,120,json) or c.age<18 or not _number(c.start,MAX_DAY,json) or not _number(c.wage_day,MAX_WAGE,json) or c.wage_day<=0:
        return {}
    if not _number(c.shift_start,1439,json) or not _number(c.shift_duration,1440,json) or c.shift_duration<=0 or c.shift_start+c.shift_duration>1440:
        return {}
    if not c.days is Array or c.days.is_empty() or c.days.size()>7:
        return {}
    var days := []
    for day in c.days:
        if not _number(day,6,json) or int(day) in days:
            return {}
        days.append(int(day))
    days.sort()
    return {"id":c.id,"employee":c.employee,"employer":c.employer,"age":int(c.age),"start":int(c.start),
        "wage_day":int(c.wage_day),"shift_start":int(c.shift_start),"shift_duration":int(c.shift_duration),"days":days}

static func payroll_id(contract_id: String,day: int) -> String:
    return "paie:%s:%d"%[contract_id,day]

static func _overlap(a: Dictionary,b: Dictionary) -> bool:
    var a_end: int = a.get("end",MAX_DAY+1)
    var b_end: int = b.get("end",MAX_DAY+1)
    return maxi(a.start,b.start)<mini(a_end,b_end)

static func _active(c: Dictionary,day: int) -> bool:
    return day>=c.start and day<int(c.get("end",MAX_DAY+1))

func contract(id: Variant) -> Dictionary:
    if not _id(id):
        return {}
    return _state.contracts.get(id,{}).duplicate(true)

func is_active(id: Variant,day: Variant) -> bool:
    if not _number(day,MAX_DAY):
        return false
    var c := contract(id)
    return not c.is_empty() and _active(c,day)

func is_scheduled(id: Variant,day: Variant) -> bool:
    return is_active(id,day) and (int(day)%7 in _state.contracts[id].days)

func hire(id: Variant,employee: Variant,employer: Variant,age: Variant,start_day: Variant,terms: Dictionary = {}) -> bool:
    var default_terms := {"wage_day":_settings.salaire_jour_defaut,"shift_start":_settings.debut_poste,
        "shift_duration":_settings.duree_poste,"days":_settings.jours_travail.duplicate()}
    # Un appel d'embauche rejoué sans clauses explicites doit reprendre les
    # clauses signées, non les nouveaux défauts éventuellement édités dans F2.
    if _id(id) and _state.contracts.has(id):
        var signed: Dictionary = _state.contracts[id]
        for key in default_terms:
            default_terms[key] = signed[key]
    for key in terms:
        if not default_terms.has(key):
            return _fail("Clause inconnue.")
        default_terms[key] = terms[key]
    var c := _normalize_contract({"id":id,"employee":employee,"employer":employer,"age":age,"start":start_day,
        "wage_day":default_terms.wage_day,"shift_start":default_terms.shift_start,"shift_duration":default_terms.shift_duration,"days":default_terms.days})
    if c.is_empty():
        return _fail("Contrat invalide : âge adulte, identifiants, clauses et horaires requis.")
    if _state.contracts.has(c.id):
        var previous: Dictionary = _state.contracts[c.id].duplicate(true)
        previous.erase("end")
        return _ok() if previous==c else _fail("Identifiant de contrat déjà utilisé autrement.")
    if not _settings.embauche_active or c.wage_day<_settings.salaire_jour_min or c.wage_day>_settings.salaire_jour_max or c.shift_duration>_settings.duree_poste_max:
        return _fail("Embauche ou clauses hors des réglages actuels.")
    return _commit({"kind":"hire","contract":c})

## Date exclusive : une rupture jour n conserve les jours travaillés < n.
## Un contrat clos jour n ne peut pas être rompu une deuxième fois autrement.
func terminate(id: Variant,effective_day: Variant) -> bool:
    if not _id(id) or not _number(effective_day,MAX_DAY+1):
        return _fail("Rupture invalide.")
    var c := contract(id)
    if c.has("end"):
        return _ok() if c.end==effective_day else _fail("Rupture déjà enregistrée autrement.")
    return _commit({"kind":"end","contract_id":id,"day":effective_day})

## Présence constatée en minutes ; absence = 0. Un jour ne peut être enregistré
## qu'une fois, un même constat rejoué est sans effet. On refuse les heures
## supplémentaires dans ce prototype : elles méritent leur propre dispositif.
func record_work(id: Variant,day: Variant,worked_minutes: Variant) -> bool:
    if not _id(id) or not _number(day,MAX_DAY) or not _number(worked_minutes,1440):
        return _fail("Présence invalide.")
    var key := payroll_id(id,day)
    if _state.attendance.has(key):
        return _ok() if _state.attendance[key].worked_minutes==worked_minutes else _fail("Présence déjà constatée autrement.")
    return _commit({"kind":"work","contract_id":id,"day":day,"minutes":worked_minutes})

## Paies individuelles ordonnées (jour puis ID) : utilisables à la journée,
## à la semaine ou en lot. La borne through_day est inclusive.
func pending_payroll(through_day: int = MAX_DAY) -> Array:
    if not _number(through_day,MAX_DAY):
        return []
    var result := []
    for key in _state.attendance:
        var record: Dictionary = _state.attendance[key]
        if record.day<=through_day and record.amount>0 and not _state.paid.has(key):
            result.append(record.duplicate(true))
    result.sort_custom(func(a,b): return a.day<b.day if a.day!=b.day else a.id<b.id)
    return result

func payroll_status(id: Variant) -> Dictionary:
    if not W._valid_id(id) or not _state.attendance.has(id):
        return {}
    var result: Dictionary = _state.attendance[id].duplicate(true)
    result["paid"] = _state.paid.has(id)
    return result

func acknowledge_payment(id: Variant,amount: Variant) -> bool:
    if not W._valid_id(id) or not _number(amount,MAX_WAGE) or amount<=0:
        return _fail("Confirmation de paie invalide.")
    if _state.paid.has(id):
        return _ok() if _state.paid[id]==amount else _fail("Paie confirmée avec un montant différent.")
    return _commit({"kind":"paid","payroll_id":id,"amount":amount})

static func _normal_event(event: Variant,json: bool = false) -> Dictionary:
    if not event is Dictionary or not event.get("kind") is String:
        return {}
    match event.kind:
        "hire":
            if not W._exact_keys(event,["kind","contract"]):
                return {}
            var c := _normalize_contract(event.contract,json)
            return {} if c.is_empty() else {"kind":"hire","contract":c}
        "end":
            if W._exact_keys(event,["kind","contract_id","day"]) and _id(event.contract_id) and _number(event.day,MAX_DAY+1,json):
                return {"kind":"end","contract_id":event.contract_id,"day":int(event.day)}
        "work":
            if W._exact_keys(event,["kind","contract_id","day","minutes"]) and _id(event.contract_id) and _number(event.day,MAX_DAY,json) and _number(event.minutes,1440,json):
                return {"kind":"work","contract_id":event.contract_id,"day":int(event.day),"minutes":int(event.minutes)}
        "paid":
            if W._exact_keys(event,["kind","payroll_id","amount"]) and W._valid_id(event.payroll_id) and _number(event.amount,MAX_WAGE,json) and event.amount>0:
                return {"kind":"paid","payroll_id":event.payroll_id,"amount":int(event.amount)}
    return {}

## Conserver les conditions d'origine : le rejeu n'utilise jamais les règles
## F2 actuelles pour recalculer une paie ou invalider rétroactivement un contrat.
static func _apply(s: Dictionary,e: Dictionary) -> String:
    match e.kind:
        "hire":
            var c: Dictionary = e.contract
            if s.contracts.has(c.id) or s.contracts.size()>=MAX_CONTRACTS:
                return "Identifiant déjà présent ou limite de contrats atteinte."
            for other in s.contracts.values():
                if other.employee==c.employee and _overlap(other,c):
                    return "Deux contrats simultanés ne sont pas permis dans ce prototype."
            s.contracts[c.id] = c.duplicate(true)
        "end":
            var c: Dictionary = s.contracts.get(e.contract_id,{})
            if c.is_empty() or c.has("end") or e.day<c.start:
                return "Contrat ou date de rupture invalide."
            for record in s.attendance.values():
                if record.contract_id==e.contract_id and record.day>=e.day:
                    return "La rupture ne peut effacer une présence déjà acquise."
            c["end"] = e.day
        "work":
            var c: Dictionary = s.contracts.get(e.contract_id,{})
            var key: String = payroll_id(e.contract_id,e.day)
            if c.is_empty() or not _active(c,e.day) or not (e.day%7 in c.days) or e.minutes>c.shift_duration or s.attendance.has(key):
                return "Jour non travaillé, durée excessive ou présence déjà constatée."
            # Arrondi inférieur en FCFA entier. Journée complète = montant exact.
            @warning_ignore("integer_division")
            var amount: int = (c.wage_day*e.minutes)/c.shift_duration
            s.attendance[key] = {"id":key,"contract_id":c.id,"employee":c.employee,"employer":c.employer,
                "day":e.day,"worked_minutes":e.minutes,"amount":amount}
        "paid":
            var wage: Dictionary = s.attendance.get(e.payroll_id,{})
            if wage.is_empty() or wage.amount!=e.amount or s.paid.has(e.payroll_id):
                return "Aucune dette salariale correspondant à cette confirmation."
            s.paid[e.payroll_id] = e.amount
    return ""

func _commit(event: Dictionary) -> bool:
    if _journal.size()>=MAX_EVENTS:
        return _fail("Journal des contrats plein ; compactage à prévoir.")
    var normalized := _normal_event(event)
    if normalized.is_empty():
        return _fail("Événement d'emploi invalide.")
    var error := _apply(_state,normalized)
    if not error.is_empty():
        return _fail(error)
    _journal.append(normalized.duplicate(true))
    return _ok()

func snapshot() -> Dictionary:
    return {"version":VERSION,"journal":_journal.duplicate(true)}

func restore(candidate: Variant,settings_values: Dictionary = {}) -> bool:
    if not W._exact_keys(candidate,["version","journal"]) or not _number(candidate.version,VERSION,true) or candidate.version!=VERSION or not candidate.journal is Array or candidate.journal.size()>MAX_EVENTS:
        return _fail("Sauvegarde des contrats invalide.")
    var draft := {"contracts":{},"attendance":{},"paid":{}}
    var journal := []
    for raw in candidate.journal:
        var event := _normal_event(raw,true)
        if event.is_empty():
            return _fail("Événement sauvegardé invalide.")
        var error := _apply(draft,event)
        if not error.is_empty():
            return _fail(error)
        journal.append(event)
    if not configure(settings_values):
        return false
    _state = draft
    _journal = journal
    return _ok()
