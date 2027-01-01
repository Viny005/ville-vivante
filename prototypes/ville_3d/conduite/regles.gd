extends RefCounted
## Règles pures et déterministes de conduite jouable (clavier + manette,
## entrée/sortie, dynamique longitudinale/directionnelle, détection et reprise
## après blocage, suivi de caméra). Aucune dépendance de rendu.
const Reglages = preload("res://conduite/reglages.gd")

const EMPATTEMENT := 2.64
const SEUIL_INVERSER_SENS := 0.35
const SEUIL_RETOURNEMENT_Y := 0.55
const SEUIL_DEPLACEMENT_BLOQUE := 0.28
const TRAINEE_ROULEMENT := 1.15
const TRAINEE_AERO := 0.014

## Actions dédiées à la conduite (noms stables, sans conflit avec world.gd).
const COMMANDES := {
    "conduite_entrer_sortir": {
        "touches": [KEY_F],
        "boutons": [JOY_BUTTON_Y],
        "axes": [],
    },
    "conduite_accelerer": {
        "touches": [KEY_W, KEY_Z, KEY_UP],
        "boutons": [],
        "axes": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
    },
    "conduite_freiner": {
        "touches": [KEY_S, KEY_DOWN],
        "boutons": [],
        "axes": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
    },
    "conduite_gauche": {
        "touches": [KEY_A, KEY_Q, KEY_LEFT],
        "boutons": [],
        "axes": [[JOY_AXIS_LEFT_X, -1.0]],
    },
    "conduite_droite": {
        "touches": [KEY_D, KEY_RIGHT],
        "boutons": [],
        "axes": [[JOY_AXIS_LEFT_X, 1.0]],
    },
    "conduite_frein_main": {
        "touches": [KEY_SPACE],
        "boutons": [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER],
        "axes": [],
    },
    "conduite_debloquer": {
        "touches": [KEY_BACKSPACE, KEY_V],
        "boutons": [JOY_BUTTON_BACK, JOY_BUTTON_LEFT_STICK],
        "axes": [],
    },
    "conduite_camera_gauche": {
        "touches": [KEY_J],
        "boutons": [],
        "axes": [[JOY_AXIS_RIGHT_X, -1.0]],
    },
    "conduite_camera_droite": {
        "touches": [KEY_L],
        "boutons": [],
        "axes": [[JOY_AXIS_RIGHT_X, 1.0]],
    },
    "conduite_camera_haut": {
        "touches": [KEY_I],
        "boutons": [],
        "axes": [[JOY_AXIS_RIGHT_Y, -1.0]],
    },
    "conduite_camera_bas": {
        "touches": [KEY_K],
        "boutons": [],
        "axes": [[JOY_AXIS_RIGHT_Y, 1.0]],
    },
}

static func installer_commandes(zone_morte: float = 0.15) -> void:
    var zm := clampf(zone_morte, 0.0, 0.5)
    for action: String in COMMANDES:
        var spec: Dictionary = COMMANDES[action]
        if InputMap.has_action(action):
            InputMap.erase_action(action)
        InputMap.add_action(action, zm)
        for code: int in spec.touches:
            var ev_touche := InputEventKey.new()
            ev_touche.keycode = code as Key
            InputMap.action_add_event(action, ev_touche)
        for bouton: int in spec.boutons:
            var ev_bouton := InputEventJoypadButton.new()
            ev_bouton.button_index = bouton as JoyButton
            ev_bouton.device = -1
            InputMap.action_add_event(action, ev_bouton)
        for axe_spec: Array in spec.axes:
            var ev_axe := InputEventJoypadMotion.new()
            ev_axe.axis = int(axe_spec[0]) as JoyAxis
            ev_axe.axis_value = float(axe_spec[1])
            ev_axe.device = -1
            InputMap.action_add_event(action, ev_axe)

