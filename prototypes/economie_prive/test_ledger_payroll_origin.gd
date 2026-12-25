extends SceneTree
## Tests autonomes de la caisse salariale et de son origine temporelle.
const B = preload("res://business_ledger.gd")
const Store = preload("res://world_save.gd")
var passed := 0
var failed := 0

func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
        print("OK • ",label)
    else:
        failed += 1
        push_error(label)

func balanced(b: B) -> bool:
    var r := b.report()
    return r.assets == r.capital_net + r.profit and r.profit == r.revenue - r.cogs - r.overhead - r.payroll and r.cash == r.initial + r.capital_in - r.capital_out - r.purchases + r.revenue - r.overhead - r.payroll

func legacy_v2() -> Dictionary:
    # Fixture exacte du précédent format, sans origine ni salaires.
    return {"version":2,"initial":1000,
        "state":{"initial":1000,"cash":1200,"inventory":{},"revenue":0,"purchases":0,"cogs":0,"overhead":100,"unpaid_days":0,"last_day":0,"suspended":false,"capital_in":300,"capital_out":0},
        "journal":[{"id":"capital","kind":"capital_in","item":"","qty":0,"unit":300,"day":-1},{"id":"day:0","kind":"close","item":"","qty":0,"unit":100,"day":0}]}

func verify_origin() -> void:
    var b := B.new()
    var c := {"capital_depart":10000,"frais_jour":50}
    for invalid in [-1,1.0,true,"10",B.MAX_DAY+1]:
        check(not b.start_new(c,invalid) and b.snapshot().is_empty(),"origine invalide refusée : "+str(invalid))
    check(b.start_new(c,10) and b.report().first_day==10 and b.report().last_day==9 and b.cash()==10000 and balanced(b),"ouverture au jour mondial 10")
    var init := b.snapshot()
    check(init.version==3 and init.state.first_day==10 and init.state.payroll==0,"origine immédiatement persistée en v3")
    check(not b.start_new(c,0) and b.snapshot()==init,"pas de redémarrage avec une autre origine")
    check(not b.close_day(9) and not b.close_day(11) and b.snapshot()==init,"clôture avant ouverture ou avec saut refusée")
    check(not b.restock_due(9,900,"riz",100) and b.snapshot()==init,"réapprovisionnement avant ouverture refusé")
    check(b.restock_due(10,900,"riz",100) and b.stock("riz").qty==30 and not b.transaction("restock:10:riz").is_empty(),"premier réapprovisionnement à la date mondiale")
    check(b.close_day(10) and b.report().last_day==10 and b.report().overhead==50 and balanced(b),"premier jour clôturé sans rétroactivité")
    var snap := b.snapshot()
    check(b.close_day(10) and b.snapshot()==snap,"rejeu première clôture")
    check(not b.pay_salary("paie:avant:9","res_1",300,9) and not b.pay_salary("paie:futur:11","res_1",300,11) and b.snapshot()==snap,"salaires hors période clôturée refusés")
    check(b.pay_salary("paie:c1:10","res_1",300,10) and b.report().payroll==300 and b.profit()==-350 and balanced(b),"salaire réellement débité et charge séparée")
    check(b.close_day(11) and b.report().last_day==11 and b.pay_salary("paie:c1:11","res_1",200,11) and b.report().overhead==100 and b.report().payroll==500 and balanced(b),"deuxième jour et cumul salarial")
    snap = b.snapshot()
    var reload := B.new()
    check(reload.restore(JSON.parse_string(JSON.stringify(snap)),c) and reload.snapshot()==snap and balanced(reload),"snapshot v3 JSON restauré exactement")
    check(reload.pay_salary("paie:c1:10","res_1",300,10) and reload.snapshot()==snap,"rejeu salaire après restauration")
    var bad := snap.duplicate(true)
    bad.state.first_day=11
    check(not reload.restore(bad,c) and reload.snapshot()==snap,"origine falsifiée incompatible avec le journal")
    bad=snap.duplicate(true)
    bad.state.payroll += 1
    check(not reload.restore(bad,c) and reload.snapshot()==snap,"cumul salarial falsifié refusé")
    bad=snap.duplicate(true)
    bad.journal[2].day=11
    check(not reload.restore(bad,c) and reload.snapshot()==snap,"salaire journalisé avant clôture du jour refusé")
    var s := Store.new("user://vv_world_save_test_ledger_%d"%Time.get_ticks_usec())
    check(s.save(1,{"shop":snap}),"sauvegarde v3 sur disque")
    var disk := s.load_slot(1)
    var restored := B.new()
    check(not disk.is_empty() and restored.restore(disk.get("shop"),c) and restored.snapshot()==snap,"relecture v3 depuis disque")
    var d := DirAccess.open(s.directory)
    if d!=null:
        for f in d.get_files():
            d.remove(f)
    DirAccess.remove_absolute(s.directory)

