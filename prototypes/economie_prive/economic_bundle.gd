extends RefCounted
## Agrégat privé : sauvegarder/restaurer ensemble les trois portefeuilles,
## la simulation financière des habitants et les registres de commerces.
## Les paiements achat: sont appariés au moment de la restauration et avant
## l'écriture disque. Ne remplace pas encore le snapshot global de la scène.
const Session = preload("res://economy_session.gd")
const Residents = preload("res://resident_economy.gd")
const Business = preload("res://business_ledger.gd")
const Purchase = preload("res://business_purchase.gd")
const W = preload("res://wallet.gd")
const Store = preload("res://world_save.gd")
const VERSION := 1
const MAX_SHOPS := 64
var player := Session.new()
var residents := Residents.new()
var _shops := {}
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func _shop_id(id: Variant) -> bool:
    return id is String and id.length()<=24 and id.is_valid_identifier()

static func _shop_settings(configs: Variant) -> bool:
    if not configs is Dictionary or configs.size()>MAX_SHOPS:
        return false
    for id in configs:
        if not _shop_id(id) or not configs[id] is Dictionary:
            return false
    return true

func start_new(population: Array, player_config: Dictionary, resident_config: Dictionary, shop_configs: Dictionary, first_day: int = 0) -> bool:
    if not player.snapshot().is_empty() or not residents.snapshot().is_empty() or not _shops.is_empty() or not _shop_settings(shop_configs):
        return _fail("Partie déjà initialisée ou registre commercial invalide.")
    var p := Session.new()
    var r := Residents.new()
    if not p.start_new(player_config):
        return _fail(p.last_error)
    if not r.start_new(population,resident_config,first_day):
        return _fail(r.last_error)
    var shops := {}
    for id in shop_configs:
        var b := Business.new()
        if not b.start_new(shop_configs[id],first_day):
            return _fail(b.last_error)
        shops[id] = b
    player = p
    residents = r
    _shops = shops
    return _ok()

func shop(id: String) -> Business:
    return _shops.get(id)

## ID de commande composé par l'agrégat pour empêcher une confusion entre
## boutiques et protagonistes. Une commande peut être rejouée à l'identique.
func purchase(slot: Variant, shop_id: Variant, event_id: Variant, article: Variant, qty: Variant, quote: Variant, account: Variant = "cash") -> bool:
    if not player._valid_slot(slot) or not _shop_id(shop_id) or not _shops.has(shop_id) or not W._valid_id(event_id) or event_id.length()>32:
        return _fail("Acheteur, boutique ou commande invalide.")
    var order := "%s:slot_%d:%s"%[shop_id,slot,event_id]
    var tx := Purchase.new()
    if not tx.purchase(player._wallets[slot],_shops[shop_id],order,article,qty,quote,account):
        return _fail(tx.last_error)
    return _ok()

## Vérifier la correspondance bijective de chaque débit achat: d'un joueur
## et de chaque vente joueur de la caisse commerciale. Les ventes sans ce
## préfixe sont d'autres transactions et ne sont pas déclarées payées par lui.
static func _pairs(p: Dictionary, shops: Dictionary) -> String:
    var debits := {}
    for slot in p.wallets.size():
        for tx in p.wallets[slot].transactions:
            if tx.id.begins_with("paie:") or tx.id.begins_with("fin:") or tx.id.begins_with("res:"):
                return "Mouvement lié à un état emploi/financement absent de cet agrégat v1."
            if not tx.id.begins_with("achat:"):
                continue
            var parts: PackedStringArray = tx.id.split(":",true,3)
            if parts.size()!=4 or not _shop_id(parts[1]) or parts[2]!="slot_%d"%slot or not W._valid_id(parts[3]) or not shops.has(parts[1]) or tx.kind!="pay" or debits.has(tx.id):
                return "Débit commercial non apparié ou identifiant invalide."
            debits[tx.id] = {"shop":parts[1],"amount":tx.amount}
    for shop_id in shops:
        for tx in shops[shop_id].journal:
            if tx.kind=="payroll" or tx.id.begins_with("res:") or tx.id.begins_with("paie:") or tx.id.begins_with("fin:"):
                return "Écriture salariale ou transfert de réserve sans son registre associé."
            if not tx.id.begins_with("achat:"):
                continue
            if tx.kind!="sale" or not debits.has(tx.id) or debits[tx.id].shop!=shop_id or debits[tx.id].amount!=tx.qty*tx.unit:
                return "Vente commerciale non appariée ou montant différent."
            debits.erase(tx.id)
    if not debits.is_empty():
        return "Des paiements joueurs n'ont aucune vente correspondante."
    return ""

