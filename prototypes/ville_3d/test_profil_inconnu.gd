extends SceneTree

const Config = preload("res://game_config.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func write_profile(path: String, content: String) -> void:
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_string(content)
    file.close()

func _init() -> void:
    var path := "user://profil_inconnu_%s.json" % Time.get_ticks_usec()
    var profile := Config.defaults()
    var extra := {"options":[null, true, "  Étoile  ", 0.125]}
    var domains := ["weather", "graphics", "architecture", "visuals", "modules"]
    profile["future"] = extra
    for domain in domains:
        profile[domain]["future"] = extra
    profile.modules.joueur["future"] = extra
    profile.events[0]["future"] = extra
    profile.modules.vehicules.flotte[0]["future"] = extra
    write_profile(path, JSON.stringify(profile))

    var loaded := Config.new()
    check(loaded.load_file(path), "Lecture du profil étendu")
    check(loaded.data == Config.defaults(), "Aucun champ inconnu appliqué")
    var draft := loaded.data.duplicate(true)
    draft.day_minutes = 75
    draft.modules.vehicules.flotte.reverse()
    var proposed := Config.new()
    check(proposed.apply(draft) and proposed.save_file(path), "Enregistrement F2")
    var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
    check(saved.day_minutes == 75 and saved.get("future") == extra, "Racine et modification F2")
    for domain in domains:
        check(saved[domain].get("future") == extra, domain)
    check(saved.modules.joueur.get("future") == extra, "Module connu")
    check(saved.events[0].get("future") == extra, "Rencontre")
    var fleet: Array = saved.modules.vehicules.flotte
    check(fleet[-1].get("future") == extra and not fleet[0].has("future"), "Suivi par identifiant")
    check(loaded.load_file(path) and loaded.data == proposed.data and not proposed.data.has("future"),
        "Relecture sans activation")

    var large := Config.defaults()
    large["future"] = ""
    var available := Config.MAX_BYTES - JSON.stringify(large).to_utf8_buffer().size()
    large.future = "é".repeat(available / 2)
    write_profile(path, JSON.stringify(large))
    var config := Config.new()
    check(config.save_file(path) and loaded.load_file(path), "Profil compact à la limite")
    var before := FileAccess.get_file_as_string(path)
    check(JSON.parse_string(before).get("future") == large.future, "Valeur volumineuse intacte")
    config.data.names[0] = "É".repeat(40)
    check(not config.save_file(path) and FileAccess.get_file_as_string(path) == before,
        "Dépassement en octets sans écrasement")
    DirAccess.remove_absolute(path)
    print("BILAN PROFIL INCONNU ", failures, " échecs")
    quit(1 if failures else 0)