func verify_payroll() -> void:
    var b := B.new()
    var c := {"capital_depart":1000,"frais_jour":100}
    check(b.start_new(c) and b.snapshot().version==2,"format v2 maintenu pour commerce historique sans salaire")
    var init := b.snapshot()
    check(not b.pay_salary("paie:c:0","res_1",100,0) and b.snapshot()==init,"jour en cours non payable")
    check(b.close_day(0) and b.pay_salary("paie:c:0","res_1",300,0) and b.cash()==600 and b.profit()==-400 and b.report().payroll==300 and balanced(b),"versement caisse jour clos")
    check(b.transaction("paie:c:0")=={"id":"paie:c:0","kind":"payroll","item":"res_1","qty":0,"unit":300,"day":0},"écriture de charge exploitable par coordinateur")
    var snap := b.snapshot()
    check(snap.version==3 and snap.state.first_day==0 and snap.state.payroll==300,"migration automatique en v3 lors de la paie")
    check(b.pay_salary("paie:c:0","res_1",300,0) and b.snapshot()==snap,"même salaire rejoué exactement une fois")
    check(not b.pay_salary("paie:c:0","res_2",300,0) and not b.pay_salary("paie:c:0","res_1",301,0) and not b.pay_salary("paie:c:0","res_1",300,1) and b.snapshot()==snap,"contradictions sur même ID refusées")
    check(not b.contribute_capital("paie:c:0",300) and not b.pay_salary("day:0","res_1",1,0) and not b.pay_salary("restock:0:riz","res_1",1,0) and b.snapshot()==snap,"conflit de nature et identifiants réservés")
    for invalid in [0,-1,1.0,true,B.MAX_MONEY+1]:
        check(not b.pay_salary("invalide","res_1",invalid,0) and b.snapshot()==snap,"montant invalide sans effet : "+str(invalid))
    check(not b.pay_salary("invalide","",1,0) and not b.pay_salary("invalide","res_1",1,true) and not b.pay_salary("invalide","res_1",1,-1) and b.snapshot()==snap,"employé ou jour invalide refusé")
    check(not b.pay_salary("paie:a:0","res_1",601,0) and b.snapshot()==snap,"pas de découvert ni paiement partiel")
    check(b.pay_salary("paie:a:0","res_1",600,0) and b.cash()==0 and balanced(b),"paiement exact du dernier franc")
    check(b.close_day(1) and b.report().suspended and b.contribute_capital("renflouement",101) and b.report().suspended,"suspension et recapitalisation")
    check(b.pay_salary("paie:b:1","res_2",1,1) and b.cash()==100 and b.report().suspended and balanced(b),"dette salariale payable pendant suspension sans réactivation implicite")
    check(b.close_day(2) and not b.report().suspended and b.cash()==0 and b.report().payroll==901 and balanced(b),"réactivation à la clôture suivante")
    var full := B.new()
    var max := B.MAX_MONEY
    check(full.start_new({"capital_depart":0,"frais_jour":0}) and full.contribute_capital("plein",max) and full.close_day(0) and full.pay_salary("paie:x:0","res_1",max,0) and full.report().payroll==max and balanced(full),"plafond technique salarial exact")
    check(full.buy_stock("gratuit","fruit",1,0) and full.sell("vente","fruit",1,1),"recette après paiement au plafond")
    snap = full.snapshot()
    check(not full.pay_salary("paie:y:0","res_2",1,0) and full.snapshot()==snap,"plafond du compteur cumulé sans débordement")

func verify_migration() -> void:
    var b := B.new()
    var c := {"frais_jour":100}
    var v2 := legacy_v2()
    check(b.restore(JSON.parse_string(JSON.stringify(v2)),c) and b.snapshot()==v2 and b.report().first_day==0 and b.report().payroll==0 and balanced(b),"v2 historique relue à l'identique, origine 0 et aucun salaire")
    var bad := v2.duplicate(true)
    bad.state.payroll=0
    check(not b.restore(bad,c) and b.snapshot()==v2,"format v2 ne tolère pas compteur v3 ajouté")
    bad=v2.duplicate(true)
    bad.journal.append({"id":"paie:old:0","kind":"payroll","item":"res_1","qty":0,"unit":100,"day":0})
    bad.state.cash-=100
    check(not b.restore(bad,c) and b.snapshot()==v2,"un salaire ne peut pas être déguisé dans un journal v2")
    check(b.pay_salary("paie:new:0","res_1",200,0) and b.snapshot().version==3 and b.report().capital_in==300 and b.cash()==1000 and balanced(b),"migration v2 vers v3 lors du paiement sans perte de capital")
    var old := b.snapshot()
    var v3 := B.new()
    check(v3.restore(JSON.parse_string(JSON.stringify(old)),c) and v3.snapshot()==old,"relecture JSON de la migration v2 vers v3")

func _initialize() -> void:
    verify_origin()
    verify_payroll()
    verify_migration()
    print("BILAN SALAIRES ET ORIGINE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
