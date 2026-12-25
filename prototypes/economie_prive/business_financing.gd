extends RefCounted
## Réserve de capital d'une seule entreprise et d'un seul propriétaire.
## Les apports proviennent d'un portefeuille existant, jamais d'argent créé.
## Chaque mouvement est préparé sur une copie du portefeuille ; un succès
## débite un côté et crédite l'autre, sans mutation partielle.
## IMPORTANT : cette réserve n'est PAS la caisse opérationnelle BusinessLedger.
## Le coordinateur reserve_transfer.gd permet le transfert direct avec le
## grand livre, sans passer par le portefeuille. Les journaux sont appariés
## bidirectionnellement ; aucun transfert n'est un bénéfice.
## Les identités et la liaison du portefeuille sont garanties par l'appelant ;
## ne pas employer les noms visibles comme identifiants.
const W = preload("res://wallet.gd")
const Schema = preload("res://reglages/schema.gd")
const Rules = preload("res://reglages/financement.gd")
const Business = preload("res://business_ledger.gd")
const VERSION := 2
const LEGACY_VERSION := 1
const MAX_RESERVE := W.MAX_BALANCE
const MAX_TRANSACTIONS := W.MAX_TRANSACTIONS
const MAX_COMPONENT := 20
const MAX_ORDER := 25
var last_error := ""
var _settings := Rules.defaults()
var _business_id := ""
var _owner_id := ""
var _wallet: W
var _ledger: Business
var _reserve := 0
var _journal: Array = []
var _index := {}

func _fail(reason: String) -> bool:
    last_error = reason
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func _component(id: Variant, max_len: int) -> bool:
    # Composants séparés sans ambiguïté par les deux-points.
    return W._valid_id(id) and id.length()<=max_len and not (":" in id)

static func _prefix(business_id: String,owner_id: String) -> String:
    return "fin:"+business_id+":"+owner_id+":"

static func _ledger_prefix(business_id: String,owner_id: String) -> String:
    return "res:"+business_id+":"+owner_id+":"

static func _is_direct(e: Dictionary) -> bool:
    return e.kind in ["to_business","from_business"]

static func _normal_settings(settings: Variant) -> Dictionary:
    if not settings is Dictionary or not Schema.valider(Rules.schema(),settings).is_empty():
        return {}
    return Schema.normaliser(Rules.schema(),Rules.defaults(),settings)

func configure(settings: Dictionary) -> bool:
    var normalized := _normal_settings(settings)
    if normalized.is_empty():
        return _fail("Réglages de financement invalides.")
    # Ne remodèle jamais le capital ni les mouvements déjà enregistrés.
    _settings = normalized
    return _ok()

func settings() -> Dictionary:
    return _settings.duplicate()

func start_new(wallet: W,business_id: Variant,owner_id: Variant,settings_values: Dictionary = {},ledger: Business = null) -> bool:
    if _wallet!=null:
        return _fail("Réserve déjà ouverte.")
    if wallet==null or not _component(business_id,MAX_COMPONENT) or not _component(owner_id,MAX_COMPONENT):
        return _fail("Identité commerciale ou propriétaire invalide.")
    var normalized := _normal_settings(settings_values)
    if normalized.is_empty():
        return _fail("Réglages de financement invalides.")
    if not _wallet_matches(wallet,_prefix(business_id,owner_id),{}):
        return _fail("Des mouvements existent déjà : restaurer la réserve correspondante.")
    if ledger!=null and not _ledger_matches(ledger,_ledger_prefix(business_id,owner_id),{}):
        return _fail("Des écritures de caisse existent déjà : restaurer la réserve correspondante.")
    _wallet = wallet
    _ledger = ledger
    _business_id = business_id
    _owner_id = owner_id
    _settings = normalized
    return _ok()

func reserve() -> int:
    return _reserve if _wallet!=null else -1

func report() -> Dictionary:
    if _wallet==null:
        return {}
    var contributions := 0
    var withdrawals := 0
    var to_business := 0
    var from_business := 0
    for e in _journal:
        match e.kind:
            "contribute": contributions += e.amount
            "withdraw": withdrawals += e.amount
            "to_business": to_business += e.amount
            "from_business": from_business += e.amount
    return {"business_id":_business_id,"owner_id":_owner_id,"reserve":_reserve,
        "apports":contributions,"retraits":withdrawals,"operations":_journal.size(),
        "transferts_vers_caisse":to_business,"transferts_depuis_caisse":from_business}

func contribute(order: Variant,account: Variant,amount: Variant) -> bool:
    return _transfer(order,account,amount,"contribute")

func withdraw(order: Variant,account: Variant,amount: Variant) -> bool:
    return _transfer(order,account,amount,"withdraw")

