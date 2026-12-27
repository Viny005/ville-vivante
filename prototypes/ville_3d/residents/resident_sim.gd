extends RefCounted
## Vie quotidienne : où est chaque habitant, que fait-il, avec qui, et ce
## qu'il pense du joueur. Un habitant loin du joueur ne coûte rien : son état
## est calculé à la demande à partir de l'heure, sans déplacement simulé.
## Minute 0 = lundi 00:00. Même horloge que world.game_minute().
const Population = preload("res://residents/population.gd")
const Settings = preload("res://reglages/consequences.gd")
const Life = preload("res://reglages/vie_rue.gd")
const Schema = preload("res://reglages/schema.gd")
const DAY := 1440
const VERSION := 2
const RAIN_SLACK := .12       # la pluie doit baisser d'autant avant qu'on ressorte
const PLACE_NAMES := {"bar":"au bar", "etal":"au poisson braisé", "snack":"au snack", "terrain":"au terrain", "rue":"dehors", "berge":"au bord de l'eau", "culte":"à la chorale"}
const FRIEND := 40.0
const MEMORY_MAX := 6         # par habitant et par protagoniste
const PLAYERS := 3            # Maya, Idriss, Nadia : chacun sa réputation
const EVOLVING := ["voisin", "collegue", "ami"]

var town := Population.new()
var rain := 0.0
var felt_rain := 0.0          # pluie ressentie : suit rain avec un léger retard
var life: Dictionary = Life.defaults()
var forget_days := 10.0
var _power_cut := {}
var _day := -1
var _meetings := {}     # habitant -> {"avec", "de", "a", "activite", "lieu"} pour _day
var _memories := {}     # habitant -> [{"type", "poids", "jour", "source", "relais", "qui"}]
var _blocks := {}       # métier/type de jour -> blocs horaires décodés
var _links_changed := {}
var _news := {}         # habitant -> {"type", "avec", "jour"}, dernière nouvelle de sa vie

func setup(count: int = 600, seed_number: int = 2712) -> bool:
    if count < 1 or not town.load_data():
        return false
    town.generate(count, seed_number)
    configure(Settings.defaults())
    _blocks.clear()
    _meetings.clear()
    _memories.clear()
    _links_changed.clear()
    _news.clear()
    _day = -1
    configure_life(Life.defaults())
    _blocks["*/dimanche_calme"] = _decode("*", "dimanche_calme")
    for job in town.routines.metiers:
        for kind in ["semaine", "samedi", "dimanche"]:
            _blocks[job+"/"+kind] = _decode(job, kind)
    return true

func size() -> int:
    return town.residents.size()

func resident(id: int) -> Dictionary:
    return town.residents[id] if id >= 0 and id < size() else {}

static func day_kind(day: int) -> String:
    match posmod(day, 7):
        5: return "samedi"
        6: return "dimanche"
        _: return "semaine"

func _decode(job: String, kind: String) -> Array:
    var raw = kind if job == "*" else town.routines.metiers[job][kind]
    if raw is String:
        raw = town.routines.journees_communes[raw] if town.routines.journees_communes.has(raw) else town.routines.metiers[job][raw]
    var result := []
    for row in raw:
        result.append({"debut":Population.minutes(row[0]), "activite":str(row[1]), "lieu":str(row[2])})
    return result

# --- Conditions du monde -------------------------------------------------

func set_rain(amount: float) -> void:
    rain = clampf(amount, 0.0, 1.0)
    felt_rain = clampf(felt_rain, rain, rain+RAIN_SLACK) if rain > 0.0 else 0.0

## Chacun a sa limite : les plus patients restent dehors un peu plus longtemps.
func rain_limit(id: int) -> float:
    var stays: float = .6*float(town.residents[id].traits.patience)+.4*Population.roll(town.seed_value, id, 13)
    return maxf(.02, float(life.pluie_seuil)+float(life.pluie_ecart)*stays)

func bothered_by_rain(id: int) -> bool:
    return rain > 0.0 and felt_rain >= rain_limit(id)

func has_umbrella(id: int) -> bool:
    return Population.roll(town.seed_value, id, 14) < float(life.parapluies)

