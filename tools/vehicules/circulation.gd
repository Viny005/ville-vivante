extends SceneTree

const Trafic = preload("res://traffic.gd")

func _initialize() -> void:
    tester.call_deferred()

func sector(_point: Vector3) -> int:
    return 0

func conditions(_secteur: int, _minute: int) -> Dictionary:
    return {}

func tester() -> void:
    var trafic := Trafic.new()
    root.add_child(trafic)
    var modeles := ["taxi", "berline"]
    if "pr59" in OS.get_cmdline_user_args():
        modeles.append_array(["citadine", "monospace"])
    trafic.reglages.flotte.resize(modeles.size())
    trafic.setup()
    if trafic.vehicles.size() != modeles.size():
        quit(1)
        return
    if modeles.size() == 2:
        trafic.configurer({"drivers": true, "vehicles": true, "glass_threshold": .55})
    else:
        # La flotte locale ne propose pas encore les deux nouveaux modèles.
        for i in modeles.size():
            var fiche: Dictionary = trafic.reglages.flotte[i]
            trafic.vehicles[i].habiller(modeles[i], Color(fiche.couleur), fiche.plaque,
                Trafic.CONDUCTEURS[i % 2], true)
    await physics_frame
    for i in 30:
        trafic.tick(1.0 / 60, Vector3.ZERO, [], self, 720)
        await physics_frame
    for i in modeles.size():
        var voiture := trafic.vehicles[i]
        if voiture.aspect.get("modele") != modeles[i] or not verifier(trafic, voiture):
            push_error("Échec circulation " + voiture.plate_id)
            quit(1)
            return
    print("CIRCULATION_OK")
    quit()

func verifier(trafic: Node3D, voiture: CharacterBody3D) -> bool:
    var vue: Node3D = voiture.realiste
    if vue == null or vue.conducteur == null or voiture.speed <= 0 or vue._angle == 0:
        return false
    voiture.animate(0, true)
    for nuit in [true, false, true]:
        trafic.regler_nuit(nuit)
        if not is_equal_approx(vue._stop.emission_energy_multiplier, 2.2):
            return false
        if vue._phare.emission_energy_multiplier != (5.0 if nuit else 0.0):
            return false
    voiture.montrer_detail(false)
    if vue.visible or voiture.plate_labels.size() != 2:
        return false
    for etiquette in voiture.plate_labels:
        if etiquette.text != voiture.plate_id or etiquette.layers == 0:
            return false
    for i in 2:
        voiture.apply_impact(Vector3.FORWARD * 2, 1.0)
    if voiture.rear_lights[0].visible:
        return false
    voiture.montrer_detail(true)
    if not vue.conducteur.is_visible_in_tree() or vue._stop.emission_energy_multiplier != 0.0:
        return false
    voiture.repair_damage()
    if not is_equal_approx(vue._stop.emission_energy_multiplier, 2.2):
        return false
    voiture.animate(0, false)
    print(voiture.aspect.modele, " ", voiture.plate_id, " vitesse=", voiture.speed)
    return is_equal_approx(vue._stop.emission_energy_multiplier, .6)
