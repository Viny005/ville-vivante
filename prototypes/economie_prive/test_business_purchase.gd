extends SceneTree
const W = preload("res://wallet.gd")
const B = preload("res://business_ledger.gd")
const P = preload("res://business_purchase.gd")
const Sim = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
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
    var w := W.new()
    var b := B.new()
    var p := P.new()
    check(w.configure({"cash":5000,"bank":1000,"mobile":2000}) and b.start_new(),"portefeuille et commerce")
    var sim := Sim.new()
    check(sim.setup(600,2712),"population commune de test")
    var price := Pricing.new()
    price.setup(sim)
    var quote := price.fair_price("riz","akwa",720)
    check(quote>0 and b.restock_due(0,480,"riz",quote),"prix du service commun et coût de gros F2")
    var total := w.total()+b.cash()
    check(p.purchase(w,b,"shop1:slot0:001","riz",2,quote) and w.balance("cash")==5000-2*quote and b.report().revenue==2*quote,"vente et débit atomiques")
    check(w.total()+b.cash()==total and b.stock("riz").qty==28,"conservation caisse client + commerce")
    var before_w := w.snapshot()
    var before_b := b.snapshot()
    check(p.purchase(w,b,"shop1:slot0:001","riz",2,quote) and w.snapshot()==before_w and b.snapshot()==before_b,"achat rejoué sans double paiement")
    check(not p.purchase(w,b,"shop1:slot0:001","riz",2,quote+1) and w.snapshot()==before_w and b.snapshot()==before_b,"modification du prix du même achat refusée")
    check(not p.purchase(w,b,"shop1:slot0:002","riz",29,1) and w.snapshot()==before_w and b.snapshot()==before_b,"stock insuffisant : aucun débit")
    check(not p.purchase(w,b,"shop1:slot0:002","riz",1,10000000) and w.snapshot()==before_w and b.snapshot()==before_b,"solde insuffisant : aucune vente")
    check(p.purchase(w,b,"shop1:slot0:003","riz",1,quote,"mobile") and w.balance("mobile")==2000-quote,"paiement fictif Mobile Money")
    before_w = w.snapshot()
    before_b = b.snapshot()
    var w2 := W.new()
    var b2 := B.new()
    check(w2.restore(JSON.parse_string(JSON.stringify(before_w))) and b2.restore(JSON.parse_string(JSON.stringify(before_b))) and p.purchase(w2,b2,"shop1:slot0:003","riz",1,quote,"mobile") and w2.snapshot()==before_w and b2.snapshot()==before_b,"pas de double débit après restauration")
    var other := W.new()
    other.configure({"cash":5000,"bank":0,"mobile":0})
    check(not p.purchase(other,b,"shop1:slot0:001","riz",2,quote) and other.balance("cash")==5000 and b.snapshot()==before_b,"vente existante sans débit correspondant refusée")
    check(not p.purchase(w,b,"shop1:slot0:004","riz",100000,1000000000) and w.snapshot()==before_w and b.snapshot()==before_b,"produit trop grand refusé")
    print("BILAN ACHATS COMMERCES : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
