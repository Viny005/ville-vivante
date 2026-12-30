extends RefCounted
## Prix demandés et négociation. Aucun prix n'est écrit ici : tout vient de
## reglages/tarifs.gd, modifiable dans l'atelier F2. Montants en FCFA entiers.
const Settings = preload("res://reglages/tarifs.gd")
const Simulation = preload("res://residents/resident_sim.gd")
const Tongues = preload("res://residents/langues.gd")
const DAY := 1440
const ACTIVITY_ITEMS := {"vendre_nourriture":["beignet", "plat_rue"], "vendre":["tomate", "plantain", "maquereau", "poulet"],
    "braiser":["poisson_braise"], "coiffer":["tresses", "coupe_homme"], "coudre":["couture"], "reparer":["crevaison"],
    "tenir_boutique":["riz", "huile", "oeuf"], "servir":["biere_65", "biere_50"]}

var settings: Dictionary = Settings.defaults()
var sim: Simulation
var tongues := Tongues.new()

func setup(simulation: Simulation, values: Dictionary = {}) -> void:
    sim = simulation
    if not tongues.configured.is_connected(_refresh_languages):
        tongues.configured.connect(_refresh_languages)
    tongues.setup(sim.town.seed_value, tongues.settings)
    if not values.is_empty():
        settings = values

func _refresh_languages() -> void:
    for id in sim.size():
        var profile := tongues.profile(id)
        var levels := {}
        for language in Tongues.Settings.LANGUES:
            levels[language] = profile[language]
        sim.resident(id).langues = levels

func _levels(id: int) -> Dictionary:
    # La simulation peut régénérer ses fiches sans recréer le service des prix.
    var card := sim.resident(id)
    if not card.has("langues"):
        tongues.setup(sim.town.seed_value, tongues.settings)
    return card.langues

func _language(id: int, client: Dictionary) -> String:
    var levels := _levels(id)
    if client.has("langue"):
        return client.langue
    return Tongues.common(levels, tongues.hero(client.get("qui", 0)), "etal")

## Résultat brut de sim.approach ou d'un témoin de sim.incident.
## Garder l'issue, l'animation et le délai sans rejouer la simulation.
func social_reply(id: int, event: Dictionary, who: int = 0) -> Dictionary:
    if event.is_empty():
        return {}
    var result := event.duplicate()
    result.id = event.get("id", id)
    var levels := _levels(result.id)
    var language := Tongues.common(levels, tongues.hero(who))
    var group := "aborder"
    var kind := str(event.get("ton", ""))
    var lines: Array = sim.town.social.aborder.get(kind, [])
    if event.has("reaction"):
        language = Tongues.own(levels)
        group = "reactions"
        kind = event.reaction
        lines = sim.town.social.reactions[kind].repliques
    var key := "%s/%s_%d" % [group, kind, lines.find(event.replique)]
    result.merge(tongues.render(key, event.replique, language), true)
    return result

func entry(list: String, id: String) -> Dictionary:
    for item in settings[list]:
        if item.id == id:
            return item
    return {}

func is_night(minute: int) -> bool:
    var clock := posmod(minute, DAY)
    var start := int(settings.nuit_debut)
    var end := int(settings.nuit_fin)
    return (clock >= start or clock < end) if start > end else (clock >= start and clock < end)

static func rounded(amount: float) -> int:
    var step := 25 if amount < 250.0 else 50 if amount < 5000.0 else 100
    return maxi(step, roundi(amount/step)*step)

## Le prix écrit pour le joueur : « 1 500 F ».
static func money(amount: int) -> String:
    var text := str(absi(amount))
    var result := ""
    while text.length() > 3:
        result = " "+text.right(3)+result
        text = text.left(-3)
    return ("-" if amount < 0 else "")+text+result+" F"

# --- Transports ----------------------------------------------------------

