extends SceneTree
const Simulation = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
const Adapter = preload("res://resident_economy_adapter.gd")
const Rules = preload("res://reglages/economie_habitants.gd")
const Tarifs = preload("res://reglages/tarifs.gd")
var passed := 0
var failed := 0
func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    var sim := Simulation.new()
    check(sim.setup(600,2712),"population commune de 600 habitants")
    var price := Pricing.new()
    price.setup(sim)
    var adapter := Adapter.new()
    check(adapter.setup(sim,price),"adaptateur sur la vraie population de la PR")
    var before := adapter.economy.snapshot()
    check(adapter.tick_to_minute(1439) and adapter.economy.snapshot()==before,"seuls les jours terminés sont comptabilisés")
    var start := Time.get_ticks_msec()
    check(adapter.tick_to_minute(1440) and adapter.economy.last_day()==0,"premier jour réel clôturé")
    var totals := adapter.economy.totals()
    check(totals.revenu_externe>0 and totals.achats_locaux+totals.depense_externe>0,"revenus et achats de la population réelle simulés")
    check(totals.cash==totals.initial+totals.revenu_externe-totals.depense_externe and totals.achats_locaux==totals.recettes_locales,"conservation comptable")
    var minors_ok := true
    var workers := 0
    var meal_quotes := 0
    var ride_quotes := 0
    var exact_price := true
    for p in sim.town.residents:
        if p.mineur:
            minors_ok = minors_ok and adapter.economy.account(p.id).cash==0
            continue
        var plan := adapter._plan(p.id,0)
        if plan.worked:
            workers += 1
        var q := adapter._quote(p.id,"repas",0)
        if not q.is_empty():
            meal_quotes += 1
            exact_price = exact_price and q.amount==price.fair_price(plan.meal.article,plan.meal.district,plan.meal.minute,q.seller)
        q = adapter._quote(p.id,"transport",0)
        if not q.is_empty():
            ride_quotes += 1
            exact_price = exact_price and q.amount==price.ride(plan.ride.mode,plan.ride.from,plan.ride.to,plan.ride.minute).prix
    check(minors_ok,"mineurs exclus des comptes")
    check(workers>0 and meal_quotes>0 and ride_quotes>0 and exact_price,"tarifs exacts du service Claude, repas et trajets issus des routines")
    print("Jour 0 : ",workers," travailleurs prévus, ",meal_quotes," devis repas, ",ride_quotes," devis transport")
    before = adapter.economy.snapshot()
    check(adapter.tick_to_minute(1440) and adapter.economy.snapshot()==before,"pas de double débit en boucle physique")
    var restored := Adapter.new()
    check(restored.restore(JSON.parse_string(JSON.stringify(before)),sim,price),"reprise de la population commune après JSON")
    check(adapter.tick_to_minute(7*1440) and restored.tick_to_minute(7*1440) and adapter.economy.snapshot()==restored.economy.snapshot(),"semaine autonome déterministe après restauration")
    print("Mesure isolée 600 habitants et routines + tarifs, deux simulations sur 7 jours : ",Time.get_ticks_msec()-start," ms")
    var cfg := Tarifs.defaults()
    cfg.niveau_general = 2.0
    var p2 := Pricing.new()
    p2.setup(sim,cfg)
    var changed := Adapter.new()
    check(changed.setup(sim,p2),"tarifs modifiables depuis F2")
    check(changed.tick_to_minute(1440),"jour validé avec tarifs modifiés")
    check(changed.economy.totals().depense_externe!=totals.depense_externe or changed.economy.totals().achats_locaux!=totals.achats_locaux,"effet économique du changement de prix sans duplication de tarif")
    print("BILAN ADAPTATEUR RESIDENTS : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
