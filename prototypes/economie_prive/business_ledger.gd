extends RefCounted
## Entreprise fictive indépendante. Toute vente consomme un stock réel et
## crédite la caisse commerciale exactement une fois. Le paiement du client
## doit être coordonné ATOMIQUEMENT par le futur raccord (pas de double crédit
## au portefeuille personnel de l'exploitant). N'accède pas au réseau.
const W = preload("res://wallet.gd")
const Schema = preload("res://reglages/schema.gd")
const Rules = preload("res://reglages/commerces.gd")
const VERSION := 3
const CAPITAL_VERSION := 2
const LEGACY_VERSION := 1
const MAX_MONEY := 1000000000000
const MAX_QTY := 100000
const MAX_ITEMS := 64
const MAX_OPERATIONS := 4096
const MAX_DAY := 1000000
var _settings := Rules.defaults()
var _state := {}
var _journal: Array = []
var _index := {}
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func _number(x: Variant, max_value: int, from_json: bool = false) -> bool:
    return W._whole_number(x,max_value,from_json)

func configure(settings: Dictionary) -> bool:
    var error := Schema.valider(Rules.schema(),settings)
    if not error.is_empty():
        return _fail(error)
    var normalized := Schema.normaliser(Rules.schema(),Rules.defaults(),settings)
    error = Rules.coherence(normalized)
    if not error.is_empty():
        return _fail(error)
    _settings = normalized
    return _ok()

static func _empty_state(initial: int,first_day: int = 0) -> Dictionary:
    return {"initial":initial,"cash":initial,"inventory":{},"revenue":0,"purchases":0,"cogs":0,"overhead":0,
        "unpaid_days":0,"last_day":first_day-1,"suspended":false,"capital_in":0,"capital_out":0,"first_day":first_day,"payroll":0}

func start_new(settings: Dictionary = {},first_day: Variant = 0) -> bool:
    if not _state.is_empty():
        return _fail("Commerce déjà ouvert ; F2 ne réinitialise pas sa caisse.")
    if not _number(first_day,MAX_DAY):
        return _fail("Jour de création invalide.")
    if not configure(settings):
        return false
    _state = _empty_state(_settings.capital_depart,first_day)
    return _ok()

func settings() -> Dictionary:
    return _settings.duplicate(true)

func transaction(id: Variant) -> Dictionary:
    if not W._valid_id(id):
        return {}
    return _index.get(id,{}).duplicate()

func stock(item: String) -> Dictionary:
    return _state.get("inventory",{}).get(item,{"qty":0,"value":0}).duplicate()

func cash() -> int:
    return _state.get("cash",-1)

func profit() -> int:
    return _state.get("revenue",0)-_state.get("cogs",0)-_state.get("overhead",0)-_state.get("payroll",0)

## Capital libéré restant : capital d'origine + apports - retraits.
## Les retraits de capital ne sont pas des dividendes. Ils n'excèdent jamais
## ce capital libéré ; le bénéfice ne modifie pas ce montant.
func capital_net() -> int:
    if _state.is_empty():
        return -1
    return _state.initial+_state.capital_in-_state.capital_out

func report() -> Dictionary:
    if _state.is_empty():
        return {}
    var out := _state.duplicate(true)
    var inventory_value := 0
    for s in out.inventory.values():
        inventory_value += s.value
    out["inventory_value"] = inventory_value
    out["profit"] = profit()
    out["capital_net"] = capital_net()
    out["capital_flows_net"] = out.capital_in-out.capital_out
    out["assets"] = out.cash+inventory_value
    return out

## Pas de prix de détail codé en dur. Une estimation de gros dérivée du prix
## externe ; un coût nul (don/stock gratuit) reste un cas fictif valide.
func procurement_unit_cost(retail_quote: Variant) -> int:
    if not _number(retail_quote,MAX_MONEY) or retail_quote<=0:
        return -1
    return roundi(float(retail_quote)*float(_settings.part_cout_gros))

func reorder_quantity(item: String) -> int:
    var amount: int = stock(item).qty
    if amount>_settings.seuil_reappro:
        return 0
    return maxi(0,mini(_settings.stock_cible,_settings.stock_max)-amount)

