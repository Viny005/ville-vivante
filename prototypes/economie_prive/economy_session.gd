extends RefCounted
## Adaptateur indépendant de la scène, prêt pour le raccord après fusion.
## Les slots numériques sont stables : les noms édités avec F2 ne sont jamais des IDs.
const Wallet = preload("res://wallet.gd")
const Schema = preload("res://reglages/schema.gd")
const Rules = preload("res://reglages/economie.gd")
const VERSION := 1
const REWARD_PREFIX := "mission:"
var _wallets: Array = []
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

func _valid_slot(slot: Variant) -> bool:
    return slot is int and slot>=0 and slot<_wallets.size()

func start_new(config: Dictionary) -> bool:
    if not _wallets.is_empty():
        return _fail("Partie déjà initialisée : les soldes F2 ne sont pas rétroactifs.")
    var error := Schema.valider(Rules.schema(),config)
    if not error.is_empty():
        return _fail(error)
    var normalized := Schema.normaliser(Rules.schema(),Rules.defaults(),config)
    var prepared := []
    for id in Rules.SLOTS:
        var w := Wallet.new()
        if not w.configure({"cash":normalized[id+"_especes"],"bank":normalized[id+"_banque"],"mobile":normalized[id+"_mobile"]}):
            return _fail(w.last_error)
        prepared.append(w)
    _wallets = prepared
    return _ok()

func balances(slot: Variant) -> Dictionary:
    return _wallets[slot].balances() if _valid_slot(slot) else {}

func cash(slot: Variant) -> int:
    return _wallets[slot].balance("cash") if _valid_slot(slot) else -1

## Récompense d'une mission unique pour toute la partie : pas de double crédit
## lors d'un rechargement ni d'un changement de protagoniste.
func receive_reward(mission_id: Variant, slot: Variant, amount: Variant) -> bool:
    if not _valid_slot(slot) or not mission_id is String or not Wallet._valid_id(mission_id) or not Wallet._whole_number(amount,Wallet.MAX_BALANCE) or amount<=0:
        return _fail("Récompense invalide.")
    var tx: String = REWARD_PREFIX+mission_id
    if not Wallet._valid_id(tx):
        return _fail("Identifiant de récompense trop long.")
    for i in _wallets.size():
        if i!=slot and _wallets[i].has_transaction(tx):
            return _fail("Récompense déjà attribuée à un autre protagoniste.")
    if not _wallets[slot].earn(tx,"cash",amount):
        return _fail(_wallets[slot].last_error)
    return _ok()

func pay_cash(id: Variant, slot: Variant, amount: Variant) -> bool:
    if not _valid_slot(slot) or not id is String or id.begins_with(REWARD_PREFIX):
        return _fail("Paiement invalide.")
    if not _wallets[slot].pay(id,"cash",amount):
        return _fail(_wallets[slot].last_error)
    return _ok()

func move_funds(id: Variant, slot: Variant, source: Variant, destination: Variant, amount: Variant) -> bool:
    if not _valid_slot(slot) or not id is String or id.begins_with(REWARD_PREFIX):
        return _fail("Transfert invalide.")
    if not _wallets[slot].transfer(id,source,destination,amount):
        return _fail(_wallets[slot].last_error)
    return _ok()

func snapshot() -> Dictionary:
    if _wallets.size()!=Rules.SLOTS.size():
        return {}
    return {"version":VERSION,"wallets":_wallets.map(func(w): return w.snapshot())}

## Valider tous les portefeuilles et l'unicité des récompenses avant de muter.
## L'état JSON peut avoir des nombres décodés en float entier.
func restore(state: Variant) -> bool:
    if not Wallet._exact_keys(state,["version","wallets"]) or not Wallet._whole_number(state.version,VERSION,true) or state.version!=VERSION or not state.wallets is Array or state.wallets.size()!=Rules.SLOTS.size():
        return _fail("État économique non compatible.")
    var prepared := []
    var claimed := {}
    for raw in state.wallets:
        var w := Wallet.new()
        if not w.restore(raw):
            return _fail(w.last_error)
        for tx in w.snapshot().transactions:
            if tx.id.begins_with(REWARD_PREFIX):
                if not Wallet._valid_id(tx.id.trim_prefix(REWARD_PREFIX)) or tx.kind!="earn" or tx.destination!="cash" or claimed.has(tx.id):
                    return _fail("Récompense de mission incohérente ou dupliquée.")
                claimed[tx.id] = true
        prepared.append(w)
    _wallets = prepared
    return _ok()