static func filtrer_axe(valeur: float, zone_morte: float = 0.15) -> float:
    if not is_finite(valeur):
        return 0.0
    var zm := clampf(zone_morte, 0.0, 0.5)
    var abs_v := absf(valeur)
    if abs_v <= zm:
        return 0.0
    return signf(valeur) * clampf((abs_v - zm) / maxf(0.001, 1.0 - zm), 0.0, 1.0)

static func lire_commandes(zone_morte: float = 0.15) -> Dictionary:
    var gaz_brut := Input.get_action_raw_strength("conduite_accelerer") if InputMap.has_action("conduite_accelerer") else 0.0
    var frein_brut := Input.get_action_raw_strength("conduite_freiner") if InputMap.has_action("conduite_freiner") else 0.0
    var gauche_brut := Input.get_action_raw_strength("conduite_gauche") if InputMap.has_action("conduite_gauche") else 0.0
    var droite_brut := Input.get_action_raw_strength("conduite_droite") if InputMap.has_action("conduite_droite") else 0.0
    var cam_g := Input.get_action_raw_strength("conduite_camera_gauche") if InputMap.has_action("conduite_camera_gauche") else 0.0
    var cam_d := Input.get_action_raw_strength("conduite_camera_droite") if InputMap.has_action("conduite_camera_droite") else 0.0
    var cam_h := Input.get_action_raw_strength("conduite_camera_haut") if InputMap.has_action("conduite_camera_haut") else 0.0
    var cam_b := Input.get_action_raw_strength("conduite_camera_bas") if InputMap.has_action("conduite_camera_bas") else 0.0
    var brut := {
        "gaz": gaz_brut,
        "frein": frein_brut,
        "direction": droite_brut - gauche_brut,
        "frein_main": InputMap.has_action("conduite_frein_main") and Input.is_action_pressed("conduite_frein_main"),
        "entrer_sortir": InputMap.has_action("conduite_entrer_sortir") and Input.is_action_just_pressed("conduite_entrer_sortir"),
        "debloquer": InputMap.has_action("conduite_debloquer") and Input.is_action_just_pressed("conduite_debloquer"),
        "camera_x": cam_d - cam_g,
        "camera_y": cam_h - cam_b,
    }
    return normaliser_commandes(brut, zone_morte)

static func normaliser_commandes(brut: Dictionary, zone_morte: float = 0.15) -> Dictionary:
    return {
        "gaz": maxf(0.0, filtrer_axe(float(brut.get("gaz", 0.0)), zone_morte)),
        "frein": maxf(0.0, filtrer_axe(float(brut.get("frein", 0.0)), zone_morte)),
        "direction": filtrer_axe(float(brut.get("direction", 0.0)), zone_morte),
        "frein_main": bool(brut.get("frein_main", false)),
        "entrer_sortir": bool(brut.get("entrer_sortir", false)),
        "debloquer": bool(brut.get("debloquer", false)),
        "camera_x": filtrer_axe(float(brut.get("camera_x", 0.0)), zone_morte),
        "camera_y": filtrer_axe(float(brut.get("camera_y", 0.0)), zone_morte),
    }

static func peut_entrer(
    distance_m: float,
    autorisee: bool,
    vitesse_ms: float,
    mobilite_joueur: float,
    occupee: bool,
    reglages: Dictionary = Reglages.defaults()
) -> Dictionary:
    if not autorisee:
        return {"ok": false, "raison": "Ce véhicule n'est pas autorisé à la conduite."}
    if occupee:
        return {"ok": false, "raison": "Le poste de conduite est déjà occupé."}
    if not is_finite(mobilite_joueur) or mobilite_joueur <= 0.0:
        return {"ok": false, "raison": "Impossible de monter dans cet état."}
    if not is_finite(distance_m) or distance_m > float(reglages.get("distance_entree", 3.2)):
        return {"ok": false, "raison": "Trop loin de la voiture."}
    var max_entree := float(reglages.get("vitesse_max_entree", 5.0)) / 3.6
    if not is_finite(vitesse_ms) or absf(vitesse_ms) > max_entree:
        return {"ok": false, "raison": "La voiture roule trop vite pour monter."}
    return {"ok": true, "raison": ""}

