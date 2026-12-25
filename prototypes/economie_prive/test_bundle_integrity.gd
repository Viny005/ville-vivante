extends SceneTree
## Les états individuellement valides doivent également être cohérents ensemble.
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

func _initialize() -> void:
    var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
    var cfg := {"boutique":{"capital_depart":10000,"frais_jour":50},"marche":{"capital_depart":10000,"frais_jour":50}}
    var activity := func(_id,_day): return {"worked":true,"commute":false}
    var quote := func(_id,_cat,_day): return {}
    var store := Store.new("user://vv_world_save_test_integrity_%d"%Time.get_ticks_usec())
    var b := Bundle.new()
    check(b.start_new(pop,{"slot_0_especes":10000},{},cfg,10) and b.close_day(10,activity,quote),"agrégat au jour 10")
    check(b.save(store,1),"première sauvegarde valide")
    check(b.close_day(11,activity,quote) and b.save(store,1),"seconde sauvegarde valide")
    var clean := b.snapshot()
    check(b.shop("marche").close_day(12),"désynchronisation réelle d'une caisse")
    var divergent := b.snapshot()
    check(not b.save(store,1),"écriture refusée malgré journaux individuels valides")
    var restored := Bundle.new()
    check(restored.restore(clean,pop,{},cfg),"état cohérent accepté")
    check(not restored.restore(divergent,pop,{},cfg) and restored.snapshot()==clean,"restauration divergente refusée sans mutation")
    check(restored.load_slot(store,1,pop,{},cfg) and restored.snapshot()==clean,"primaire précédent intact")
    # Une enveloppe valide mais un agrégat incohérent peut provenir d'une
    # ancienne version : garder le secours, ne pas promouvoir cette copie.
    check(store.save(1,{"economic_bundle":divergent}),"primaire sémantiquement incohérent injecté")
    check(restored.load_slot(store,1,pop,{},cfg) and store.last_recovered and restored.snapshot()==clean,"secours cohérent choisi au chargement")
    check(not restored.save(store,1),"ne pas écraser le dernier secours cohérent")
    check(restored.load_slot(store,1,pop,{},cfg) and store.last_recovered and restored.snapshot()==clean,"secours toujours récupérable après refus")
    check(restored.recover_slot(store,1,pop,{},cfg),"récupération explicite avec le même validateur")
    check(restored.load_slot(store,1,pop,{},cfg) and not store.last_recovered and restored.snapshot()==clean,"primaire réparé, pas de retour au secours")
    check(not restored.recover_slot(store,1,pop,{},cfg),"un primaire valide ne doit pas être remplacé")
    check(restored.close_day(12,activity,quote) and restored.save(store,1),"progression et sauvegarde après réparation")
    var corrupt := Bundle.new()
    check(corrupt.restore(clean,pop,{},cfg) and corrupt.player.pay_cash("achat:marche:slot_0:fantome",0,10),"écriture dissociée simulée après clôture")
    var orphan := corrupt.snapshot()
    check(not corrupt.close_day(11,activity,quote) and corrupt.snapshot()==orphan,"rejeu du jour clos ne masque pas un paiement dissocié")
    var dir := DirAccess.open(store.directory)
    if dir!=null:
        for file in dir.get_files():
            dir.remove(file)
    DirAccess.remove_absolute(store.directory)
    print("BILAN INTEGRITE AGREGAT : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
