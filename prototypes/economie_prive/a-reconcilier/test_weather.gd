extends SceneTree

const Weather = preload("res://weather.gd")
const Config = preload("res://game_config.gd")
const Traffic = preload("res://traffic.gd")
const Conditions = preload("res://city_conditions.gd")
const Vehicle = preload("res://traffic_vehicle.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

func run() -> void:
    var weather := Weather.new()
    var settings := Weather.defaults()
    check(weather.sample(995,settings)==weather.sample(995,settings),"même heure et graine : météo identique")
    var min_rain := 1.0
    var max_rain := 0.0
    for minute in range(0,1440*8,30):
        var sample := weather.sample(minute,settings)
        min_rain = minf(min_rain,sample.rain)
        max_rain = maxf(max_rain,sample.rain)
    check(min_rain==0.0 and max_rain>.4,"alternance d'épisodes secs et pluvieux")
    settings.rain_chance = 0.0
    check(weather.sample(9999,settings).rain==0.0,"probabilité zéro : temps sec")
    settings.rain_chance = 1.0
    settings.storm_chance = 1.0
    settings.intensity = 1.0
    check(weather.sample(9999,settings).rain>=.85,"probabilités maximales : épisode orageux")
    settings = Weather.defaults()
    settings.episode_minutes = 120
    var boundary := -1
    for episode in range(1,200):
        if weather.target(episode-1,settings)>.25 and weather.target(episode,settings)==0.0:
            boundary = episode*settings.episode_minutes
            break
    check(boundary>=0,"transition pluie puis éclaircie accessible")
    var after := weather.sample(boundary+20,settings)
    check(after.rain==0.0 and after.wetness>.05,"sol encore humide après la fin de la pluie")
    check(weather.sample(boundary+110,settings).wetness<.01,"séchage progressif après averse")
    settings.mode = "storm"
    settings.intensity = 1.0
    settings.wetness = 0.0
    check(weather.sample(700,settings).rain==1.0 and weather.sample(700,settings).wetness==0.0,"humidité réglable indépendamment des précipitations")
    settings.mode = "clear"
    check(weather.sample(700,settings).rain==0.0,"mode ciel dégagé forcé")
    var old := Config.defaults()
    old.version = 1
    old.erase("weather")
    old.erase("starting_wallets")
    old.erase("mission_reward")
    old.names[0] = "Nom conservé"
    var config := Config.new()
    check(config.apply(old) and config.data.version==3 and config.data.names[0]=="Nom conservé" and config.data.weather==Weather.defaults(),"migration v1 vers v3 sans perte des noms ni de la météo")
    var invalid := config.data.duplicate(true)
    invalid.weather.max_drops = 801
    check(not config.apply(invalid) and config.data.weather.max_drops==450,"budget pluie invalide rejeté")
    invalid = config.data.duplicate(true)
    invalid.weather.mode = "unknown"
    check(not config.apply(invalid),"mode météo inconnu rejeté")

    # Vérification du graphe réel instancié, matériaux et réglages F2.
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    await frames(10)
    world.configuration.data.weather.mode = "clear"
    world.lighting_minute = -1
    world.update_daylight()
    world.update_rain(0.0)
    var road: StandardMaterial3D
    for mat in world.city.wet_materials:
        if world.city.wet_materials[mat].surface=="asphalt":
            road = mat
            break
    var rough: float = road.roughness
    var color: Color = road.albedo_color
    var daylight: float = world.sun.light_energy
    var fog: float = world.scene_environment.fog_density
    check(not world.rain_visual.visible and not world.city.puddles[0].visible,"temps sec : effets masqués")
    check(world.rain_visual.multimesh.instance_count==800 and world.city.puddles.size()==16,"ressources graphiques bornées")
    var start_scene_count: int = world.city.get_child_count()
    world.toggle_config_editor()
    var mode: OptionButton = world.config_editor.weather_fields.mode
    mode.select(3)
    world.config_editor.weather_fields.intensity.value = 100
    world.config_editor.weather_fields.max_drops.value = 360
    world.config_editor.weather_fields.wetness.value = 100
    world.config_editor._submit()
    check(world.configuration.data.weather.mode=="storm" and world.weather_state.rain==1.0,"orage modifié depuis l'atelier")
    check(world.rain_visual.visible and world.rain_visual.multimesh.visible_instance_count==360,"MultiMesh des gouttes visible au budget réglé")
    check(world.city.puddles[0].visible and world.city.get_child_count()==start_scene_count,"flaques visibles sans recréation de décor")
    check(road.roughness<rough-.3 and road.albedo_color.r<color.r,"matériau d'asphalte assombri et plus lisse")
    check(world.sun.light_energy<daylight and world.scene_environment.fog_density>fog,"ciel couvert, baisse de lumière et visibilité")
    check(world.district_label.text.contains("Orage") and world.conditions.conditions("commerces",720).weather_speed<.8,"météo visible sur le HUD et transmise au trafic")
    var before: Transform3D = world.rain_visual.last_transforms[0]
    world.update_rain(.08)
    check(not world.rain_visual.last_transforms[0].is_equal_approx(before),"avancement des positions CPU envoyées au MultiMesh")
    world.switch_person()
    world.update_rain(.08)
    check(world.rain_visual.global_position.is_equal_approx(world.actor().global_position),"volume de pluie suit le protagoniste")
    world.toggle_config_editor()
    world.config_editor.weather_fields.rain_visible.button_pressed = false
    world.config_editor.weather_fields.puddles.button_pressed = false
    world.config_editor._submit()
    check(not world.rain_visual.visible and not world.city.puddles[0].visible and world.weather_state.rain==1.0,"désactiver les effets visuels sans tricher sur la météo")
    world.toggle_config_editor()
    world.config_editor.weather_fields.mode.select(1)
    world.config_editor._submit()
    check(is_equal_approx(road.roughness,rough) and road.albedo_color.is_equal_approx(color),"retour exact au matériau sec")
    check(is_equal_approx(world.scene_environment.fog_density,fog) and is_equal_approx(world.sun.light_energy,daylight),"éclairage et brouillard restaurés")
    check(is_equal_approx(world.conditions.conditions("commerces",720).weather_speed,1.0),"vitesse normale rétablie")
    world.queue_free()
    await process_frame

    # Circulation physique indépendante, un véhicule sans obstacle.
    var street := Traffic.new()
    root.add_child(street)
    var car := Vehicle.new()
    car.configure("VV WEATHER",Color.YELLOW,true,0.0,1.0)
    street.add_child(car)
    street.vehicles.append(car)
    car.speed = Traffic.MAX_SPEED
    var conditions := Conditions.new()
    conditions.weather = {"rain":1.0,"wetness":1.0,"traffic_factor":.55}
    for i in 120:
        await physics_frame
        street.tick(1.0/60.0,Vector3(10,0,0),[],conditions,720)
    check(car.position.z>2.0 and car.speed<=Traffic.MAX_SPEED*.55+.03,"circulation réellement ralentie sous la pluie")
    check(car.damage.speed_factor()==1.0,"réduction de vitesse sans dégâts fictifs")
    conditions.weather = {"rain":0.0,"wetness":0.0,"traffic_factor":.55}
    for i in 120:
        await physics_frame
        street.tick(1.0/60.0,Vector3(10,0,0),[],conditions,720)
    check(car.speed>Traffic.MAX_SPEED*.85,"reprise de vitesse après éclaircie")
    print("BILAN METEO ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
