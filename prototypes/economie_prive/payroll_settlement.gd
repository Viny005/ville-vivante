extends RefCounted
## Règlement de paie entre deux portefeuilles fictifs identifiés par contrat.
## Ancienneté et créances restent dans EmploymentContracts ; aucun salaire
## n'est créé par le coordinateur. Pour une caisse BusinessLedger, prévoir un
## type de charge salariale distinct, ne pas simuler un achat de stock.
const W = preload("res://wallet.gd")
const Employment = preload("res://employment_contracts.gd")
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func settle(contracts: Employment, payroll_id: Variant, wallets: Dictionary, source: Variant = "bank", destination: Variant = "bank") -> bool:
    if contracts==null or not W._valid_id(payroll_id) or not W._valid_account(source) or not W._valid_account(destination):
        return _fail("Règlement de paie invalide.")
    var due := contracts.payroll_status(payroll_id)
    if due.is_empty() or due.amount<=0:
        return _fail("Aucun montant dû.")
    if not wallets.get(due.employer) is W or not wallets.get(due.employee) is W:
        return _fail("Portefeuilles de paie indisponibles.")
    var employer: W = wallets[due.employer]
    var employee: W = wallets[due.employee]
    if employer==employee:
        return _fail("Deux portefeuilles distincts sont requis.")
    var debit := employer.transaction(payroll_id)
    var credit := employee.transaction(payroll_id)
    if debit.is_empty()!=credit.is_empty():
        return _fail("Paie désynchronisée : restauration coordonnée nécessaire.")
    if not debit.is_empty():
        if debit!={"id":payroll_id,"kind":"pay","source":source,"destination":"","amount":due.amount} or credit!={"id":payroll_id,"kind":"earn","source":"","destination":destination,"amount":due.amount}:
            return _fail("Mouvements de paie incompatibles.")
        if not due.paid and not contracts.acknowledge_payment(payroll_id,due.amount):
            return _fail(contracts.last_error)
        last_error = ""
        return true
    if due.paid:
        return _fail("Paie confirmée sans mouvements financiers.")
    var old_employer := employer.snapshot()
    var old_employee := employee.snapshot()
    var old_contracts := contracts.snapshot()
    var payer := W.new()
    var payee := W.new()
    var ledger := Employment.new()
    var settings := contracts.settings()
    if not payer.restore(old_employer) or not payee.restore(old_employee) or not ledger.restore(old_contracts,settings):
        return _fail("Préparation des états impossible.")
    if not payer.pay(payroll_id,source,due.amount):
        return _fail(payer.last_error)
    if not payee.earn(payroll_id,destination,due.amount):
        return _fail(payee.last_error)
    if not ledger.acknowledge_payment(payroll_id,due.amount):
        return _fail(ledger.last_error)
    if not employer.restore(payer.snapshot()):
        return _fail(employer.last_error)
    if not employee.restore(payee.snapshot()):
        employer.restore(old_employer)
        return _fail(employee.last_error)
    if not contracts.restore(ledger.snapshot(),settings):
        employer.restore(old_employer)
        employee.restore(old_employee)
        return _fail(contracts.last_error)
    last_error = ""
    return true
