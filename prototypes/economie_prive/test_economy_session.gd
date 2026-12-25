extends SceneTree
const Session = preload("res://economy_session.gd")
const Rules = preload("res://reglages/economie.gd")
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
    var s := Session.new()
    var c := Rules.defaults()
    check(Schema.valider(Rules.schema(),c).is_empty(),"module F2 compatible avec le schéma commun")
    c.slot_0_especes = 1500
    c.slot_1_banque = 2500
    check(s.start_new(c),"initialiser une nouvelle partie depuis F2")
    check(s.cash(0)==1500 and s.cash(1)==0 and s.balances(1).bank==2500,"soldes indépendants par slot stable")
    check(s.cash(2)==0 and s.cash(3)==-1 and s.cash(0.0)==-1,"état par défaut et slots invalides")
    var before := s.snapshot()
    check(not s.start_new(Rules.defaults()) and s.snapshot()==before,"F2 ne réinitialise pas une partie active")
    check(s.receive_reward("akwa-repere-v1",0,2000) and s.cash(0)==3500,"récompense créditée")
    before = s.snapshot()
    check(s.receive_reward("akwa-repere-v1",0,2000) and s.snapshot()==before,"récompense idempotente")
    check(not s.receive_reward("akwa-repere-v1",1,2000) and s.snapshot()==before,"récompense unique entre protagonistes")
    check(not s.receive_reward("akwa-repere-v1",0,3000) and s.snapshot()==before,"rejeu avec montant modifié refusé")
    check(not s.receive_reward("",0,100) and not s.receive_reward("z".repeat(90),0,100) and not s.receive_reward("a",0,0),"récompenses malformées rejetées")
    check(s.pay_cash("demarche:1",0,500) and s.cash(0)==3000,"dépense débitée une seule fois")
    check(s.pay_cash("demarche:1",0,500) and s.cash(0)==3000,"rejeu du paiement sans double débit")
    before = s.snapshot()
    check(not s.pay_cash("mission:forged",0,100) and not s.pay_cash("too-much",2,100) and not s.move_funds("mission:forged",0,"cash","bank",100) and s.snapshot()==before,"paiement non autorisé ou sans provision ne modifie rien")
    check(s.move_funds("deposit:1",0,"cash","bank",1000) and s.cash(0)==2000 and s.balances(0).bank==1000,"dépôt cohérent")
    var restored := Session.new()
    before = s.snapshot()
    check(restored.restore(JSON.parse_string(JSON.stringify(before))) and restored.snapshot()==before,"restauration JSON à l'identique")
    check(restored.receive_reward("akwa-repere-v1",0,2000) and restored.cash(0)==2000,"pas de double récompense après rechargement")
    var forged := before.duplicate(true)
    forged.wallets[1].transactions.append({"id":"mission:akwa-repere-v1","kind":"earn","source":"","destination":"cash","amount":2000})
    forged.wallets[1].balances.cash = 2000
    check(not restored.restore(forged) and restored.snapshot()==before,"restauration atomique : récompense dupliquée détectée")
    forged = before.duplicate(true)
    forged.wallets[2].balances.cash = 9999
    check(not restored.restore(forged) and restored.snapshot()==before,"restauration atomique : portefeuille falsifié")
    var bad := Rules.defaults()
    bad.slot_0_especes = -1
    check(not Session.new().start_new(bad),"solde initial négatif refusé par le schéma")
    var store := Save.new("user://vv_world_save_test_economy_%d" % Time.get_ticks_usec())
    check(store.save(1,{"economy":before}),"écriture sur disque de l'économie")
    var disk := Session.new()
    check(disk.restore(store.load_slot(1).get("economy")) and disk.snapshot()==before,"relecture sur disque de tous les comptes")
    check(disk.receive_reward("akwa-repere-v1",0,2000) and disk.cash(0)==2000,"récompense non redonnée après lecture disque")
    DirAccess.remove_absolute(store.directory.path_join("slot-1.json"))
    DirAccess.remove_absolute(store.directory)
    print("BILAN SESSION ECONOMIE : ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