## Réapprovisionnement autonome lorsque l'heure F2 est atteinte.
## Une seule commande effective par article/jour. Prix externe du service
## pricing.gd ; achats tronqués selon caisse, stock et cible. Pas de dette.
## Renvoie true aussi si aucune commande n'est nécessaire ou possible.
func restock_due(day: Variant, minute: Variant, item: Variant, retail_quote: Variant) -> bool:
    if _state.is_empty() or not _number(day,MAX_DAY) or not _number(minute,1439) or not W._valid_id(item) or item.length()>40 or not _number(retail_quote,MAX_MONEY) or retail_quote<=0:
        return _fail("Plan de réapprovisionnement invalide.")
    if day!=_state.last_day+1:
        return _fail("Les jours précédents doivent être clôturés avant réapprovisionnement.")
    if minute<_settings.creneau_reappro or _state.suspended:
        return _ok()
    var id := "restock:%d:%s"%[day,item]
    if _index.has(id):
        return _ok()
    var qty := reorder_quantity(item)
    var cost := procurement_unit_cost(retail_quote)
    if cost>0:
        @warning_ignore("integer_division")
        qty = mini(qty,_state.cash/cost)
    if qty<=0:
        return _ok()
    return _commit({"id":id,"kind":"supply","item":item,"qty":qty,"unit":cost,"day":-1})

func buy_stock(id: Variant,item: Variant,quantity: Variant,unit_cost: Variant) -> bool:
    if id is String and id.begins_with("restock:"):
        return _fail("Identifiant réservé au réapprovisionnement automatique.")
    return _commit({"id":id,"kind":"supply","item":item,"qty":quantity,"unit":unit_cost,"day":-1})

func sell(id: Variant,item: Variant,quantity: Variant,unit_price: Variant) -> bool:
    if id is String and id.begins_with("restock:"):
        return _fail("Identifiant réservé au réapprovisionnement automatique.")
    return _commit({"id":id,"kind":"sale","item":item,"qty":quantity,"unit":unit_price,"day":-1})

## Écritures de capital du grand livre, distinctes des ventes et des frais.
## IMPORTANT : l'appelant doit coordonner atomiquement la source de l'apport
## ou la destination du retrait. Cette API ne débite pas un propriétaire ni une
## réserve et ne doit pas être appelée isolément en production pour créer
## des fonds. L'identifiant doit être unique dans ce commerce.
func contribute_capital(id: Variant,amount: Variant) -> bool:
    return _commit({"id":id,"kind":"capital_in","item":"","qty":0,"unit":amount,"day":-1})

func withdraw_capital(id: Variant,amount: Variant) -> bool:
    return _commit({"id":id,"kind":"capital_out","item":"","qty":0,"unit":amount,"day":-1})

## Seul le coordinateur de paie doit appeler cette écriture : elle débite la
## caisse, sans créditer l'employé ni acquitter sa créance contractuelle.
## Le jour travaillé doit être déjà clôturé ; une paie en retard reste possible
## même en cas de suspension. Même identifiant, employé, somme et jour : rejeu
## exactement une fois. Le coordinateur rapproche ensuite les deux journaux.
func pay_salary(id: Variant,employee_id: Variant,amount: Variant,day: Variant) -> bool:
    return _commit({"id":id,"kind":"payroll","item":employee_id,"qty":0,"unit":amount,"day":day})

## Une fois par jour et dans l'ordre : si fonds insuffisants, aucune dette ni
## charge fictivement payée ; commerce suspendu jusqu'à une clôture abordable.
func close_day(day: Variant) -> bool:
    if not _number(day,MAX_DAY):
        return _fail("Jour invalide.")
    var id := "day:%d"%day
    # Une modification F2 entre deux appels ne recalcule jamais un jour clos.
    if _index.has(id):
        return _ok()
    return _commit({"id":id,"kind":"close","item":"","qty":0,"unit":_settings.frais_jour,"day":day})

static func _normalize(entry: Variant,json: bool = false) -> Dictionary:
    if not W._exact_keys(entry,["id","kind","item","qty","unit","day"]) or not W._valid_id(entry.id) or not entry.kind is String or not entry.item is String or not _number(entry.qty,MAX_QTY,json) or not _number(entry.unit,MAX_MONEY,json):
        return {}
    if entry.kind in ["supply","sale"]:
        if entry.id.begins_with("day:") or not W._valid_id(entry.item) or entry.qty<=0 or (entry.kind=="sale" and entry.unit==0) or entry.day!=-1:
            return {}
    elif entry.kind in ["capital_in","capital_out"]:
        # Pas de quantité d'article ni de clôture pour un apport/retrait.
        if entry.id.begins_with("day:") or entry.id.begins_with("restock:") or entry.item!="" or entry.qty!=0 or entry.unit<=0 or entry.day!=-1:
            return {}
    elif entry.kind=="payroll":
        if entry.id.begins_with("day:") or entry.id.begins_with("restock:") or not W._valid_id(entry.item) or entry.qty!=0 or entry.unit<=0 or not _number(entry.day,MAX_DAY,json):
            return {}
    elif entry.kind=="close":
        if not _number(entry.day,MAX_DAY,json) or entry.item!="" or entry.qty!=0 or entry.id!="day:%d"%int(entry.day):
            return {}
    else:
        return {}
    return {"id":entry.id,"kind":entry.kind,"item":entry.item,"qty":int(entry.qty),"unit":int(entry.unit),"day":int(entry.day)}