static func peut_sortir(vitesse_ms: float, reglages: Dictionary = Reglages.defaults()) -> Dictionary:
    var max_sortie := float(reglages.get("vitesse_max_sortie", 12.0)) / 3.6
    if not is_finite(vitesse_ms) or absf(vitesse_ms) > max_sortie:
        return {"ok": false, "raison": "Freine avant de descendre de la voiture."}
    return {"ok": true, "raison": ""}

## Calcule un pas de dynamique voiture (avant local +Z, gauche conducteur +X).
## direction : -1 gauche, +1 droite ; angle_braquage > 0 braque vers la gauche (+X).
static func calculer_dynamique(
    etat: Dictionary,
    commandes: Dictionary,
    delta: float,
    humidite: float = 0.0,
    facteur_degats: float = 1.0,
    reglages: Dictionary = Reglages.defaults()
) -> Dictionary:
    var dt := maxf(0.0, delta)
    var vitesse := float(etat.get("vitesse", 0.0))
    var braquage := float(etat.get("braquage", 0.0))
    var gaz := clampf(float(commandes.get("gaz", 0.0)), 0.0, 1.0)
    var frein := clampf(float(commandes.get("frein", 0.0)), 0.0, 1.0)
    var dir_entree := clampf(float(commandes.get("direction", 0.0)), -1.0, 1.0)
    var frein_main := bool(commandes.get("frein_main", false))

    var hum := clampf(humidite, 0.0, 1.0)
    var adh_pluie := clampf(float(reglages.get("adherence_pluie", 0.72)), 0.25, 1.0)
    var adherence := lerpf(1.0, adh_pluie, hum)
    var f_degats := clampf(facteur_degats, 0.0, 1.0)
    var immobilisee := f_degats <= 0.0

    var vmax_avant := (float(reglages.get("vitesse_max", 54.0)) / 3.6) * f_degats
    var vmax_arriere := (float(reglages.get("vitesse_marche_arriere", 18.0)) / 3.6) * f_degats
    var accel := float(reglages.get("acceleration", 5.5)) * adherence
    var frein_force := float(reglages.get("freinage", 11.0)) * adherence
    var frein_main_force := float(reglages.get("frein_main", 14.5)) * adherence

    var vitesse_avant_pas := vitesse
    var feux_stop := false
    var feux_recul := false

    if frein_main:
        vitesse = move_toward(vitesse, 0.0, frein_main_force * dt)
        feux_stop = true
    elif frein > 0.0 and vitesse > SEUIL_INVERSER_SENS:
        vitesse = move_toward(vitesse, 0.0, frein_force * frein * dt)
        feux_stop = true
    elif gaz > 0.0 and vitesse < -SEUIL_INVERSER_SENS:
        vitesse = move_toward(vitesse, 0.0, frein_force * gaz * dt)
        feux_stop = true
    elif gaz > 0.0 and not immobilisee:
        var cible := vmax_avant * gaz
        if vitesse < cible:
            vitesse = move_toward(vitesse, cible, accel * gaz * dt)
        else:
            var trainee := (TRAINEE_ROULEMENT + TRAINEE_AERO * vitesse * vitesse) * dt
            vitesse = move_toward(vitesse, cible, trainee)
    elif frein > 0.0 and not immobilisee and vitesse <= SEUIL_INVERSER_SENS:
        var cible_arriere := -vmax_arriere * frein
        if vitesse > cible_arriere:
            vitesse = move_toward(vitesse, cible_arriere, accel * 0.72 * frein * dt)
        else:
            vitesse = move_toward(vitesse, cible_arriere, TRAINEE_ROULEMENT * dt)
        feux_recul = true
    else:
        var trainee := (TRAINEE_ROULEMENT + TRAINEE_AERO * vitesse * vitesse) * dt
        vitesse = move_toward(vitesse, 0.0, trainee)
        if frein > 0.0:
            feux_stop = true

    if not immobilisee:
        vitesse = clampf(vitesse, -vmax_arriere, vmax_avant)
    else:
        vitesse = move_toward(vitesse, 0.0, frein_force * dt)

    if vitesse < -0.15:
        feux_recul = true
    if absf(vitesse) < 0.05 and (frein > 0.0 or frein_main):
        feux_stop = true

    # Direction : -dir_entree car +angle braque vers +X (gauche du conducteur).
    var max_angle := deg_to_rad(float(reglages.get("angle_braquage", 34.0)))
    var ratio_vitesse := clampf(absf(vitesse) / maxf(1.0, float(reglages.get("vitesse_max", 54.0)) / 3.6), 0.0, 1.0)
    var reduction_haute_vitesse := lerpf(1.0, 0.42, ratio_vitesse * ratio_vitesse)
    var angle_cible := -dir_entree * max_angle * reduction_haute_vitesse
    var vitesse_braquage := (4.8 if absf(dir_entree) > 0.01 else 6.8) * float(reglages.get("sensibilite_direction", 1.0))
    braquage = move_toward(braquage, angle_cible, vitesse_braquage * dt)

    var facteur_adherence_virage := lerpf(0.75, 1.0, adherence) * (0.78 if frein_main else 1.0)
    var vitesse_lacet := 0.0
    if absf(vitesse) > 0.05 and absf(braquage) > 0.0005:
        vitesse_lacet = (vitesse / EMPATTEMENT) * tan(braquage) * facteur_adherence_virage

    var accel_reelle := (vitesse - vitesse_avant_pas) / maxf(0.001, dt)
    var tangage_cible := clampf(-accel_reelle * 0.0075, -0.055, 0.065)
    var roulis_cible := clampf(vitesse_lacet * absf(vitesse) * 0.006, -0.075, 0.075)
    var rapport := "R" if vitesse < -0.15 or feux_recul else ("D" if vitesse > 0.15 else "N")

    return {
        "vitesse": vitesse,
        "braquage": braquage,
        "vitesse_lacet": vitesse_lacet,
        "feux_stop": feux_stop,
        "feux_recul": feux_recul,
        "tangage_cible": tangage_cible,
        "roulis_cible": roulis_cible,
        "adherence": adherence,
        "rapport": rapport,
    }