## Applique les réglages de l'atelier (reglages/vie_rue.gd).
## Changer les loisirs refait les rendez-vous du jour, sinon les habitants
## suivraient jusqu'au lendemain un loisir désactivé ou un ancien horaire.
func configure_life(values: Dictionary) -> void:
    life = values
    var before: Array = town.routines.loisirs.duplicate(true)
    for item in values.loisirs:
        for option in town.routines.loisirs:
            if option.activite == item.id:
                option.de = "%02d:%02d" % [floori(int(item.de)/60.0), int(item.de)%60]
                option.a = "%02d:%02d" % [floori(int(item.a)/60.0), int(item.a)%60]
                option.cout = int(item.cout)
                option.actif = bool(item.actif)
    if _day >= 0 and town.routines.loisirs != before:
        _plan_day(_day)

func set_power(district: String, available: bool) -> void:
    if available:
        _power_cut.erase(district)
    else:
        _power_cut[district] = true

# --- État d'un habitant --------------------------------------------------

## Décalage personnel du jour : personne ne part à la minute exacte.
func _shift(id: int, day: int) -> int:
    var late: float = 1.0-float(town.residents[id].traits.ponctualite)
    return roundi((Population.roll(town.seed_value, id, day, 1)-.35)*(10.0+30.0*late))

func _block(id: int, minute: int) -> Dictionary:
    var day := floori(float(minute)/DAY)
    var clock := minute-day*DAY
    for back in 2:
        var blocks := _schedule(id, day-back)
        var shift := _shift(id, day-back)
        for i in range(blocks.size()-1, -1, -1):
            var start: int = blocks[i].debut+shift
            if clock+back*DAY < start:
                continue
            var end: int = blocks[i+1].debut+shift if i+1 < blocks.size() else DAY+int(_schedule(id, day-back+1)[0].debut)+_shift(id, day-back+1)
            var origin := (day-back)*DAY
            var activity: String = blocks[i].activite
            var place: String = blocks[i].lieu
            # Chaque réunion a son dimanche : on n'y va pas toutes les semaines.
            if activity == "reunion_tontine" and Population.roll(town.seed_value, id, 11) < .5 == (posmod(floori(float(day-back)/7.0), 2) == 0):
                activity = "libre"
                place = "libre"
            return {"activite":activity, "lieu":place,
                "debut":origin+start, "fin":origin+end, "rang":i, "jour":day-back}
    return {}

## Le culte est une habitude du foyer, sans lien avec le prénom ni le quartier.
func _schedule(id: int, day: int) -> Array:
    var job: String = town.residents[id].metier
    # Une partie du petit commerce et des transports ouvre aussi le dimanche.
    if day_kind(day) == "dimanche" and town.routines.metiers[job].samedi is String and town.routines.metiers[job].samedi == "semaine" \
            and Population.roll(town.seed_value, id, day, 12) < .25:
        return _blocks[job+"/semaine"]
    if day_kind(day) == "dimanche" and town.residents[id].culte != "dimanche" and town.routines.metiers[job].dimanche is String \
            and town.routines.metiers[job].dimanche == "dimanche":
        return _blocks["*/dimanche_calme"]
    return _blocks[job+"/"+day_kind(day)]

func _place(id: int, kind: String) -> String:
    var r: Dictionary = town.residents[id]
    if kind == "domicile":
        return r.domicile
    if kind == "travail":
        return r.travail
    var at_work := kind.ends_with("@travail")
    var plain := kind.trim_suffix("@travail")
    var district: String = str(r.travail).get_slice("/", 0) if at_work else str(r.quartier)
    var amount := maxi(1, int(town.routines.lieux[plain]))
    # Chacun a ses habitudes : toujours le même snack, le même terrain.
    return "%s/%s/%d" % [district, plain, int(Population.roll(town.seed_value, id, plain.hash(), 2)*amount)]

func _rush(minute: int) -> bool:
    var clock := posmod(minute, DAY)
    return day_kind(floori(float(minute)/DAY)) != "dimanche" and ((clock >= 390 and clock < 540) or (clock >= 990 and clock < 1170))

## Distance par la route, estimée depuis le centre des quartiers. Aller à
## Bonabéri passe par le pont, donc par Deïdo.
func distance_km(from_district: String, to_district: String) -> float:
    var rules: Dictionary = town.routines.trajets
    if from_district == to_district:
        return float(rules.km_quartier)
    var a: Dictionary = town.routines.quartiers[from_district]
    var b: Dictionary = town.routines.quartiers[to_district]
    if a.rive != b.rive:
        var bridge: Dictionary = town.routines.quartiers[rules.passage_pont]
        return (_crow(a, bridge)+_crow(bridge, b))*float(rules.detour)
    return _crow(a, b)*float(rules.detour)