static func _apply(s: Dictionary,e: Dictionary,max_stock: int = MAX_QTY) -> String:
    # Le rejeu doit respecter les mêmes ID réservés que les API publiques :
    # un faux ID peut sinon masquer une future commande légitime.
    if e.id.begins_with("restock:"):
        if e.kind!="supply" or e.item.length()>40 or s.last_day>=MAX_DAY or e.id!="restock:%d:%s"%[s.last_day+1,e.item]:
            return "Identifiant de réapprovisionnement invalide pour l'article ou le jour."
    if e.kind=="close":
        if e.day!=s.last_day+1:
            return "Les clôtures doivent suivre l'ordre des jours."
        if s.cash<e.unit:
            s.unpaid_days += 1
            s.suspended = true
        else:
            if s.overhead+e.unit>MAX_MONEY:
                return "Plafond des frais atteint."
            s.cash -= e.unit
            s.overhead += e.unit
            s.suspended = false
        s.last_day = e.day
        return ""
    if e.kind=="capital_in":
        # Recapitalisation possible même si le commerce est suspendu.
        # La suspension ne prend fin qu'à la prochaine clôture réussie.
        if s.cash+e.unit>MAX_MONEY or s.capital_in+e.unit>MAX_MONEY or s.initial+s.capital_in-s.capital_out+e.unit>MAX_MONEY:
            return "Plafond du capital ou de caisse atteint."
        s.cash += e.unit
        s.capital_in += e.unit
        return ""
    # La dette contractuelle ne disparaît pas si l'établissement est suspendu.
    # Pas de découvert ni de paie partielle ; le coordinateur conserve le dû.
    if e.kind=="payroll":
        if e.day<s.first_day or e.day>s.last_day:
            return "Jour travaillé hors de la période commerciale clôturée."
        if s.cash<e.unit or s.payroll+e.unit>MAX_MONEY:
            return "Caisse insuffisante ou plafond technique des salaires atteint."
        s.cash -= e.unit
        s.payroll += e.unit
        return ""
    if s.suspended:
        return "Commerce suspendu."
    if e.kind=="capital_out":
        if e.unit>s.cash or e.unit>s.initial+s.capital_in-s.capital_out or s.capital_out+e.unit>MAX_MONEY:
            return "Caisse ou capital libéré insuffisant, ou plafond technique atteint."
        s.cash -= e.unit
        s.capital_out += e.unit
        return ""
    # Éviter un produit entier pouvant dépasser la plage autorisée.
    if e.unit>0 and e.qty>floori(float(MAX_MONEY)/float(e.unit)):
        return "Montant de mouvement hors limite."
    var amount: int = e.qty*e.unit
    var line: Dictionary = s.inventory.get(e.item,{"qty":0,"value":0})
    if e.kind=="supply":
        if not s.inventory.has(e.item) and s.inventory.size()>=MAX_ITEMS:
            return "Nombre maximal d'articles atteint."
        if line.qty+e.qty>max_stock or s.cash<amount or line.value+amount>MAX_MONEY or s.purchases+amount>MAX_MONEY:
            return "Stock maximal, caisse insuffisante ou plafond technique."
        s.cash -= amount
        s.purchases += amount
        s.inventory[e.item] = {"qty":line.qty+e.qty,"value":line.value+amount}
    else:
        if line.qty<e.qty or s.cash+amount>MAX_MONEY or s.revenue+amount>MAX_MONEY:
            return "Stock insuffisant ou plafond technique."
        # Coût moyen entier, le dernier article emporte le reliquat :
        # toute la valeur du stock est ainsi comptabilisée exactement.
        # Décomposer évite value*qty hors plage exacte.
        @warning_ignore("integer_division")
        var cost: int = (line.value/line.qty)*e.qty
        @warning_ignore("integer_division")
        cost += ((line.value%line.qty)*e.qty)/line.qty
        if s.cogs+cost>MAX_MONEY:
            return "Plafond des coûts des ventes atteint."
        s.cash += amount
        s.revenue += amount
        s.cogs += cost
        s.inventory[e.item] = {"qty":line.qty-e.qty,"value":line.value-cost}
    return ""

