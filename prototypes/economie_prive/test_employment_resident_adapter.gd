extends SceneTree
const Simulation = preload("res://residents/resident_sim.gd")
const Employment = preload("res://employment_contracts.gd")
const Adapter = preload("res://employment_resident_adapter.gd")
const EconomyAdapter = preload("res://resident_economy_adapter.gd")
const Pricing = preload("res://residents/pricing.gd")
var passed := 0
var failed := 0

func check(ok: bool,message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    var sim := Simulation.new()
    check(sim.setup(600,2712),"population commune de 600 habitants")
    var employers := {}
    var site_ids := {}
    var cadres: Array = []
    var minors: Array = []
    for p in sim.town.residents:
        if p.mineur:
            minors.append(p.id)
        elif p.metier=="cadre":
            cadres.append(p.id)
        if not site_ids.has(p.travail):
            var employer := "employeur:%d"%site_ids.size()
            employers[employer] = p.travail
            site_ids[p.travail] = employer
    check(not cadres.is_empty() and not minors.is_empty(),"population contient adultes et mineurs pour tester")
    var employed: int = cadres[0]
    var adult := sim.resident(employed)
    var employer: String = site_ids[adult.travail]
    var wrong_employer: String = employers.keys().filter(func(x):return x!=employer)[0]
    var ledger := Employment.new()
    var adapter := Adapter.new()
    check(adapter.setup(sim,ledger,employers,2712),"association explicite employeurs et graine")
    check(not Adapter.new().setup(sim,ledger,employers,2713),"graine incorrecte rejetée")
    var bad_sites := employers.duplicate()
    bad_sites["double"] = adult.travail
    check(not Adapter.new().setup(sim,ledger,bad_sites),"deux employeurs non distingués refusés")
    bad_sites = {"lieu_inconnu":"ailleurs/nulle_part/42"}
    check(not Adapter.new().setup(sim,ledger,bad_sites),"lieu de travail inconnu refusé")
    var before := ledger.snapshot()
    check(not adapter.hire_resident("mineur",minors[0],site_ids[sim.resident(minors[0]).travail],0),"identité mineure refusée malgré employeur")
    check(not adapter.hire_resident("faux",600,employer,0) and not adapter.hire_resident("faux",-1,employer,0),"identités inexistantes refusées")
    check(not adapter.hire_resident("faux",employed,wrong_employer,0) and ledger.snapshot()==before,"employeur sans lieu compatible refusé sans mutation")
    check(adapter.hire_resident("cadre_1",employed,employer,0,{"shift_start":480,"shift_duration":480,"days":[0,1,2,3,4]}),"embauche explicite d'un adulte de la population")
    check(ledger.contract("cadre_1").employee==Adapter.resident_key(employed) and ledger.contract("cadre_1").age==adult.age,"identité stable et âge lus dans la population")
    before = ledger.snapshot()
    check(adapter.hire_resident("cadre_1",employed,employer,0,{"shift_start":480,"shift_duration":480,"days":[0,1,2,3,4]}) and ledger.snapshot()==before,"rejeu d'embauche sans doublon")
    var plan := adapter.planned_presence("cadre_1",0)
    # Journée normale du cadre : 07:45-12:30 puis 13:30-17:30, décalage
    # quotidien déterministe. Contrat signé 08:00-16:00.
    var shift := sim._shift(employed,0)
    var expected := maxi(0,mini(960,750+shift)-maxi(480,465+shift))+maxi(0,mini(960,1050+shift)-maxi(480,810+shift))
    check(plan.planned_minutes==expected and plan.planned_minutes<480 and plan.source=="routine_prevue","intersections horaires exactes, pause déjeuner exclue")
    check(ledger.snapshot()==before and ledger.pending_payroll().is_empty(),"lecture de présence sans nouvelle dette")
    check(adapter.planned_presence("cadre_1",5).planned_minutes==0 and not adapter.planned_presence("cadre_1",5).scheduled,"jour de repos du contrat")
    check(adapter.legacy_income_exclusions(5).get(employed)=="cadre_1","revenu historique exclu même jour de repos contractuel")
    check(adapter.planned_presence("inexistant",0).is_empty(),"présence sans contrat signé refusée")
    check(not adapter.record_planned_closed_day("cadre_1",0,1440) and ledger.snapshot()==before,"option de paie estimée désactivée par défaut")
    check(not adapter.record_planned_closed_day("cadre_1",0,1439,true) and ledger.snapshot()==before,"journée courante non enregistrée")
    var prices := Pricing.new()
    prices.setup(sim)
    var economy := EconomyAdapter.new()
    check(economy.setup(sim,prices),"ancienne économie disponible en parallèle pour contrôle")
    var economy_before := economy.economy.snapshot()
    check(adapter.record_planned_closed_day("cadre_1",0,1440,true),"opt-in explicite de la présence prévue après journée close")
    check(ledger.pending_payroll().size()==1 and ledger.pending_payroll()[0].worked_minutes==expected and not ledger.payroll_status(Employment.payroll_id("cadre_1",0)).paid,"créance au prorata mais aucun paiement confirmé")
    check(economy.economy.snapshot()==economy_before,"aucune mutation des revenus de l'économie existante")
    before = ledger.snapshot()
    check(adapter.record_planned_closed_day("cadre_1",0,1440,true) and ledger.snapshot()==before,"rejeu de présence idempotent")
    check(not adapter.record_planned_closed_day("cadre_1",5,8640,true),"jour de repos ne crée aucune absence rémunérée")
    check(ledger.terminate("cadre_1",2) and adapter.legacy_income_exclusions(2).is_empty(),"rupture libère exclusion salaire historique à date effective")
    check(ledger.pending_payroll().size()==1,"rupture conserve dette salariale")
    check(adapter.planned_presence("cadre_1",2).planned_minutes==0,"pas de présence après rupture")

    # Vérification étendue sur l'intégralité de la population de cette PR.
    # Contrats synthétiques de test uniquement pour les adultes ayant une
    # activité rémunérée prévue connue, jamais une signature automatique en jeu.
    var all_ledgers := Employment.new()
    var all_adapter := Adapter.new()
    check(all_adapter.setup(sim,all_ledgers,employers),"adaptateur population entière")
    var hires := 0
    var excluded_minors := 0
    var valid := true
    var expected_worker_ids := {}
    var start := Time.get_ticks_msec()
    for person in sim.town.residents:
        if person.mineur:
            excluded_minors += 1
            valid = valid and not all_adapter.hire_resident("m_%d"%person.id,person.id,site_ids[person.travail],0)
            continue
        var has_work := false
        for block in sim._schedule(person.id,0):
            if block.activite in Adapter.WORK and block.lieu=="travail":
                has_work = true
                break
        if not has_work:
            continue
        var cid := "emp_%d"%person.id
        valid = valid and all_adapter.hire_resident(cid,person.id,site_ids[person.travail],0)
        expected_worker_ids[person.id] = cid
        hires += 1
    check(valid and hires>0 and excluded_minors>0,"adultes travailleurs de la population vérifiés, tous les mineurs rejetés")
    check(all_adapter.legacy_income_exclusions(0)==expected_worker_ids,"une exclusion explicite par contrat signé (jamais par métier seul)")
    var booked := 0
    var bounded := true
    var total_minutes := 0
    for person_id in expected_worker_ids:
        var c_id: String = expected_worker_ids[person_id]
        var row := all_adapter.planned_presence(c_id,0)
        bounded = bounded and row.get("planned_minutes",-1)>=0 and row.planned_minutes<=all_ledgers.contract(c_id).shift_duration
        valid = valid and all_adapter.record_planned_closed_day(c_id,0,1440,true)
        total_minutes += row.planned_minutes
        booked += 1
    check(valid and bounded and booked==hires and total_minutes>0,"présences sur population entière bornées par contrats")
    check(all_ledgers.pending_payroll().size()>0 and all_ledgers.pending_payroll().size()<=hires,"paies dues uniquement aux présences positives")
    check(all_ledgers.pending_payroll().all(func(row):return not all_ledgers.payroll_status(row.id).paid),"aucune paie effectivement acquittée")
    print("Population 600 : ",hires," contrats de test, ",excluded_minors," mineurs exclus, ",total_minutes," minutes prévues ; exécution ",Time.get_ticks_msec()-start," ms")
    var persisted := all_ledgers.snapshot()
    var restored := Employment.new()
    check(restored.restore(JSON.parse_string(JSON.stringify(persisted))),"restauration du journal emploi étendu")
    var reattached := Adapter.new()
    check(reattached.setup(sim,restored,employers,2712) and reattached.legacy_income_exclusions(0)==expected_worker_ids,"réattachement et exclusions après restauration")
    var unknown := Employment.new()
    check(unknown.hire("faux","habitant:9999",employer,30,0) and not Adapter.new().setup(sim,unknown,employers),"contrat brut signé avec identité inconnue détecté")
    var forged_age := Employment.new()
    check(forged_age.hire("faux",Adapter.resident_key(employed),employer,adult.age+1,0) and not Adapter.new().setup(sim,forged_age,employers),"âge signé incohérent détecté au raccord")
    var wrong := Employment.new()
    check(wrong.hire("faux",Adapter.resident_key(employed),wrong_employer,adult.age,0) and not Adapter.new().setup(sim,wrong,employers),"contrat brut avec employeur incohérent détecté")
    check(sim.setup(600,2713) and reattached.planned_presence(expected_worker_ids.values()[0],0).is_empty(),"régénération de ville détectée après attachement")
    print("BILAN ADAPTATEUR EMPLOI HABITANTS : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
