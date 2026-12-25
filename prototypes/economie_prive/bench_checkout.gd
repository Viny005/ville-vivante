extends SceneTree
const Bundle = preload("res://economic_bundle.gd")
const Store = preload("res://world_save.gd")

func _initialize() -> void:
    for size in [0,100,1000,4000]:
        var store := Store.new("user://vv_world_save_test_bench_%d_%d"%[size,Time.get_ticks_usec()])
        var b := Bundle.new()
        var pop := [{"id":1,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"}]
        var cfg := {"marche":{}}
        var ok := b.start_new(pop,{"slot_0_especes":100000},{},cfg)
        ok = ok and b.shop("marche").buy_stock("init","riz",20,100)
        for i in size:
            ok = ok and b.player.pay_cash("taxi:%d"%i,0,1)
        ok = ok and b.save(store,1)
        var samples := []
        for i in 7:
            var start := Time.get_ticks_usec()
            ok = ok and b.purchase_saved(store,1,0,"marche","lot%d"%i,"riz",1,150)
            samples.append((Time.get_ticks_usec()-start)/1000.0)
        var disk := Bundle.new()
        ok = ok and disk.load_slot(store,1,pop,{},cfg) and disk.snapshot()==b.snapshot()
        ok = ok and disk.player.cash(0)==100000-size-1050 and disk.shop("marche").stock("riz").qty==13
        samples.sort()
        print("journal=",size," ok=",ok," median_ms=",samples[3]," max_ms=",samples[-1]," ",store.last_error," ",b.last_error)
        var folder := DirAccess.open(store.directory)
        if folder:
            for name in folder.get_files():
                folder.remove(name)
            DirAccess.remove_absolute(store.directory)
        if not ok:
            quit(1)
            return
    quit(0)