static func _crow(a: Dictionary, b: Dictionary) -> float:
    return Vector2((float(a.lon)-float(b.lon))*111.0, (float(a.lat)-float(b.lat))*110.6).length()

func travel_minutes(from_place: String, to_place: String, minute: int, mode: String = "taxi") -> int:
    if from_place == to_place:
        return 0
    var rules: Dictionary = town.routines.trajets
    var km := distance_km(from_place.get_slice("/", 0), to_place.get_slice("/", 0))
    var speed := float(rules.kmh.get(mode, rules.kmh.taxi))
    if mode == "marche":
        return roundi(km/speed*60.0)
    return int(rules.attente_min)+roundi(km/speed*60.0*(float(rules.pointe) if _rush(minute) else 1.0)*(1.0+float(rules.pluie)*rain))

func is_rush(minute: int) -> bool:
    return _rush(minute)

func travel_mode(id: int, from_place: String, to_place: String) -> String:
    if from_place.get_slice("/", 0) == to_place.get_slice("/", 0):
        return "marche"
    var r: Dictionary = town.residents[id]
    if r.metier == "mototaxi":
        return "moto"
    if r.metier == "taxi":
        return "taxi"
    if r.mineur:
        return "bus"
    if int(r.niveau) == 3:
        return "voiture"
    return "mototaxi" if Population.roll(town.seed_value, id, 9, 3) < .55 else "taxi"

## État complet. "dehors" indique si la personne est visible dans la rue.
func state_at(id: int, minute: int) -> Dictionary:
    if id < 0 or id >= size() or minute < 0:
        return {}
    var block := _segment(id, minute)
    var activity: String = block.activite
    var place: String = block.lieu
    # Ce qui précède est lu dans la même routine : le trajet part du vrai lieu.
    var before: String = _segment(id, maxi(0, block.debut-1)).lieu
    var travel := mini(travel_minutes(before, place, block.debut, travel_mode(id, before, place)), int((block.fin-block.debut)*.5))
    var elapsed: int = minute-block.debut
    var result := {"id":id, "minute":minute, "de":before, "lieu":place, "mode":"", "avancement":1.0,
        "fin":block.fin, "avec":block.avec, "prevu":activity, "raison":"", "parapluie":false}
    if elapsed < travel:
        activity = "trajet"
        result.mode = travel_mode(id, before, place)
        result.avancement = float(elapsed)/float(travel)
    var info: Dictionary = town.activities[activity]
    if info.has("pluie") and bothered_by_rain(id):
        result.raison = "pluie"
        if activity in ["trajet", "courses"] and has_umbrella(id):
            result.parapluie = true   # continue son chemin
            activity = "trajet_parapluie" if activity == "trajet" else activity
        else:
            activity = info.pluie
    elif info.get("courant", false) and _power_cut.has(place.get_slice("/", 0)):
        activity = "patienter_coupure"
        result.raison = "coupure"
    info = town.activities[activity]
    result.activite = activity
    result.nom = info.nom
    result.animation = info.animation
    result.pose = "parapluie" if result.parapluie else info.pose
    result.dehors = info.dehors
    result.dispo = int(info.dispo)
    return result

# --- Temps libre et rendez-vous -----------------------------------------

## Bloc horaire concret : activité et lieu décidés, temps libre compris.
func _segment(id: int, minute: int) -> Dictionary:
    var block := _block(id, minute)
    block.avec = []
    var prayer: int = (floori(float(minute)/DAY))*DAY+750
    if day_kind(block.jour) == "semaine" and posmod(floori(float(minute)/DAY), 7) == 4 and minute >= prayer and minute < prayer+75 \
            and town.residents[id].culte == "vendredi" and not town.residents[id].mineur and block.activite not in ["dormir", "sieste"]:
        block.activite = "culte"
        block.lieu = _place(id, "mosquee@travail" if block.lieu.contains("travail") else "mosquee")
        block.debut = prayer
        block.fin = prayer+75
        return block
    if block.activite != "libre":
        block.lieu = _place(id, block.lieu)
        return block
    # Un lieu qui ferme met fin à la sortie ; on choisit alors autre chose.
    var start: int = block.debut
    var last: int = block.fin
    for part in 3:
        var option: Dictionary
        if part == 0 and _day == int(block.jour) and _meetings.has(id) and int(_meetings[id].rang) == int(block.rang):
            option = {"activite":_meetings[id].activite, "place":_meetings[id].lieu, "avec":[_meetings[id].avec]}
        else:
            var choice := _favourite(id, block.jour, block.rang+part*4, start, false)
            option = {"activite":choice.activite, "place":_place(id, choice.lieu), "avec":[]}
        var closing := mini(last, _closing(option.activite, start))
        if part == 2 or minute < closing or closing >= last:
            block.debut = start
            block.fin = last if part == 2 else closing
            block.activite = option.activite
            block.lieu = option.place
            block.avec = option.avec
            return block
        start = closing
    return block