## Prix usuel d'un trajet et ce qui le compose, pour que l'interface explique.
func ride(mode: String, from_district: String, to_district: String, minute: int, opinion: float = 0.0) -> Dictionary:
    var rule := entry("transports", mode)
    if rule.is_empty():
        return {}
    var km := sim.distance_km(from_district, to_district)
    var amount := float(rule.base)+maxf(0.0, km-float(rule.inclus_km))*float(rule.par_km)
    if int(rule.court) > 0 and km <= float(rule.court_km):
        amount = float(rule.court)
    amount *= float(settings.niveau_general)
    var parts := [{"motif":"Trajet de %.1f km" % km, "montant":roundi(amount)}]
    var cap := float(rule.plafond)*float(settings.niveau_general)
    if cap > 0.0:
        amount = minf(amount, cap)
    if is_night(minute) and int(rule.nuit) > 0:
        var extra := float(rule.nuit)*float(settings.niveau_general)
        amount += extra
        cap += extra if cap > 0.0 else 0.0
        parts.append({"motif":"Nuit", "montant":roundi(extra)})
    var legal := amount
    if rule.negociable:
        var factors := []
        if sim.rain > .05:
            factors.append(["Pluie", float(settings.pluie_moto if mode == "moto" else settings.pluie_taxi)*sim.rain])
        if sim.is_rush(minute):
            factors.append(["Heure de pointe", float(settings.pointe)])
        if settings.penurie:
            factors.append(["Pénurie de carburant", float(settings.penurie_facteur)-1.0])
        factors.append_array(_relation(opinion))
        for factor in factors:
            parts.append({"motif":factor[0], "montant":roundi(legal*float(factor[1]))})
            amount += legal*float(factor[1])
    return {"mode":mode, "nom":rule.nom, "km":km, "prix":rounded(amount), "plafond":rounded(cap) if cap > 0.0 else 0,
        "negociable":rule.negociable, "minutes":sim.travel_minutes(from_district+"/a", to_district+"/b", minute, "mototaxi" if mode == "moto" else "bus" if mode == "bus" else "taxi"),
        "statut":rule.statut, "details":parts}

func _relation(opinion: float) -> Array:
    if opinion >= 10.0:
        return [["Client apprécié", -float(settings.remise_ami)]]
    if opinion <= -10.0:
        return [["Client mal vu", float(settings.surprix_mefiance)]]
    return []

## On annonce sa destination au taxi qui ralentit ; il klaxonne s'il accepte et
## accélère sinon (attesté à Douala). Annoncer aussi son prix l'est à Yaoundé. taxis = standing.effects().taxis.
func hail_taxi(offer: int, trip: Dictionary, passing: int, taxis: bool = true) -> Dictionary:
    if not taxis:
        return {"accepte":false, "raison":"recherche", "langue":Tongues.FRENCH, "replique":line("taxi_recherche")}
    # Un taxi partagé a déjà des passagers : une fois sur trois, mauvaise route.
    if trip.mode == "taxi_ramassage" and Simulation.Population.roll(passing, 41) < .33:
        return {"accepte":false, "raison":"route", "langue":Tongues.FRENCH, "replique":line("taxi_route")}
    var needed := float(trip.prix)*(.88+.2*Simulation.Population.roll(passing, 42))
    if offer < needed:
        return {"accepte":false, "raison":"prix", "langue":Tongues.FRENCH, "replique":line("taxi_prix")}
    return {"accepte":true, "raison":"", "langue":Tongues.FRENCH, "replique":line("taxi_oui")}

# --- Articles ------------------------------------------------------------

