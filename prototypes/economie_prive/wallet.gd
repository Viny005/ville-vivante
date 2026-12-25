extends RefCounted
## Portefeuille fictif d'un protagoniste. Montants en FCFA entiers, sans dette.
## Les trois comptes sont locaux au jeu : aucune opération financière réelle.
## Toute transaction porte un identifiant unique. Un événement répété avec
## exactement les mêmes paramètres est accepté sans modifier les soldes.
## La restauration rejoue le journal et n'applique l'état qu'après validation.
##
## API : configure({cash, bank, mobile}), balance(account), balances(), total(),
## earn(id, account, amount), pay(id, account, amount),
## transfer(id, source, destination, amount), deposit(id, amount),
## withdraw(id, amount), has_transaction(id), transaction(id) (copie ou {}),
## snapshot(), restore(snapshot). Toutes les mutations
## renvoient true/false ; last_error expose la raison du dernier rejet.
## Configurer une seule fois à l'initialisation, ou restaurer une sauvegarde.
## Un portefeuille neuf non configuré commence à zéro ; un premier mouvement
## valide verrouille également l'initialisation.
## Les identifiants sont propres au portefeuille : 1..80 caractères ASCII.
## Aucun élagage de journal : au plafond, les nouveaux mouvements sont
## refusés, mais les répétitions déjà enregistrées restent idempotentes.

const ACCOUNTS := ["cash", "bank", "mobile"]
const VERSION := 1
const MAX_BALANCE := 1_000_000_000
const MAX_TRANSACTIONS := 4096
const MAX_ID_LENGTH := 80
const _ZERO := {"cash": 0, "bank": 0, "mobile": 0}
const _ALLOWED_ID := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._:-"

var last_error := ""
var _configured := false
var _initial: Dictionary = _ZERO.duplicate()
var _balances: Dictionary = _ZERO.duplicate()
var _journal: Array = []
var _index: Dictionary = {}

func _fail(reason: String) -> bool:
    last_error = reason
    return false

func _success() -> bool:
    last_error = ""
    return true

static func _exact_keys(value: Variant, keys: Array) -> bool:
    return value is Dictionary and value.size() == keys.size() and value.has_all(keys)

static func _whole_number(value: Variant, maximum: int, from_json: bool = false) -> bool:
    if typeof(value) == TYPE_INT:
        return value >= 0 and value <= maximum
    # Godot JSON.parse_string décode les nombres en float. N'accepter que
    # les valeurs entières exactes et bornées à la restauration ; aucun float
    # n'est accepté dans une opération monétaire normale.
    if from_json and typeof(value) == TYPE_FLOAT:
        return is_finite(value) and value >= 0.0 and value <= float(maximum) and floorf(value) == value
    return false

static func _valid_account(account: Variant) -> bool:
    return typeof(account) == TYPE_STRING and account in ACCOUNTS

static func _valid_id(id: Variant) -> bool:
    if typeof(id) != TYPE_STRING or id.is_empty() or id.length() > MAX_ID_LENGTH:
        return false
    for i in range(id.length()):
        if not _ALLOWED_ID.contains(id.substr(i, 1)):
            return false
    return true

static func _normalize_balances(value: Variant, from_json: bool = false) -> Dictionary:
    if not _exact_keys(value, ACCOUNTS):
        return {}
    var normalized := {}
    for account in ACCOUNTS:
        if not _whole_number(value[account], MAX_BALANCE, from_json):
            return {}
        normalized[account] = int(value[account])
    return normalized

func configure(initial: Variant) -> bool:
    if _configured:
        return _fail("Portefeuille déjà initialisé.")
    var normalized := _normalize_balances(initial)
    if normalized.is_empty():
        return _fail("Soldes de départ invalides.")
    _initial = normalized.duplicate()
    _balances = normalized.duplicate()
    _configured = true
    return _success()

func balance(account: Variant) -> int:
    # -1 est un indicateur d'erreur, jamais un solde enregistré.
    if not _valid_account(account):
        return -1
    return _balances[account]

func balances() -> Dictionary:
    return _balances.duplicate()

func total() -> int:
    return _balances.cash + _balances.bank + _balances.mobile

func has_transaction(id: Variant) -> bool:
    return _valid_id(id) and _index.has(id)

func transaction(id: Variant) -> Dictionary:
    if not has_transaction(id):
        return {}
    return _index[id].duplicate()

