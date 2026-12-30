extends RefCounted
## Météo de jeu déterministe, réglable et indépendante du framerate.
## Fréquences mensuelles de Douala dans soleil.gd, intensités de jeu.
const MODES := ["auto","clear","rain","storm"]
const TRANSITION := 18
const DRY_LOOKBACK := 90
const Soleil = preload("res://soleil.gd")
const Residents = preload("res://residents/resident_sim.gd")

static func defaults() -> Dictionary:
    return {"mode":"auto","seed":3818,"episode_minutes":180,"rain_chance":.38,
        "storm_chance":.24,"intensity":.85,"wetness":1.0,"wind":.45,
        "fog":.012,"traffic_factor":.62,"rain_visible":true,"max_drops":450,
        "puddles":true,"start_day":359,"season":true}

static func season_label(day: int) -> String:
    # Mois indexés à partir de janvier = 0. Novembre est une transition.
    var month := Soleil.mois(day)
    if month == 10:
        return "Fin des pluies"
    return "Saison sèche" if month < 2 or month == 11 else "Saison des pluies"

func target(episode: int, settings: Dictionary) -> float:
    match str(settings.mode):
        "clear": return 0.0
        "rain": return .58*float(settings.intensity)
        "storm": return float(settings.intensity)
    if episode<0:
        return 0.0
    var rng := RandomNumberGenerator.new()
    rng.seed = int(settings.seed)+episode*65537
    var chance := float(settings.rain_chance)
    # Conserver les deux extrêmes explicites de l'atelier pour les essais.
    if bool(settings.get("season",false)) and chance > 0.0 and chance < 1.0:
        var period: int = int(settings.episode_minutes)
        chance = Soleil.chance_par_episode(int(settings.start_day)+int(episode*period/1440.0),period)
    if rng.randf()>=chance:
        return 0.0
    var storm: bool = rng.randf()<float(settings.storm_chance)
    return float(settings.intensity)*rng.randf_range(.85,1.0) if storm else float(settings.intensity)*rng.randf_range(.38,.70)

func rain_at(minute: int, settings: Dictionary) -> float:
    if minute<0:
        return 0.0
    var period: int = int(settings.episode_minutes)
    var episode := int(minute/period)
    var current := target(episode,settings)
    if settings.mode!="auto":
        return current
    var previous := target(episode-1,settings)
    return lerpf(previous,current,smoothstep(0.0,minf(float(period),TRANSITION),float(minute%period)))

func sample(minute: int, settings: Dictionary) -> Dictionary:
    var rain := rain_at(minute,settings)
    # Mémoire déterministe des 90 dernières minutes : une route reste humide
    # après l'averse même en cas de saut d'horloge ou de fréquence fluctuante.
    var wet := rain
    for offset in range(15,DRY_LOOKBACK+1,15):
        wet = maxf(wet,rain_at(minute-offset,settings)*(1.0-float(offset)/DRY_LOOKBACK))
    wet *= float(settings.wetness)
    var label := "Orage" if rain>=.72 else "Pluie" if rain>.04 else "Sol humide" if wet>.08 else "Ciel dégagé"
    var season := ""
    if settings.get("season",false):
        season = season_label(int(settings.start_day) + floori(minute / 1440.0))
        label = season + " · " + label
    # La tenue suit l'averse comme les activités, même si la route reste humide.
    return {"season_label":season,"tenue_pluie":rain >= Residents.RAIN_LIMIT,
        "rain":clampf(rain,0,1),"wetness":clampf(wet,0,1),
        "cloud":clampf(rain*1.03,0,1),"wind":float(settings.wind)*(0.35+rain*.65),
        "traffic_factor":float(settings.traffic_factor),"label":label}
