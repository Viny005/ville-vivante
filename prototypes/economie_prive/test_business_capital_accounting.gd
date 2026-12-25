extends SceneTree
const Business = preload("res://business_ledger.gd")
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

func identity(b: Business) -> bool:
    var r := b.report()
    return r.assets==r.capital_net+r.profit and r.capital_net==r.initial+r.capital_in-r.capital_out and r.capital_flows_net==r.capital_in-r.capital_out

## Fixture indépendante : schéma exact d'une sauvegarde Version 1, calculée
## à la main avec approvisionnement, vente et clôture de l'ancien grand livre.
func legacy_fixture() -> Dictionary:
    return {"version":1,"initial":1000,
        "state":{"initial":1000,"cash":750,"inventory":{"riz":{"qty":3,"value":300}},"revenue":300,"purchases":500,"cogs":200,"overhead":50,"unpaid_days":0,"last_day":0,"suspended":false},
        "journal":[
            {"id":"restock:0:riz","kind":"supply","item":"riz","qty":5,"unit":100,"day":-1},
            {"id":"legacy-sale","kind":"sale","item":"riz","qty":2,"unit":150,"day":-1},
            {"id":"day:0","kind":"close","item":"","qty":0,"unit":50,"day":0}
        ]}

func _initialize() -> void:
    var b := Business.new()
    var c := {"capital_depart":1000,"frais_jour":50}
    check(b.start_new(c) and b.capital_net()==1000 and b.report().capital_in==0 and b.report().capital_out==0 and identity(b),"capital initial séparé et identité comptable")
    check(b.contribute_capital("fin-a1",1000) and b.cash()==2000 and b.capital_net()==2000 and b.profit()==0 and b.report().revenue==0 and identity(b),"apport de capital : hausse de caisse mais aucun chiffre d'affaires")
    check(b.buy_stock("purchase","riz",4,200) and b.sell("sale","riz",1,350) and b.profit()==150 and b.cash()==1550 and identity(b),"stock et bénéfice inchangés par la nature du capital")
    check(b.withdraw_capital("fin-r1",500) and b.cash()==1050 and b.capital_net()==1500 and b.profit()==150 and b.report().revenue==350 and identity(b),"retrait : diminution de caisse et de capital uniquement")
    var before := b.snapshot()
    check(b.withdraw_capital("fin-r1",500) and b.contribute_capital("fin-a1",1000) and b.snapshot()==before,"rejeu des apports et retraits sans duplication")
    check(not b.contribute_capital("fin-r1",500) and not b.withdraw_capital("fin-r1",501) and not b.contribute_capital("sale",10) and b.snapshot()==before,"même identifiant autre nature ou montant refusé")
    check(not b.contribute_capital("day:0",1) and not b.withdraw_capital("restock:0:riz",1) and b.snapshot()==before,"identifiants de clôture et réapprovisionnement réservés")
    check(not b.contribute_capital("bad",0) and not b.contribute_capital("bad",-1) and not b.contribute_capital("bad",2.0) and not b.withdraw_capital("bad",true) and b.snapshot()==before,"montants invalides refusés sans effet")
    check(not b.withdraw_capital("illiquide",1100) and b.snapshot()==before,"stock valorisé mais caisse insuffisante : retrait refusé")
    check(b.close_day(0) and b.cash()==1000 and b.profit()==100 and identity(b),"frais opérationnels impactent profit mais pas capital")
    c.capital_depart = 9999
    before = b.snapshot()
    check(b.configure(c) and b.snapshot()==before and b.capital_net()==1500,"F2 modifie les règles, pas l'historique du capital")
    var rich := Business.new()
    check(rich.start_new({"capital_depart":100}) and rich.buy_stock("don","fruit",10,0) and rich.sell("v","fruit",10,100) and identity(rich),"bénéfice sans nouvel apport")
    var rich_before := rich.snapshot()
    check(rich.cash()==1100 and not rich.withdraw_capital("trop",101) and rich.snapshot()==rich_before,"retrait de capital limité au capital libéré et non aux bénéfices")
    check(rich.withdraw_capital("all",100) and rich.capital_net()==0 and rich.profit()==1000 and identity(rich),"retrait exact du capital initial laissé distinguer bénéfice")
    check(rich.contribute_capital("again",100) and rich.capital_net()==100 and rich.withdraw_capital("again-out",100) and rich.capital_net()==0 and identity(rich),"nouvel apport et retrait après capital nul")
    var poor := Business.new()
    check(poor.start_new({"capital_depart":10,"frais_jour":100}) and poor.close_day(0) and poor.report().suspended and identity(poor),"commerce suspendu pour frais insuffisants")
    var poor_before := poor.snapshot()
    check(not poor.withdraw_capital("blocked",1) and poor.snapshot()==poor_before,"retrait interdit pendant suspension")
    check(poor.contribute_capital("recap",150) and poor.cash()==160 and poor.report().suspended and poor.profit()==0 and identity(poor),"recapitalisation pendant suspension sans stock ni vente fictive")
    check(poor.close_day(1) and not poor.report().suspended and poor.capital_net()==160 and poor.profit()==-100 and identity(poor),"clôture après recapitalisation réactive avec frais réels")
    var capped := Business.new()
    check(capped.start_new({"capital_depart":0}) and capped.contribute_capital("max",Business.MAX_MONEY) and identity(capped),"limite entière exacte du grand livre")
    var cap_before := capped.snapshot()
    check(not capped.contribute_capital("overflow",1) and capped.snapshot()==cap_before,"plafond technique sans débordement")
    check(capped.withdraw_capital("out",1) and not capped.contribute_capital("new",1) and identity(capped),"compteur cumulé borné même après retrait")
    var fresh := Business.new()
    before = b.snapshot()
    check(before.version==2 and fresh.restore(JSON.parse_string(JSON.stringify(before)),c) and fresh.snapshot()==before and identity(fresh),"relecture v2 avec capital et comptabilité")
    check(fresh.withdraw_capital("fin-r1",500) and fresh.snapshot()==before,"rejeu après restauration JSON")
    var corrupt := before.duplicate(true)
    corrupt.state.capital_in += 1
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"compteur capital falsifié rejeté avant mutation")
    corrupt = before.duplicate(true)
    corrupt.state.erase("capital_out")
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"compteur capital v2 absent rejeté")
    corrupt = before.duplicate(true)
    corrupt.journal.append(corrupt.journal[0])
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"journal avec apport dupliqué refusé")
    corrupt = before.duplicate(true)
    corrupt.journal[0].unit = -1
    check(not fresh.restore(corrupt,c) and fresh.snapshot()==before,"apport négatif falsifié rejeté")
    var migrated := Business.new()
    var legacy := legacy_fixture()
    check(migrated.restore(JSON.parse_string(JSON.stringify(legacy)),{"frais_jour":50}) and migrated.cash()==750 and migrated.profit()==50 and migrated.stock("riz")=={"qty":3,"value":300},"ancienne sauvegarde v1 exacte restaurée")
    var expected: Dictionary = legacy.state.duplicate(true)
    expected.capital_in = 0
    expected.capital_out = 0
    var new_snapshot := migrated.snapshot()
    check(new_snapshot.version==2 and migrated.capital_net()==1000 and identity(migrated) and new_snapshot.state==expected and new_snapshot.journal==legacy.journal,"migration v1 sans perte ni modification des écritures historiques")
    check(migrated.sell("legacy-sale","riz",2,150) and migrated.snapshot()==new_snapshot,"idempotence ancienne vente après migration")
    check(migrated.contribute_capital("capital-apres-migration",250) and migrated.cash()==1000 and migrated.capital_net()==1250 and migrated.profit()==50 and identity(migrated),"écriture v2 sur commerce migré")
    var legacy_before := migrated.snapshot()
    corrupt = legacy.duplicate(true)
    corrupt.state.capital_in = 0
    check(not migrated.restore(corrupt,{"frais_jour":50}) and migrated.snapshot()==legacy_before,"v1 avec champ v2 inattendu refusée")
    corrupt = legacy.duplicate(true)
    corrupt.state.cash += 1
    check(not migrated.restore(corrupt,{"frais_jour":50}) and migrated.snapshot()==legacy_before,"v1 corrompue refusée avant mutation")
    corrupt = legacy.duplicate(true)
    corrupt.journal.append({"id":"fake-capital","kind":"capital_in","item":"","qty":0,"unit":1,"day":-1})
    corrupt.state.cash += 1
    check(not migrated.restore(corrupt,{"frais_jour":50}) and migrated.snapshot()==legacy_before,"nouvelle écriture déguisée en v1 refusée")
    corrupt = legacy.duplicate(true)
    corrupt.version = 3
    check(not migrated.restore(corrupt,{"frais_jour":50}) and migrated.snapshot()==legacy_before,"version inconnue refusée")
    var store := Save.new("user://vv_world_save_test_business_capital_%d"%Time.get_ticks_usec())
    check(store.save(1,{"business":legacy_before}),"sauvegarde v2 sur disque")
    var disk := Business.new()
    check(disk.restore(store.load_slot(1).get("business"),{"frais_jour":50}) and disk.snapshot()==legacy_before and identity(disk),"migration v1 puis sauvegarde v2 fidèle sur disque")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    print("BILAN CAPITAL COMMERCIAL : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