## Prix juste ici et maintenant, avant marge du vendeur.
func fair_price(item_id: String, district: String, minute: int, seller: int = -1) -> int:
    var item := entry("articles", item_id)
    if item.is_empty():
        return 0
    var span: Array = sim.town.routines.quartiers[district].niveau
    var wealth := (float(span[0])+float(span[1])-2.0)/4.0      # 0 populaire, 1 aisé
    var quality := Simulation.Population.roll(seller, item_id.hash(), floori(float(minute)/DAY))
    var amount := lerpf(float(item.bas), float(item.haut), clampf(.25+.35*wealth+.4*(quality-.3), 0.0, 1.0))
    amount *= 1.0+lerpf(float(settings.quartier_populaire), float(settings.quartier_aise), wealth)
    var clock := posmod(minute, DAY)
    if item.negociable and clock >= 1005 and clock < 1140 and item_id in ["tomate", "plantain", "maquereau", "poulet"]:
        amount *= 1.0-float(settings.fin_de_journee)
    return rounded(amount*float(settings.niveau_general))

## langue : celle de la conversation, "" quand on ne se comprend que par gestes.
func line(id: String, values: Dictionary = {}, language: String = Tongues.FRENCH, spoken: Dictionary = values) -> String:
    return render_line(id, values, language, spoken).replique

func render_line(id: String, values: Dictionary, language: String, spoken: Dictionary = values) -> Dictionary:
    if language.is_empty():
        var gesture := str(tongues.settings.gestes_refus)
        if values.has("prix") and id not in ["depart", "vexe", "refus_vente"]:
            gesture = str(tongues.settings.gestes_prix).format(values)
        return {"langue":"", "replique":gesture}
    return tongues.render("vente/"+id, str(entry("repliques", id).get("texte", "")), language, spoken, values)

func address(opinion: float, wealthy: bool, woman: bool) -> String:
    return str(entry("adresses", _address_id(opinion, wealthy, woman)).get("texte", ""))

func _address_id(opinion: float, wealthy: bool, woman: bool) -> String:
    return "client_ami" if opinion >= 10.0 else "client_aise" if wealthy else "cliente_jeune" if woman else "client_jeune"

## Ouvre un marchandage. client : {"opinion", "hausse", "aise", "femme", "salue", "langue"}.
## hausse = standing.effects().hausse_prix.
func open_haggle(item_id: String, seller: int, district: String, minute: int, client: Dictionary = {}) -> Dictionary:
    var item := entry("articles", item_id)
    var r := sim.resident(seller)
    if item.is_empty() or r.is_empty():
        return {}
    var opinion := float(client.get("opinion", 0.0))
    var fair := float(fair_price(item_id, district, minute, seller))
    for factor in _relation(opinion):
        fair *= 1.0+float(factor[1])
    fair *= 1.0+float(client.get("hausse", 0.0))
    if client.get("salue", false):
        fair *= 1.0-float(settings.politesse)
    var hard := 1.0-float(r.traits.patience)
    var talk := {"article":item_id, "vendeur":seller, "etat":"ouvert", "tours":0, "humeur":2+roundi(3.0*float(r.traits.patience))+(1 if client.get("salue", false) else 0),
        "juste":rounded(fair), "adresse":address(opinion, client.get("aise", false), client.get("femme", false)), "libelle":"%s, %s" % [str(item.nom).to_lower(), item.unite],
        "langue_commune":_language(seller, client), "adresse_id":_address_id(opinion, client.get("aise", false), client.get("femme", false))}
    if not item.negociable:
        talk.prix = rounded(fair)
        talk.plancher = talk.prix
        talk.fixe = true
        return _say(talk, "fixe")
    talk.fixe = false
    talk.plancher = rounded(fair*(1.0-float(settings.remise_max)*(1.0-hard*.7)))
    talk.prix = maxi(talk.plancher, rounded(fair*(1.0+lerpf(float(settings.marge_min), float(settings.marge_max), hard))))
    return _say(talk, "annonce")

