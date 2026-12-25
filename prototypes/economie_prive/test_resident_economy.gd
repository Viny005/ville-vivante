extends SceneTree
const Econ = preload("res://resident_economy.gd")
const Rules = preload("res://reglages/economie_habitants.gd")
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

func fixture() -> Array:
    return [
        {"id":10,"mineur":false,"niveau":1,"metier":"docker","quartier":"akwa"},
        {"id":20,"mineur":false,"niveau":1,"metier":"vendeuse_beignets","quartier":"akwa"},
        {"id":30,"mineur":false,"niveau":2,"metier":"taxi","quartier":"akwa"},
        {"id":40,"mineur":true,"niveau":3,"metier":"eleve","quartier":"akwa"},
        {"id":50,"mineur":false,"niveau":1,"metier":"retraite","quartier":"deido"},
        {"id":60,"mineur":false,"niveau":1,"metier":"etudiant","quartier":"deido"}]

func worked(id: int, day: int) -> Dictionary:
    return {"worked":id in [10,20,30] and day%7<5,"commute":id==10 and day%7<5}

func quotes(id: int, category: String, _day: int) -> Dictionary:
    if id==10 and category=="repas":
        return {"seller":20,"amount":500}
    if id==10 and category=="transport":
        return {"seller":30,"amount":300}
    if id==50 and category=="repas":
        return {"seller":-1,"amount":200}
    return {}

func no_quote(_id: int, _category: String, _day: int) -> Dictionary:
    return {}

