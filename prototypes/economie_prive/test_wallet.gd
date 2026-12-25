extends SceneTree

const Wallet = preload("res://wallet.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func unchanged(wallet: RefCounted, before: Dictionary, rejected: bool) -> bool:
    return rejected and wallet.snapshot() == before and not wallet.last_error.is_empty()

func run() -> void:
    var wallet := Wallet.new()
    check(wallet.balances() == {"cash": 0, "bank": 0, "mobile": 0} and wallet.total() == 0, "portefeuille neuf à zéro")
    check(wallet.balance("inconnu") == -1, "compte inconnu signalé sans faux solde")
    var before := wallet.snapshot()
    check(unchanged(wallet, before, not wallet.configure({"cash": 1, "bank": 0})), "initialisation incomplète rejetée")
    check(unchanged(wallet, before, not wallet.configure({"cash": -1, "bank": 0, "mobile": 0})), "solde de départ négatif rejeté")
    check(unchanged(wallet, before, not wallet.configure({"cash": 1.0, "bank": 0, "mobile": 0})), "montant flottant interdit en initialisation")
    check(wallet.configure({"cash": 5000, "bank": 2000, "mobile": 1000}) and wallet.total() == 8000, "initialisation des trois comptes en FCFA")
    before = wallet.snapshot()
    check(unchanged(wallet, before, not wallet.configure({"cash": 999999, "bank": 0, "mobile": 0})), "réinitialisation gratuite impossible")
    var other := Wallet.new()
    check(other.total() == 0, "portefeuilles de protagonistes isolés")
    check(wallet.earn("mission:bea", "cash", 1500) and wallet.balance("cash") == 6500 and wallet.total() == 9500, "récompense créditée")
    before = wallet.snapshot()
    check(wallet.earn("mission:bea", "cash", 1500) and wallet.snapshot() == before, "récompense idempotente")
    check(unchanged(wallet, before, not wallet.earn("mission:bea", "cash", 1600)), "identifiant réutilisé avec montant différent rejeté")
    check(unchanged(wallet, before, not wallet.earn("mission:bea", "bank", 1500)), "identifiant réutilisé sur un autre compte rejeté")
    check(unchanged(wallet, before, not wallet.pay("mission:bea", "cash", 1500)), "identifiant réutilisé avec nature différente rejeté")
    check(wallet.pay("achat.1", "cash", 300) and wallet.balance("cash") == 6200, "paiement débité")
    before = wallet.snapshot()
    check(wallet.pay("achat.1", "cash", 300) and wallet.snapshot() == before, "paiement répété sans double débit")
    check(wallet.deposit("depot.1", 2000) and wallet.balance("cash") == 4200 and wallet.balance("bank") == 4000, "versement cash vers banque")
    check(wallet.withdraw("retrait.1", 1000) and wallet.balance("cash") == 5200 and wallet.balance("bank") == 3000, "retrait banque vers cash")
    check(wallet.transfer("momo.1", "bank", "mobile", 900) and wallet.balance("bank") == 2100 and wallet.balance("mobile") == 1900, "transfert interne vers mobile money")
    check(wallet.total() == 9200, "transferts internes sans création ni destruction d'argent")
    before = wallet.snapshot()
    check(wallet.transfer("momo.1", "bank", "mobile", 900) and wallet.snapshot() == before, "transfert idempotent")
    check(unchanged(wallet, before, not wallet.transfer("identique", "cash", "cash", 1)), "transfert vers le même compte rejeté")
    check(unchanged(wallet, before, not wallet.transfer("inconnu", "cash", "inconnu", 1)), "transfert vers compte inconnu rejeté")
    check(unchanged(wallet, before, not wallet.pay("pas-de-fonds", "bank", 2101)), "paiement supérieur au solde rejeté")
    check(unchanged(wallet, before, not wallet.transfer("pas-de-transfert", "bank", "cash", 2101)), "transfert supérieur au solde rejeté atomiquement")
    check(unchanged(wallet, before, not wallet.pay("negatif", "cash", -10)), "montant négatif rejeté")
    check(unchanged(wallet, before, not wallet.pay("zero", "cash", 0)), "montant nul rejeté")
    check(unchanged(wallet, before, not wallet.earn("fraction", "cash", 0.5)), "fraction rejetée")
    check(unchanged(wallet, before, not wallet.earn("flottant", "cash", 2.0)), "flottant entier rejeté; l'API exige un int")
    check(unchanged(wallet, before, not wallet.earn("chaine", "cash", "2")), "montant sous forme de chaîne rejeté")
    check(unchanged(wallet, before, not wallet.earn("bool", "cash", true)), "booléen rejeté")
    check(unchanged(wallet, before, not wallet.earn("infinity", "cash", INF)), "infini rejeté")
    check(unchanged(wallet, before, not wallet.earn("", "cash", 1)), "identifiant vide rejeté")
    check(unchanged(wallet, before, not wallet.earn("id espace", "cash", 1)), "identifiant à espace rejeté")
    check(unchanged(wallet, before, not wallet.earn("x".repeat(Wallet.MAX_ID_LENGTH + 1), "cash", 1)), "identifiant trop long rejeté")
    check(wallet.transfer("pas-de-transfert", "bank", "cash", 2100) and wallet.balance("bank") == 0, "rejet non journalisé; correction possible et paiement exact")
    check(wallet.transfer("pas-de-transfert", "bank", "cash", 2100), "rejeu identique même lorsque le compte source est désormais vide")
    var capped := Wallet.new()
    check(capped.configure({"cash": 10, "bank": Wallet.MAX_BALANCE, "mobile": 0}), "plafond de compte accepté exactement")
    before = capped.snapshot()
    check(unchanged(capped, before, not capped.earn("overflow", "bank", 1)), "dépassement du plafond de compte rejeté")
    check(unchanged(capped, before, not capped.transfer("overflow-transfer", "cash", "bank", 1)), "dépassement destination rejeté sans débiter source")
    check(capped.pay("empty", "cash", 10) and capped.balance("cash") == 0, "solde peut atteindre exactement zéro")

    var snapshot: Dictionary = wallet.snapshot()
    var json: Variant = JSON.parse_string(JSON.stringify(snapshot))
    var restored := Wallet.new()
    check(restored.restore(json) and restored.snapshot() == snapshot, "aller-retour JSON des soldes et du journal")
    check(restored.earn("mission:bea", "cash", 1500) and restored.snapshot() == snapshot, "idempotence survivant au rechargement")
    check(restored.has_transaction("mission:bea") and restored.transaction("mission:bea").amount == 1500, "lecture du mouvement restauré")
    var transaction_copy: Dictionary = restored.transaction("mission:bea")
    transaction_copy.amount = 0
    check(restored.transaction("mission:bea").amount == 1500 and restored.snapshot() == snapshot, "lecture de transaction indépendante")
    check(not restored.has_transaction("absent") and restored.transaction("absent").is_empty(), "transaction absente signalée")
    check(unchanged(restored, snapshot, not restored.configure({"cash": 0, "bank": 0, "mobile": 0})), "initialisation verrouillée après restauration")
    var external: Dictionary = restored.balances()
    external.cash = 0
    var copy: Dictionary = restored.snapshot()
    copy.transactions[0].amount = 9999
    copy.initial.cash = 1
    copy.balances.cash = 0
    check(restored.snapshot() == snapshot, "copies profondes empêchent la modification indirecte")
    json.initial.cash = 0
    json.transactions[0].amount = 9999
    check(restored.snapshot() == snapshot, "restauration sans référence aux données d'entrée")
    var invalid := snapshot.duplicate(true)
    invalid.version = 2
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "version inconnue rejetée sans changement")
    invalid = snapshot.duplicate(true)
    invalid.balances.cash += 1
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "écart solde et journal rejeté")
    invalid = snapshot.duplicate(true)
    invalid.balances.mobile = -1
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "solde sauvegardé négatif rejeté")
    invalid = snapshot.duplicate(true)
    invalid.initial.cash = 5000.5
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "solde fractionnaire sauvegardé rejeté")
    invalid = snapshot.duplicate(true)
    invalid.initial.bank = INF
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "solde infini sauvegardé rejeté")
    invalid = snapshot.duplicate(true)
    invalid.transactions[0].amount = -1
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "transaction négative sauvegardée rejetée")
    invalid = snapshot.duplicate(true)
    invalid.transactions.append(invalid.transactions[0].duplicate())
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "identifiant dupliqué dans le journal rejeté")
    invalid = snapshot.duplicate(true)
    invalid.transactions[0].kind = "unknown"
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "nature transaction inconnue rejetée")
    invalid = snapshot.duplicate(true)
    invalid.transactions[0].destination = "inconnu"
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "compte journalisé inconnu rejeté")
    invalid = snapshot.duplicate(true)
    invalid.transactions[0].source = "cash"
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "mouvement non canonique rejeté")
    invalid = snapshot.duplicate(true)
    invalid.transactions[0].extra = "surplus"
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "propriété inconnue journalisée rejetée")
    invalid = snapshot.duplicate(true)
    invalid.transactions[1].amount = Wallet.MAX_BALANCE
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "rejeu dont débit dépasse fonds rejeté")
    invalid = snapshot.duplicate(true)
    invalid.balances.extra = 0
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "compte additionnel sauvegardé rejeté")
    invalid = snapshot.duplicate(true)
    invalid.extra = true
    check(unchanged(restored, snapshot, not restored.restore(invalid)), "clé de sauvegarde inattendue rejetée")
    check(unchanged(restored, snapshot, not restored.restore([])), "racine de sauvegarde non dictionnaire rejetée")
    check(unchanged(restored, snapshot, not restored.restore(null)), "sauvegarde nulle rejetée")

    var full := Wallet.new()
    var journal_ok := true
    for i in range(Wallet.MAX_TRANSACTIONS):
        if not full.earn("tx:" + str(i), "cash", 1):
            journal_ok = false
            break
    check(journal_ok and full.total() == Wallet.MAX_TRANSACTIONS, "journal accepte son nombre maximal de mouvements")
    before = full.snapshot()
    check(unchanged(full, before, not full.earn("tx:new", "cash", 1)), "journal plein refuse nouveau mouvement sans perte")
    check(full.earn("tx:0", "cash", 1) and full.snapshot() == before, "rejeu idempotent autorisé même au plafond")
    var too_long: Dictionary = before.duplicate(true)
    too_long.transactions.append({"id":"tx:new", "kind":"earn", "source":"", "destination":"cash", "amount":1})
    too_long.balances.cash += 1
    check(unchanged(restored, snapshot, not restored.restore(too_long)), "journal sauvegardé trop long rejeté")

    print("Portefeuilles : ", passed, " contrôles réussis, ", failed, " échecs.")
    quit(0 if failed == 0 else 1)