func _closing(activity: String, from_minute: int) -> int:
    for option in town.routines.loisirs:
        if option.activite == activity:
            var gap := posmod(Population.minutes(option.a)-posmod(from_minute, DAY), DAY)
            return from_minute+(gap if gap > 0 else DAY)
    return from_minute+DAY

func _favourite(id: int, day: int, rank: int, minute: int, together: bool) -> Dictionary:
    var r: Dictionary = town.residents[id]
    var clock := posmod(minute, DAY)
    var best := {}
    var best_score := -INF
    for i in town.routines.loisirs.size():
        var option: Dictionary = town.routines.loisirs[i]
        var opens := Population.minutes(option.de)
        var closes := Population.minutes(option.a)
        var available := (clock >= opens and clock < closes) if closes > opens else (clock >= opens or clock < closes)
        if available and closes > opens and closes-clock < 45:
            continue
        if not option.get("actif", true) or not available or (together and not option.groupe):
            continue
        var score := Population.roll(town.seed_value, id, day*8+rank, 20+i)
        for key in option.traits:
            score += float(option.traits[key])*float(r.traits[key])
        score -= float(option.cout)/(5000.0*float(r.niveau))
        if option.activite in ["football", "courir"] and int(r.age) > 55:
            score -= 1.0
        if score > best_score:
            best_score = score
            best = option
    return best if not best.is_empty() else {"activite":"television", "lieu":"domicile"}

## À appeler régulièrement par le monde. Seul point où la ville évolue : les
## liens de la veille changent, les nouvelles circulent, les rendez-vous du
## jour sont pris. state_at() ne modifie rien et peut interroger le futur.
func advance(minute: int) -> void:
    var day := floori(float(minute)/DAY)
    if day <= _day:
        return
    if _day < 0 or day-_day > 14:
        _plan_day(day)
        return
    while _day < day:
        _evolve_links()
        _spread_news(_day+1)
        _plan_day(_day+1)

func _plan_day(day: int) -> void:
    _day = day
    _meetings.clear()
    var pairs := []
    for id in size():
        for other in town.links[id]:
            if other > id and town.links[id][other].affinite >= FRIEND and town.links[id][other].lien != "famille":
                pairs.append([float(town.links[id][other].affinite)+30.0*Population.roll(town.seed_value, id, other, day), id, other])
    pairs.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
    for pair in pairs:
        _try_meeting(pair[1], pair[2], day)

func _try_meeting(a: int, b: int, day: int) -> void:
    if _meetings.has(a) or _meetings.has(b) or town.residents[a].mineur or town.residents[b].mineur:
        return
    if Population.roll(town.seed_value, a*4099+b, day, 5) > .55:
        return
    for free_a in _free_blocks(a, day):
        for free_b in _free_blocks(b, day):
            var start := maxi(free_a.debut, free_b.debut)
            var end := mini(free_a.fin, free_b.fin)
            if end-start < 60:
                continue
            var option := _favourite(a, day, free_a.rang, start, true)
            if option.lieu == "domicile":
                continue
            var place := _place(a, option.lieu)
            end = mini(end, _closing(option.activite, start))
            _meetings[a] = {"avec":b, "de":start, "a":end, "activite":option.activite, "lieu":place, "rang":free_a.rang}
            _meetings[b] = {"avec":a, "de":start, "a":end, "activite":option.activite, "lieu":place, "rang":free_b.rang}
            return

func _free_blocks(id: int, day: int) -> Array:
    var blocks := _schedule(id, day)
    var result := []
    for i in blocks.size():
        if blocks[i].activite == "libre":
            var end: int = blocks[i+1].debut if i+1 < blocks.size() else DAY
            result.append({"debut":blocks[i].debut, "fin":end, "rang":i})
    return result

func meeting(id: int) -> Dictionary:
    return _meetings.get(id, {})

# --- Relations entre habitants ------------------------------------------

