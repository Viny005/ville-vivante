extends SceneTree
## Suite dédiée de la conduite jouable d'une voiture (T-127 / VV-03).
## Vérifie : réglages F2, règles pures, clavier (AZERTY/QWERTY), manette
## (boutons + axes analogiques), entrée/sortie sécurisée, freinage, marche
## arrière, collisions/dégâts, reprise après blocage, modèle détaillé et rue d'Akwa.

const Schema = preload("res://reglages/schema.gd")
const Reglages = preload("res://conduite/reglages.gd")
const Regles = preload("res://conduite/regles.gd")
const Voiture = preload("res://conduite/voiture.gd")
const Conduite = preload("res://conduite/conduite.gd")
const Person = preload("res://player.gd")
const City = preload("res://city.gd")

var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

func frames(count: int) -> void:
    for _i in count:
        await physics_frame

func _envoyer_touche(code: Key, appuye: bool) -> void:
    var ev := InputEventKey.new()
    ev.keycode = code
    ev.pressed = appuye
    Input.parse_input_event(ev)
    Input.flush_buffered_events()

func _envoyer_bouton_manette(bouton: JoyButton, appuye: bool) -> void:
    var ev := InputEventJoypadButton.new()
    ev.device = 0
    ev.button_index = bouton
    ev.pressed = appuye
    Input.parse_input_event(ev)
    Input.flush_buffered_events()

func _envoyer_axe_manette(axe: JoyAxis, valeur: float) -> void:
    var ev := InputEventJoypadMotion.new()
    ev.device = 0
    ev.axis = axe
    ev.axis_value = valeur
    Input.parse_input_event(ev)
    Input.flush_buffered_events()

