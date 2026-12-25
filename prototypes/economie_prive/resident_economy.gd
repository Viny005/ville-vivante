extends RefCounted
## Simulation quotidienne indépendante de la scène. Les devis et les jours
## travaillés viennent de la simulation existante ; aucun prix n'est inventé ici.
## Flux externes explicitement comptés et transferts locaux conservatifs.
const Schema = preload("res://reglages/schema.gd")
const Rules = preload("res://reglages/economie_habitants.gd")
const Wallet = preload("res://wallet.gd")
const VERSION := 1
const MAX_DAY := 1000000
const MAX_RESIDENTS := 6000
const MAX_DAYS_PER_CALL := 31
const MAX_MONEY := 1000000000000
const INDEPENDANTS := ["vendeuse_beignets","bayam_sellam","mototaxi","taxi","callbox","coiffeuse","mecanicien","couturier","commercant","poisson_braise","pecheur","macon"]
const SALARIES := ["docker","cadre","fonctionnaire","enseignant","infirmiere","vigile","serveuse"]
const OTHERS := ["etudiant","retraite","parent_foyer","eleve"]
const SELLERS := {"repas":["vendeuse_beignets","bayam_sellam","commercant","poisson_braise","pecheur"],"transport":["mototaxi","taxi"]}
const ACCOUNT_FIELDS := ["initial","cash","revenu_externe","depense_externe","recettes_locales","achats_locaux","refus"]
var _profiles := {}
var _accounts := {}
var _settings := Rules.defaults()
var _last_day := -1
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func _int(v: Variant, max_value: int, json: bool = false) -> bool:
    return Wallet._whole_number(v,max_value,json)

static func _id(v: Variant, json: bool = false) -> bool:
    return _int(v,MAX_MONEY,json)

func _profile_map(population: Array, from_json: bool = false) -> Dictionary:
    if population.is_empty() or population.size()>MAX_RESIDENTS:
        return {}
    var output := {}
    for p in population:
        if not p is Dictionary or not _id(p.get("id"),from_json) or not p.get("mineur") is bool or not _int(p.get("niveau"),3,from_json) or p.niveau<1 or not p.get("metier") is String or p.metier not in INDEPENDANTS+SALARIES+OTHERS or not p.get("quartier") is String or p.quartier.is_empty() or p.quartier.length()>80 or output.has(str(int(p.id))):
            return {}
        output[str(int(p.id))] = {"id":int(p.id),"mineur":p.mineur,"niveau":int(p.niveau),"metier":p.metier,"quartier":p.quartier}
    return output

func configure(settings: Dictionary) -> bool:
    var error := Schema.valider(Rules.schema(),settings)
    if not error.is_empty():
        return _fail(error)
    _settings = Schema.normaliser(Rules.schema(),Rules.defaults(),settings)
    return _ok()

func start_new(population: Array, settings: Dictionary = {}, first_day: int = 0) -> bool:
    if not _accounts.is_empty() or first_day<0 or first_day>MAX_DAY:
        return _fail("Partie déjà initialisée ou jour invalide.")
    var profiles := _profile_map(population)
    if profiles.is_empty():
        return _fail("Population invalide ou identifiants en double.")
    if not configure(settings):
        return false
    _profiles = profiles
    for id in _profiles:
        var p: Dictionary = _profiles[id]
        var amount: int = 0 if p.mineur else _settings["solde_niveau_%d"%p.niveau]
        _accounts[id] = {"initial":amount,"cash":amount,"revenu_externe":0,"depense_externe":0,"recettes_locales":0,"achats_locaux":0,"refus":0}
    _last_day = first_day-1
    return _ok()

func last_day() -> int:
    return _last_day

func account(id: Variant) -> Dictionary:
    if not _id(id):
        return {}
    return _accounts.get(str(id),{}).duplicate()

func _income(profile: Dictionary, worked: bool) -> int:
    if profile.mineur:
        return 0
    if profile.metier=="retraite":
        return _settings.pension_jour
    if profile.metier=="etudiant":
        return _settings.aide_etudiant_jour
    if not worked:
        return 0
    if profile.metier in SALARIES:
        return _settings["revenu_niveau_%d"%profile.niveau]
    return _settings.revenu_independant if profile.metier in INDEPENDANTS else 0

## activity(id, day) -> {worked: bool, commute: bool}.
## quote(id, category, day) -> {} si aucune offre, ou {seller: int, amount: int}.
## seller = -1 indique une entreprise extérieure au registre (flux externe).
## Pas de prix de secours : un devis absent signifie qu'aucun achat n'est simulé.
## Au plus 31 jours par appel. Appeler à nouveau si la progression est incomplète.
func advance_through(day: Variant, activity: Callable, quote: Callable) -> bool:
    if _accounts.is_empty() or not _int(day,MAX_DAY) or day<_last_day or not activity.is_valid() or not quote.is_valid():
        return _fail("Jour, état ou fournisseurs économiques invalides.")
    var end := mini(day,_last_day+MAX_DAYS_PER_CALL)
    while _last_day<end:
        var next := _last_day+1
        if _settings.actif and not _settle_day(next,activity,quote):
            return false
        _last_day = next
    return _ok()

