extends SceneTree
## Tests autonomes du règlement tripartite commercial.
const W = preload("res://wallet.gd")
const Employment = preload("res://employment_contracts.gd")
const Business = preload("res://business_ledger.gd")
const Settlement = preload("res://business_payroll.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func fixture(initial: int = 10000, bank: int = 0, target_day: int = 0, costs: int = 500) -> Dictionary:
    var e := Employment.new()
    var business := Business.new()
    var employee := W.new()
    var s := Settlement.new()
    var settings := {"capital_depart":initial,"frais_jour":costs}
    var contract_id := "c1"
    if not (business.start_new(settings,target_day) and employee.configure({"cash":0,"bank":bank,"mobile":100})
        and e.hire(contract_id,"staff","shop",25,target_day) and e.record_work(contract_id,target_day,480)):
        push_error("Échec des préconditions du scénario de paie")
    return {"e":e,"shop":business,"staff":employee,"s":s,"id":Employment.payroll_id(contract_id,target_day),"day":target_day}

func states(f: Dictionary) -> Array:
    return [f.shop.snapshot(),f.staff.snapshot(),f.e.snapshot()]

func settle(f: Dictionary,destination: Variant = "bank") -> bool:
    return f.s.settle(f.e,f.id,{"shop":f.shop},{"staff":f.staff},destination)

func json_copy(value: Variant) -> Variant:
    return JSON.parse_string(JSON.stringify(value))

func run_main() -> void:
    var f := fixture()
    var before := states(f)
    check(not settle(f) and states(f)==before and not f.e.payroll_status(f.id).paid,"jour non clôturé : aucun débit, crédit ou acquittement")
    check(f.shop.close_day(f.day),"clôture commerciale préalable")
    var due: Dictionary = f.e.payroll_status(f.id)
    var total: int = f.shop.cash()+f.staff.total()
    var capital: int = f.shop.capital_net()
    var profit: int = f.shop.profit()
    check(due.amount==3000 and settle(f,"mobile"),"paie contractuelle intégrale depuis la caisse")
    check(f.shop.cash()==6500 and f.staff.balance("mobile")==3100 and f.staff.balance("bank")==0,"caisse et bon compte employé mis à jour")
    check(f.e.payroll_status(f.id).paid and f.e.pending_payroll().is_empty(),"créance acquittée une fois")
    check(f.shop.cash()+f.staff.total()==total,"conservation des fonds entre caisse et portefeuille")
    check(f.shop.profit()==profit-due.amount and f.shop.report().payroll==due.amount,"charge salariale distincte réduit le résultat")
    check(f.shop.report().overhead==500 and f.shop.report().revenue==0 and f.shop.report().cogs==0 and f.shop.capital_net()==capital,"aucune vente, frais ni apport fictifs")
    check(f.shop.transaction(f.id)==Settlement.expected_charge(due) and f.staff.transaction(f.id)==Settlement.expected_credit(due,"mobile"),"appariement exact des mouvements")
    before = states(f)
    check(settle(f,"mobile") and states(f)==before,"rejeu idempotent sans nouvelle charge")
    check(not settle(f,"bank") and states(f)==before,"destination différente refusée")
    check(not settle(f,7) and states(f)==before,"destination invalide refusée")
    var b := Business.new()
    var w := W.new()
    var e := Employment.new()
    check(b.restore(json_copy(before[0]),f.shop.settings()) and w.restore(json_copy(before[1])) and e.restore(json_copy(before[2]),f.e.settings()),"restauration JSON des trois journaux")
    check(f.s.settle(e,f.id,{"shop":b},{"staff":w},"mobile") and [b.snapshot(),w.snapshot(),e.snapshot()]==before,"rejeu après restauration JSON")

func run_rejections() -> void:
    var f := fixture(2000)
    check(f.shop.close_day(0),"caisse insuffisante : jour clôturé")
    var before := states(f)
    check(not settle(f) and states(f)==before and f.e.pending_payroll().size()==1,"fonds insuffisants : atomicité et créance maintenue")
    check(f.shop.contribute_capital("recap",2000) and settle(f) and f.e.payroll_status(f.id).paid,"créance réglée après rentrée de fonds")
    f = fixture(10000,W.MAX_BALANCE)
    check(f.shop.close_day(0),"plafond portefeuille : jour clôturé")
    before = states(f)
    check(not settle(f) and states(f)==before and not f.e.payroll_status(f.id).paid,"plafond destination : débit préparé non adopté")
    check(settle(f,"cash") and f.staff.balance("cash")==3000,"destination alternative choisie sans débit dupliqué")
    f = fixture(10000,0,9)
    check(f.shop.close_day(9) and settle(f) and f.e.payroll_status(f.id).paid,"ouverture commerciale en cours de campagne")
    f = fixture(1000,0,0,2000)
    check(f.shop.close_day(0) and f.shop.report().suspended,"suspension pour frais impayés")
    check(f.shop.contribute_capital("recap",2000) and settle(f) and f.shop.report().suspended and f.shop.cash()==0,"paiement dette salariale possible même suspendu")
    f = fixture()
    check(f.shop.close_day(0),"validation d'identités : jour clôturé")
    before = states(f)
    check(not f.s.settle(f.e,"not:a:payroll",{"shop":f.shop},{"staff":f.staff}) and states(f)==before,"identifiant inconnu refusé")
    check(not f.s.settle(null,f.id,{"shop":f.shop},{"staff":f.staff}) and states(f)==before,"contrats absents refusés")
    check(not f.s.settle(f.e,f.id,{"wrong":f.shop},{"staff":f.staff}) and states(f)==before,"caisse employeur absente refusée")
    check(not f.s.settle(f.e,f.id,{"shop":f.shop},{"wrong":f.staff}) and states(f)==before,"portefeuille employé absent refusé")
    check(not f.s.settle(f.e,f.id,{"shop":f.shop,"other":f.shop},{"staff":f.staff}) and states(f)==before,"alias de caisse refusé")
    check(not f.s.settle(f.e,f.id,{"shop":f.shop},{"staff":f.staff,"other":f.staff}) and states(f)==before,"alias de portefeuille refusé")
    var other := W.new()
    check(other.earn(f.id,"bank",3000) and not f.s.settle(f.e,f.id,{"shop":f.shop},{"staff":f.staff,"other":other}) and states(f)==before,"crédit attribué ailleurs refusé")
    var other_shop := Business.new()
    check(other_shop.start_new() and other_shop.close_day(0) and other_shop.pay_salary(f.id,"staff",3000,0)
        and not f.s.settle(f.e,f.id,{"shop":f.shop,"other":other_shop},{"staff":f.staff}) and states(f)==before,"charge attribuée ailleurs refusée")

func run_inconsistent_states() -> void:
    var f := fixture()
    check(f.shop.close_day(0),"état désynchronisé : jour clôturé")
    check(f.shop.pay_salary(f.id,"staff",3000,0),"charge isolée injectée")
    var before := states(f)
    check(not settle(f) and states(f)==before and not f.e.payroll_status(f.id).paid,"débit orphelin : refus plutôt que création d'argent")
    check(f.staff.earn(f.id,"bank",3000),"contre-écriture correspondante injectée")
    var financial_before := [f.shop.snapshot(),f.staff.snapshot()]
    check(settle(f) and f.e.payroll_status(f.id).paid and [f.shop.snapshot(),f.staff.snapshot()]==financial_before,"double écriture déjà prouvée : acquittement seul, sans réexécution")
    f = fixture()
    check(f.shop.close_day(0) and f.staff.earn(f.id,"bank",3000),"crédit isolé injecté")
    before = states(f)
    check(not settle(f) and states(f)==before,"crédit orphelin : rejet atomique")
    f = fixture()
    check(f.shop.close_day(0) and f.e.acknowledge_payment(f.id,3000),"confirmation isolée injectée")
    before = states(f)
    check(not settle(f) and states(f)==before,"confirmation sans mouvements : rejet atomique")
    f = fixture()
    check(f.shop.close_day(0) and f.shop.pay_salary(f.id,"intrus",3000,0) and f.staff.earn(f.id,"bank",3000),"charge et crédit incompatibles injectés")
    before = states(f)
    check(not settle(f) and states(f)==before,"employé ne correspondant pas à la créance : rejet tripartite")
    f = fixture()
    check(f.shop.close_day(0) and f.shop.pay_salary(f.id,"staff",2999,0) and f.staff.earn(f.id,"bank",3000),"montants incompatibles injectés")
    before = states(f)
    check(not settle(f) and states(f)==before,"montant divergent : aucun acquittement automatique")
    f = fixture()
    check(f.shop.close_day(0) and f.shop.contribute_capital(f.id,3000) and f.staff.earn(f.id,"bank",3000),"collision d'identifiant non salarial injectée")
    before = states(f)
    check(not settle(f) and states(f)==before,"apport non salarial non accepté comme paie")

func _initialize() -> void:
    run_main()
    run_rejections()
    run_inconsistent_states()
    print("BILAN PAIE COMMERCIALE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
