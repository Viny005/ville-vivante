extends SceneTree
## Contrats publics v1. Modifier les attentes uniquement après revue de compatibilité.
const Wallet = preload("res://wallet.gd")
const Bundle = preload("res://economic_bundle.gd")
var failures := 0
var checks := 0

func verify(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        push_error(label)

func signature(target: Object, method: String, args: Array, result: int) -> void:
    for info in target.get_method_list():
        if info.name != method:
            continue
        var actual := []
        for arg in info.args:
            actual.append([str(arg.name), arg.type])
        verify(actual == args and info["return"].type == result and info.default_args.is_empty(), method)
        return
    verify(false, "Méthode absente : " + method)

func _initialize() -> void:
    var w := Wallet.new()
    var b := Bundle.new()
    verify(Wallet.VERSION == 1 and Bundle.VERSION == 1, "Versions de sauvegarde v1")
    for method in ["pay", "earn"]:
        signature(w, method, [["id",0],["account",0],["amount",0]], TYPE_BOOL)
    signature(w, "balance", [["account",0]], TYPE_INT)
    signature(w, "restore", [["candidate",0]], TYPE_BOOL)
    for target in [w,b]:
        signature(target, "snapshot", [], TYPE_DICTIONARY)
    signature(b, "save", [["store",TYPE_OBJECT],["slot",TYPE_INT]], TYPE_BOOL)
    var context := [["population",TYPE_ARRAY],["resident_config",TYPE_DICTIONARY],["shop_configs",TYPE_DICTIONARY]]
    signature(b, "restore", [["state",0]] + context, TYPE_BOOL)
    for method in ["load_slot","recover_slot"]:
        signature(b, method, [["store",TYPE_OBJECT],["slot",TYPE_INT]] + context, TYPE_BOOL)
    verify(w.earn("jour:1","cash",1500) and w.pay("taxi:1","cash",500), "Paiement initial")
    var copy := Wallet.new()
    verify(copy.restore(JSON.parse_string(JSON.stringify(w.snapshot()))), "Restauration JSON")
    verify(copy.pay("taxi:1","cash",500) and copy.balance("cash") == 1000, "Aucun double débit après reprise")
    verify(not copy.pay("taxi:1","cash",600) and copy.snapshot() == w.snapshot(), "Conflit sans mutation")
    print("BILAN CONTRATS V1 : ", checks-failures, " réussis / ", failures, " échecs")
    quit(1 if failures else 0)

