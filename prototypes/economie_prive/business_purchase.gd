extends RefCounted
## Raccord local synchrone d'une caisse commerciale et d'un portefeuille.
## Les deux écritures sont préparées hors des objets actifs. Une vente n'est
## jamais créditée sans le paiement correspondant, même en cas de relecture.
## Le chargement global doit restaurer ensemble les deux snapshots.
const W = preload("res://wallet.gd")
const Business = preload("res://business_ledger.gd")
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

## ID unique d'achat, attribué par l'appelant, préfixé par les identifiants
## stables du commerce et du client (pas les noms). Aucun réseau ni multitâche.
func purchase(wallet: W, business: Business, order: Variant, item: Variant, qty: Variant, quote: Variant, account: Variant = "cash") -> bool:
    if wallet==null or business==null or not W._valid_id(order) or order.length()>64 or not W._valid_id(item) or not W._whole_number(qty,Business.MAX_QTY) or qty<=0 or not W._whole_number(quote,W.MAX_BALANCE) or quote<=0 or not W._valid_account(account) or qty>floori(float(W.MAX_BALANCE)/float(quote)):
        return _fail("Achat invalide.")
    var id := "achat:"+str(order)
    var amount: int = qty*quote
    var debit := wallet.transaction(id)
    var sale := business.transaction(id)
    if debit.is_empty()!=sale.is_empty():
        return _fail("Paiement et vente désynchronisés : restauration coordonnée nécessaire.")
    if not debit.is_empty():
        if debit!={"id":id,"kind":"pay","source":account,"destination":"","amount":amount} or sale!={"id":id,"kind":"sale","item":item,"qty":qty,"unit":quote,"day":-1}:
            return _fail("Identifiant déjà utilisé autrement.")
        last_error = ""
        return true
    var old_wallet := wallet.snapshot()
    var old_business := business.snapshot()
    var prepared_wallet := W.new()
    var prepared_business := Business.new()
    var settings := business.settings()
    if not prepared_wallet.restore(old_wallet) or not prepared_business.restore(old_business,settings):
        return _fail("État initial impossible à préparer.")
    if not prepared_wallet.pay(id,account,amount):
        return _fail(prepared_wallet.last_error)
    if not prepared_business.sell(id,item,qty,quote):
        return _fail(prepared_business.last_error)
    if not wallet.restore(prepared_wallet.snapshot()):
        return _fail(wallet.last_error)
    if not business.restore(prepared_business.snapshot(),settings):
        wallet.restore(old_wallet)
        return _fail(business.last_error)
    last_error = ""
    return true