func _relacher_commandes() -> void:
    for code: Key in [KEY_F, KEY_W, KEY_Z, KEY_S, KEY_A, KEY_Q, KEY_D, KEY_SPACE, KEY_BACKSPACE, KEY_V, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
        _envoyer_touche(code, false)
    for bouton: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_SHOULDER]:
        _envoyer_bouton_manette(bouton, false)
    for axe: JoyAxis in [JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
        _envoyer_axe_manette(axe, 0.0)

func _creer_sol() -> StaticBody3D:
    var sol := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(160.0, 1.0, 160.0)
    shape.shape = box
    sol.add_child(shape)
    root.add_child(sol)
    sol.position = Vector3(0.0, -0.5, 0.0)
    return sol

func _creer_mur(pos: Vector3, taille: Vector3) -> StaticBody3D:
    var mur := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = taille
    shape.shape = box
    mur.add_child(shape)
    root.add_child(mur)
    mur.position = pos
    return mur

func _creer_personne(pos: Vector3) -> CharacterBody3D:
    var p := Person.new()
    p.configure("Maya", Color("#445d79"), Color("#303d4a"), Color("#80533a"))
    root.add_child(p)
    p.position = pos
    p.active = true
    return p

func run() -> void:
    test_reglages_f2()
    test_regles_pures()
    await test_conduite_clavier_et_manette()
    await test_sortie_bloquee_et_collisions()
    await test_reprise_apres_blocage()
    await test_modele_detaille_et_rue_akwa()
    _relacher_commandes()
    print("BILAN CONDUITE ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func test_reglages_f2() -> void:
    var defauts := Reglages.defaults()
    var schema := Reglages.schema()
    check(Reglages.CLE == "conduite" and not Reglages.TITRE.is_empty(), "identifiant et titre du module F2 conduite")
    check(Schema.valider(schema, defauts).is_empty() and Reglages.coherence(defauts).is_empty(), "réglages F2 par défaut valides et cohérents")
    var normalise := Schema.normaliser(schema, defauts, {})
    check(normalise == Schema.normaliser(schema, defauts, defauts), "normalisation d'un profil incomplet vers les défauts")

    var relu: Dictionary = JSON.parse_string(JSON.stringify(normalise))
    var renormalise := Schema.normaliser(schema, defauts, relu)
    check(Schema.valider(schema, renormalise).is_empty() and renormalise == normalise, "aller-retour JSON des réglages F2")

    var invalides := [
        ["vitesse max négative", func(d): d.vitesse_max = -10.0],
        ["marche arrière > vitesse max", func(d):
            d.vitesse_max = 25.0
            d.vitesse_marche_arriere = 30.0],
        ["plaque avec accent", func(d): d.plaque = "ÉCOLE 1"],
        ["couleur invalide", func(d): d.couleur = "bleu"],
        ["zone morte > 50 %", func(d): d.zone_morte_manette = 0.65],
        ["adhérence pluie < 25 %", func(d): d.adherence_pluie = 0.10],
        ["distance entrée hors bornes", func(d): d.distance_entree = 0.5],
        ["solidité hors bornes", func(d): d.solidite = 500],
    ]
    for cas in invalides:
        var d := defauts.duplicate(true)
        cas[1].call(d)
        var err := Schema.valider(schema, d)
        if err.is_empty():
            err = Reglages.coherence(Schema.normaliser(schema, defauts, d))
        check(not err.is_empty(), "réglage F2 invalide rejeté : " + String(cas[0]))

func test_regles_pures() -> void:
    check(Regles.filtrer_axe(0.10, 0.15) == 0.0 and Regles.filtrer_axe(0.15, 0.15) == 0.0, "zone morte filtre les petits mouvements manette")
    check(is_equal_approx(Regles.filtrer_axe(1.0, 0.15), 1.0) and is_equal_approx(Regles.filtrer_axe(-1.0, 0.15), -1.0), "filtre analogique atteint les extrêmes")
    check(Regles.filtrer_axe(NAN, 0.15) == 0.0, "axe non fini ramené à zéro")

    var r := Reglages.defaults()
    check(Regles.peut_entrer(2.0, true, 0.0, 1.0, false, r).ok, "entrée autorisée à portée et à l'arrêt")
    check(not Regles.peut_entrer(2.0, false, 0.0, 1.0, false, r).ok, "entrée refusée sur véhicule non autorisé")
    check(not Regles.peut_entrer(5.0, true, 0.0, 1.0, false, r).ok, "entrée refusée hors portée")
    check(not Regles.peut_entrer(1.5, true, 6.0, 1.0, false, r).ok, "entrée refusée si voiture trop rapide")
    check(not Regles.peut_entrer(1.5, true, 0.0, 0.0, false, r).ok, "entrée refusée si personnage immobilisé")
    check(not Regles.peut_entrer(1.5, true, 0.0, 1.0, true, r).ok, "entrée refusée si voiture déjà occupée")
    check(Regles.peut_sortir(1.0, r).ok and not Regles.peut_sortir(10.0, r).ok, "sortie refusée à grande vitesse et autorisée à faible vitesse")

    var dyn_sec := Regles.calculer_dynamique({"vitesse": 0.0, "braquage": 0.0}, {"gaz": 1.0, "frein": 0.0, "direction": 0.0, "frein_main": false}, 0.5, 0.0, 1.0, r)
    var dyn_pluie := Regles.calculer_dynamique({"vitesse": 0.0, "braquage": 0.0}, {"gaz": 1.0, "frein": 0.0, "direction": 0.0, "frein_main": false}, 0.5, 1.0, 1.0, r)
    check(dyn_sec.vitesse > dyn_pluie.vitesse and dyn_pluie.vitesse > 0.0, "adhérence réduite sous la pluie")

    var dyn_frein := Regles.calculer_dynamique({"vitesse": 10.0, "braquage": 0.0}, {"gaz": 0.0, "frein": 1.0, "direction": 0.0, "frein_main": false}, 0.3, 0.0, 1.0, r)
    check(dyn_frein.vitesse < 10.0 and dyn_frein.feux_stop and not dyn_frein.feux_recul, "freinage en marche avant allume les feux stop")

    var dyn_recul := Regles.calculer_dynamique({"vitesse": 0.0, "braquage": 0.0}, {"gaz": 0.0, "frein": 1.0, "direction": 0.0, "frein_main": false}, 0.5, 0.0, 1.0, r)
    check(dyn_recul.vitesse < -0.5 and dyn_recul.feux_recul and dyn_recul.rapport == "R", "marche arrière depuis l'arrêt")

    var dyn_gauche := Regles.calculer_dynamique({"vitesse": 6.0, "braquage": 0.0}, {"gaz": 0.5, "frein": 0.0, "direction": -1.0, "frein_main": false}, 0.25, 0.0, 1.0, r)
    var dyn_droite := Regles.calculer_dynamique({"vitesse": 6.0, "braquage": 0.0}, {"gaz": 0.5, "frein": 0.0, "direction": 1.0, "frein_main": false}, 0.25, 0.0, 1.0, r)
    check(dyn_gauche.braquage > 0.0 and dyn_gauche.vitesse_lacet > 0.0, "braquage gauche tourne vers +X (lacet positif)")
    check(dyn_droite.braquage < 0.0 and dyn_droite.vitesse_lacet < 0.0, "braquage droite tourne vers -X (lacet négatif)")

    var dyn_panne := Regles.calculer_dynamique({"vitesse": 0.0, "braquage": 0.0}, {"gaz": 1.0, "frein": 0.0, "direction": 0.0, "frein_main": false}, 0.5, 0.0, 0.0, r)
    check(dyn_panne.vitesse == 0.0, "voiture immobilisée par dégâts ne repart pas")

func test_conduite_clavier_et_manette() -> void:
    var sol := _creer_sol()
    var pilote := _creer_personne(Vector3(1.8, 0.05, 0.0))
    var conduite := Conduite.new()
    root.add_child(conduite)
    conduite.installer_commandes()
    var car := conduite.creer_voiture_quartier(Vector3(0.0, 0.035, 0.0), 0.0, false)
    await frames(4)

    check(conduite.voiture_proche(pilote.global_position) == car, "détection de la voiture autorisée à proximité")
    check("Monter" in conduite.indice_hud(pilote), "indice HUD d'entrée visible à proximité")

    # 1. Entrée au clavier (F).
    _envoyer_touche(KEY_F, true)
    await frames(1)
    conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_F, false)
    await frames(1)
    check(conduite.est_en_conduite() and not pilote.visible and not pilote.active, "entrée au clavier (F) masque et embarque le joueur")

    # 2. Accélération AZERTY (Z) + direction gauche (Q).
    var z_depart := car.global_position.z
    _envoyer_touche(KEY_Z, true)
    for _i in 45:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_Z, false)
    check(car.global_position.z > z_depart + 1.5 and car.vitesse > 2.5, "accélération clavier AZERTY (Z)")
    check(absf(car.wheels[0].rotation.x) > 0.5, "rotation des roues en roulant")

    # Refus de sortie à grande vitesse (F).
    var v_rapide: float = car.vitesse
    if v_rapide <= Reglages.defaults().vitesse_max_sortie / 3.6:
        car.vitesse = 6.0
    _envoyer_touche(KEY_F, true)
    await frames(1)
    var res_refus := conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_F, false)
    check(conduite.est_en_conduite() and res_refus.action == "sortie_refusee", "sortie refusée tant que la voiture roule trop vite")

    # Virage à gauche (Q) puis à droite (D) en roulant (W QWERTY).
    var cap_avant := car.rotation.y
    _envoyer_touche(KEY_W, true)
    _envoyer_touche(KEY_Q, true)
    for _i in 25:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_Q, false)
    check(car.rotation.y > cap_avant + 0.10 and car.wheel_pivots[0].rotation.y > 0.05, "virage à gauche clavier (W+Q) et braquage des roues avant")

    var cap_milieu := car.rotation.y
    _envoyer_touche(KEY_D, true)
    for _i in 35:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_W, false)
    _envoyer_touche(KEY_D, false)
    check(car.rotation.y < cap_milieu - 0.10, "virage à droite clavier (W+D)")

    # Freinage (S) et frein à main (Espace).
    var v_avant_frein: float = car.vitesse
    _envoyer_touche(KEY_S, true)
    for _i in 15:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    check(car.vitesse < v_avant_frein - 1.0 and car.feux_stop and car.brake_material.emission_energy_multiplier > 1.0, "freinage clavier (S) réduit la vitesse et allume les feux stop")
    _envoyer_touche(KEY_S, false)

    _envoyer_touche(KEY_SPACE, true)
    for _i in 35:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_SPACE, false)
    check(absf(car.vitesse) < 0.05, "frein à main (Espace) arrête la voiture")

    # Marche arrière (S à l'arrêt).
    _envoyer_touche(KEY_S, true)
    for _i in 30:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_S, false)
    check(car.vitesse < -0.8 and car.feux_recul and car.rapport == "R", "marche arrière clavier (S) depuis l'arrêt")

    # Arrêt et sortie clavier (F).
    _envoyer_touche(KEY_SPACE, true)
    for _i in 20:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_SPACE, false)
    _envoyer_touche(KEY_F, true)
    await frames(1)
    conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_F, false)
    check(not conduite.est_en_conduite() and pilote.visible and pilote.active, "sortie clavier (F) rétablit le joueur à pied")
    check(pilote.global_position.distance_to(car.global_position) >= 1.1 and pilote.global_position.y >= -0.05, "position de sortie au sol à côté de la voiture")

    # Vérifier que le joueur remarche normalement après la sortie.
    var pos_apres_sortie := pilote.global_position
    for _i in 20:
        await frames(1)
        pilote.drive(Vector2(0.0, -1.0), 0.0, false, 1.0 / 60.0, false)
    check(pilote.global_position.distance_to(pos_apres_sortie) > 0.4, "reprise de la marche à pied après sortie")

    # 3. Cycle complet à la manette (Y, RT, stick gauche, LT, B, Y).
    pilote.global_position = car.global_position + Vector3(1.6, 0.05, 0.0)
    await frames(2)
    _envoyer_bouton_manette(JOY_BUTTON_Y, true)
    await frames(1)
    conduite.tick(1.0 / 60.0, pilote)
    _envoyer_bouton_manette(JOY_BUTTON_Y, false)
    await frames(1)
    check(conduite.est_en_conduite(), "entrée à la manette (bouton Y)")

    # Zone morte gâchette droite : 0.08 ne doit pas faire avancer la voiture.
    var pos_avant_zm := car.global_position
    _envoyer_axe_manette(JOY_AXIS_TRIGGER_RIGHT, 0.08)
    for _i in 15:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    check(car.global_position.distance_to(pos_avant_zm) < 0.02 and absf(car.vitesse) < 0.02, "zone morte manette filtre un léger bruit de gâchette")

    # Accélération RT (0.85) + braquage stick gauche (-0.75 = gauche).
    var cap_manette := car.rotation.y
    _envoyer_axe_manette(JOY_AXIS_TRIGGER_RIGHT, 0.85)
    _envoyer_axe_manette(JOY_AXIS_LEFT_X, -0.75)
    for _i in 40:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_axe_manette(JOY_AXIS_TRIGGER_RIGHT, 0.0)
    _envoyer_axe_manette(JOY_AXIS_LEFT_X, 0.0)
    check(car.vitesse > 2.0 and absf(wrapf(car.rotation.y - cap_manette, -PI, PI)) > 0.15, "accélération (RT) et direction (stick gauche) à la manette")

    # Freinage LT puis frein à main B.
    var v_manette: float = car.vitesse
    _envoyer_axe_manette(JOY_AXIS_TRIGGER_LEFT, 0.9)
    for _i in 12:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_axe_manette(JOY_AXIS_TRIGGER_LEFT, 0.0)
    check(car.vitesse < v_manette - 0.8, "freinage analogique à la manette (LT)")

    _envoyer_bouton_manette(JOY_BUTTON_B, true)
    for _i in 30:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    _envoyer_bouton_manette(JOY_BUTTON_B, false)
    check(absf(car.vitesse) < 0.05, "frein à main à la manette (B)")

    # Application à chaud des réglages F2 (vitesse max abaissée, plaque, solidité).
    var mod := Reglages.defaults()
    mod.vitesse_max = 24.0
    mod.plaque = "DLA 2027"
    mod.solidite = 200
    conduite.regler(mod, false)
    check(car.plate_id == "DLA 2027" and car.plate_labels[0].text == "DLA 2027" and is_equal_approx(car.solidite, 2.0), "application à chaud des réglages F2 sur la voiture")

    # Sortie à la manette (Y).
    _envoyer_bouton_manette(JOY_BUTTON_Y, true)
    await frames(1)
    conduite.tick(1.0 / 60.0, pilote)
    _envoyer_bouton_manette(JOY_BUTTON_Y, false)
    check(not conduite.est_en_conduite() and pilote.visible, "sortie à la manette (bouton Y)")

    _relacher_commandes()
    conduite.queue_free()
    pilote.queue_free()
    sol.queue_free()
    await frames(2)