static func _entry(raw: Variant,json: bool = false) -> Dictionary:
    if not W._exact_keys(raw,["order","kind","account","amount"]) or not _component(raw.order,MAX_ORDER) or raw.kind not in ["contribute","withdraw","to_business","from_business"] or not W._whole_number(raw.amount,MAX_RESERVE,json) or raw.amount<=0:
        return {}
    if raw.kind in ["to_business","from_business"]:
        if raw.account!="":
            return {}
    elif not W._valid_account(raw.account):
        return {}
    return {"order":raw.order,"kind":raw.kind,"account":raw.account,"amount":int(raw.amount)}

static func _expected_wallet(prefix: String,e: Dictionary) -> Dictionary:
    var contribution: bool = e.kind=="contribute"
    return {"id":prefix+e.order,"kind":"pay" if contribution else "earn","source":e.account if contribution else "","destination":"" if contribution else e.account,"amount":e.amount}

## Vérification bidirectionnelle : aucune écriture de la réserve ne doit manquer
## au portefeuille, et aucun mouvement sous son préfixe ne doit être orphelin.
static func _wallet_matches(wallet: W,prefix: String,index: Dictionary) -> bool:
    if wallet==null:
        return false
    var state := wallet.snapshot()
    if state.is_empty() or not state.get("transactions") is Array:
        return false
    var seen := {}
    var expected := 0
    for e in index.values():
        if not _is_direct(e):
            expected += 1
    for tx in state.transactions:
        if not str(tx.id).begins_with(prefix):
            continue
        var order: String = tx.id.substr(prefix.length())
        if not index.has(order) or _is_direct(index[order]) or tx!=_expected_wallet(prefix,index[order]):
            return false
        seen[order] = true
    return seen.size()==expected

static func _expected_ledger(prefix: String,e: Dictionary) -> Dictionary:
    return {"id":prefix+e.order,"kind":"capital_in" if e.kind=="to_business" else "capital_out",
        "item":"","qty":0,"unit":e.amount,"day":-1}

static func _ledger_matches(ledger: Business,prefix: String,index: Dictionary) -> bool:
    var expected := 0
    for e in index.values():
        if _is_direct(e):
            expected += 1
    if ledger==null:
        return expected==0
    var state := ledger.snapshot()
    if state.is_empty():
        return false
    var seen := {}
    for tx in state.journal:
        if not str(tx.id).begins_with(prefix):
            continue
        var order: String = tx.id.substr(prefix.length())
        if not index.has(order) or not _is_direct(index[order]) or tx!=_expected_ledger(prefix,index[order]):
            return false
        seen[order] = true
    return seen.size()==expected

func _transfer(order: Variant,account: Variant,amount: Variant,kind: String) -> bool:
    if _wallet==null:
        return _fail("Réserve non initialisée.")
    var e := _entry({"order":order,"kind":kind,"account":account,"amount":amount})
    if e.is_empty():
        return _fail("Mouvement de financement invalide.")
    var prefix := _prefix(_business_id,_owner_id)
    if not _wallet_matches(_wallet,prefix,_index) or not _ledger_matches(_ledger,_ledger_prefix(_business_id,_owner_id),_index):
        return _fail("Réserve, portefeuille ou caisse désynchronisés.")
    if _index.has(e.order):
        return _ok() if _index[e.order]==e else _fail("Identifiant déjà utilisé autrement.")
    if e.amount>_settings.plafond_operation or _journal.size()>=MAX_TRANSACTIONS:
        return _fail("Plafond de mouvement ou journal atteint.")
    var next_reserve: int = _reserve
    if e.kind=="contribute":
        if e.amount>MAX_RESERVE-_reserve or e.amount>_settings.plafond_reserve-_reserve:
            return _fail("Plafond de réserve atteint.")
        next_reserve += e.amount
    else:
        if not _settings.retraits_autorises or e.amount>_reserve:
            return _fail("Retrait interdit ou réserve insuffisante.")
        next_reserve -= e.amount
    var prepared := W.new()
    if not prepared.restore(_wallet.snapshot()):
        return _fail("Portefeuille initial invalide.")
    var id: String = prefix+e.order
    var applied: bool = prepared.pay(id,e.account,e.amount) if e.kind=="contribute" else prepared.earn(id,e.account,e.amount)
    if not applied:
        return _fail(prepared.last_error)
    # Aucune mutation de la réserve n'a eu lieu. Le restore du portefeuille
    # valide tout avant mutation. Après son succès, seules des affectations
    # simples restent à faire (pas d'await, de callback ni d'effet I/O).
    if not _wallet.restore(prepared.snapshot()):
        return _fail(_wallet.last_error)
    _reserve = next_reserve
    _journal.append(e)
    _index[e.order] = e
    return _ok()