func _evolve_links() -> void:
    for id in _meetings:
        var other: int = _meetings[id].avec
        if other < id:
            continue
        var patience: float = minf(town.residents[id].traits.patience, town.residents[other].traits.patience)
        var quarrel := Population.roll(town.seed_value, id*4099+other, _day, 6) < .10*(1.2-patience)
        var before: String = town.links[id][other].lien
        _change_link(id, other, -14.0 if quarrel else 2.0)
        var after: String = town.links[id][other].lien
        if before != after:
            _tell(id, other, "couple" if after == "couple" else "rupture" if before == "couple" else "amitie" if after == "ami" else "dispute")
        elif quarrel:
            _tell(id, other, "dispute")

func _tell(a: int, b: int, kind: String) -> void:
    _news[a] = {"type":kind, "avec":b, "jour":_day}
    _news[b] = {"type":kind, "avec":a, "jour":_day}

## Dernière nouvelle de la vie d'un habitant, {} si rien de récent.
func news(id: int, day: int) -> Dictionary:
    var item: Dictionary = _news.get(id, {})
    return item if not item.is_empty() and day-int(item.jour) <= int(life.nouvelles_jours) else {}

## Ce qu'un habitant raconte de sa vie à quelqu'un qu'il apprécie, ou "".
func confidence(id: int, minute: int) -> String:
    var told := confidence_line(id, minute)
    return "" if told.is_empty() else str(told.texte).format(told.valeurs)

## La même, avant mise en mots : {"cle", "texte", "valeurs"}, ou vide.
func confidence_line(id: int, minute: int) -> Dictionary:
    var item := news(id, floori(float(minute)/DAY))
    var plan := meeting(id)
    var values := {}
    var kind := ""
    if not plan.is_empty() and _day == floori(float(minute)/DAY) and int(plan.de) > minute%DAY \
            and (item.is_empty() or Population.roll(town.seed_value, id, floori(minute/30.0), 15) < .5):
        kind = "rendez_vous"
        # Une heure dite, pas une minute : on arrondit à la demi-heure.
        var clock := roundi(int(plan.de)/30.0)*30
        values = {"prenom":resident(plan.avec).prenom, "lieu":PLACE_NAMES.get(str(plan.lieu).get_slice("/", 1), "dehors"),
            "lieu_cle":"lieu_"+str(plan.lieu).get_slice("/", 1), "heure":"%d h%s" % [floori(clock/60.0)%24, "" if clock%60 == 0 else " 30"]}
    elif not item.is_empty():
        kind = item.type
        values = {"prenom":resident(item.avec).prenom}
    for line in life.confidences:
        if line.id == kind:
            return {"cle":kind, "texte":str(line.texte), "valeurs":values}
    return {}

## Parler souvent rapproche : un souvenir léger, une fois par jour et par personne.
func befriend(id: int, kind: String, day: int, who: int = 0) -> void:
    if resident(id).is_empty() or resident(id).mineur or not town.social.incidents.has(kind):
        return
    for item in memories(id):
        if item.type == kind and int(item.jour) == day and int(item.qui) == who:
            return
    remember(id, kind, float(town.social.incidents[kind].memoire), day, "vu", 2, who)

func _change_link(a: int, b: int, amount: float) -> void:
    var link: Dictionary = town.links[a][b]
    link.affinite = clampf(float(link.affinite)+amount, -100, 100)
    if link.lien in EVOLVING:
        if link.affinite >= 70.0:
            link.lien = "ami"
        elif link.affinite < 20.0 and link.lien == "ami":
            link.lien = "voisin"
        if link.affinite >= 92.0 and _single(a) and _single(b) and not town.residents[a].mineur and not town.residents[b].mineur \
                and absi(int(town.residents[a].age)-int(town.residents[b].age)) <= 12:
            link.lien = "couple"
    elif link.lien == "couple" and link.affinite < 25.0:
        link.lien = "voisin"   # séparation : le lien existe encore, plus distant
    _links_changed["%d-%d" % [mini(a, b), maxi(a, b)]] = true

func _single(id: int) -> bool:
    for other in town.links[id]:
        if town.links[id][other].lien == "couple":
            return false
    return true

# --- Ce que les habitants pensent du joueur ------------------------------

## weight > 0 : bon souvenir. "vu" vient d'un témoin, "entendu" d'une rumeur.
func remember(id: int, kind: String, weight: float, day: int, source: String = "vu", hops: int = 0, who: int = 0) -> void:
    if id < 0 or id >= size() or not is_finite(weight) or weight == 0.0 or who < 0 or who >= PLAYERS:
        return
    var list: Array = _memories.get_or_add(id, [])
    list.append({"type":kind, "poids":weight, "jour":day, "source":source, "relais":hops, "qui":who})
    # Le souvenir le plus faible s'efface, sans toucher à ceux d'un autre protagoniste.
    var same := list.filter(func(item): return int(item.qui) == who)
    if same.size() > MEMORY_MAX:
        same.sort_custom(func(a, b): return absf(a.poids) < absf(b.poids))
        list.remove_at(list.find(same[0]))