func test_sortie_bloquee_et_collisions() -> void:
    var sol := _creer_sol()
    var pilote := _creer_personne(Vector3(-1.8, 0.05, 0.0))
    var conduite := Conduite.new()
    root.add_child(conduite)
    conduite.installer_commandes()
    var car := conduite.creer_voiture_quartier(Vector3(0.0, 0.035, 0.0), 0.0, false)
    # Mur collé au côté conducteur (+X) : la sortie doit basculer côté passager (-X).
    var mur_cote := _creer_mur(Vector3(1.55, 1.0, 0.0), Vector3(0.8, 2.2, 6.0))
    await frames(4)

    check(conduite.entrer(pilote, car).ok, "entrée avant test de sortie avec obstacle latéral")
    var sortie := conduite.sortir()
    check(sortie.ok and int(sortie.cote) == 1 and pilote.global_position.x < -1.0, "côté conducteur bloqué : sortie bascule côté passager libre")
    mur_cote.queue_free()
    await frames(2)

    # Collision frontale contre un mur : arrêt sans traverser + dégâts localisés sans accumulation.
    var mur_avant := _creer_mur(Vector3(0.0, 1.0, 9.0), Vector3(8.0, 2.2, 1.0))
    pilote.global_position = car.global_position + Vector3(1.6, 0.05, 0.0)
    await frames(2)
    conduite.entrer(pilote, car)
    for _i in 95:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote, 0.0, false, {"gaz": 1.0})
    check(car.global_position.z < 6.7, "collision contre mur sans traverser l'obstacle")
    check(car.damage.level(&"front") > 0.0 and car.damage.level(&"rear") == 0.0, "choc frontal applique des dégâts avant localisés")
    var deg_apres_choc: Dictionary = car.damage.snapshot()
    for _i in 25:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote, 0.0, false, {"gaz": 1.0})
    check(car.damage.snapshot() == deg_apres_choc, "contact continu contre le mur n'accumule pas les dégâts")

    # Aller-retour JSON instantané / restauration + rejet d'un état corrompu.
    var etat: Dictionary = car.instantane()
    var relu: Dictionary = JSON.parse_string(JSON.stringify(etat))
    car.repair_damage()
    check(car.damage.level(&"front") == 0.0, "réparation remet les dégâts à zéro")
    check(car.restaurer(relu) and is_equal_approx(car.damage.level(&"front"), float(deg_apres_choc[&"front"])), "sauvegarde et restauration JSON de la voiture")
    var corrompu := relu.duplicate(true)
    corrompu.degats["front"] = -1.0
    check(not car.restaurer(corrompu), "état corrompu de voiture rejeté")

    mur_avant.queue_free()
    conduite.queue_free()
    pilote.queue_free()
    sol.queue_free()
    await frames(2)