## Appel interne du coordinateur reserve_transfer.gd, qui résout l'identité
## de l'entreprise depuis le registre. Aucun crédit/débit du portefeuille.
## Le seul effet de bord avant publication est le restore du grand livre,
## qui est atomique. Aucune attente ou I/O ne sépare les deux publications.
func _move_direct(ledger: Business,order: Variant,amount: Variant,kind: String) -> bool:
    if _wallet==null or ledger==null or (_ledger!=null and _ledger!=ledger):
        return _fail("Réserve ou caisse indisponible / différente de la caisse liée.")
    var e := _entry({"order":order,"kind":kind,"account":"","amount":amount})
    if e.is_empty() or not _is_direct(e):
        return _fail("Transfert réserve/caisse invalide.")
    var prefix := _ledger_prefix(_business_id,_owner_id)
    if not _wallet_matches(_wallet,_prefix(_business_id,_owner_id),_index) or not _ledger_matches(ledger,prefix,_index):
        return _fail("Réserve, portefeuille ou caisse désynchronisés.")
    if _index.has(e.order):
        return _ok() if _index[e.order]==e else _fail("Identifiant déjà utilisé autrement.")
    if e.amount>_settings.plafond_operation or _journal.size()>=MAX_TRANSACTIONS:
        return _fail("Plafond de mouvement ou journal atteint.")
    var next_reserve: int = _reserve
    if e.kind=="to_business":
        if not _settings.retraits_autorises or e.amount>_reserve:
            return _fail("Mobilisation interdite ou réserve insuffisante.")
        next_reserve -= e.amount
    else:
        if e.amount>MAX_RESERVE-_reserve or e.amount>_settings.plafond_reserve-_reserve:
            return _fail("Plafond de réserve atteint.")
        next_reserve += e.amount
    var prepared := Business.new()
    var rules := ledger.settings()
    if not prepared.restore(ledger.snapshot(),rules):
        return _fail("Caisse initiale invalide.")
    var id: String = prefix+e.order
    var applied: bool = prepared.contribute_capital(id,e.amount) if e.kind=="to_business" else prepared.withdraw_capital(id,e.amount)
    if not applied:
        return _fail(prepared.last_error)
    if not ledger.restore(prepared.snapshot(),rules):
        return _fail(ledger.last_error)
    _ledger = ledger
    _reserve = next_reserve
    _journal.append(e)
    _index[e.order] = e
    return _ok()

func snapshot() -> Dictionary:
    if _wallet==null:
        return {}
    var version := LEGACY_VERSION
    for e in _journal:
        if _is_direct(e):
            version = VERSION
            break
    return {"version":version,"business_id":_business_id,"owner_id":_owner_id,"reserve":_reserve,"journal":_journal.duplicate(true)}

## L'appelant charge d'abord une copie du portefeuille sauvegardé et,
## pour v2, de la caisse commerciale. Mettre ensuite les trois objets en
## place ensemble dans la sauvegarde globale ; jamais restaurer un seul côté.
## JSON peut convertir les entiers en float : validation et normalisation.
func restore(candidate: Variant,wallet: W,business_id: Variant,owner_id: Variant,settings_values: Dictionary = {},ledger: Business = null) -> bool:
    if wallet==null or not _component(business_id,MAX_COMPONENT) or not _component(owner_id,MAX_COMPONENT):
        return _fail("Identité commerciale ou propriétaire invalide.")
    if _wallet!=null and (_business_id!=business_id or _owner_id!=owner_id):
        return _fail("La réserve active appartient à une autre identité.")
    if not W._exact_keys(candidate,["version","business_id","owner_id","reserve","journal"]) or not W._whole_number(candidate.version,VERSION,true) or int(candidate.version) not in [LEGACY_VERSION,VERSION] or candidate.business_id!=business_id or candidate.owner_id!=owner_id or not W._whole_number(candidate.reserve,MAX_RESERVE,true) or not candidate.journal is Array or candidate.journal.size()>MAX_TRANSACTIONS:
        return _fail("Sauvegarde de financement incompatible.")
    if (candidate.version==VERSION or _ledger!=null) and ledger==null:
        return _fail("La sauvegarde doit être restaurée avec sa caisse commerciale.")
    var normalized := _normal_settings(settings_values)
    if normalized.is_empty():
        return _fail("Réglages de financement invalides.")
    var replay := 0
    var journal: Array = []
    var index := {}
    for raw in candidate.journal:
        var e := _entry(raw,true)
        if e.is_empty() or index.has(e.order) or (candidate.version==LEGACY_VERSION and _is_direct(e)):
            return _fail("Journal de financement invalide ou dupliqué.")
        if e.kind in ["contribute","from_business"]:
            if e.amount>MAX_RESERVE-replay:
                return _fail("Réserve enregistrée trop importante.")
            replay += e.amount
        else:
            if e.amount>replay:
                return _fail("Retrait enregistré excédant la réserve.")
            replay -= e.amount
        journal.append(e)
        index[e.order] = e
    if replay!=int(candidate.reserve) or not _wallet_matches(wallet,_prefix(business_id,owner_id),index) or not _ledger_matches(ledger,_ledger_prefix(business_id,owner_id),index):
        return _fail("Solde ou mouvements de financement incohérents avec le portefeuille ou la caisse.")
    # La nouvelle règle F2 n'est pas rétroactive sur le journal historique.
    _wallet = wallet
    _ledger = ledger
    _business_id = business_id
    _owner_id = owner_id
    _reserve = replay
    _journal = journal
    _index = index
    _settings = normalized
    return _ok()
