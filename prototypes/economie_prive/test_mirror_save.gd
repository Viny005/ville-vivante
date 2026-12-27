extends SceneTree
const Store = preload("res://world_save.gd")
const Bundle = preload("res://economic_bundle.gd")

class FaultStore extends Store:
    var fail_mirror := false
    var fail_primary := false
    func _atomic_write(path: String, raw: PackedByteArray) -> bool:
        if (fail_mirror and path.ends_with(".mirror")) or (fail_primary and path.ends_with(".json")):
            return false
        return super._atomic_write(path,raw)

var count := 0
var failed := 0
func check(ok: bool, label: String) -> void:
    count += 1
    if not ok:
        failed += 1
        push_error(label)

func corrupt(path: String) -> void:
    var f := FileAccess.open(path,FileAccess.WRITE)
    f.store_string("incomplet")
    f.close()

func _initialize() -> void:
    var s := FaultStore.new("user://vv_world_save_test_mirror_%d"%Time.get_ticks_usec())
    var a := {"wallet":1000}
    var b := {"wallet":800}
    var c := {"wallet":500}
    check(s.save(1,a),"premier primaire")
    check(s.save_protected(1,b) and not s.last_degraded,"achat protégé")
    check(s.load_slot(1)==b and s.last_recovery_source=="primary","primaire prioritaire")
    corrupt(s._path(1))
    check(s.load_slot(1)==b and s.last_recovered and s.last_recovery_source=="mirror","miroir de même génération")
    check(not s.save(1,c),"primaire corrompu refuse écriture")
    check(s.recover_slot(1) and s.last_recovery_source=="mirror","restauration explicite du miroir")
    check(s.load_slot(1)==b and not s.last_recovered,"primaire réparé")
    check(not s.recover_slot(1),"pas d'écrasement du primaire sain")
    s.fail_primary=true
    check(not s.save_protected(1,c),"échec avant engagement")
    check(s.load_slot(1)==b,"primaire conservé")
    s.fail_primary=false
    s.fail_mirror=true
    check(s.save_protected(1,c) and s.last_degraded and not s.last_error.is_empty(),"primaire engagé mais protection dégradée")
    check(not FileAccess.file_exists(s._mirror_path(1)),"aucun miroir périmé")
    check(s.load_slot(1)==c and not s.last_degraded,"primaire dégradé lisible")
    corrupt(s._path(1))
    check(s.load_slot(1)==b and s.last_recovery_source=="backup","secours précédent explicite")
    check(s.recover_slot(1) and s.last_recovery_source=="backup","restauration du secours")
    s.fail_mirror=false
    check(s.save_protected(2,c),"slot neuf protégé")
    check(DirAccess.remove_absolute(s._path(2))==OK,"primaire absent")
    check(not s.save(2,a),"refus d'écraser miroir seul")
    check(s.recover_slot(2) and s.load_slot(2)==c,"restauration miroir seul")
    check(s.save(2,b) and not FileAccess.file_exists(s._mirror_path(2)),"écriture ordinaire invalide miroir")
    check(s.load_slot(1)==b,"slots isolés")
    check(s.save_protected(2,c),"trois copies disponibles")
    corrupt(s._path(2))
    corrupt(s._mirror_path(2))
    check(s.load_slot(2)==b and s.last_recovery_source=="backup","miroir corrompu ignoré")
    # Achat durable : le succès dégradé adopte bien le nouvel état mémoire.
    var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
    var cfg := {"akwa":{}}
    var bundle := Bundle.new()
    check(bundle.start_new(pop,{"slot_0_especes":1000},{},cfg),"initialisation agrégat")
    check(bundle.shop("akwa").buy_stock("init","riz",4,100),"stock")
    check(bundle.save(s,3),"point de reprise")
    s.fail_mirror=true
    check(bundle.purchase_saved(s,3,0,"akwa","a","riz",1,200,"cash",true) and s.last_degraded,"paiement engagé malgré miroir absent")
    check(bundle.player.cash(0)==800 and bundle.shop("akwa").stock("riz").qty==3,"mémoire adoptée")
    var other := Bundle.new()
    check(other.load_slot(s,3,pop,{},cfg) and other.snapshot()==bundle.snapshot(),"redémarrage sans double débit")
    check(other.purchase_saved(s,3,0,"akwa","a","riz",1,200,"cash",true) and other.player.cash(0)==800,"rejeu idempotent")
    s.fail_mirror=false
    check(other.purchase_saved(s,3,0,"akwa","b","riz",1,200,"cash",true) and not s.last_degraded,"achat suivant protégé")
    corrupt(s._path(3))
    check(bundle.load_slot(s,3,pop,{},cfg) and s.last_recovery_source=="mirror" and bundle.player.cash(0)==600,"achat récent récupéré")
    check(not bundle.purchase_saved(s,3,0,"akwa","c","riz",1,200,"cash",true),"réparation exigée avant nouvelle opération")
    check(bundle.recover_slot(s,3,pop,{},cfg),"réparation sémantique")
    check(bundle.purchase_saved(s,3,0,"akwa","c","riz",1,200,"cash",true) and bundle.player.cash(0)==400,"reprise après réparation")
    var dir := DirAccess.open(s.directory)
    for name in dir.get_files():
        dir.remove(name)
    DirAccess.remove_absolute(s.directory)
    print("BILAN MIROIR GODOT : ",count-failed," réussis / ",failed," échecs")
    quit(1 if failed else 0)