## Positions candidates de sortie (priorité : côté conducteur +X, puis passager -X,
## arrière-côtés, arrière, avant, puis repli sur le toit si totalement encerclé).
static func points_sortie_candidats(voiture_transform: Transform3D) -> Array[Vector3]:
    var offsets: Array[Vector3] = [
        Vector3(1.55, 0.05, 0.0),
        Vector3(-1.55, 0.05, 0.0),
        Vector3(1.55, 0.05, -1.4),
        Vector3(-1.55, 0.05, -1.4),
        Vector3(0.0, 0.05, -2.95),
        Vector3(0.0, 0.05, 2.95),
        Vector3(0.0, 1.85, 0.0),
    ]
    var resultat: Array[Vector3] = []
    for decalage in offsets:
        resultat.append(voiture_transform * decalage)
    return resultat

## Suivi d'état de blocage (renversement ou immobilisation contre un obstacle
## malgré une demande d'accélération/marche arrière).
static func evaluer_blocage(
    etat: Dictionary,
    en_conduite: bool,
    commande_active: bool,
    deplacement_m: float,
    up_y: float,
    en_collision: bool,
    delta: float,
    reglages: Dictionary = Reglages.defaults()
) -> Dictionary:
    var dt := maxf(0.0, delta)
    var temps_bloque := float(etat.get("temps_bloque", 0.0))
    var temps_retourne := float(etat.get("temps_retourne", 0.0))
    var recharge := maxf(0.0, float(etat.get("recharge_restante", 0.0)) - dt)
    var delai := float(reglages.get("delai_blocage", 2.5))
    var retourne := up_y < SEUIL_RETOURNEMENT_Y

    if retourne:
        temps_retourne += dt
    else:
        temps_retourne = 0.0

    var bouge_peu := deplacement_m < SEUIL_DEPLACEMENT_BLOQUE * maxf(dt, 0.001)
    if en_conduite and commande_active and bouge_peu and (en_collision or retourne):
        temps_bloque += dt
    elif not bouge_peu or not commande_active:
        temps_bloque = maxf(0.0, temps_bloque - dt * 2.0)

    var est_retourne := temps_retourne >= minf(delai, 1.2)
    var est_coince := temps_bloque >= delai
    var bloquee := retourne or est_coince
    var peut_debloquer := recharge <= 0.0
    var auto_ok := bool(reglages.get("reprise_automatique", true))
    var declencher_auto := en_conduite and auto_ok and peut_debloquer and (est_retourne or est_coince)

    return {
        "temps_bloque": temps_bloque,
        "temps_retourne": temps_retourne,
        "recharge_restante": recharge,
        "est_retourne": retourne,
        "est_coince": est_coince,
        "bloquee": bloquee,
        "peut_debloquer": peut_debloquer,
        "declencher_auto": declencher_auto,
    }

