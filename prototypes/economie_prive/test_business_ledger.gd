extends SceneTree
const Business = preload("res://business_ledger.gd")
const Rules = preload("res://reglages/commerces.gd")
const Schema = preload("res://reglages/schema.gd")
const Save = preload("res://world_save.gd")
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
    var b := Business.new()
    var c := Rules.defaults()
    c.capital_depart = 10000
    c.frais_jour = 100
    c.stock_max = 40
    check(Schema.valider(Rules.schema(),c).is_empty() and Rules.coherence(c).is_empty(),"module F2 compatible")
    check(b.start_new(c) and b.cash()==10000 and b.profit()==0,"capital fictif initial")
    check(b.reorder_quantity("riz")==30 and b.procurement_unit_cost(1000)==550,"réapprovisionnement selon F2")
    check(b.buy_stock("s1","riz",7,101) and b.buy_stock("s2","riz",3,102),"deux achats à coûts différents")
    check(b.cash()==8987 and b.stock("riz")=={"qty":10,"value":1013},"coût du stock exact")
    check(b.reorder_quantity("riz")==0,"pas de réapprovisionnement inutile")
    check(b.sell("v1","riz",4,200),"vente avec prix fourni")
    check(b.stock("riz")=={"qty":6,"value":608} and b.profit()==395,"coût moyen avec reliquat entier")
    var before := b.snapshot()
    check(b.sell("v1","riz",4,200) and b.snapshot()==before,"rejeu vente sans double crédit")
    check(not b.sell("v1","riz",4,201) and b.snapshot()==before,"rejeu différent rejeté")
    check(not b.sell("v2","riz",7,200) and b.snapshot()==before,"pas de rupture de stock négative")
    check(not b.buy_stock("s3","riz",40,1) and not b.buy_stock("s3","riz",1,999999) and b.snapshot()==before,"plafond et caisse protégés")
    check(not b.sell("day:0","riz",1,200) and not b.sell("v0","riz",1,0) and b.snapshot()==before,"identifiant réservé et prix nul refusés")
    check(b.reorder_quantity("riz")==24,"seuil atteint : quantité vers cible")
    check(b.sell("v2","riz",6,200) and b.stock("riz")=={"qty":0,"value":0},"dernier stock vend le reliquat")
    check(b.profit()==987,"bénéfice égal à recettes moins coût exact")
    check(b.close_day(0) and b.profit()==887,"frais journaliers débités")
    before = b.snapshot()
    c.frais_jour = 200
    c.capital_depart = 90000
    check(b.configure(c) and b.snapshot()==before,"F2 ne réinitialise pas le patrimoine")
    check(b.close_day(0) and b.snapshot()==before,"jour clos non redébité après F2")
    check(not b.close_day(2) and b.snapshot()==before,"jour manquant détecté")
    check(b.close_day(1) and b.profit()==687,"nouveau coût au prochain jour")
    var report := b.report()
    check(report.assets==report.initial+report.profit,"identité comptable actifs = capital + bénéfice")
    before = b.snapshot()
    var fresh := Business.new()
    check(fresh.restore(JSON.parse_string(JSON.stringify(before)),c) and fresh.snapshot()==before,"relecture JSON et replay du journal")
    check(fresh.sell("v2","riz",6,200) and fresh.snapshot()==before,"rejeu de vente après chargement")
    var corrupt := before.duplicate(true)
    corrupt.state.cash += 10
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"caisse incohérente refusée atomiquement")
    corrupt = before.duplicate(true)
    corrupt.journal.append(corrupt.journal[0])
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"doublon journal refusé")
    var bad := c.duplicate()
    bad.stock_cible = bad.seuil_reappro
    check(not fresh.configure(bad) and fresh.snapshot()==before,"configuration incohérente rejetée")
    var poor := Business.new()
    var pc := Rules.defaults()
    pc.capital_depart = 20
    pc.frais_jour = 100
    check(poor.start_new(pc) and poor.close_day(0) and poor.cash()==20 and poor.report().suspended and poor.report().unpaid_days==1,"fonds insuffisants : suspension sans dette ni solde négatif")
    before = poor.snapshot()
    check(not poor.buy_stock("s","riz",1,5) and poor.snapshot()==before,"achat suspendu")
    pc.frais_jour = 10
    check(poor.configure(pc) and poor.close_day(1) and not poor.report().suspended and poor.cash()==10,"reprise possible si les frais diminuent")
    check(poor.buy_stock("s","riz",2,4) and poor.sell("v","riz",1,2) and poor.profit()==-12,"vente à perte possible")
    check(poor.report().assets==poor.report().initial+poor.profit(),"perte comptabilisée correctement")
    var empty := Business.new()
    check(empty.start_new({"capital_depart":0}) and empty.buy_stock("free","don",2,0) and empty.sell("gift_sale","don",1,25),"stock gratuit et vente valide")
    var store := Save.new("user://vv_world_save_test_business_%d"%Time.get_ticks_usec())
    before = b.snapshot()
    check(store.save(1,{"business":before}),"mise sur disque")
    var disk := Business.new()
    check(disk.restore(store.load_slot(1).get("business"),c) and disk.snapshot()==before,"relecture disque fidèle")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    var auto := Business.new()
    var ac := Rules.defaults()
    ac.capital_depart = 600
    ac.part_cout_gros = 0.5
    ac.creneau_reappro = 600
    ac.stock_cible = 10
    ac.seuil_reappro = 3
    ac.frais_jour = 0
    check(auto.start_new(ac) and auto.restock_due(0,599,"riz",200) and auto.stock("riz").qty==0,"heure de réapprovisionnement respectée")
    check(auto.restock_due(0,600,"riz",200) and auto.stock("riz").qty==6 and auto.cash()==0,"commande partielle selon caisse")
    check(auto.sell("vente","riz",4,200),"vente libère de la caisse")
    before = auto.snapshot()
    check(auto.restock_due(0,700,"riz",300) and auto.snapshot()==before,"pas de seconde commande le même jour")
    var resumed := Business.new()
    check(resumed.restore(JSON.parse_string(JSON.stringify(before)),ac) and resumed.restock_due(0,800,"riz",200) and resumed.snapshot()==before,"rejeu réapprovisionnement après sauvegarde")
    check(not resumed.buy_stock("restock:1:riz","riz",1,100) and not resumed.sell("restock:1:riz","riz",1,100),"identifiant automatique réservé")
    check(resumed.close_day(0) and resumed.restock_due(1,600,"riz",200) and resumed.stock("riz").qty==10,"réapprovisionnement le lendemain")
    check(not resumed.restock_due(3,600,"riz",200),"jours non clôturés refusés")
    print("BILAN COMMERCES : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
