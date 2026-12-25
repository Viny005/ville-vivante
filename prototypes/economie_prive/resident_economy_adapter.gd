extends RefCounted
## Relie le domaine comptable aux routines/prix de la branche commune sans
## modifier la simulation de Claude. Prototype journalier : présence prévue
## au travail, un repas payé prévu, un trajet payant aller (retour à compléter).
const Economy = preload("res://resident_economy.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
const WORK := ["vendre","vendre_nourriture","braiser","decharger","conduire_moto","conduire_taxi","attendre_client","tenir_callbox","coiffer","reparer","porter_charges","travail_bureau","guichet","enseigner","soigner","garder","coudre","ouvrir_boutique","tenir_boutique","servir","pecher","maconner"]
const DAY := 1440
var sim: Simulation
var prices: Pricing
var economy := Economy.new()
var _sellers := {}
var _plans := {}
var _plan_day := -1

func setup(simulation: Simulation, pricing: Pricing, settings: Dictionary = {}, first_day: int = 0) -> bool:
    if simulation==null or pricing==null or pricing.sim!=simulation:
        return false
    if not economy.start_new(simulation.town.residents,settings,first_day):
        return false
    sim = simulation
    prices = pricing
    _index_sellers()
    return true

func restore(state: Dictionary, simulation: Simulation, pricing: Pricing, settings: Dictionary = {}) -> bool:
    if simulation==null or pricing==null or pricing.sim!=simulation:
        return false
    if not economy.restore(state,simulation.town.residents,settings):
        return false
    sim = simulation
    prices = pricing
    _index_sellers()
    return true

func _index_sellers() -> void:
    _sellers.clear()
    _plans.clear()
    _plan_day = -1
    for p in sim.town.residents:
        if p.mineur:
            continue
        var district: String = p.travail.get_slice("/",0)
        # Exact article vendeur : ne pas créditer un commerçant au hasard.
        if p.metier in ["vendeuse_beignets","poisson_braise"]:
            _sellers.get_or_add("repas/"+district,[]).append(p.id)
        elif p.metier in ["taxi","mototaxi"]:
            _sellers.get_or_add(p.metier+"/"+district,[]).append(p.id)

## Le jour courant n'est pas encore clos : le bilan du jour précédent est seul
## comptabilisé. L'appel répété à chaque frame est sans effet si déjà à jour.
func tick_to_minute(minute: int) -> bool:
    if sim==null or minute<0:
        return false
    var completed := floori(float(minute)/DAY)-1
    if completed<0:
        return true
    if completed<economy.last_day():
        return false
    return economy.advance_through(completed,_activity,_quote)

func _plan(id: int, day: int) -> Dictionary:
    if _plan_day!=day:
        _plans.clear()
        _plan_day = day
    if _plans.has(id):
        return _plans[id]
    var p := sim.resident(id)
    var plan := {"worked":false,"commute":false,"meal":{},"ride":{}}
    # API interne de la simulation actuelle ; futur point d'intégration à
    # stabiliser publiquement si Claude change son moteur de routines.
    for block in sim._schedule(id,day):
        if block.activite in WORK:
            plan.worked = true
        if plan.ride.is_empty() and block.lieu=="travail" and (block.activite in WORK or block.activite=="etudier"):
            var from: String = p.quartier
            var to: String = p.travail.get_slice("/",0)
            var mode: String = sim.travel_mode(id,p.domicile,p.travail)
            var paid: String = {"mototaxi":"moto","taxi":"taxi_ramassage","bus":"bus"}.get(mode,"")
            # Les conducteurs de leurs propres véhicules ne se paient pas un taxi.
            if from!=to and not paid.is_empty() and p.metier not in ["mototaxi","taxi"]:
                plan.commute = true
                plan.ride = {"from":from,"to":to,"mode":paid,"minute":day*DAY+int(block.debut)}
        if plan.meal.is_empty() and block.activite in ["manger_dehors","manger_poisson"]:
            var location: String = sim._place(id,block.lieu)
            var district := location.get_slice("/",0)
            if sim.town.routines.quartiers.has(district):
                plan.meal = {"district":district,"article":"poisson_braise" if block.activite=="manger_poisson" else "plat_rue","minute":day*DAY+int(block.debut)}
    _plans[id] = plan
    return plan

func _activity(id: int, day: int) -> Dictionary:
    var plan := _plan(id,day)
    return {"worked":plan.worked,"commute":plan.commute}

func _select_seller(id: int, group: String, minute: int, wanted: Array) -> int:
    var candidates: Array = _sellers.get(group,[])
    if candidates.is_empty():
        return -1
    var start := posmod(id+minute,candidates.size())
    for i in candidates.size():
        var candidate: int = candidates[(start+i)%candidates.size()]
        if candidate==id:
            continue
        var state := sim.state_at(candidate,minute)
        if state.get("activite") in wanted and str(state.get("lieu","")).get_slice("/",0)==group.get_slice("/",1):
            return candidate
    return -1

func _quote(id: int, category: String, day: int) -> Dictionary:
    var plan := _plan(id,day)
    if category=="repas" and not plan.meal.is_empty():
        var m: Dictionary = plan.meal
        var action := "braiser" if m.article=="poisson_braise" else "vendre_nourriture"
        var seller := _select_seller(id,"repas/"+m.district,m.minute,[action])
        var price := prices.fair_price(m.article,m.district,m.minute,seller)
        return {"seller":seller,"amount":price} if price>0 else {}
    if category=="transport" and not plan.ride.is_empty():
        var r: Dictionary = plan.ride
        var seller := -1
        if r.mode=="taxi_ramassage":
            seller = _select_seller(id,"taxi/"+r.from,r.minute,["conduire_taxi","attendre_client"])
        elif r.mode=="moto":
            seller = _select_seller(id,"mototaxi/"+r.from,r.minute,["conduire_moto","attendre_client"])
        var trip := prices.ride(r.mode,r.from,r.to,r.minute)
        var price: int = trip.get("prix",0)
        return {"seller":seller,"amount":price} if price>0 else {}
    return {}
