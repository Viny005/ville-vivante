extends RefCounted
## Règlement local et synchrone d'une créance salariale acquise :
## caisse commerciale -> portefeuille employé, puis confirmation du contrat.
## Aucune écriture de vente, aucun apport de capital ni prélèvement sur le
## portefeuille personnel de l'exploitant. Les identifiants sont fournis
## par EmploymentContracts, jamais inventés par ce coordinateur.
## Les registres employeur/entreprise et employé/portefeuille doivent être
## fournis par l'état autoritaire de la session ; un objet ne doit pas être
## partagé par deux identités. Ce raccord ne connaît ni banque ni réseau
## réel. La restauration persistante doit coupler les trois journaux.
const W = preload("res://wallet.gd")
const Business = preload("res://business_ledger.gd")
const Employment = preload("res://employment_contracts.gd")
var last_error := ""

func _fail(message: String) -> bool:
    last_error = message
    return false

func _ok() -> bool:
    last_error = ""
    return true

static func expected_charge(due: Dictionary) -> Dictionary:
    return {"id":due.id,"kind":"payroll","item":due.employee,"qty":0,"unit":due.amount,"day":due.day}

static func expected_credit(due: Dictionary, destination: String) -> Dictionary:
    return {"id":due.id,"kind":"earn","source":"","destination":destination,"amount":due.amount}

static func _unique_object(registry: Dictionary,id: String) -> bool:
    # Empêche qu'un objet financier soit fourni sous deux identités, au
    # moins à l'échelle de ce registre autoritaire.
    var obj: Variant = registry[id]
    for key in registry:
        if key!=id and registry[key]==obj:
            return false
    return true

## Transfert intégral exclusivement, pour l'identifiant contractuel et le
## jour clos de la créance. Idempotent avec les mêmes trois journaux et la
## même destination. En cas de manque de liquidités (ou de place dans le
## portefeuille), aucune mutation n'est faite et la créance reste pendante.
func settle(contracts: Employment,payroll_id: Variant,businesses: Dictionary,wallets: Dictionary,destination: Variant = "bank") -> bool:
    if contracts==null or not W._valid_id(payroll_id) or not W._valid_account(destination):
        return _fail("Règlement salarial invalide.")
    var due := contracts.payroll_status(payroll_id)
    if due.is_empty() or due.amount<=0:
        return _fail("Aucun montant dû.")
    if not businesses.get(due.employer) is Business or not wallets.get(due.employee) is W:
        return _fail("Caisse employeur ou portefeuille employé indisponible.")
    if not _unique_object(businesses,due.employer) or not _unique_object(wallets,due.employee):
        return _fail("Deux identités financières partagent le même registre local.")
    var business: Business = businesses[due.employer]
    var employee: W = wallets[due.employee]
    # Un même identifiant de paie représente une créance unique, non une
    # nouvelle créance par caisse ou par portefeuille. Détecter un mouvement
    # mal attribué ailleurs dans les registres autoritaires avant tout débit.
    for key in businesses:
        if key!=due.employer and businesses[key] is Business and not businesses[key].transaction(payroll_id).is_empty():
            return _fail("Identifiant de paie déjà écrit dans une autre caisse.")
    for key in wallets:
        if key!=due.employee and wallets[key] is W and not wallets[key].transaction(payroll_id).is_empty():
            return _fail("Identifiant de paie déjà écrit dans un autre portefeuille.")
    var debit := business.transaction(payroll_id)
    var credit := employee.transaction(payroll_id)
    if debit.is_empty()!=credit.is_empty():
        return _fail("Paie commerciale désynchronisée : restauration coordonnée nécessaire.")
    if not debit.is_empty():
        if debit!=expected_charge(due) or credit!=expected_credit(due,destination):
            return _fail("Écritures salariales incompatibles.")
        # Les deux mouvements sont prouvés et concordants. Réparer une
        # confirmation manquante sans débiter/créditer une seconde fois.
        if not due.paid and not contracts.acknowledge_payment(payroll_id,due.amount):
            return _fail(contracts.last_error)
        return _ok()
    if due.paid:
        return _fail("Paie confirmée sans écritures financières.")
    var old_business := business.snapshot()
    var old_employee := employee.snapshot()
    var old_contracts := contracts.snapshot()
    var bsettings := business.settings()
    var esettings := contracts.settings()
    var payer := Business.new()
    var payee := W.new()
    var ledger := Employment.new()
    # Tous les plafonds, l'origine temporelle et la clôture du jour sont
    # validés sur des clones du dernier état complet avant adoption.
    if not payer.restore(old_business,bsettings) or not payee.restore(old_employee) or not ledger.restore(old_contracts,esettings):
        return _fail("Préparation des journaux de paie impossible.")
    if not payer.pay_salary(payroll_id,due.employee,due.amount,due.day):
        return _fail(payer.last_error)
    if not payee.earn(payroll_id,destination,due.amount):
        return _fail(payee.last_error)
    if not ledger.acknowledge_payment(payroll_id,due.amount):
        return _fail(ledger.last_error)
    # Aucun await, aucun accès disque : les états préparés sont adoptés dans
    # le même appel. Sauvegarder l'ensemble demeure le rôle de l'appelant.
    if not business.restore(payer.snapshot(),bsettings):
        return _fail(business.last_error)
    if not employee.restore(payee.snapshot()):
        var error := employee.last_error
        business.restore(old_business,bsettings)
        return _fail(error)
    if not contracts.restore(ledger.snapshot(),esettings):
        var error := contracts.last_error
        business.restore(old_business,bsettings)
        employee.restore(old_employee)
        return _fail(error)
    return _ok()
