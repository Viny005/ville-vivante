extends RefCounted
## Transfert de capital fictif entre une réserve de financement et la caisse
## commerciale. Le registre d'entreprises identifie la bonne caisse et doit
## être fourni par l'agrégat, jamais déterminé d'après un nom affiché.
const Funding = preload("res://business_financing.gd")
const Business = preload("res://business_ledger.gd")
var last_error := ""

func _fail(reason: String) -> bool:
    last_error = reason
    return false

func mobilize(funding: Funding,businesses: Dictionary,order: Variant,amount: Variant) -> bool:
    return _transfer(funding,businesses,order,amount,"to_business")

func return_to_reserve(funding: Funding,businesses: Dictionary,order: Variant,amount: Variant) -> bool:
    return _transfer(funding,businesses,order,amount,"from_business")

func _transfer(funding: Funding,businesses: Dictionary,order: Variant,amount: Variant,kind: String) -> bool:
    if funding==null or funding.reserve()<0:
        return _fail("Réserve indisponible.")
    var business_id: String = funding.report().business_id
    if not businesses.get(business_id) is Business:
        return _fail("Caisse commerciale absente du registre.")
    var ledger: Business = businesses[business_id]
    for id in businesses:
        if id!=business_id and businesses[id]==ledger:
            return _fail("Une même caisse est référencée par plusieurs entreprises.")
    if not funding._move_direct(ledger,order,amount,kind):
        return _fail(funding.last_error)
    last_error = ""
    return true
