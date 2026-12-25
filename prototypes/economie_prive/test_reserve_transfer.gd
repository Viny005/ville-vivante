extends SceneTree
const W = preload("res://wallet.gd")
const F = preload("res://business_financing.gd")
const B = preload("res://business_ledger.gd")
const T = preload("res://reserve_transfer.gd")
const Store = preload("res://world_save.gd")
var passed := 0
var failed := 0

func check(ok: bool,label: String) -> void:
    if ok:
        passed += 1
        print("OK • ",label)
    else:
        failed += 1
        push_error(label)

func json_copy(value: Variant) -> Variant:
    return JSON.parse_string(JSON.stringify(value))

func _initialize() -> void:
    var w := W.new()
    var f := F.new()
    var b := B.new()
    var t := T.new()
    var bc := {"capital_depart":500,"frais_jour":0}
    var fc := {"plafond_reserve":5000,"plafond_operation":3000,"retraits_autorises":true}
    check(w.configure({"cash":2000,"bank":W.MAX_BALANCE,"mobile":0}) and f.start_new(w,"shop1","owner",fc) and b.start_new(bc),"initialisation séparée, compte banque saturé")
    var businesses := {"shop1":b}
    var total := w.total()+f.reserve()+b.cash()
    check(f.contribute("a1","cash",1500) and f.reserve()==1500 and f.snapshot().version==1,"réserve financée par portefeuille, ancien format compatible")
    var wallet_before := w.snapshot()
    check(t.mobilize(f,businesses,"m1",1200) and f.reserve()==300 and b.cash()==1700 and w.snapshot()==wallet_before,"réserve vers caisse sans mouvement de portefeuille")
    check(w.total()+f.reserve()+b.cash()==total and b.capital_net()==1700 and b.profit()==0 and b.report().revenue==0,"conservation et capital, pas de revenu ni bénéfice fictif")
    check(b.transaction("res:shop1:owner:m1")=={"id":"res:shop1:owner:m1","kind":"capital_in","item":"","qty":0,"unit":1200,"day":-1},"journal commercial identifiable")
    check(f.snapshot().version==2 and f.snapshot().journal[1]=={"order":"m1","kind":"to_business","account":"","amount":1200},"nouveau format de journal")
    var before_f := f.snapshot()
    var before_b := b.snapshot()
    check(t.mobilize(f,businesses,"m1",1200) and f.snapshot()==before_f and b.snapshot()==before_b and w.snapshot()==wallet_before,"rejeu exact sans double crédit")
    check(not t.mobilize(f,businesses,"m1",1100) and not t.return_to_reserve(f,businesses,"m1",1200) and not f.contribute("m1","cash",1) and not t.mobilize(f,businesses,"a1",1) and f.snapshot()==before_f and b.snapshot()==before_b,"identifiant unique partagé par les quatre sortes de mouvements")
    check(not t.mobilize(f,businesses,"m2",301) and f.snapshot()==before_f and b.snapshot()==before_b,"réserve insuffisante")
    check(not t.mobilize(f,businesses,"zero",0) and not t.mobilize(f,businesses,"negative",-1) and not t.mobilize(f,businesses,"float",1.0) and not t.mobilize(f,businesses,"bool",true) and not t.mobilize(f,businesses,"bad:id",1) and f.snapshot()==before_f,"rejet entrées invalides")
    check(not t.mobilize(f,{},"none",1) and not t.mobilize(f,{"shop1":b,"alias":b},"alias",1) and f.snapshot()==before_f,"registre absent ou alias refusé")
    var other := B.new()
    other.start_new(bc)
    check(not t.mobilize(f,{"shop1":other},"wrong",1) and other.cash()==500 and f.snapshot()==before_f,"caisse historique liée, impossible de la remplacer à l'exécution")
    check(t.return_to_reserve(f,businesses,"r1",400) and b.cash()==1300 and f.reserve()==700 and w.snapshot()==wallet_before and w.total()+f.reserve()+b.cash()==total,"caisse vers réserve sans portefeuille intermédiaire")
    check(b.transaction("res:shop1:owner:r1").kind=="capital_out" and b.capital_net()==1300 and b.profit()==0 and b.report().revenue==0,"retour de capital sans frais ni revenu fictif")
    check(f.report().reserve==f.report().apports-f.report().retraits-f.report().transferts_vers_caisse+f.report().transferts_depuis_caisse,"rapport des quatre flux de capital")
    check(f.withdraw("own_r","cash",100) and f.reserve()==600 and w.total()+f.reserve()+b.cash()==total,"retrait propriétaire après mouvements directs")
    var before_w := w.snapshot()
    before_f = f.snapshot()
    before_b = b.snapshot()
    check(not t.return_to_reserve(f,businesses,"too_big",1301) and f.snapshot()==before_f and b.snapshot()==before_b and w.snapshot()==before_w,"caisse insuffisante")
    var new_rules := {"plafond_reserve":100,"plafond_operation":100,"retraits_autorises":false}
    check(f.configure(new_rules) and t.mobilize(f,businesses,"m1",1200) and t.return_to_reserve(f,businesses,"r1",400) and f.snapshot()==before_f and b.snapshot()==before_b,"F2 restrictif : rejeu historique reste idempotent")
    check(not t.mobilize(f,businesses,"blocked",1) and not t.return_to_reserve(f,businesses,"overcap",1) and f.snapshot()==before_f and b.snapshot()==before_b,"F2 : mobilisation désactivée et plafond de réserve")
    check(f.configure({"plafond_reserve":5000,"plafond_operation":10}) and not t.mobilize(f,businesses,"operation",11) and not t.return_to_reserve(f,businesses,"operation",11) and f.snapshot()==before_f,"F2 : plafond par opération des deux directions")
    var w2 := W.new()
    var b2 := B.new()
    var f2 := F.new()
    check(w2.restore(json_copy(before_w)) and b2.restore(json_copy(before_b),bc) and f2.restore(json_copy(before_f),w2,"shop1","owner",fc,b2) and f2.snapshot()==before_f and b2.snapshot()==before_b,"relecture JSON coordonnée des trois journaux")
    check(t.return_to_reserve(f2,{"shop1":b2},"r1",400) and w2.snapshot()==before_w and b2.snapshot()==before_b and f2.snapshot()==before_f,"rejeu d'un retour après restauration")
    check(not F.new().restore(before_f,w2,"shop1","owner",fc) and not F.new().restore(before_f,w2,"shop1","owner",fc,other),"réserve v2 exige caisse correcte appariée")
    var modified := before_f.duplicate(true)
    modified.version = 1
    check(not f2.restore(modified,w2,"shop1","owner",fc,b2) and f2.snapshot()==before_f,"v1 ne peut pas usurper un transfert direct")
    modified = before_f.duplicate(true)
    modified.journal[1].amount += 1
    modified.reserve -= 1
    check(not f2.restore(modified,w2,"shop1","owner",fc,b2) and f2.snapshot()==before_f,"montant réserve falsifié malgré équilibre interne")
    modified = before_f.duplicate(true)
    modified.journal.remove_at(1)
    modified.reserve += 1200
    check(not f2.restore(modified,w2,"shop1","owner",fc,b2) and f2.snapshot()==before_f,"mouvement caisse orphelin détecté")
    check(b2.contribute_capital("res:shop1:owner:outside",1),"simulation écriture caisse externe")
    var corrupt_business := b2.snapshot()
    check(not t.mobilize(f2,{"shop1":b2},"extra",1) and not f2.withdraw("extra","cash",1) and b2.snapshot()==corrupt_business and f2.snapshot()==before_f and w2.snapshot()==before_w,"journaux désynchronisés : tous les nouveaux flux bloqués")
    var saturated := B.new()
    saturated.start_new({})
    saturated.contribute_capital("capital",B.MAX_MONEY-saturated.cash())
    var free_w := W.new()
    free_w.configure({"cash":100,"bank":0,"mobile":0})
    var free_f := F.new()
    check(free_f.start_new(free_w,"shop2","owner") and free_f.contribute("a","cash",100),"réserve d'une caisse maximale")
    var fb := free_f.snapshot()
    var sb := saturated.snapshot()
    check(not t.mobilize(free_f,{"shop2":saturated},"m",1) and free_f.snapshot()==fb and saturated.snapshot()==sb,"plafond grand livre : aucun débit de la réserve")
    var rich := B.new()
    rich.start_new({"capital_depart":1})
    rich.buy_stock("don","fruit",10,0)
    rich.sell("v","fruit",10,100)
    check(not t.return_to_reserve(free_f,{"shop2":rich},"profits",2) and free_f.snapshot()==fb and rich.cash()==1001,"retour limité au capital libéré, ne retire pas les bénéfices")
    var poor := B.new()
    poor.start_new({"capital_depart":1,"frais_jour":100})
    poor.close_day(0)
    check(t.mobilize(free_f,{"shop2":poor},"recap",100) and poor.cash()==101 and poor.report().suspended and free_f.reserve()==0,"recapitalisation de commerce suspendu")
    check(not t.return_to_reserve(free_f,{"shop2":poor},"blocked",1) and poor.cash()==101 and free_f.reserve()==0,"retrait de capital suspendu refusé")
    var store := Store.new("user://vv_world_save_test_reserve_transfer_%d"%Time.get_ticks_usec())
    check(store.save(1,{"wallet":before_w,"reserve":before_f,"business":before_b}),"sauvegarde coordonnée sur disque")
    var disk := store.load_slot(1)
    var dw := W.new()
    var db := B.new()
    var df := F.new()
    check(dw.restore(disk.wallet) and db.restore(disk.business,bc) and df.restore(disk.reserve,dw,"shop1","owner",fc,db) and df.snapshot()==before_f and db.snapshot()==before_b,"relecture coordonnée sur disque")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    print("BILAN TRANSFERT RÉSERVE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
