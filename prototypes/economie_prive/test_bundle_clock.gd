extends SceneTree
const Bundle = preload("res://economic_bundle.gd")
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
func _initialize():
    var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
    var cfg := {"boutique":{"capital_depart":1000,"frais_jour":50},"marche":{"capital_depart":10,"frais_jour":50}}
    var activity := func(_id,_day): return {"worked":true,"commute":false}
    var quote := func(_id,_cat,_day): return {}
    var invalid := func(_id,_day): return {}
    var b := Bundle.new()
    check(b.start_new(pop,{}, {},cfg,10) and b.residents.last_day()==9 and b.shop("boutique").report().last_day==9,"origine jour 10 commune")
    var before := b.snapshot()
    check(not b.close_day(11,activity,quote) and b.snapshot()==before,"saut de jour refusé")
    check(not b.close_day(10,invalid,quote) and b.snapshot()==before,"activité invalide : aucun prélèvement de frais")
    check(b.close_day(10,activity,quote) and b.residents.last_day()==10 and b.shop("boutique").cash()==950 and b.shop("marche").report().suspended,"clôture commune et suspension si caisse insuffisante")
    before=b.snapshot()
    check(b.close_day(10,activity,quote) and b.snapshot()==before,"rejeu sans débit")
    check(not b.close_day(9,activity,quote) and b.snapshot()==before,"retour temporel refusé")
    var c := Bundle.new()
    check(c.restore(JSON.parse_string(JSON.stringify(before)),pop,{},cfg) and c.snapshot()==before,"relecture origine et clôture")
    check(c.close_day(11,activity,quote) and c.shop("boutique").cash()==900 and c.residents.last_day()==11,"progression après restauration")
    check(c.shop("marche").close_day(12),"désynchronisation simulée")
    before=c.snapshot()
    check(not c.close_day(12,activity,quote) and c.snapshot()==before,"désynchronisation refusée atomiquement")
    var store := Store.new("user://vv_world_save_test_clock_%d"%Time.get_ticks_usec())
    var d := Bundle.new()
    check(d.start_new(pop,{}, {},cfg,10) and d.close_day(10,activity,quote),"agrégat pour garde de sauvegarde")
    var clean := d.snapshot()
    check(d.save(store,1),"sauvegarde compatible")
    check(d.shop("boutique").pay_salary("paie:contrat:10","employe",100,10),"écriture de charge dissociée simulée")
    check(not d.save(store,1),"paie sans contrats et wallet : sauvegarde refusée")
    check(not c.restore(d.snapshot(),pop,{},cfg) and c.snapshot()==before,"restauration dissociée refusée sans mutation")
    check(d.restore(clean,pop,{},cfg) and d.shop("boutique").contribute_capital("res:boutique:owner:1",100),"mouvement réserve dissocié simulé")
    check(not d.save(store,1),"réserve sans registre : sauvegarde refusée")
    check(d.restore(clean,pop,{},cfg) and d.player._wallets[0].earn("paie:contrat:10","cash",100),"crédit de paie dissocié simulé")
    check(not d.save(store,1),"crédit salarial non apparié refusé")
    var loaded := Bundle.new()
    check(loaded.load_slot(store,1,pop,{},cfg) and loaded.snapshot()==clean,"la sauvegarde précédente reste intacte")
    var dir := DirAccess.open(store.directory)
    if dir!=null:
        for file in dir.get_files():
            dir.remove(file)
    DirAccess.remove_absolute(store.directory)
    print("BILAN HORLOGE ECONOMIQUE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
