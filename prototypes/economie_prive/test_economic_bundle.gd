extends SceneTree
const Bundle = preload("res://economic_bundle.gd")
const Store = preload("res://world_save.gd")
const Business = preload("res://business_ledger.gd")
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
    var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
    var cfg := {"boutique":{},"marche":{}}
    var b := Bundle.new()
    check(b.start_new(pop,{"slot_0_especes":10000,"slot_1_especes":10000},{},cfg),"agrégat neuf avec deux boutiques")
    check(b.shop("boutique").buy_stock("init","riz",10,100) and b.shop("marche").buy_stock("init","riz",10,100),"stocks initiaux séparés")
    check(b.purchase(0,"boutique","001","riz",2,250) and b.player.cash(0)==9500 and b.shop("boutique").stock("riz").qty==8,"achat joueur intégré")
    var before := b.snapshot()
    check(b.purchase(0,"boutique","001","riz",2,250) and b.snapshot()==before,"rejeu du même achat")
    check(b.purchase(1,"boutique","001","riz",1,250) and b.player.cash(1)==9750,"même événement local, autre joueur")
    check(b.purchase(0,"marche","001","riz",1,300) and b.player.cash(0)==9200,"même événement local, autre boutique")
    before = b.snapshot()
    check(not b.purchase(0,"boutique","001","riz",2,251) and b.snapshot()==before,"commande modifiée refusée")
    var reloaded := Bundle.new()
    check(reloaded.restore(JSON.parse_string(JSON.stringify(before)),pop,{},cfg) and reloaded.snapshot()==before,"restauration coordonnée des trois systèmes")
    check(reloaded.purchase(0,"marche","001","riz",1,300) and reloaded.snapshot()==before,"rejeu après restauration globale")
    var altered := before.duplicate(true)
    # La caisse de boutique est remplacée par une caisse conforme mais sans
    # la vente : ses invariants internes restent justes, le lien doit échouer.
    var orphan := Business.new()
    orphan.start_new({})
    orphan.buy_stock("init","riz",10,100)
    altered.shops.boutique = orphan.snapshot()
    check(not b.restore(altered,pop,{},cfg) and b.snapshot()==before,"débit orphelin refuse la restauration entière")
    altered = before.duplicate(true)
    # Autre registre valide pris à la place du premier : vente appariée au
    # mauvais commerçant, décelée même sans corruption du journal.
    altered.shops.boutique = before.shops.marche
    check(not b.restore(altered,pop,{},cfg) and b.snapshot()==before,"mauvaise boutique détectée")
    check(not b.restore(before,pop,{},{"boutique":{}}) and b.snapshot()==before,"registre incomplet refusé")
    var store := Store.new("user://vv_world_save_test_bundle_%d"%Time.get_ticks_usec())
    check(b.save(store,1),"sauvegarde atomique économique")
    var disk := Bundle.new()
    check(disk.load_slot(store,1,pop,{},cfg) and disk.snapshot()==before,"relecture complète depuis disque")
    check(b.purchase(0,"marche","002","riz",1,300) and b.save(store,1),"version suivante et secours enregistré")
    # Une sauvegarde de structure valide avec un débit orphelin ne doit pas
    # remplacer le secours dans le chargement coordonné.
    check(store.save(1,{"economic_bundle":altered}),"simulation corruption sémantique du primaire")
    var expected := b.snapshot()
    check(disk.load_slot(store,1,pop,{},cfg) and store.last_recovered and disk.snapshot()==expected,"secours choisi selon validation sémantique")
    check(b.player.pay_cash("achat:marche:slot_0:inconnu",0,10) and not b.save(store,2),"sauvegarde refusée si achat orphelin")
    var dir := DirAccess.open(store.directory)
    if dir!=null:
        for file in dir.get_files():
            dir.remove(file)
    DirAccess.remove_absolute(store.directory)
    print("BILAN AGREGAT ECONOMIQUE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
