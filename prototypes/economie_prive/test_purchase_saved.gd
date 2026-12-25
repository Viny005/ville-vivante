extends SceneTree
const Bundle = preload("res://economic_bundle.gd")
const Store = preload("res://world_save.gd")
class FaultStore extends Store:
    var reject_primary := false
    func _atomic_write(path: String, raw: PackedByteArray) -> bool:
        if reject_primary and path.ends_with(".json"):
            return false
        return super._atomic_write(path,raw)

var failures := 0
var count := 0
func check(ok: bool, label: String) -> void:
    count += 1
    if not ok:
        failures += 1
        push_error(label)

func _initialize() -> void:
    var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
    var cfg := {"bepanda":{}}
    var b := Bundle.new()
    var disk := Bundle.new()
    var store := FaultStore.new("user://vv_world_save_test_purchase_%d"%Time.get_ticks_usec())
    check(b.start_new(pop,{"slot_0_especes":10000},{},cfg),"initialisation")
    check(b.shop("bepanda").buy_stock("init","riz",10,100),"stock")
    check(b.player.pay_cash("taxi:1",0,500),"taxi")
    var before := b.snapshot()
    check(not b.purchase_saved(store,1,0,"bepanda","a","riz",2,250),"emplacement absent")
    check(b.save(store,1),"point de reprise")
    store.reject_primary = true
    check(not b.purchase_saved(store,1,0,"bepanda","a","riz",2,250) and b.snapshot()==before,"échec écritures sans mutation")
    check(disk.load_slot(store,1,pop,{},cfg) and disk.snapshot()==before,"ancien état relisible")
    store.reject_primary = false
    check(b.purchase_saved(store,1,0,"bepanda","a","riz",2,250),"nouvel essai")
    var after := b.snapshot()
    check(b.player.cash(0)==9000 and b.shop("bepanda").stock("riz").qty==8,"taxi et achat")
    check(not disk.purchase_saved(store,1,0,"bepanda","b","riz",1,100) and disk.snapshot()==before,"session obsolète")
    check(disk.load_slot(store,1,pop,{},cfg) and disk.snapshot()==after,"redémarrage")
    check(disk.purchase_saved(store,1,0,"bepanda","a","riz",2,250) and disk.snapshot()==after,"rejeu")
    check(not disk.purchase_saved(store,1,0,"bepanda","a","riz",2,251),"prix modifié")
    check(not disk.purchase_saved(store,1,0,"bepanda","b","riz",9,100),"stock insuffisant")
    check(not disk.purchase_saved(store,1,0,"bepanda","b","riz",1,9100),"fonds insuffisants")
    check(b.load_slot(store,1,pop,{},cfg) and b.snapshot()==after,"disque inchangé")
    var file := FileAccess.open(store._path(1),FileAccess.WRITE)
    file.store_string("incomplet")
    file.close()
    check(not disk.purchase_saved(store,1,0,"bepanda","b","riz",1,100) and disk.snapshot()==after,"secours jamais utilisé pour un achat implicite")
    check(b.load_slot(store,1,pop,{},cfg) and store.last_recovered and b.snapshot()==before,"secours avant achat conservé")
    check(not disk.load_slot(store,2,pop,{},cfg) and disk.snapshot()==after,"slot absent sans perte de session")
    check(not disk.load_slot(store,1,pop,{},{"autre":{}}) and disk.snapshot()==after,"configuration incompatible sans mutation")
    check(b.recover_slot(store,1,pop,{},cfg),"réparation du primaire")
    check(disk.load_slot(store,1,pop,{},cfg) and not store.last_recovered and disk.snapshot()==before,"reprise sur primaire réparé")
    check(disk.purchase_saved(store,1,0,"bepanda","a","riz",2,250) and disk.snapshot()==after,"achat après réparation")
    check(b.load_slot(store,1,pop,{},cfg) and b.snapshot()==after,"achat réparé persistant")
    var dir := DirAccess.open(store.directory)
    for name in dir.get_files():
        dir.remove(name)
    DirAccess.remove_absolute(store.directory)
    print("BILAN ACHAT DURABLE : ",count-failures," réussis / ",failures," échecs")
    quit(1 if failures else 0)
