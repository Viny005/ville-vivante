extends SceneTree
## Audit complémentaire des frontières des API, sans modifier les modules.
## Les observations reproductibles connues ne sont pas comptées comme
## contrôles réussis. Une observation qui disparaît est annoncée corrigée.
const B = preload("res://business_ledger.gd")
const BR = preload("res://reglages/commerces.gd")
const W = preload("res://wallet.gd")
const P = preload("res://business_purchase.gd")
const R = preload("res://resident_economy.gd")
const RR = preload("res://reglages/economie_habitants.gd")
var passed := 0
var failed := 0
var gaps := 0
var resolved := 0

func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
        print("OK • ",label)
    else:
        failed += 1
        push_error(label)

func observe(problem: bool,label: String) -> void:
    if problem:
        gaps += 1
        print("LIMITE REPRODUITE • ",label)
    else:
        resolved += 1
        print("LIMITE NON REPRODUITE • ",label)

func population() -> Array:
    return [
        {"id":5,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"},
        {"id":9,"mineur":false,"niveau":2,"metier":"vendeuse_beignets","quartier":"akwa"},
        {"id":11,"mineur":true,"niveau":1,"metier":"eleve","quartier":"akwa"}]

func worked(_id: int,_day: int) -> Dictionary:
    return {"worked":true,"commute":false}

func meal(id: int,category: String,_day: int) -> Dictionary:
    return {"seller":9,"amount":250} if id==5 and category=="repas" else {}

func malformed_second_day(id: int,category: String,day: int) -> Dictionary:
    return {"seller":9,"amount":"250"} if day==1 and id==5 and category=="repas" else meal(id,category,day)

func resident_checks() -> void:
    var r := R.new()
    var c := RR.defaults()
    check(r.start_new(population(),c), "audit comptes résidents initialisés")
    var reversed := population()
    reversed.reverse()
    var baseline := R.new()
    check(baseline.start_new(reversed,c),"population réordonnée initialisée")
    check(baseline.advance_through(2,worked,meal),"référence de trois jours")
    check(not r.advance_through(2,worked,malformed_second_day) and r.last_day()==0,"échec en cours de rattrapage : jours précédents préservés")
    var day_zero := R.new()
    check(day_zero.start_new(population(),c) and day_zero.advance_through(0,worked,meal) and r.snapshot()==day_zero.snapshot(),"jour invalide sans mutation partielle")
    check(r.advance_through(2,worked,meal) and r.snapshot()==baseline.snapshot(),"reprise déterministe malgré ordre des profils et devis invalide")
    var state := r.snapshot()
    var external := r.snapshot()
    external.accounts["5"].cash = 0
    var acc := r.account(5)
    acc.cash = 0
    check(r.snapshot()==state,"snapshots et comptes renvoyés sans alias")
    var bad_config := c.duplicate()
    bad_config.part_depense = -1
    check(not r.configure(bad_config) and r.snapshot()==state,"configuration F2 invalide atomique")
    var restored := R.new()
    check(restored.restore(JSON.parse_string(JSON.stringify(state)),population(),c) and restored.snapshot()==state,"JSON + profils réordonnables : reprise fidèle")
    var malformed := state.duplicate(true)
    malformed.accounts["5"].cash = true
    check(not restored.restore(malformed,population(),c) and restored.snapshot()==state,"booléen refusé à la place du solde")
    malformed = state.duplicate(true)
    malformed.profiles["5"].id = 9
    check(not restored.restore(malformed,population(),c) and restored.snapshot()==state,"association profil et identifiant protégée")
    malformed = state.duplicate(true)
    malformed.last_day = -1
    check(not restored.restore(malformed,population(),c) and restored.snapshot()==state,"cumuls incompatibles avec jour -1 : rejet atomique, pas de rejeu")
    # Une sauvegarde réellement neuve reste compatible avec l'ancien format.
    var virgin := R.new()
    var virgin_copy := R.new()
    check(virgin.start_new(population(),c) and virgin_copy.restore(JSON.parse_string(JSON.stringify(virgin.snapshot())),population(),c) and virgin_copy.snapshot()==virgin.snapshot(),"snapshot valide avant première clôture toujours compatible")

func accounting_ok(b: B) -> bool:
    var report := b.report()
    return report.assets==report.initial+report.profit and report.inventory_value+report.cogs==report.purchases and report.cash==report.initial-report.purchases+report.revenue-report.overhead

func business_checks() -> void:
    var b := B.new()
    var c := BR.defaults()
    c.capital_depart = 100000
    c.frais_jour = 10
    check(b.start_new(c),"commerce initialisé")
    var rnd := RandomNumberGenerator.new()
    rnd.seed = 318127
    var stable := true
    for i in 200:
        var item := "riz" if i%2==0 else "huile"
        var qty := rnd.randi_range(1,10)
        var price := rnd.randi_range(1,110)
        var before := b.snapshot()
        var accepted := b.buy_stock("stock:%d"%i,item,qty,price) if rnd.randi_range(0,1)==0 else b.sell("sale:%d"%i,item,qty,price)
        if not accepted and before!=b.snapshot():
            stable = false
        if not accounting_ok(b):
            stable = false
    check(stable,"200 mouvements déterministes : conservation comptable et atomicité des rejets")
    check(b.close_day(0) and accounting_ok(b),"clôture et conservation")
    var snapshot_copy := b.snapshot()
    var report_copy := b.report()
    report_copy.inventory.clear()
    check(b.snapshot()==snapshot_copy,"rapport renvoyé sans alias")
    var fresh := B.new()
    check(fresh.restore(JSON.parse_string(JSON.stringify(snapshot_copy)),c) and fresh.snapshot()==snapshot_copy and accounting_ok(fresh),"rejeu JSON des 200 mouvements")
    var invalid := c.duplicate()
    invalid.stock_max = 1
    check(not b.configure(invalid) and b.snapshot()==snapshot_copy and b.settings()==c,"F2 incohérent ne modifie ni état ni paramètres")
    var tampered := snapshot_copy.duplicate(true)
    tampered.state.cash = true
    check(not fresh.restore(tampered,c) and fresh.snapshot()==snapshot_copy,"commerce refuse un type booléen dans la caisse")
    var upper := B.new()
    var stock_rules := c.duplicate()
    stock_rules.stock_max = 100
    check(upper.start_new(stock_rules) and upper.buy_stock("lot","riz",90,1),"stock acquis sous ancienne configuration")
    stock_rules.stock_max = 30
    check(upper.configure(stock_rules) and upper.stock("riz").qty==90,"abaissement du plafond conserve l'inventaire historique")
    var old := upper.snapshot()
    var recreated := B.new()
    check(recreated.restore(JSON.parse_string(JSON.stringify(old)),stock_rules) and recreated.stock("riz").qty==90,"reprise stock supérieur au nouveau plafond F2")
    check(not recreated.buy_stock("too_many","riz",1,1) and recreated.snapshot()==old,"le plafond s'applique aux acquisitions futures")
    check(recreated.sell("sell","riz",65,2) and recreated.buy_stock("new_stock","riz",5,1) and accounting_ok(recreated),"retour sous plafond permet nouvel achat")
    # Un journal comptablement cohérent ne peut pas usurper un ID réservé
    # au réapprovisionnement automatique.
    var reserve := B.new()
    check(reserve.start_new(c) and reserve.buy_stock("manual","riz",1,100) and reserve.sell("manual_sale","riz",1,200),"préparation contrôle namespace")
    var safe := reserve.snapshot()
    var renamed := safe.duplicate(true)
    renamed.journal[1].id = "restock:0:riz"
    check(not reserve.restore(renamed,c) and reserve.snapshot()==safe,"namespace restock: réservé aux approvisionnements au replay JSON")
    renamed = safe.duplicate(true)
    renamed.journal[0].id = "restock:1:riz"
    check(not reserve.restore(renamed,c) and reserve.snapshot()==safe,"approvisionnement automatique avec mauvais jour rejeté")
    renamed = safe.duplicate(true)
    renamed.journal[0].id = "restock:0:huile"
    check(not reserve.restore(renamed,c) and reserve.snapshot()==safe,"approvisionnement automatique avec mauvais article rejeté")
    check(reserve.restock_due(0,800,"riz",200) and reserve.stock("riz").qty==c.stock_cible,"commande automatique légitime non bloquée")
    var reprise := B.new()
    safe = reserve.snapshot()
    check(reprise.restore(JSON.parse_string(JSON.stringify(safe)),c) and reprise.snapshot()==safe and reprise.restock_due(0,900,"riz",200) and reprise.snapshot()==safe,"ancien format valide : approvisionnement automatique rejoué sans duplication")
    ## Un entrepreneur doit pouvoir créer un commerce au milieu de la campagne.
    var late := B.new()
    check(late.start_new(c,10),"commerce neuf avec origine mondiale jour 10")
    check(late.report().last_day==9 and late.close_day(10),"clôture d'un commerce fondé en cours de campagne")
    var late_restore := B.new()
    check(late_restore.restore(late.snapshot(),c) and late_restore.report().first_day==10 and late_restore.close_day(11),"origine persistée et progression après restauration")

func purchase_checks() -> void:
    var w := W.new()
    var b := B.new()
    var p := P.new()
    check(w.configure({"cash":0,"bank":1000,"mobile":0}) and b.start_new({"capital_depart":1000}) and b.buy_stock("init","riz",5,100),"achat bancaire : initialisation")
    var before_total := w.total()+b.cash()
    check(p.purchase(w,b,"shop1:client1:001","riz",2,300,"bank") and w.balance("bank")==400 and w.balance("cash")==0 and w.total()+b.cash()==before_total,"paiement bancaire : conservation des caisses")
    var before_wallet := w.snapshot()
    var before_business := b.snapshot()
    check(not p.purchase(w,b,"shop1:client1:001","riz",2,300,"cash") and w.snapshot()==before_wallet and b.snapshot()==before_business,"même commande inaccessible depuis un autre compte")
    check(not p.purchase(w,b,"shop1:client1:002","riz",2,300,"bank") and w.snapshot()==before_wallet and b.snapshot()==before_business,"fonds insuffisants par compte, même avec stock")
    var stale := W.new()
    check(stale.restore(before_wallet),"snapshot portefeuille chargé")
    var no_sale := B.new()
    check(no_sale.start_new({"capital_depart":1000}) and no_sale.buy_stock("init","riz",5,100),"snapshot commerce avant vente reconstruit")
    check(not p.purchase(stale,no_sale,"shop1:client1:001","riz",2,300,"bank") and no_sale.stock("riz").qty==5 and stale.snapshot()==before_wallet,"restauration asymétrique détectée sans débit/vente supplémentaire")

func _initialize() -> void:
    resident_checks()
    business_checks()
    purchase_checks()
    print("BILAN AUDIT ECONOMIE : ",passed," réussis / ",failed," échecs inattendus / ",gaps," limites reproduites / ",resolved," limites non reproduites")
    quit(1 if failed>0 else 0)
