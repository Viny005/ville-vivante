extends SceneTree
## Test autonome de la qualité initiale, sans adaptateur matériel.
const Config = preload("res://game_config.gd")
const Rendu = preload("res://rendu.gd")
const INTEGRE := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU

func _init() -> void:
    var chemin := "user://test_qualite_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]
    var succes := verifier(chemin)
    if FileAccess.file_exists(chemin):
        succes = DirAccess.remove_absolute(chemin) == OK and succes
    print("Qualité initiale et choix F2 : ", "OK" if succes else "ÉCHEC")
    quit(0 if succes else 1)

func verifier(chemin: String) -> bool:
    for gpu in [INTEGRE, RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, RenderingDevice.DEVICE_TYPE_OTHER]:
        var config := Config.new()
        Rendu.initialiser_qualite(config, chemin, gpu)
        var attendu := 0 if gpu == INTEGRE else 1
        if config.data.graphics.qualite != attendu or not FileAccess.file_exists(chemin):
            return false
        for niveau in [attendu, 0, 1, 2, 3]:
            if niveau != config.data.graphics.qualite:
                var choix := config.data.duplicate(true)
                choix.graphics.qualite = niveau
                if not config.apply(choix) or not config.save_file(chemin):
                    return false
            var relu := Config.new()
            if not relu.load_file(chemin) or relu.data.graphics.qualite != niveau:
                return false
            Rendu.initialiser_qualite(relu, chemin, INTEGRE)
            if relu.data.graphics.qualite != niveau:
                return false
        if DirAccess.remove_absolute(chemin) != OK:
            return false
    return true