func memories(id: int) -> Array:
    return _memories.get(id, [])

## Le souvenir s'estompe : moitié moins fort après forget_days.
func opinion(id: int, day: int, who: int = 0) -> float:
    var total := 0.0
    for item in memories(id):
        if int(item.qui) != who:
            continue
        total += float(item.poids)*pow(.5, maxf(0.0, float(day-int(item.jour)))/forget_days)
    return clampf(total, -100, 100)

func reputation(district: String, day: int, who: int = 0) -> float:
    var total := 0.0
    var known := 0
    for id in _memories:
        if not _memories[id].any(func(item): return int(item.qui) == who):
            continue
        if _in_district(id, district):
            total += opinion(id, day, who)
            known += 1
    # Trois personnes au moins doivent te connaître pour que le quartier ait un avis.
    return total/maxf(3.0, known)

func _in_district(id: int, district: String) -> bool:
    return town.residents[id].quartier == district or str(town.residents[id].travail).begins_with(district+"/")

## Incident dont le quartier se souvient le plus, pour expliquer la réputation.
func strongest_memory(district: String, day: int, who: int = 0) -> String:
    var weights := {}
    for id in _memories:
        if not _in_district(id, district):
            continue
        for item in _memories[id]:
            if int(item.qui) == who:
                weights[item.type] = float(weights.get(item.type, 0.0))+absf(item.poids)*pow(.5, maxf(0.0, float(day-int(item.jour)))/forget_days)
    var best := ""
    for kind in weights:
        if best.is_empty() or weights[kind] > weights[best]:
            best = kind
    return best

## Après une démarche, ceux du quartier qui t'en voulaient s'adoucissent.
func make_amends(who: int, district: String, weight: float, day: int) -> void:
    if weight <= 0.0:
        return
    for id in _memories.keys():
        if _in_district(id, district) and opinion(id, day, who) < 0.0:
            remember(id, "reparation", minf(weight, -opinion(id, day, who)), day, "vu", 2, who)

## Applique les réglages de l'atelier (reglages/consequences.gd).
func configure(values: Dictionary) -> void:
    forget_days = maxf(1.0, float(values.oubli_jours))
    for item in values.incidents:
        var known: Dictionary = town.social.incidents.get_or_add(item.id, {})
        known.merge({"nom":item.nom, "gravite":int(item.gravite), "memoire":float(item.memoire)}, true)

func _spread_news(day: int) -> void:
    var tellers := _memories.keys()
    tellers.sort()
    var heard := []
    for id in tellers:
        for item in _memories[id]:
            if int(item.relais) >= 2 or absf(item.poids) < 8.0 or day-int(item.jour) > 1:
                continue
            for other in town.links[id]:
                if town.links[id][other].affinite < FRIEND or town.residents[other].mineur or _knows(other, item):
                    continue
                if Population.roll(town.seed_value, id*4099+other, day, 7) < .3+.4*float(town.residents[id].traits.sociabilite):
                    heard.append([other, item])
    for entry in heard:
        if not _knows(entry[0], entry[1]):
            remember(entry[0], entry[1].type, float(entry[1].poids)*.5, day, "entendu", int(entry[1].relais)+1, int(entry[1].qui))

func _knows(id: int, item: Dictionary) -> bool:
    for known in memories(id):
        if known.type == item.type and int(known.qui) == int(item.qui) and absi(int(known.jour)-int(item.jour)) <= 3:
            return true
    return false

# --- Aborder quelqu'un ---------------------------------------------------

