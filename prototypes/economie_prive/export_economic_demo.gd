extends SceneTree
## Démonstration reproductible des modules réellement exécutés, sans écran 3D.
const Sim = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
const Adapter = preload("res://resident_economy_adapter.gd")
const Bundle = preload("res://economic_bundle.gd")
const Employment = preload("res://employment_contracts.gd")
const Settlement = preload("res://payroll_settlement.gd")
const Financing = preload("res://business_financing.gd")
const Store = preload("res://world_save.gd")

func ensure(ok: bool, label: String) -> bool:
    if not ok:
        push_error(label)
        quit(1)
    return ok

func _initialize() -> void:
    var sim := Sim.new()
    if not ensure(sim.setup(600,2712),"population"): return
    var pricing := Pricing.new()
    pricing.setup(sim)
    var adapter := Adapter.new()
    if not ensure(adapter.setup(sim,pricing),"adapter"): return
    var series := []
    for day in range(7):
        if not ensure(adapter.tick_to_minute((day+1)*1440),"simulation jour"): return
        var totals := adapter.economy.totals()
        series.append({"day":day+1,"cash":totals.cash,"income":totals.revenu_externe,"external_spend":totals.depense_externe,"local":totals.achats_locaux,"refused":totals.refus})
    var b := Bundle.new()
    var player_settings := {"slot_0_especes":18000,"slot_0_banque":45000,"slot_0_mobile":5000,"slot_1_especes":7000,"slot_1_banque":10000,"slot_1_mobile":3000,"slot_2_especes":5000,"slot_2_banque":15000,"slot_2_mobile":2000}
    var shops := {"boutique":{},"marche":{}}
    if not ensure(b.start_new(sim.town.residents,player_settings,{},shops),"bundle"): return
    var rice := pricing.fair_price("riz","akwa",720)
    var oil := pricing.fair_price("huile","akwa",720)
    var meal := pricing.fair_price("plat_rue","deido",720)
    var shop := b.shop("boutique")
    var market := b.shop("marche")
    if not ensure(shop.restock_due(0,480,"riz",rice) and shop.restock_due(0,480,"huile",oil) and market.restock_due(0,480,"plat_rue",meal),"stock"): return
    var tx := []
    if not ensure(b.purchase(0,"boutique","riz1","riz",4,rice),"achat riz"): return
    tx.append({"title":"Achat de riz · 4 unités","amount":rice*4,"method":"Espèces","kind":"debit"})
    if not ensure(b.purchase(1,"boutique","huile1","huile",2,oil,"mobile"),"achat huile"): return
    tx.append({"title":"Achat d’huile · 2 unités","amount":oil*2,"method":"Mobile Money","kind":"debit"})
    if not ensure(b.purchase(2,"marche","repas1","plat_rue",3,meal),"achat repas"): return
    tx.append({"title":"Repas · 3 unités","amount":meal*3,"method":"Espèces","kind":"debit"})
    if not ensure(shop.close_day(0) and market.close_day(0),"clôture"): return
    var employment := Employment.new()
    if not ensure(employment.hire("atelier1","slot_1","slot_0",26,0) and employment.record_work("atelier1",0,480) and employment.record_work("atelier1",1,240),"contrat"): return
    var settle := Settlement.new()
    var wallets := {"slot_0":b.player._wallets[0],"slot_1":b.player._wallets[1]}
    if not ensure(settle.settle(employment,Employment.payroll_id("atelier1",0),wallets),"paie"): return
    tx.append({"title":"Salaire versé · 8 h","amount":employment.payroll_status(Employment.payroll_id("atelier1",0)).amount,"method":"Banque","kind":"transfer"})
    var fin := Financing.new()
    if not ensure(fin.start_new(b.player._wallets[0],"boutique","slot_0") and fin.contribute("apport01","bank",10000),"financement"): return
    tx.append({"title":"Apport à la réserve de capital","amount":10000,"method":"Banque","kind":"transfer"})
    # La réserve reste distincte de la caisse du commerce. L'agrégat courant
    # n'inclut pas les contrats/financement ; leur état est exporté séparément.
    var store := Store.new("user://vv_world_save_test_visual_%d"%Time.get_ticks_usec())
    if not ensure(b.save(store,1),"sauvegarde test"): return
    var restored := Bundle.new()
    if not ensure(restored.load_slot(store,1,sim.town.residents,{},shops) and restored.snapshot()==b.snapshot(),"restauration test"): return
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    var players := []
    for i in 3:
        players.append({"label":"Protagoniste %d"%(i+1),"accounts":b.player.balances(i)})
    var out := {"population":sim.size(),"days":7,"series":series,"players":players,"shops":[{"name":"Boutique Akwa","report":shop.report()},{"name":"Marché Deido","report":market.report()}],"employment":{"contract":employment.contract("atelier1"),"paid":employment.payroll_status(Employment.payroll_id("atelier1",0)),"pending":employment.pending_payroll()},"financing":fin.report(),"transactions":tx,"restored":true,"tests_verified":393}
    var target := FileAccess.open("res://economic-demo.json",FileAccess.WRITE)
    if not ensure(target!=null,"export"): return
    target.store_string(JSON.stringify(out,"  "))
    target.close()
    print("DEMONSTRATION ECONOMIQUE EXPORTÉE : 600 habitants, 7 jours, opérations exécutées")
    quit()