func earn(id: Variant, account: Variant, amount: Variant) -> bool:
    return _transact({"id": id, "kind": "earn", "source": "", "destination": account, "amount": amount})

func pay(id: Variant, account: Variant, amount: Variant) -> bool:
    return _transact({"id": id, "kind": "pay", "source": account, "destination": "", "amount": amount})

func transfer(id: Variant, source: Variant, destination: Variant, amount: Variant) -> bool:
    return _transact({"id": id, "kind": "transfer", "source": source, "destination": destination, "amount": amount})

func deposit(id: Variant, amount: Variant) -> bool:
    return transfer(id, "cash", "bank", amount)

func withdraw(id: Variant, amount: Variant) -> bool:
    return transfer(id, "bank", "cash", amount)

static func _normalize_entry(entry: Variant, from_json: bool = false) -> Dictionary:
    if not _exact_keys(entry, ["id", "kind", "source", "destination", "amount"]):
        return {}
    if not _valid_id(entry.id) or not _whole_number(entry.amount, MAX_BALANCE, from_json) or entry.amount <= 0:
        return {}
    if typeof(entry.kind) != TYPE_STRING or typeof(entry.source) != TYPE_STRING or typeof(entry.destination) != TYPE_STRING:
        return {}
    match entry.kind:
        "earn":
            if entry.source != "" or not _valid_account(entry.destination):
                return {}
        "pay":
            if entry.destination != "" or not _valid_account(entry.source):
                return {}
        "transfer":
            if not _valid_account(entry.source) or not _valid_account(entry.destination) or entry.source == entry.destination:
                return {}
        _:
            return {}
    return {"id": entry.id, "kind": entry.kind, "source": entry.source, "destination": entry.destination, "amount": int(entry.amount)}

# Applique seulement un mouvement normalisé ; tous les contrôles précèdent
# les écritures. Utilisé également pour reconstruire une sauvegarde en local.
static func _apply_entry(target: Dictionary, entry: Dictionary) -> bool:
    var amount: int = entry.amount
    var source: String = entry.source
    var destination: String = entry.destination
    if not source.is_empty() and target[source] < amount:
        return false
    if not destination.is_empty() and target[destination] > MAX_BALANCE - amount:
        return false
    if not source.is_empty():
        target[source] -= amount
    if not destination.is_empty():
        target[destination] += amount
    return true

func _transact(candidate: Dictionary) -> bool:
    var entry := _normalize_entry(candidate)
    if entry.is_empty():
        return _fail("Transaction invalide.")
    if _index.has(entry.id):
        if _index[entry.id] != entry:
            return _fail("Identifiant déjà utilisé pour une autre transaction.")
        return _success()
    if _journal.size() >= MAX_TRANSACTIONS:
        return _fail("Journal de transactions plein.")
    if not _apply_entry(_balances, entry):
        return _fail("Solde insuffisant ou plafond de compte dépassé.")
    _configured = true
    _journal.append(entry)
    _index[entry.id] = entry
    return _success()

func snapshot() -> Dictionary:
    return {"version": VERSION, "initial": _initial.duplicate(), "balances": _balances.duplicate(), "transactions": _journal.duplicate(true)}

func restore(candidate: Variant) -> bool:
    if not _exact_keys(candidate, ["version", "initial", "balances", "transactions"]):
        return _fail("Format de portefeuille invalide.")
    if not _whole_number(candidate.version, VERSION, true) or candidate.version != VERSION:
        return _fail("Version de portefeuille inconnue.")
    var initial := _normalize_balances(candidate.initial, true)
    var expected := _normalize_balances(candidate.balances, true)
    if initial.is_empty() or expected.is_empty():
        return _fail("Soldes enregistrés invalides.")
    if typeof(candidate.transactions) != TYPE_ARRAY or candidate.transactions.size() > MAX_TRANSACTIONS:
        return _fail("Journal enregistré invalide.")
    var replay := initial.duplicate()
    var journal: Array = []
    var index := {}
    for item in candidate.transactions:
        var entry := _normalize_entry(item, true)
        if entry.is_empty() or index.has(entry.id) or not _apply_entry(replay, entry):
            return _fail("Transaction enregistrée invalide ou dupliquée.")
        journal.append(entry)
        index[entry.id] = entry
    if replay != expected:
        return _fail("Les soldes enregistrés ne correspondent pas au journal.")
    _initial = initial
    _balances = replay
    _journal = journal
    _index = index
    _configured = true
    return _success()