## Clôture commune d'un seul jour, atomique entre les comptes autonomes
## et les caisses. Les fournisseurs doivent être des fonctions de lecture :
## leurs effets externes éventuels ne peuvent pas être annulés.
## Les références des commerces et des habitants sont remplacées au succès,
## comme lors d'une restauration ; résoudre à nouveau les instances.
func close_day(day: Variant,activity: Callable,quote: Callable) -> bool:
    var state := snapshot()
    if state.is_empty() or not W._whole_number(day,Residents.MAX_DAY) or not activity.is_valid() or not quote.is_valid():
        return _fail("Jour, état ou fournisseurs économiques invalides.")
    var previous := residents.last_day()
    for id in _shops:
        if _shops[id].report().last_day!=previous:
            return _fail("Horloges désynchronisées : restaurer un état cohérent.")
    if day==previous:
        return _ok()
    if day!=previous+1:
        return _fail("La clôture commune doit suivre le jour précédent.")
    var error := _pairs(state.player,state.shops)
    if not error.is_empty():
        return _fail(error)
    var r := Residents.new()
    if not r.restore(state.residents,state.residents.profiles.values(),residents._settings):
        return _fail(r.last_error)
    var prepared := {}
    for id in _shops:
        var b := Business.new()
        if not b.restore(state.shops[id],_shops[id].settings()) or not b.close_day(day):
            return _fail(b.last_error)
        prepared[id] = b
    if not r.advance_through(day,activity,quote) or r.last_day()!=day:
        return _fail(r.last_error if not r.last_error.is_empty() else "Clôture des habitants incomplète.")
    residents = r
    _shops = prepared
    return _ok()

func snapshot() -> Dictionary:
    var p := player.snapshot()
    var r := residents.snapshot()
    if p.is_empty() or r.is_empty():
        return {}
    var shops := {}
    for id in _shops:
        shops[id] = _shops[id].snapshot()
    return {"version":VERSION,"player":p,"residents":r,"shops":shops}

## La restauration prépare de nouvelles instances indépendantes et ne publie
## leurs références qu'une fois tous les états et les doubles écritures validés.
## Tout appelant doit toujours résoudre ses références depuis cet agrégat.
func restore(state: Variant,population: Array,resident_config: Dictionary,shop_configs: Dictionary) -> bool:
    if not W._exact_keys(state,["version","player","residents","shops"]) or not W._whole_number(state.version,VERSION,true) or state.version!=VERSION or not _shop_settings(shop_configs) or not W._exact_keys(state.shops,shop_configs.keys()):
        return _fail("Format ou registre de sauvegarde économique incompatible.")
    var p := Session.new()
    var r := Residents.new()
    if not p.restore(state.player):
        return _fail(p.last_error)
    if not r.restore(state.residents,population,resident_config):
        return _fail(r.last_error)
    var shops := {}
    var normalized := {}
    for id in shop_configs:
        var b := Business.new()
        if not b.restore(state.shops[id],shop_configs[id]):
            return _fail(b.last_error)
        shops[id] = b
        normalized[id] = b.snapshot()
    var error := _pairs(p.snapshot(),normalized)
    if not error.is_empty():
        return _fail(error)
    player = p
    residents = r
    _shops = shops
    return _ok()

func save(store: Store, slot: int) -> bool:
    if store==null:
        return _fail("Service de sauvegarde absent.")
    var state := snapshot()
    if state.is_empty():
        return _fail("État économique non initialisé.")
    var error := _pairs(state.player,state.shops)
    if not error.is_empty():
        return _fail(error)
    if not store.save(slot,{"economic_bundle":state}):
        return _fail(store.last_error)
    return _ok()

func load_slot(store: Store,slot: int,population: Array,resident_config: Dictionary,shop_configs: Dictionary) -> bool:
    if store==null:
        return _fail("Service de sauvegarde absent.")
    # Le validateur sémantique permet au service de sélectionner le secours si
    # la copie primaire est valide au niveau de l'empreinte mais incohérente.
    var validator := func(payload: Dictionary):
        if not W._exact_keys(payload,["economic_bundle"]):
            return false
        var probe = get_script().new()
        return probe.restore(payload.economic_bundle,population,resident_config,shop_configs)
    var document := store.load_slot(slot,validator)
    if document.is_empty():
        return _fail(store.last_error)
    return restore(document.economic_bundle,population,resident_config,shop_configs)