## Issues identiques à pedestrians.gd : accepted, joined, declined, ignored.
func approach(id: int, minute: int, who: int = 0) -> Dictionary:
    var state := state_at(id, minute)
    if state.is_empty():
        return {}
    var r: Dictionary = town.residents[id]
    var view := opinion(id, floori(float(minute)/DAY), who)
    var outcome := "accepted"
    var tone := "neutre"
    if view <= -15.0:
        outcome = "declined"
        tone = "mefiant"
    elif state.activite in ["trajet", "trajet_pluie", "trajet_parapluie"]:
        outcome = "ignored" if state.avancement > .6 or r.traits.ponctualite > .7 else "accepted"
        tone = "presse" if outcome == "ignored" else "neutre"
    elif int(state.dispo) == 0:
        outcome = "declined"
        tone = "occupe"
    elif state.raison == "pluie":
        tone = "pluie"
    elif state.raison == "coupure":
        tone = "coupure"
    elif view >= 12.0 and int(state.dispo) == 2:
        outcome = "joined"
        tone = "ami"
    elif state.activite in ["vendre", "vendre_nourriture", "braiser"]:
        tone = "vendre"
    elif state.activite == "attendre_client":
        tone = "attendre"
    var lines: Array = town.social.aborder[tone]
    var pick := int(Population.roll(town.seed_value, id, int(float(minute)/10.0), 8)*lines.size())
    var line: String = lines[pick]
    var spoken := {"cle":"aborder/%s_%d" % [tone, pick], "texte":line, "valeurs":{}}
    if tone == "ami" and not r.mineur:
        var secret := confidence_line(id, minute)
        if not secret.is_empty():
            line = str(secret.texte).format(secret.valeurs)
            spoken = {"cle":"recits/"+secret.cle, "texte":secret.texte, "valeurs":secret.valeurs}
    return {"issue":outcome, "ton":tone, "replique":line, "prenom":r.prenom, "parole":spoken}

# --- Réactions aux incidents ---------------------------------------------

## witnesses : identifiants présents, du plus proche au plus éloigné.
## author/victim : identifiant d'un habitant, ou -1 (joueur ou inconnu).
## Renvoie une réaction par témoin. Les mineurs s'éloignent toujours.
func incident(kind: String, minute: int, witnesses: Array, by_player: bool, victim: int = -1, who: int = 0) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not town.social.incidents.has(kind):
        return result
    var info: Dictionary = town.social.incidents[kind]
    var day := floori(float(minute)/DAY)
    var helpers := 0
    var callers := 0
    for rank in witnesses.size():
        var id: int = witnesses[rank]
        if id < 0 or id >= size():
            continue
        var reaction := _reaction(id, kind, info, minute, victim, by_player, helpers, callers, who)
        if reaction in ["aider", "s_interposer"]:
            helpers += 1
        elif reaction == "appeler":
            callers += 1
        if by_player and float(info.memoire) != 0.0 and not town.residents[id].mineur:
            var closeness := 1.5 if id == victim or town.links[id].has(victim) else 1.0
            remember(id, kind, float(info.memoire)*closeness, day, "vu", 0, who)
        var sheet: Dictionary = town.social.reactions[reaction]
        var lines: Array = sheet.repliques
        var pick := int(Population.roll(town.seed_value, id, minute, 9)*lines.size())
        result.append({"id":id, "reaction":reaction, "animation":sheet.animation,
            "delai_s":float(sheet.delai_s)+.35*float(rank),
            "replique":lines[pick], "cle":"reactions/%s_%d" % [reaction, pick],
            "alerte":reaction == "appeler" and int(info.gravite) > 0})
    return result

func _reaction(id: int, kind: String, info: Dictionary, minute: int, victim: int, by_player: bool, helpers: int, callers: int, who: int) -> String:
    var r: Dictionary = town.residents[id]
    if r.mineur:
        return "s_eloigner"
    var gravity := int(info.gravite)
    var luck := Population.roll(town.seed_value, id, minute, 10)
    var close: bool = town.links[id].has(victim) and town.links[id][victim].affinite >= 20.0
    if info.get("secours", false):
        if id == victim:
            return "observer"
        if callers == 0 and helpers > 0:
            return "appeler"
        return "aider" if helpers < 3 and (close or r.traits.solidarite+luck > .75) else "observer"
    if float(info.memoire) > 0.0:
        return "remercier" if id == victim or luck < .3 else "observer"
    if gravity == 1:
        if id == victim:
            return "protester"
        # Un habitué bien vu bénéficie du doute.
        if by_player and opinion(id, floori(float(minute)/DAY), who) > 15.0:
            return "observer"
        return "s_interposer" if close and helpers == 0 else "observer"
    if gravity >= 4:
        return "appeler" if callers < 2 and r.traits.calme > .5 else "fuir"
    if callers < 2 and r.traits.solidarite+luck > .85:
        return "appeler"
    if gravity == 2 and helpers < 2 and (close or r.traits.courage > .65):
        return "s_interposer"
    if luck < .35 and int(r.age) < 40:
        return "filmer"
    return "fuir" if r.traits.courage < .45 else "observer"