## Le joueur propose un montant. etat : ouvert, dernier, accepte, rompu.
func offer(talk: Dictionary, amount: int) -> Dictionary:
    if talk.etat not in ["ouvert", "dernier"]:
        return talk
    if amount >= int(talk.prix):
        talk.etat = "accepte"
        return _say(talk, "accepte")
    if talk.fixe:
        return _say(talk, "fixe")
    talk.tours += 1
    if amount < int(talk.plancher)*.5:
        talk.humeur -= 2     # une offre ridicule vexe
        if talk.humeur <= 0:
            talk.etat = "rompu"
            return _say(talk, "depart")
        return _say(talk, "vexe")
    talk.humeur -= 1
    if amount >= int(talk.plancher) and (talk.humeur <= 1 or amount >= int(talk.juste)):
        talk.prix = amount
        talk.etat = "accepte"
        return _say(talk, "accepte")
    if talk.etat == "dernier" or talk.humeur <= 0:
        talk.etat = "rompu"
        return _say(talk, "depart")
    # Chacun fait un pas : le vendeur descend vers l'offre, jamais sous son plancher.
    talk.prix = maxi(int(talk.plancher), mini(int(talk.prix), rounded(lerpf(float(talk.prix), float(maxi(amount, int(talk.plancher))), .45))))
    if talk.humeur <= 1 or talk.prix == talk.plancher:
        talk.etat = "dernier"
        return _say(talk, "dernier")
    return _say(talk, "contre" if int(talk.tours)%2 == 1 else "contre_2")

## Tourner les talons : le vendeur rappelle parfois, une seule fois.
func walk_away(talk: Dictionary) -> Dictionary:
    if talk.etat not in ["ouvert", "dernier"] or talk.fixe or talk.get("rappele", false) or int(talk.tours) == 0 \
            or Simulation.Population.roll(int(talk.vendeur), int(talk.prix), int(talk.tours), 43) > .6:
        talk.etat = "rompu"
        return _say(talk, "depart")
    talk.rappele = true
    talk.etat = "dernier"
    talk.prix = maxi(int(talk.plancher), rounded(lerpf(float(talk.prix), float(talk.plancher), .7)))
    return _say(talk, "rappel")

func _say(talk: Dictionary, id: String) -> Dictionary:
    var price := money(int(talk.prix))
    var language: String = talk.langue_commune
    var result := render_line(id, {"adresse":talk.adresse, "article":talk.libelle, "prix":price}, language,
        {"adresse":tongues.translated("vente/"+talk.adresse_id, talk.adresse, language), "article":tongues.translated("articles/"+talk.article, talk.libelle, language), "prix":price})
    talk.merge(result, true)
    return talk

## Ce qu'un habitant rencontré dans la rue annonce, ou "" s'il ne vend rien.
func street_line(id: int, state: Dictionary, minute: int, client: Dictionary = {}) -> String:
    return street_reply(id, state, minute, client).get("replique", "")

func street_reply(id: int, state: Dictionary, minute: int, client: Dictionary = {}) -> Dictionary:
    var r := sim.resident(id)
    var district := str(state.lieu).get_slice("/", 0)
    if state.activite in ["attendre_client", "attendre_eclaircie"] and r.metier == "mototaxi":
        var places: Array = sim.town.routines.quartiers.keys().filter(func(name): return name != district)
        places.sort_custom(func(a, b): return sim.distance_km(district, a) < sim.distance_km(district, b))
        var goal: String = places[int(Simulation.Population.roll(id, floori(minute/30.0), 44)*5.0)]
        var trip := ride("moto", district, goal, minute, float(client.get("opinion", 0.0)))
        return render_line("moto_pluie" if sim.rain > .35 else "moto", {"article":str(sim.town.routines.quartiers[goal].nom), "prix":money(trip.prix)}, _language(id, client))
    if ACTIVITY_ITEMS.has(state.activite):
        var goods: Array = ACTIVITY_ITEMS[state.activite]
        return open_haggle(goods[int(Simulation.Population.roll(id, floori(minute/60.0), 45)*goods.size())], id, district, minute, client)
    return {}