func _settle_day(day: int, activity: Callable, quote: Callable) -> bool:
    var draft := _accounts.duplicate(true)
    var keys := _profiles.keys()
    keys.sort_custom(func(a,b): return int(a)<int(b))
    var commuting := {}
    # Tous les revenus de la journée sont enregistrés avant les achats.
    for id in keys:
        var p: Dictionary = _profiles[id]
        if p.mineur:
            continue
        var context: Variant = activity.call(p.id,day)
        if not context is Dictionary or not context.get("worked") is bool or not context.get("commute") is bool:
            return _fail("Activités économiques invalides pour "+id)
        commuting[id] = context.commute
        var income := _income(p,context.worked)
        var a: Dictionary = draft[id]
        if a.cash+income>MAX_MONEY or a.revenu_externe+income>MAX_MONEY:
            return _fail("Plafond technique économique atteint.")
        a.cash += income
        a.revenu_externe += income
    # Ordre stable tournant : le premier acheteur change chaque jour.
    for i in keys.size():
        var id: String = keys[(i+day)%keys.size()]
        var p: Dictionary = _profiles[id]
        if p.mineur:
            continue
        var a: Dictionary = draft[id]
        var budget := floori(float(a.cash)*float(_settings.part_depense))
        for category in ["repas","transport"]:
            if category=="transport" and not commuting[id]:
                continue
            var cap: int = _settings["plafond_"+category]
            if cap==0:
                continue
            var offer: Variant = quote.call(p.id,category,day)
            if not offer is Dictionary:
                return _fail("Devis économique invalide.")
            if offer.is_empty():
                continue
            if not Wallet._exact_keys(offer,["seller","amount"]) or not offer.seller is int or (offer.seller!=-1 and not _id(offer.seller)) or not _int(offer.amount,MAX_MONEY) or offer.amount<=0:
                return _fail("Devis économique invalide.")
            var seller := str(offer.seller)
            if offer.seller!=-1:
                if not _profiles.has(seller) or seller==id or _profiles[seller].mineur or _profiles[seller].metier not in SELLERS[category]:
                    return _fail("Vendeur économique incompatible.")
            var price: int = offer.amount
            if price>cap or price>budget or price>a.cash:
                if a.refus>=MAX_MONEY:
                    return _fail("Compteur technique économique atteint.")
                a.refus += 1
                continue
            if offer.seller==-1:
                if a.depense_externe+price>MAX_MONEY:
                    return _fail("Plafond technique économique atteint.")
                a.depense_externe += price
            else:
                var b: Dictionary = draft[seller]
                if a.achats_locaux+price>MAX_MONEY or b.cash+price>MAX_MONEY or b.recettes_locales+price>MAX_MONEY:
                    return _fail("Plafond technique économique atteint.")
                a.achats_locaux += price
                b.cash += price
                b.recettes_locales += price
            budget -= price
            a.cash -= price
    _accounts = draft
    return true

func totals() -> Dictionary:
    var sum := {}
    for field in ACCOUNT_FIELDS:
        sum[field] = 0
    for a in _accounts.values():
        for field in ACCOUNT_FIELDS:
            sum[field] += a[field]
    return sum

func snapshot() -> Dictionary:
    if _accounts.is_empty():
        return {}
    return {"version":VERSION,"last_day":_last_day,"profiles":_profiles.duplicate(true),"accounts":_accounts.duplicate(true)}

func restore(state: Variant,population: Array,settings: Dictionary = {}) -> bool:
    if not Wallet._exact_keys(state,["version","last_day","profiles","accounts"]) or not _int(state.version,VERSION,true) or state.version!=VERSION or not (state.last_day==-1 or _int(state.last_day,MAX_DAY,true)) or not state.profiles is Dictionary or not state.accounts is Dictionary:
        return _fail("Format de l'économie des habitants invalide.")
    var profiles := _profile_map(population)
    if profiles.is_empty() or not Wallet._exact_keys(state.profiles,profiles.keys()) or _profile_map(state.profiles.values(),true)!=profiles or not Wallet._exact_keys(state.accounts,profiles.keys()):
        return _fail("Population sauvegardée incompatible.")
    for id in profiles:
        if not state.profiles[id] is Dictionary or not _id(state.profiles[id].get("id"),true) or int(state.profiles[id].id)!=int(id):
            return _fail("Identifiant sauvegardé incohérent.")
    var prepared := {}
    var sum_local_in := 0
    var sum_local_out := 0
    for id in profiles:
        var record: Variant = state.accounts[id]
        if not Wallet._exact_keys(record,ACCOUNT_FIELDS):
            return _fail("Compte sauvegardé invalide.")
        var a := {}
        for field in ACCOUNT_FIELDS:
            if not _int(record[field],MAX_MONEY,true):
                return _fail("Solde ou compteur invalide.")
            a[field] = int(record[field])
        if a.cash!=a.initial+a.revenu_externe+a.recettes_locales-a.depense_externe-a.achats_locaux:
            return _fail("Identité comptable du compte invalide.")
        # Jour -1 signifie qu'aucune clôture n'a encore eu lieu : des cumuls
        # positifs indiqueraient une horloge reculée et permettraient un rejeu.
        # Les autres jours doivent être contrôlés avec l'horloge de sauvegarde
        # globale : les agrégats seuls ne portent pas un historique daté.
        if state.last_day==-1 and (a.cash!=a.initial or a.revenu_externe!=0 or a.depense_externe!=0 or a.recettes_locales!=0 or a.achats_locaux!=0 or a.refus!=0):
            return _fail("Compte mouvementé avant la première clôture.")
        if profiles[id].mineur and a.values().any(func(v): return v!=0):
            return _fail("Compte de mineur incompatible avec ce prototype.")
        prepared[id] = a
        sum_local_in += a.recettes_locales
        sum_local_out += a.achats_locaux
    if sum_local_in!=sum_local_out:
        return _fail("Transferts locaux non équilibrés.")
    if not configure(settings):
        return false
    _profiles = profiles
    _accounts = prepared
    _last_day = int(state.last_day)
    return _ok()