func test_reprise_apres_blocage() -> void:
    var sol := _creer_sol()
    var pilote := _creer_personne(Vector3(1.8, 0.05, 0.0))
    var conduite := Conduite.new()
    root.add_child(conduite)
    conduite.installer_commandes()
    var r := Reglages.defaults()
    r.delai_blocage = 0.6
    r.recharge_deblocage = 1.0
    r.reprise_automatique = false
    conduite.regler(r, false)
    var car := conduite.creer_voiture_quartier(Vector3(0.0, 0.035, 0.0), 0.0, false)
    await frames(4)

    conduite.entrer(pilote, car)
    # 1. Renversement + reprise manuelle au clavier (Backspace).
    car.simuler_renversement(PI)
    await frames(2)
    conduite.tick(1.0 / 60.0, pilote)
    check(bool(car.etat_blocage().est_retourne) and bool(car.etat_blocage().bloquee), "détection d'une voiture retournée")
    _envoyer_touche(KEY_BACKSPACE, true)
    await frames(1)
    var res_man := conduite.tick(1.0 / 60.0, pilote)
    _envoyer_touche(KEY_BACKSPACE, false)
    check(res_man.action == "deblocage_manuel" and car.global_transform.basis.y.y > 0.98 and absf(car.vitesse) < 0.01, "reprise manuelle clavier (Retour arrière) redresse la voiture")
    # Recharge respectée immédiatement après une reprise.
    check(not conduite.debloquer_active(false).ok, "délai de recharge entre deux reprises respecté")

    # 2. Attendre la recharge, renverser et reprendre à la manette (JOY_BUTTON_BACK).
    for _i in 70:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    car.simuler_renversement(PI)
    _envoyer_bouton_manette(JOY_BUTTON_BACK, true)
    await frames(1)
    var res_pad := conduite.tick(1.0 / 60.0, pilote)
    _envoyer_bouton_manette(JOY_BUTTON_BACK, false)
    check(res_pad.action == "deblocage_manuel" and car.global_transform.basis.y.y > 0.98, "reprise manuelle à la manette (Back)")

    # 3. Reprise automatique après blocage contre un mur.
    r.reprise_automatique = true
    r.delai_blocage = 0.5
    r.recharge_deblocage = 0.5
    conduite.regler(r, false)
    for _i in 40:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote)
    car.global_position = Vector3(0.0, 0.035, 0.0)
    car.rotation = Vector3.ZERO
    car.memoriser_point_sur()
    var mur := _creer_mur(Vector3(0.0, 1.0, 2.55), Vector3(6.0, 2.2, 0.8))
    await frames(2)
    var auto_declenche := false
    for _i in 65:
        await frames(1)
        var pas := conduite.tick(1.0 / 60.0, pilote, 0.0, false, {"gaz": 1.0})
        if pas.action == "deblocage_auto":
            auto_declenche = true
            break
    check(auto_declenche and car.global_position.z < -0.5, "reprise automatique dégage la voiture bloquée contre un mur")

    _relacher_commandes()
    mur.queue_free()
    conduite.queue_free()
    pilote.queue_free()
    sol.queue_free()
    await frames(2)

