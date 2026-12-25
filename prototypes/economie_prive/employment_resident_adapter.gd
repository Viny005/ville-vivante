extends RefCounted
## Relie des contrats signés aux 600 habitants fictifs de la simulation
## actuelle. Ne paie rien et ne change jamais resident_economy, les routines
## ni la branche de Claude. Les durées ici sont PRÉVUES, pas des pointages.
## Pour éviter la double rémunération, le futur coordinateur doit désactiver
## le revenu de travail historique pour les habitants sous contrat, via
## legacy_income_exclusions(day), avant de créer les créances de paie.
const Simulation = preload("res://residents/resident_sim.gd")
const Employment = preload("res://employment_contracts.gd")
const W = preload("res://wallet.gd")
const DAY := 1440
# Même classification que l'adaptateur économique, avec les tâches de
# fermeture réellement professionnelles dans les routines actuellement lues.
const WORK := ["vendre","vendre_nourriture","braiser","decharger","conduire_moto","conduire_taxi","attendre_client","tenir_callbox","coiffer","reparer","porter_charges","travail_bureau","guichet","enseigner","soigner","garder","coudre","ouvrir_boutique","tenir_boutique","servir","pecher","maconner","ranger_etal","reparer_filets"]
const PREFIX := "habitant:"
var _simulation: Simulation
var _employment: Employment
var _employer_sites := {}
var _seed := 0
var _population_size := 0
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func resident_key(id: int) -> String:
    return PREFIX+str(id)

static func _resident_id(key: Variant,sim: Simulation) -> int:
    if not key is String or not key.begins_with(PREFIX):
        return -1
    var raw: String = key.trim_prefix(PREFIX)
    if not raw.is_valid_int():
        return -1
    var id := int(raw)
    if id<0 or id>=sim.size() or key!=resident_key(id):
        return -1
    var p := sim.resident(id)
    return id if p.get("id",-1)==id and p.get("mineur",true)==false and W._whole_number(p.get("age"),120) and p.age>=18 else -1

## L'employeur n'est jamais inventé à partir du métier. L'appelant doit
## explicitement fournir l'association ID employeur -> lieu de travail
## exact tel que référencé dans la population (ex. un commerce identifié).
## expected_seed = null uniquement pour la première installation ; au
## chargement transmettre la graine enregistrée dans la sauvegarde globale.
func setup(simulation: Simulation,employment: Employment,employer_sites: Dictionary,expected_seed: Variant = null) -> bool:
    if simulation==null or employment==null or simulation.size()<=0:
        return _fail("Simulation ou contrats indisponibles.")
    if expected_seed!=null and (not W._whole_number(expected_seed,9223372036854775807,true) or int(expected_seed)!=simulation.town.seed_value):
        return _fail("Graine de population différente de la sauvegarde.")
    var sites := {}
    for p in simulation.town.residents:
        sites[p.travail] = true
    for employer in employer_sites:
        if not W._valid_id(employer) or employer.begins_with(PREFIX) or not employer_sites[employer] is String or not sites.has(employer_sites[employer]):
            return _fail("Association d'employeur invalide ou lieu de travail inconnu.")
    var used_sites := {}
    for site in employer_sites.values():
        if used_sites.has(site):
            return _fail("Deux employeurs partagent un lieu sans distinction explicite.")
        used_sites[site] = true
    # Les contrats non-résidents (protagonistes par exemple) sont ignorés.
    # Les contrats résidents sont vérifiés dès l'attachement, pas seulement
    # au premier salaire. L'âge est celui de signature.
    for event in employment.snapshot().journal:
        if event.kind=="hire" and event.contract.employee.begins_with(PREFIX):
            if not _valid_binding(event.contract,simulation,employer_sites):
                return _fail("Contrat résident sans identité adulte ou employeur compatible.")
    _simulation = simulation
    _employment = employment
    _employer_sites = employer_sites.duplicate(true)
    _seed = simulation.town.seed_value
    _population_size = simulation.size()
    return _ok()

static func _valid_binding(c: Dictionary,sim: Simulation,sites: Dictionary) -> bool:
    var id := _resident_id(c.get("employee"),sim)
    if id<0:
        return false
    var p := sim.resident(id)
    return sites.get(c.get("employer"))==p.travail and c.get("age")==p.age

func _ready() -> bool:
    return _simulation!=null and _employment!=null and _simulation.size()==_population_size and _simulation.town.seed_value==_seed

## Embauche explicite d'un adulte de la population, sans âge fourni par
## l'appelant. Le lieu de travail de sa routine doit correspondre à celui
## enregistré pour cet employeur. Pas d'embauche automatique par défaut.
func hire_resident(contract_id: Variant,id: Variant,employer: Variant,first_day: Variant,terms: Dictionary = {}) -> bool:
    if not _ready() or not W._whole_number(id,_population_size-1) or not W._valid_id(employer):
        return _fail("Résident ou employeur invalide.")
    var p := _simulation.resident(id)
    var c := {"employee":resident_key(id),"employer":employer,"age":p.get("age")}
    if not _valid_binding(c,_simulation,_employer_sites):
        return _fail("Résident mineur, identité inconnue ou lieu non compatible.")
    if not _employment.hire(contract_id,c.employee,employer,p.age,first_day,terms):
        return _fail(_employment.last_error)
    return _ok()

