extends SceneTree
const W = preload("res://wallet.gd")
const Funding = preload("res://business_financing.gd")
const Rules = preload("res://reglages/financement.gd")
const Schema = preload("res://reglages/schema.gd")
const Save = preload("res://world_save.gd")
var passed := 0
var failed := 0

func check(ok: bool,message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    var w := W.new()
    var f := Funding.new()
    var c := Rules.defaults()
    c.plafond_reserve = 3000
    c.plafond_operation = 2000
    check(Schema.valider(Rules.schema(),c).is_empty(),"module F2 valide")
    check(w.configure({"cash":1000,"bank":3000,"mobile":500}) and f.start_new(w,"shop1","slot0",c) and f.reserve()==0,"réserve démarre à zéro, aucun capital fictif créé")
    var total := w.total()+f.reserve()
    check(f.contribute("a1","bank",1500) and f.reserve()==1500 and w.balance("bank")==1500 and w.total()+f.reserve()==total,"apport atomique depuis banque")
    check(f.contribute("a2","mobile",300) and f.reserve()==1800 and w.balance("mobile")==200 and w.total()+f.reserve()==total,"apport depuis Mobile Money fictif")
    check(f.withdraw("r1","cash",200) and f.reserve()==1600 and w.balance("cash")==1200 and w.total()+f.reserve()==total,"retrait atomique vers espèces")
    var before_f := f.snapshot()
    var before_w := w.snapshot()
    check(f.contribute("a1","bank",1500) and f.withdraw("r1","cash",200) and f.snapshot()==before_f and w.snapshot()==before_w,"apports et retraits rejouables sans duplication")
    check(not f.contribute("a1","cash",1500) and not f.withdraw("a1","bank",1500) and f.snapshot()==before_f and w.snapshot()==before_w,"identifiant réutilisé autrement refusé")
    check(not f.contribute("a3","mobile",300) and not f.withdraw("r2","cash",1700) and f.snapshot()==before_f and w.snapshot()==before_w,"fonds insuffisants refuser sans mutation")
    check(not f.contribute("too_big","bank",1500) and not f.contribute("too_big","bank",2500) and f.snapshot()==before_f and w.snapshot()==before_w,"plafond de réserve et plafond par mouvement")
    check(not f.contribute("bad","crypto",1) and not f.contribute("bad","bank",-1) and not f.contribute("bad","bank",0) and not f.contribute("bad","cash",1.0) and f.snapshot()==before_f,"mouvements mal formés refusés")
    check(not f.start_new(w,"shop2","slot0",c) and f.snapshot()==before_f,"aucune réinitialisation d'une réserve active")
    check(not Funding.new().start_new(w,"shop1","slot0",c),"nouvelle réserve avec journal existant refusée")
    check(not Funding.new().start_new(W.new(),"a:b","c",c),"identifiants non ambigus")
    var other := Funding.new()
    check(other.start_new(w,"shop2","slot0",c) and other.contribute("a1","cash",100) and other.reserve()==100 and f.reserve()==1600,"mêmes commandes isolées par entreprise")
    check(w.total()+f.reserve()+other.reserve()==total,"conservation totale de deux entreprises")
    c.plafond_reserve = 500
    c.plafond_operation = 100
    c.retraits_autorises = false
    before_w = w.snapshot()
    check(f.configure(c) and f.reserve()==1600 and f.snapshot()==before_f and w.snapshot()==before_w,"F2 modifie les règles et non les soldes")
    check(f.contribute("a1","bank",1500) and f.withdraw("r1","cash",200),"anciens mouvements restent idempotents après F2")
    check(not f.withdraw("r2","cash",100) and not f.contribute("a3","cash",1) and f.snapshot()==before_f,"retraits désactivés et apports au-dessus du nouveau plafond refusés")
    var bad := c.duplicate()
    bad.plafond_operation = -1
    check(not f.configure(bad) and f.settings()==c,"F2 invalide laisse les anciennes règles")
    c.retraits_autorises = true
    check(f.configure(c) and f.withdraw("r2","bank",100) and f.reserve()==1500,"retrait possible pour diminuer la réserve au-dessus du plafond")
    before_w = w.snapshot()
    before_f = f.snapshot()
    var w2 := W.new()
    var f2 := Funding.new()
    check(w2.restore(JSON.parse_string(JSON.stringify(before_w))) and f2.restore(JSON.parse_string(JSON.stringify(before_f)),w2,"shop1","slot0",c) and f2.snapshot()==before_f,"restauration JSON couplée, journal historique conservé")
    check(f2.withdraw("r2","bank",100) and w2.snapshot()==before_w and f2.snapshot()==before_f,"pas de double retrait après chargement")
    var tampered := before_f.duplicate(true)
    tampered.reserve += 1
    check(not f2.restore(tampered,w2,"shop1","slot0",c) and f2.snapshot()==before_f and w2.snapshot()==before_w,"solde de réserve falsifié refusé")
    tampered = before_f.duplicate(true)
    tampered.journal.append(tampered.journal[0])
    check(not f2.restore(tampered,w2,"shop1","slot0",c) and f2.snapshot()==before_f,"duplicate dans le journal refusé")
    check(not f2.restore(before_f,w2,"shop1","slot1",c) and f2.snapshot()==before_f,"restauration pour mauvaise identité refusée")
    var other_wallet := W.new()
    other_wallet.configure({"cash":3000,"bank":3000,"mobile":0})
    check(not Funding.new().restore(before_f,other_wallet,"shop1","slot0",c),"portefeuille sans écritures appariées refusé")
    tampered = before_f.duplicate(true)
    tampered.journal.pop_back()
    tampered.reserve += 100
    check(not f2.restore(tampered,w2,"shop1","slot0",c) and f2.snapshot()==before_f,"écriture orpheline du portefeuille refusée")
    check(w2.earn("fin:shop1:slot0:outside","cash",12),"simulation écriture extérieure désynchronisée")
    var corrupted_wallet := w2.snapshot()
    check(not f2.withdraw("r3","cash",100) and f2.snapshot()==before_f and w2.snapshot()==corrupted_wallet,"transfert refusé si journal désynchronisé")
    var saturated := W.new()
    saturated.configure({"cash":1000,"bank":W.MAX_BALANCE,"mobile":0})
    var f3 := Funding.new()
    check(f3.start_new(saturated,"shop3","slot2") and f3.contribute("a","cash",1000),"réserve d'un propriétaire avec compte bancaire saturé")
    var bw := saturated.snapshot()
    var bf := f3.snapshot()
    check(not f3.withdraw("r","bank",1) and saturated.snapshot()==bw and f3.snapshot()==bf,"plafond du portefeuille : retrait atomiquement refusé")
    var store := Save.new("user://vv_world_save_test_funding_%d"%Time.get_ticks_usec())
    check(store.save(1,{"wallet":before_w,"funding":before_f}),"sauvegarde couplée sur disque")
    var disk := store.load_slot(1)
    var dw := W.new()
    var df := Funding.new()
    check(dw.restore(disk.wallet) and df.restore(disk.funding,dw,"shop1","slot0",c) and df.snapshot()==before_f and dw.snapshot()==before_w,"restauration couplée sur disque")
    check(df.report().reserve==df.report().apports-df.report().retraits,"rapport de réserve réconcilié")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    print("BILAN FINANCEMENT : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
