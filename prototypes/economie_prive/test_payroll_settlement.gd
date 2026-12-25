extends SceneTree
const W = preload("res://wallet.gd")
const Employment = preload("res://employment_contracts.gd")
const Settlement = preload("res://payroll_settlement.gd")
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
    var e := Employment.new()
    var boss := W.new()
    var staff := W.new()
    var s := Settlement.new()
    boss.configure({"cash":0,"bank":5000,"mobile":0})
    staff.configure({"cash":0,"bank":0,"mobile":100})
    var wallets := {"boss":boss,"staff":staff}
    check(e.hire("c1","staff","boss",25,0) and e.record_work("c1",0,480),"paie contractuelle due")
    var id := Employment.payroll_id("c1",0)
    var amount: int = e.payroll_status(id).amount
    var total := boss.total()+staff.total()
    check(s.settle(e,id,wallets,"bank","mobile") and staff.balance("mobile")==100+amount and boss.balance("bank")==5000-amount and e.payroll_status(id).paid,"débit employeur et crédit employé cohérents")
    check(boss.total()+staff.total()==total,"pas de création monétaire")
    var a := boss.snapshot()
    var b := staff.snapshot()
    var c := e.snapshot()
    check(s.settle(e,id,wallets,"bank","mobile") and boss.snapshot()==a and staff.snapshot()==b and e.snapshot()==c,"paie idempotente")
    check(not s.settle(e,id,wallets,"cash","mobile") and boss.snapshot()==a and staff.snapshot()==b,"changement du compte refusé")
    check(e.record_work("c1",1,480),"deuxième journée travaillée")
    var id2 := Employment.payroll_id("c1",1)
    c = e.snapshot()
    check(not s.settle(e,id2,wallets) and boss.snapshot()==a and staff.snapshot()==b and e.snapshot()==c and not e.payroll_status(id2).paid,"fonds insuffisants, créance préservée")
    check(not s.settle(e,id2,{"boss":boss,"staff":boss}) and e.snapshot()==c,"auto-paiement refusé")
    var br := W.new()
    var sr := W.new()
    var er := Employment.new()
    check(br.restore(JSON.parse_string(JSON.stringify(a))) and sr.restore(JSON.parse_string(JSON.stringify(b))) and er.restore(JSON.parse_string(JSON.stringify(c))),"restauration des trois journaux")
    check(s.settle(er,id,{"boss":br,"staff":sr},"bank","mobile") and br.snapshot()==a and sr.snapshot()==b and er.snapshot()==c,"rejeu après sauvegarde")
    # Une confirmation seule ou un seul mouvement n'est pas considérée payée.
    var p := W.new()
    var q := W.new()
    p.configure({"cash":0,"bank":5000,"mobile":0})
    q.configure({"cash":0,"bank":0,"mobile":0})
    check(not s.settle(er,id,{"boss":p,"staff":q},"bank","mobile") and p.balance("bank")==5000,"confirmation sans mouvements refusée")
    check(p.pay(id2,"bank",amount) and not s.settle(er,id2,{"boss":p,"staff":q}),"débit orphelin détecté")
    print("BILAN REGLEMENT PAIE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