## Une seule lecture du journal pour préparer les exclusions journalières du
## revenu de travail historique. La présence effective (planifiée ou non)
## n'est pas le critère : seul le contrat actif exclut l'ancien salaire.
## Les autres revenus éventuels doivent rester séparés côté coordinateur.
## Retourne un dictionnaire id résident (int) -> ID contrat signé, ou {} avec
## last_error renseigné si une incohérence d'identité est détectée.
func legacy_income_exclusions(day: Variant) -> Dictionary:
    if not _ready() or not W._whole_number(day,Employment.MAX_DAY):
        _fail("Jour, contrats ou population invalides.")
        return {}
    var result := {}
    for event in _employment.snapshot().journal:
        if event.kind!="hire" or not event.contract.employee.begins_with(PREFIX) or not _employment.is_active(event.contract.id,day):
            continue
        if not _valid_binding(event.contract,_simulation,_employer_sites):
            _fail("Contrat résident actif non vérifiable.")
            return {}
        var id := _resident_id(event.contract.employee,_simulation)
        if result.has(id):
            _fail("Deux contrats actifs pour un résident.")
            return {}
        result[id] = event.contract.id
    _ok()
    return result

## Durée prévue dans le poste signé. On intersecte les blocs professionnels
## du lieu exact avec le créneau du contrat, en considérant la variation
## personnelle horaire des routines et les blocs débordant à minuit.
## _schedule/_shift sont des API internes de la PR : à stabiliser lors du
## raccord. Les déplacements, pluie, incidents, absences observées et tâches
## hors du lieu signé ne sont pas mesurés. Pas d'heures supplémentaires.
func planned_presence(contract_id: Variant,day: Variant) -> Dictionary:
    if not _ready() or not W._whole_number(day,Employment.MAX_DAY):
        _fail("Jour, contrats ou population invalides.")
        return {}
    var c := _employment.contract(contract_id)
    if c.is_empty() or not _valid_binding(c,_simulation,_employer_sites):
        _fail("Contrat signé ou identité résident invalide.")
        return {}
    var id := _resident_id(c.employee,_simulation)
    var active := _employment.is_active(contract_id,day)
    var scheduled := _employment.is_scheduled(contract_id,day)
    var result := {"contract_id":contract_id,"resident_id":id,"day":day,"active":active,"scheduled":scheduled,
        "planned_minutes":0,"source":"routine_prevue","suppress_legacy_work_income":active}
    if not scheduled:
        _ok()
        return result
    var window_start: int = day*DAY+c.shift_start
    var window_end: int = window_start+c.shift_duration
    var minutes := 0
    for source_day in range(day-1,day+2):
        var blocks := _simulation._schedule(id,source_day)
        var next_blocks := _simulation._schedule(id,source_day+1)
        if blocks.is_empty() or next_blocks.is_empty():
            _fail("Routine quotidienne incomplète.")
            return {}
        var shift := _simulation._shift(id,source_day)
        var next_shift := _simulation._shift(id,source_day+1)
        for i in blocks.size():
            var block: Dictionary = blocks[i]
            if block.activite not in WORK or block.lieu!="travail":
                continue
            var start: int = source_day*DAY+int(block.debut)+shift
            var end: int = source_day*DAY+int(blocks[i+1].debut)+shift if i+1<blocks.size() else (source_day+1)*DAY+int(next_blocks[0].debut)+next_shift
            minutes += maxi(0,mini(window_end,end)-maxi(window_start,start))
    result.planned_minutes = mini(minutes,int(c.shift_duration))
    _ok()
    return result

## Option de simulation explicitement planifiée : crée une présence estimée
## seulement pour un jour clos et un contrat signé. Par défaut OFF pour
## éviter que le revenu historique et la créance contractuelle coexistent.
## Le coordinateur futur devra confirmer l'exclusion de l'ancien salaire
## puis comparer les observations physiques disponibles avant d'appeler.
## Aucun débit, aucun crédit, aucune confirmation de paiement ici.
func record_planned_closed_day(contract_id: Variant,day: Variant,minute: Variant,legacy_income_disabled: bool = false) -> bool:
    if not legacy_income_disabled:
        return _fail("Le revenu de travail historique doit être exclu avant cette option.")
    if not W._whole_number(day,Employment.MAX_DAY) or not W._whole_number(minute,(Employment.MAX_DAY+1)*DAY) or minute<(day+1)*DAY:
        return _fail("Journée pas encore close.")
    var plan := planned_presence(contract_id,day)
    if plan.is_empty() or not plan.scheduled:
        return _fail("Pas de poste signé prévu ce jour.")
    if not _employment.record_work(contract_id,day,plan.planned_minutes):
        return _fail(_employment.last_error)
    return _ok()