func test_modele_detaille_et_rue_akwa() -> void:
    var ville := City.new()
    root.add_child(ville)
    ville.build()
    var pilote := _creer_personne(Vector3(4.8, 0.05, 6.0))
    pilote.modele = "maya"
    var camera := Camera3D.new()
    root.add_child(camera)
    var conduite := Conduite.new()
    root.add_child(conduite)
    conduite.installer_commandes()
    var car := conduite.creer_voiture_quartier(Vector3(3.15, 0.035, 6.0), 0.0, true)
    await frames(5)

    check(car.realiste != null and car.realiste.visible, "modèle 3D détaillé chargé sur la voiture jouable")
    check(conduite.entrer(pilote, car).ok, "montée dans la voiture sur la vraie rue d'Akwa")
    check(car.realiste.conducteur != null, "conducteur visible installé dans l'habitacle")

    var z0 := car.global_position.z
    for _i in 75:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote, 0.0, true, {"gaz": 0.9})
        conduite.mettre_a_jour_camera(camera, 1.0 / 60.0)
    check(car.global_position.z > z0 + 2.5 and car.vitesse > 3.5 and car.damage.level(&"front") == 0.0, "roulage fluide sans obstacle sur l'avenue d'Akwa")
    check(camera.global_position.z < car.global_position.z and camera.global_position.y > 0.5, "caméra conduite suit derrière la voiture sans passer sous la route")
    check(car.realiste._phare.emission_energy_multiplier > 1.0, "phares allumés la nuit")

    # Freinage complet puis sortie sur Akwa.
    for _i in 50:
        await frames(1)
        conduite.tick(1.0 / 60.0, pilote, 0.0, true, {"frein": 1.0, "frein_main": true})
        conduite.mettre_a_jour_camera(camera, 1.0 / 60.0)
    check(absf(car.vitesse) < 0.05, "arrêt complet sur l'avenue d'Akwa")
    check(conduite.sortir().ok and car.realiste.conducteur == null and pilote.visible, "sortie sur Akwa retire le conducteur et rend le personnage")

    # Passage au modèle simple au loin.
    car.montrer_detail(false)
    check(not car.realiste.visible, "passage en silhouette simple au loin")
    car.montrer_detail(true)
    check(car.realiste.visible, "retour au modèle détaillé de près")

    conduite.queue_free()
    camera.queue_free()
    pilote.queue_free()
    ville.queue_free()
    await frames(2)