## Candidats de remise en état roulant (droit sur les roues, dégagé de l'obstacle,
## puis repli vers le dernier point sûr mémorisé).
static func points_deblocage_candidats(
    position_actuelle: Vector3,
    cap_y: float,
    dernier_point_sur: Vector3,
    dernier_cap_sur: float
) -> Array[Dictionary]:
    var avant := Vector3(sin(cap_y), 0.0, cos(cap_y))
    var gauche := Vector3(cos(cap_y), 0.0, -sin(cap_y))
    var y_base := maxf(position_actuelle.y, 0.035) + 0.14
    var p0 := Vector3(position_actuelle.x, y_base, position_actuelle.z)
    var p_sur := Vector3(dernier_point_sur.x, maxf(dernier_point_sur.y, 0.035) + 0.14, dernier_point_sur.z)
    return [
        {"position": p0 - avant * 1.4, "cap": cap_y},
        {"position": p0 + avant * 1.4, "cap": cap_y},
        {"position": p0, "cap": cap_y},
        {"position": p0 + gauche * 2.2, "cap": cap_y},
        {"position": p0 - gauche * 2.2, "cap": cap_y},
        {"position": p0 - avant * 2.8, "cap": cap_y},
        {"position": p_sur, "cap": dernier_cap_sur},
    ]

## Caméra troisième personne en conduite : se place derrière le cap de la voiture
## (-Z local = arrière) et recentre doucement l'orbite en roulant.
static func calculer_camera(
    voiture_pos: Vector3,
    voiture_cap: float,
    vitesse: float,
    decalage_cap: float,
    tangage: float,
    delta: float,
    reglages: Dictionary = Reglages.defaults()
) -> Dictionary:
    var suivi := float(reglages.get("camera_suivi", 6.0))
    var nouveau_decalage := decalage_cap
    if absf(vitesse) > 0.8 and delta > 0.0:
        nouveau_decalage = lerpf(decalage_cap, 0.0, 1.0 - exp(-suivi * 0.45 * delta))
    var cap_total := voiture_cap + nouveau_decalage
    var distance := float(reglages.get("camera_distance", 5.8))
    var hauteur := float(reglages.get("camera_hauteur", 2.1))
    var avant := Vector3(sin(cap_total), 0.0, cos(cap_total))
    var cible := voiture_pos + Vector3(0.0, 1.15, 0.0) + avant * clampf(vitesse * 0.08, -0.6, 1.2)
    var position := cible - avant * distance + Vector3(0.0, hauteur - 1.15 + sin(-tangage) * distance * 0.45, 0.0)
    return {
        "cible": cible,
        "position": position,
        "decalage_cap": nouveau_decalage,
    }