func _commit(candidate: Dictionary) -> bool:
    if _state.is_empty():
        return _fail("Commerce non initialisé.")
    var e := _normalize(candidate)
    if e.is_empty():
        return _fail("Mouvement commercial invalide.")
    if _index.has(e.id):
        return _ok() if _index[e.id]==e else _fail("Identifiant déjà utilisé autrement.")
    if _journal.size()>=MAX_OPERATIONS:
        return _fail("Journal commercial plein ; compactage à prévoir.")
    var draft := _state.duplicate(true)
    var error := _apply(draft,e,_settings.stock_max)
    if not error.is_empty():
        return _fail(error)
    _state = draft
    _journal.append(e)
    _index[e.id] = e
    return _ok()

func snapshot() -> Dictionary:
    if _state.is_empty():
        return {}
    # Compatibilité : les états historiques de jour 0 sans charge salariale
    # restent exportables en v2 ; seuls les nouveaux états exigent le schéma v3.
    var version := CAPITAL_VERSION if _state.first_day==0 and _state.payroll==0 else VERSION
    return {"version":version,"initial":_state.initial,"state":_state_for_version(_state,version),"journal":_journal.duplicate(true)}

static func _state_for_version(draft: Dictionary,version: int) -> Dictionary:
    var expected := draft.duplicate(true)
    if version<VERSION:
        expected.erase("first_day")
        expected.erase("payroll")
    if version==LEGACY_VERSION:
        expected.erase("capital_in")
        expected.erase("capital_out")
    return expected

func restore(candidate: Variant, settings: Dictionary = {}) -> bool:
    if not W._exact_keys(candidate,["version","initial","state","journal"]) or not _number(candidate.version,VERSION,true) or int(candidate.version) not in [LEGACY_VERSION,CAPITAL_VERSION,VERSION] or not _number(candidate.initial,MAX_MONEY,true) or not candidate.state is Dictionary or not candidate.journal is Array or candidate.journal.size()>MAX_OPERATIONS:
        return _fail("Sauvegarde commerciale invalide.")
    var version: int = int(candidate.version)
    var origin: Variant = candidate.state.get("first_day") if version==VERSION else 0
    if not _number(origin,MAX_DAY,true):
        return _fail("Origine temporelle commerciale invalide.")
    var draft := _empty_state(int(candidate.initial),int(origin))
    var journal := []
    var index := {}
    for raw in candidate.journal:
        var e := _normalize(raw,true)
        if e.is_empty() or index.has(e.id) or (version==LEGACY_VERSION and e.kind not in ["supply","sale","close"]) or (version<VERSION and e.kind=="payroll"):
            return _fail("Journal commercial invalide ou dupliqué.")
        var err := _apply(draft,e)
        if not err.is_empty():
            return _fail(err)
        journal.append(e)
        index[e.id] = e
    # JSON encode les nombres sous forme de doubles ; comparer récursivement
    # sans accepter string/bool substitués à des entiers.
    # Version 1 : uniquement les trois sortes d'écritures historiques et
    # comparaison exacte avec son ancien schéma AVANT migration. Il n'existe
    # aucune écriture de capital implicite : les nouveaux compteurs valent 0.
    # Les snapshots v2 exigent les compteurs de capital et la v3 aussi
    # l'origine et le cumul salarial. Aucun compteur importé sans rejeu.
    var expected := _state_for_version(draft,version)
    if not _matches(expected,candidate.state):
        return _fail("État commercial incohérent avec le journal.")
    if not configure(settings):
        return false
    _state = draft
    _journal = journal
    _index = index
    return _ok()

static func _matches(expected: Variant,actual: Variant) -> bool:
    if expected is int:
        return _number(actual,MAX_MONEY,true) and int(actual)==expected if expected>=0 else (actual is int or actual is float) and actual==expected
    if expected is bool:
        return actual is bool and expected==actual
    if expected is Dictionary:
        if not W._exact_keys(actual,expected.keys()):
            return false
        for key in expected:
            if not _matches(expected[key],actual[key]):
                return false
        return true
    return expected==actual
