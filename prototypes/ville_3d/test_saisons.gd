extends SceneTree

const Weather = preload("res://weather.gd")
const Soleil = preload("res://soleil.gd")
const Config = preload("res://game_config.gd")
const Sim = preload("res://residents/resident_sim.gd")
const Conditions = preload("res://city_conditions.gd")
var failures := 0

func check(ok: bool, title: String) -> void:
    if not ok:
        failures += 1
        push_error(title)
    else:
        print("OK ",title)

func _init() -> void:
    var model := Weather.new()
    var settings := Weather.defaults()
    check(settings.season and settings.mode == "auto","Saisons par défaut")
    var day := 1
    for days in [5,9,15,18,21,23,27,30,26,24,12,5]:
        var length: int = Soleil.JOURS_MOIS[Soleil.mois(day)]
        for duration in [60,180,360]:
            var p := Soleil.chance_par_episode(day,duration)
            check(is_equal_approx(length*(1.0-pow(1.0-p,1440.0/duration)),float(days)),
                "Jour %d, épisode %d min, %d jours pluvieux" % [day,duration,days])
        day += length
    var counts := {15:0,227:0}
    for start in counts:
        settings.start_day = start
        for episode in 160:
            if model.target(episode,settings) > 0.0:
                counts[start] += 1
    check(counts[227] > 3*counts[15],"Août plus pluvieux que janvier")
    settings.start_day = 365
    check(model.sample(1440,settings).label.begins_with("Saison sèche"),"Nouvel an")
    settings.start_day = 59
    check(model.sample(1439,settings).label.begins_with("Saison sèche") and
        model.sample(1440,settings).label.begins_with("Saison des pluies"),"Mars à minuit")
    check(Weather.season_label(305) == "Fin des pluies" and Weather.season_label(335) == "Saison sèche","Novembre et décembre")
    var profile := Config.defaults()
    profile.weather.season = false
    profile.weather.rain_chance = .21
    var config := Config.new()
    check(config.apply(profile) and not config.data.weather.season and
        is_equal_approx(config.data.weather.rain_chance,.21) and
        model.sample(0,config.data.weather).season_label == "","Ancien choix conservé")
    profile.weather.erase("season")
    check(config.apply(profile) and config.data.weather.season and
        is_equal_approx(config.data.weather.rain_chance,.21),"Profil sans option complété")
    settings.start_day = 213
    var minute := 2040
    var state := model.sample(minute,settings)
    for seed_value in 100:
        settings.seed = seed_value
        state = model.sample(minute,settings)
        if state.rain >= Sim.RAIN_LIMIT and model.target(12,settings) == 0.0:
            break
    var roads := Conditions.new()
    roads.weather = state
    check(state.tenue_pluie and state.wetness > 0 and roads.conditions("commerces",minute).weather_speed < 1,"Averse d’août, tenue et chaussée")
    var sim := Sim.new()
    sim.setup(600)
    sim.set_rain(state.rain)
    var covered := 0
    for id in sim.size():
        if sim.state_at(id,minute).activite == "couvrir_marchandise":
            covered += 1
    check(covered > 0,"Étals couverts")
    # 12e frontière d'épisode, midi du deuxième jour. L'averse de 9 h vient de finir.
    var noon := 12 * int(settings.episode_minutes)
    state = model.sample(noon + Weather.TRANSITION,settings)
    roads.weather = state
    sim.set_rain(state.rain)
    check(state.rain == 0 and not state.tenue_pluie and state.wetness > 0 and
        roads.conditions("commerces",noon + Weather.TRANSITION).weather_speed < 1,
        "Fin d’averse, tenue sèche avant la chaussée")
    covered = 0
    for id in sim.size():
        if sim.state_at(id,noon + Weather.TRANSITION).activite == "couvrir_marchandise":
            covered += 1
    check(covered == 0,"Les vendeurs ne couvrent plus les étals")
    var dry := noon + Weather.TRANSITION + Weather.DRY_LOOKBACK
    roads.weather = model.sample(dry,settings)
    check(roads.weather.wetness == 0 and roads.conditions("commerces",dry).weather_speed == 1,
        "Chaussée sèche, fin du ralentissement météo")
    settings.mode = "storm"
    settings.start_day = 1
    settings.intensity = Sim.RAIN_LIMIT
    check(model.sample(minute,settings).tenue_pluie,"Averse au seuil en saison sèche")
    settings.intensity -= .01
    check(not model.sample(minute,settings).tenue_pluie,"Pluie sous le seuil")
    settings.start_day = 213
    settings.mode = "clear"
    state = model.sample(minute,settings)
    check(not state.tenue_pluie and state.wetness == 0 and state.season_label == "Saison des pluies","Éclaircie forcée en août")
    print("Échecs saisons : ",failures)
    quit(1 if failures else 0)