# --- Sauvegarde ----------------------------------------------------------

## La graine suffit à recréer la ville ; seuls les écarts sont enregistrés.
func snapshot() -> Dictionary:
    var changed := {}
    for key: String in _links_changed:
        var pair := key.split("-")
        var link: Dictionary = town.links[int(pair[0])][int(pair[1])]
        changed[key] = [link.lien, link.affinite]
    var known := {}
    for id in _memories:
        known[str(id)] = _memories[id].duplicate(true)
    return {"version":VERSION, "graine":town.seed_value, "nombre":size(), "jour":_day, "liens":changed, "souvenirs":known, "nouvelles":_news_out(), "metiers":town.jobs.duplicate(true)}

func _news_out() -> Dictionary:
    var result := {}
    for id in _news:
        result[str(id)] = _news[id].duplicate()
    return result

## Refuse un état invalide sans modifier la partie en cours.
func restore(data: Dictionary) -> bool:
    for key in ["version", "graine", "nombre", "jour"]:
        if not (data.get(key) is int or data.get(key) is float):
            return false
    if int(data.version) != VERSION or int(data.nombre) < 1 or int(data.nombre) > 20000 or int(data.jour) < -1:
        return false
    if not data.get("liens") is Dictionary or not data.get("souvenirs") is Dictionary:
        return false
    # Une partie garde ses habitants, même si F2 a changé depuis.
    var jobs = data.get("metiers", [])
    if not jobs is Array or (not jobs.is_empty() and not Schema.valider(Population.Jobs.schema(), {"metiers":jobs}).is_empty()):
        return false
    var copy = get_script().new()
    copy.town.jobs = jobs.duplicate(true)
    if not copy.setup(int(data.nombre), int(data.graine)):
        return false
    for key in data.liens:
        var pair := str(key).split("-")
        var value = data.liens[key]
        if pair.size() != 2 or not pair[0].is_valid_int() or not pair[1].is_valid_int() or not value is Array or value.size() != 2:
            return false
        var a := int(pair[0])
        var b := int(pair[1])
        if copy.resident(a).is_empty() or not copy.town.links[a].has(b) or not value[0] in ["famille", "couple", "ami", "voisin", "collegue"] \
                or not (value[1] is float or value[1] is int) or absf(value[1]) > 100.0:
            return false
        copy.town.links[a][b].lien = value[0]
        copy.town.links[a][b].affinite = float(value[1])
        copy._links_changed[key] = true
    for key in data.souvenirs:
        var id := int(str(key)) if str(key).is_valid_int() else -1
        if copy.resident(id).is_empty() or not data.souvenirs[key] is Array or data.souvenirs[key].size() > MEMORY_MAX*PLAYERS:
            return false
        for item in data.souvenirs[key]:
            if not item is Dictionary or not item.has_all(["type", "poids", "jour", "source", "relais", "qui"]) \
                    or not copy.town.social.incidents.has(item.type) or not (item.poids is float or item.poids is int) \
                    or not (item.jour is float or item.jour is int) or not (item.relais is float or item.relais is int) \
                    or not (item.qui is float or item.qui is int) or int(item.qui) < 0 or int(item.qui) >= PLAYERS:
                return false
            copy.remember(id, item.type, item.poids, int(item.jour), str(item.source), int(item.relais), int(item.qui))
    # Absent des sauvegardes antérieures : la ville reprend sans nouvelle récente.
    var told = data.get("nouvelles", {})
    if not told is Dictionary:
        return false
    for key in told:
        var item = told[key]
        if not str(key).is_valid_int() or copy.resident(int(str(key))).is_empty() or not item is Dictionary or not item.get("type") is String \
                or not (item.get("avec") is float or item.get("avec") is int) or copy.resident(int(item.avec)).is_empty() \
                or not (item.get("jour") is float or item.get("jour") is int) \
                or float(item.jour) != floorf(item.jour) or item.jour < 0 or item.jour > data.jour:
            return false
        copy._news[int(str(key))] = {"type":item.type, "avec":int(item.avec), "jour":int(item.jour)}
    copy.configure_life(life)
    copy.town.social = town.social if not town.social.is_empty() else copy.town.social   # garder les réglages
    town = copy.town
    _blocks = copy._blocks
    _memories = copy._memories
    _links_changed = copy._links_changed
    _news = copy._news
    _meetings.clear()
    _day = -1
    if int(data.jour) >= 0:
        _plan_day(int(data.jour))   # sans refaire évoluer les liens
    return true