func _initialize() -> void:
    var e := Econ.new()
    var c := Rules.defaults()
    check(Schema.valider(Rules.schema(),c).is_empty(),"schéma F2 autonome valide")
    check(e.start_new(fixture(),c) and e.last_day()==-1,"population par identifiants stables")
    var before := e.snapshot()
    check(not e.start_new(fixture(),c) and e.snapshot()==before,"pas de double initialisation")
    check(e.account(40).cash==0,"aucun compte actif pour les mineurs")
    check(e.advance_through(0,worked,quotes),"premier jour traité")
    check(e.account(10).cash==14200 and e.account(10).revenu_externe==3000 and e.account(10).achats_locaux==800,"revenu salarié et dépenses")
    check(e.account(20).cash==12500 and e.account(30).cash==30300 and e.account(20).recettes_locales==500,"vendeur et chauffeur reçoivent le paiement")
    check(e.account(50).cash==13300 and e.account(50).depense_externe==200,"pension et dépense extérieure")
    var totals := e.totals()
    check(totals.cash==totals.initial+totals.revenu_externe-totals.depense_externe and totals.achats_locaux==totals.recettes_locales,"conservation monétaire globale")
    before = e.snapshot()
    check(e.advance_through(0,worked,quotes) and e.snapshot()==before,"jour rejoué sans double paiement")
    check(not e.advance_through(-1,worked,quotes) and e.snapshot()==before,"retour temporel refusé")
    var restored := Econ.new()
    check(restored.restore(JSON.parse_string(JSON.stringify(before)),fixture(),c) and restored.snapshot()==before,"aller-retour JSON avec identifiants")
    check(restored.advance_through(6,worked,quotes) and e.advance_through(6,worked,quotes) and restored.snapshot()==e.snapshot(),"continuité déterministe après reprise")
    check(e.account(10).revenu_externe==15000 and e.account(10).achats_locaux==500*7+300*5,"week-end sans salaire ni trajet imposé")
    check(e.account(60).cash==12000,"stabilité longue sans revenus ni achat")
    check(e.account(40).values().all(func(v):return v==0),"les mineurs restent hors des transactions")
    before = e.snapshot()
    var invalid := func(id: int, category: String, day: int): return {"seller":40,"amount":500} if id==10 and category=="repas" else quotes(id,category,day)
    check(not e.advance_through(7,worked,invalid) and e.last_day()==6 and e.snapshot()==before,"devis à un mineur refusé sans mutation partielle")
    var self_sale := func(id:int, category:String, _day:int):return {"seller":id,"amount":50} if category=="repas" else {}
    check(not e.advance_through(7,worked,self_sale) and e.snapshot()==before,"vente à soi-même refusée")
    var neg := func(_id:int,_category:String,_day:int): return {"seller":-1,"amount":-20}
    check(not e.advance_through(7,worked,neg) and e.snapshot()==before,"prix négatif refusé atomiquement")
    var bad_activity := func(_id:int,_day:int):return {"worked":true,"commute":"yes"}
    check(not e.advance_through(7,bad_activity,quotes) and e.snapshot()==before,"activité invalide sans effet")
    var altered := c.duplicate()
    altered.solde_niveau_1 = 99999
    altered.revenu_niveau_1 = 0
    check(e.configure(altered) and e.snapshot()==before,"F2 modifie les règles futures et non les comptes existants")
    check(e.advance_through(7,worked,no_quote) and e.account(10).revenu_externe==15000,"revenu F2 modifié au jour suivant")
    var no := altered.duplicate()
    no.part_depense = 0.0
    check(e.configure(no),"budget zéro permis")
    var cash_at: int = e.account(10).cash
    check(e.advance_through(8,worked,quotes) and e.account(10).cash==cash_at and e.account(10).refus>=2,"achat refusé sans solde négatif")
    var off := no.duplicate()
    off.actif = false
    var frozen := e.totals()
    check(e.configure(off) and e.advance_through(100,worked,quotes) and e.last_day()==39 and e.totals()==frozen,"rattrapage limité à 31 jours et simulation désactivable")
    check(e.advance_through(100,worked,quotes) and e.advance_through(100,worked,quotes) and e.last_day()==100 and e.totals()==frozen,"rattrapage progressif sans duplication")
    before = e.snapshot()
    var tamper := before.duplicate(true)
    tamper.accounts["10"].cash += 1
    check(not e.restore(tamper,fixture(),off) and e.snapshot()==before,"solde incohérent refusé à la restauration")
    tamper = before.duplicate(true)
    tamper.accounts["10"].achats_locaux += 1
    tamper.accounts["10"].cash -= 1
    check(not e.restore(tamper,fixture(),off) and e.snapshot()==before,"transfert déséquilibré refusé même si compte cohérent")
    var wrong := fixture()
    wrong[0].metier = "cadre"
    check(not e.restore(before,wrong,off) and e.snapshot()==before,"profil différent refusé")
    var invalid_config := off.duplicate()
    invalid_config.revenu_niveau_1 = -1
    check(not e.configure(invalid_config) and not e.restore(before,fixture(),invalid_config) and e.snapshot()==before,"configuration négative rejetée")
    var store := Save.new("user://vv_world_save_test_npc_%d"%Time.get_ticks_usec())
    check(store.save(1,{"residents_economy":before}),"sauvegarde disque des habitants")
    var disk := Econ.new()
    check(disk.restore(store.load_slot(1).get("residents_economy"),fixture(),off) and disk.snapshot()==before,"restauration disque à l'identique")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    var population := []
    for i in 600:
        population.append({"id":i,"mineur":i%8==0,"niveau":1+i%3,"metier":"eleve" if i%8==0 else "docker","quartier":"akwa"})
    var large := Econ.new()
    check(large.start_new(population,c),"600 habitants synthétiques initialisés")
    var start := Time.get_ticks_msec()
    check(large.advance_through(29,func(_id,_day):return {"worked":true,"commute":false},func(_id,_cat,_day):return {"seller":-1,"amount":200}),"600 habitants, 30 jours de simulation")
    print("Mesure isolée 600 habitants / 30 jours : ",Time.get_ticks_msec()-start," ms (pas un benchmark de scène)")
    totals = large.totals()
    check(totals.cash==totals.initial+totals.revenu_externe-totals.depense_externe,"invariant global à grande échelle")
    check(JSON.stringify(large.snapshot()).length()<1000000,"snapshot de 600 comptes compact")
    print("BILAN ECONOMIE HABITANTS : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
