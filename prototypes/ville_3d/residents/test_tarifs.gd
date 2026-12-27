extends SceneTree
## godot --headless --path prototypes/ville_3d --script residents/test_tarifs.gd
const Sim = preload("res://residents/resident_sim.gd")
const Pricing = preload("res://residents/pricing.gd")
const MODULES := [preload("res://reglages/tarifs.gd"), preload("res://reglages/consequences.gd")]
const Schema = preload("res://reglages/schema.gd")
const DAY := 1440
var passed := 0
var failed := 0

func _initialize() -> void:
    modules()
    transport()
    haggling()
    print("BILAN TARIFS ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func fits(field: Dictionary, value) -> bool:
    match field.type:
        "texte":
            return value is String and value.length() <= int(field.max)
        "nombre":
            return (value is int or value is float) and value >= field.min and value <= field.max and (not field.entier or value == roundi(value))
        "pourcent":
            return value is float and value >= 0.0 and value <= 1.0
        "heure":
            return value is int and value >= 0 and value < DAY
        "bool":
            return value is bool
        "choix":
            return field.choix.has(value)
        "liste":
            var ids := {}
            for item in value:
                ids[item.id] = true
                for sub in field.champs:
                    if not item.has(sub.id) or not fits(sub, item[sub.id]):
                        return false
                if item.size() != field.champs.size()+(0 if field.champs.any(func(sub): return sub.id == "id") else 1):
                    return false
            return ids.size() == value.size()
    return false

func modules() -> void:
    for module in MODULES:
        var values: Dictionary = module.defaults()
        var fields: Array = module.schema()
        var bad := []
        for field in fields:
            if not values.has(field.id) or not fits(field, values[field.id]):
                bad.append(field.id)
        check(bad.is_empty() and fields.size() == values.size(), "réglages « %s » : tout est décrit pour l'atelier %s" % [module.TITRE, bad])

    var tariffs: Dictionary = MODULES[0].defaults()
    check(tariffs.articles.all(func(item): return item.bas <= item.haut) and tariffs.repliques.all(func(item): return item.statut in ["atteste", "ecrit"]),
        "chaque prix a une fourchette cohérente et chaque réplique dit son origine")
    # Un profil enregistré avant l'ajout de l'origine garde son texte et la reçoit.
    var old: Dictionary = tariffs.duplicate(true)
    for item in old.repliques:
        item.erase("statut")
    old.repliques[0].texte = "Mon texte, {prix}."
    var schema: Array = MODULES[0].schema()
    var renewed: Dictionary = Schema.normaliser(schema, tariffs, old)
    check(Schema.valider(schema, old).is_empty() and renewed.repliques[0].texte == "Mon texte, {prix}." and renewed.repliques[1].statut == "atteste",
        "un ancien profil reste lisible et garde ses répliques")

func pricing(rain: float = 0.0) -> Pricing:
    var sim := Sim.new()
    sim.setup(300)
    sim.set_rain(rain)
    var result := Pricing.new()
    result.setup(sim)
    return result

func transport() -> void:
    var p := pricing()
    var calm := DAY+13*60
    var night := DAY+23*60
    var near := p.ride("moto", "akwa", "bonanjo", calm)
    var far := p.ride("moto", "akwa", "pk", calm)
    check(near.prix >= 100 and near.prix <= 250 and far.prix > near.prix*3, "la moto coûte selon la distance (%d puis %d F)" % [near.prix, far.prix])
    var deido: Dictionary = p.ride("moto", "deido", "akwa", calm)
    check(deido.prix >= 200 and deido.prix <= 300, "Deïdo-Akwa à moto proche du relevé publié (%d F)" % deido.prix)
    check(p.ride("taxi_ramassage", "akwa", "bepanda", calm).prix == 350 and p.ride("taxi_ramassage", "akwa", "bepanda", night).prix == 400, "taxi partagé au tarif officiel, 350 F le jour et 400 F la nuit")
    check(p.is_night(DAY+22*60) and p.is_night(DAY+4*60) and not p.is_night(DAY+21*60+59), "le tarif de nuit commence à 22 h")
    var depot := p.ride("taxi_depot", "akwa", "lendi", calm)
    check(depot.prix == 3000 and p.ride("taxi_depot", "akwa", "lendi", night).prix == 3500, "dépôt plafonné à 3 000 F, 3 500 F la nuit")
    check(p.sim.distance_km("akwa", "bonaberi") > p.sim.distance_km("akwa", "deido")*2.0, "Bonabéri oblige à passer le pont")
    var wet := pricing(1.0)
    check(wet.ride("moto", "akwa", "makepe", calm).prix > p.ride("moto", "akwa", "makepe", calm).prix, "la pluie fait monter la moto")
    var soaked: Dictionary = wet.ride("moto", "akwa", "ndokoti", calm)
    check(soaked.prix >= 500 and soaked.prix <= 700, "Akwa-Ndokoti à moto sous la pluie proche des 600 F relevés (%d F)" % soaked.prix)
    check(p.ride("moto", "akwa", "makepe", DAY+7*60+30).prix > p.ride("moto", "akwa", "makepe", calm).prix, "la pointe aussi")
    check(p.ride("moto", "akwa", "makepe", calm, 30.0).prix < p.ride("moto", "akwa", "makepe", calm, -30.0).prix, "un client apprécié paie moins")
    check(wet.ride("bus", "akwa", "pk", night, -50.0).prix == p.ride("bus", "akwa", "pk", calm).prix, "le bus garde un prix fixe")
    var trip := p.ride("taxi_depot", "akwa", "makepe", calm)
    var yes := 0
    var low := 0
    for i in 100:
        yes += 1 if p.hail_taxi(trip.prix+300, trip, i).accepte else 0
        low += 1 if p.hail_taxi(int(trip.prix*.6), trip, i).accepte else 0
    check(yes == 100 and low == 0 and p.hail_taxi(9999, trip, 1, false).raison == "recherche", "le taxi klaxonne au bon prix, repart sinon")
    var more: Dictionary = p.settings.duplicate(true)
    more.transports[2].base = 1000
    more.penurie = true
    p.setup(p.sim, more)
    check(p.ride("moto", "akwa", "bonanjo", calm).prix > 2000, "prix de base et pénurie modifiables")

func haggling() -> void:
    var p := pricing()
    var minute := DAY+10*60
    var seller := -1
    for id in p.sim.size():
        if p.sim.resident(id).metier == "bayam_sellam":
            seller = id
    check(Pricing.money(1500) == "1 500 F" and Pricing.money(1234567) == "1 234 567 F" and Pricing.money(50) == "50 F", "montants écrits à la française")
    var ordered := true
    var clean := true
    var bargained := 0
    for item in p.settings.articles:
        for district in p.sim.town.routines.quartiers:
            var talk := p.open_haggle(item.id, seller, district, minute)
            ordered = ordered and talk.plancher <= talk.juste and talk.juste <= talk.prix and talk.plancher > 0
            clean = clean and not "{" in talk.replique and not talk.replique.is_empty()
            var opened: int = talk.prix
            var proposal := int(opened*.7)
            for _i in 12:
                if talk.etat in ["accepte", "rompu"]:
                    break
                var before: int = talk.prix
                p.offer(talk, proposal)
                proposal = mini(talk.prix, proposal+maxi(25, int(opened*.06)))
                ordered = ordered and talk.prix <= before and talk.prix >= talk.plancher
                clean = clean and not "{" in talk.replique
            ordered = ordered and talk.etat in ["accepte", "rompu"] if not talk.fixe else ordered and talk.prix == opened
            bargained += 1 if talk.etat == "accepte" and talk.prix < opened else 0
    check(ordered, "le vendeur ne remonte jamais, ne passe jamais sous son plancher et conclut toujours")
    check(clean, "répliques complètes")
    check(bargained > 20, "marchander fait vraiment baisser le prix (%d fois)" % bargained)
    var beer := p.open_haggle("biere_65", seller, "akwa", minute)
    var fixed: int = beer.prix
    p.offer(beer, 300)
    check(beer.prix == fixed and beer.etat == "ouvert" and p.offer(beer, fixed).etat == "accepte", "la bière ne se négocie pas")
    var insult := p.open_haggle("maquereau", seller, "akwa", minute)
    for _i in 4:
        p.offer(insult, 100)
    check(insult.etat == "rompu", "des offres ridicules mettent fin à la discussion")
    var friend := p.open_haggle("maquereau", seller, "akwa", minute, {"opinion":30.0, "salue":true})
    var enemy := p.open_haggle("maquereau", seller, "akwa", minute, {"opinion":-30.0, "hausse":.15})
    check(friend.prix < enemy.prix and friend.adresse == "asso", "relation, politesse et ambiance changent le prix (%d contre %d F)" % [friend.prix, enemy.prix])
    check(p.fair_price("poulet", "bonapriso", minute, seller) > p.fair_price("poulet", "newbell", minute, seller), "un quartier aisé coûte plus cher")
    check(p.fair_price("tomate", "akwa", DAY+17*60+30, seller) <= p.fair_price("tomate", "akwa", minute, seller), "le marché baisse ses prix en fin de journée")
    var called := 0
    for id in 200:
        var talk := p.open_haggle("plantain", id, "akwa", minute)
        p.offer(talk, int(talk.plancher*.8))
        var before: int = talk.prix
        p.walk_away(talk)
        if talk.etat == "dernier" and talk.prix <= before:
            called += 1
    check(called > 40 and called < 180, "en partant, on est parfois rappelé (%d sur 200)" % called)
