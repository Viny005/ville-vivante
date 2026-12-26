extends SceneTree
## Protocole reproductible de mesure des performances pour Ville Vivante (Godot 4.8).
## Enregistre images par seconde, temps de trame (moyenne, p50, p95, p99, max),
## appels de dessin et mémoire dans un fichier JSON (et CSV optionnel).
## En mode --headless, la mesure porte uniquement sur la simulation CPU et la mémoire :
## aucun chiffre GPU n'est revendiqué (rendu_valide_gpu = false).

const Config = preload("res://game_config.gd")
const Rendu = preload("res://rendu.gd")

const SCHEMA_VERSION := 1
const SCENE_DEFAUT := "res://main.tscn"
const SORTIE_DEFAUT := "mesure_performances.json"
const SCENARIOS_ORDRE := ["jour_clair", "marche_rue", "orage_jour", "nuit_orage"]
const CHAUFFE_MIN_S := 1.5
const PHASE_MARCHE_S := 1.0
const PHASE_ROTATION_S := 0.75
const ECHANTILLONS_CPU_MIN := 2
const NON_MESURE := "non mesuré"

## Scénarios fixes couvrant jour clair, déplacement en rue animée, orage et nuit.
const SCENARIOS := {
	"jour_clair": {
		"titre": "Jour clair (midi, vue rue principale)",
		"minute": 750,
		"meteo": "clear",
		"position": Vector3(6.5, 0.12, 0.0),
		"heading": 0.0,
		"pitch": -0.18,
		"marche": false,
		"tourner_camera": false
	},
	"marche_rue": {
		"titre": "Marche en rue animée (17h30, heure de pointe)",
		"minute": 1050,
		"meteo": "clear",
		"position": Vector3(6.5, 0.12, 32.0),
		"heading": 0.0,
		"pitch": -0.16,
		"marche": true,
		"tourner_camera": true
	},
	"orage_jour": {
		"titre": "Orage en journée (14h00, pluie dense et flaques)",
		"minute": 840,
		"meteo": "storm",
		"position": Vector3(-6.5, 0.12, -10.0),
		"heading": PI,
		"pitch": -0.18,
		"marche": true,
		"tourner_camera": false
	},
	"nuit_orage": {
		"titre": "Nuit pluvieuse (21h30, lampadaires et fenêtres)",
		"minute": 1290,
		"meteo": "rain",
		"position": Vector3(6.5, 0.12, -24.0),
		"heading": PI,
		"pitch": -0.14,
		"marche": true,
		"tourner_camera": true
	}
}

## Budgets indicatifs issus de docs/CAHIER_DES_CHARGES.md (§7).
const CIBLES := {
	"demarrage_max_ms": 30000.0,
	"frame_p95_min_30fps_ms": 33.33,
	"frame_p95_souhaite_60fps_ms": 16.67,
	"memoire_pic_max_mo": 8192.0
}

var _world: Node3D
var _lignes_csv: PackedStringArray = PackedStringArray()


static func parser_arguments(args: PackedStringArray) -> Dictionary:
	var opts := {
		"scene": SCENE_DEFAUT,
		"out": SORTIE_DEFAUT,
		"csv": "",
		"warmup": 30,
		"frames": 180,
		"duree": 0.0,
		"qualites": [1],
		"scenarios": SCENARIOS_ORDRE.duplicate(),
		"rendu_realiste": true,
		"synchro": false,
		"profil_utilisateur": false,
		"verify": false,
		"erreur": ""
	}
	for arg in args:
		if arg == "--verify":
			opts.verify = true
		elif arg == "--profil-utilisateur":
			opts.profil_utilisateur = true
		elif arg.begins_with("--scene="):
			opts.scene = arg.substr(8).strip_edges()
		elif arg.begins_with("--out="):
			opts.out = arg.substr(6).strip_edges()
		elif arg.begins_with("--csv="):
			opts.csv = arg.substr(6).strip_edges()
		elif arg.begins_with("--warmup="):
			var val := arg.substr(9).strip_edges()
			if not val.is_valid_int() or int(val) < 0:
				opts.erreur = "Valeur invalide pour --warmup : %s" % val
				return opts
			opts.warmup = int(val)
		elif arg.begins_with("--frames="):
			var val := arg.substr(9).strip_edges()
			if not val.is_valid_int() or int(val) < 1:
				opts.erreur = "Valeur invalide pour --frames : %s" % val
				return opts
			opts.frames = int(val)
		elif arg.begins_with("--duree="):
			var val := arg.substr(8).strip_edges()
			if not val.is_valid_float() or float(val) < 0.0:
				opts.erreur = "Valeur invalide pour --duree : %s" % val
				return opts
			opts.duree = float(val)
		elif arg.begins_with("--qualites="):
			var liste: Array[int] = []
			for morceau in arg.substr(11).split(",", false):
				var q := morceau.strip_edges()
				if not q.is_valid_int() or int(q) < 0 or int(q) >= Rendu.QUALITES.size():
					opts.erreur = "Qualité F2 invalide (0 à 3 attendu) : %s" % q
					return opts
				var qi := int(q)
				if qi in liste:
					opts.erreur = "Qualité F2 en double dans --qualites : %d" % qi
					return opts
				liste.append(qi)
			if liste.is_empty():
				opts.erreur = "Au moins une qualité F2 est requise dans --qualites."
				return opts
			opts.qualites = liste
		elif arg.begins_with("--scenarios="):
			var liste_s: Array[String] = []
			for morceau in arg.substr(12).split(",", false):
				var nom := morceau.strip_edges()
				if not SCENARIOS.has(nom):
					opts.erreur = "Scénario inconnu : %s (disponibles : %s)" % [nom, ", ".join(SCENARIOS_ORDRE)]
					return opts
				if nom in liste_s:
					opts.erreur = "Scénario en double dans --scenarios : %s" % nom
					return opts
				liste_s.append(nom)
			if liste_s.is_empty():
				opts.erreur = "Au moins un scénario est requis dans --scenarios."
				return opts
			opts.scenarios = liste_s
		elif arg.begins_with("--rendu-realiste="):
			var v := arg.substr(17).strip_edges().to_lower()
			if v in ["oui", "true", "1"]:
				opts.rendu_realiste = true
			elif v in ["non", "false", "0"]:
				opts.rendu_realiste = false
			else:
				opts.erreur = "Valeur invalide pour --rendu-realiste (oui/non) : %s" % v
				return opts
		elif arg.begins_with("--synchro="):
			var v := arg.substr(10).strip_edges().to_lower()
			if v in ["oui", "true", "1"]:
				opts.synchro = true
			elif v in ["non", "false", "0"]:
				opts.synchro = false
			else:
				opts.erreur = "Valeur invalide pour --synchro (oui/non) : %s" % v
				return opts
		elif arg.begins_with("--"):
			opts.erreur = "Option inconnue : %s" % arg
			return opts
	return opts


static func percentile(trie: Array[float], fraction: float) -> float:
	if trie.is_empty():
		return 0.0
	if trie.size() == 1:
		return trie[0]
	var indice: float = clampf(fraction, 0.0, 1.0) * float(trie.size() - 1)
	var bas := int(floor(indice))
	var haut := int(ceil(indice))
	if bas == haut:
		return trie[bas]
	return lerpf(trie[bas], trie[haut], indice - float(bas))


static func calculer_statistiques(echantillons: Array[float]) -> Dictionary:
	if echantillons.is_empty():
		return {
			"echantillons": 0,
			"min": 0.0,
			"moyenne": 0.0,
			"p50": 0.0,
			"p95": 0.0,
			"p99": 0.0,
			"max": 0.0
		}
	var trie := echantillons.duplicate()
	trie.sort()
	var somme := 0.0
	for v in trie:
		somme += v
	var moyenne := somme / float(trie.size())
	return {
		"echantillons": trie.size(),
		"min": snappedf(trie[0], 0.001),
		"moyenne": snappedf(moyenne, 0.001),
		"p50": snappedf(percentile(trie, 0.50), 0.001),
		"p95": snappedf(percentile(trie, 0.95), 0.001),
		"p99": snappedf(percentile(trie, 0.99), 0.001),
		"max": snappedf(trie[trie.size() - 1], 0.001)
	}


static func filtrer_releves_renouveles(valeurs: Array[float], valeur_initiale: float = NAN) -> Array[float]:
	var releves: Array[float] = []
	var derniere := valeur_initiale
	var a_derniere := not is_nan(valeur_initiale)
	for v in valeurs:
		if not a_derniere:
			derniere = v
			a_derniere = true
			continue
		if v != derniere:
			releves.append(v)
			derniere = v
	return releves


static func calculer_statistiques_cpu(releves: Array[float]) -> Dictionary:
	if releves.size() < ECHANTILLONS_CPU_MIN:
		return {
			"echantillons": releves.size(),
			"min": NON_MESURE,
			"moyenne": NON_MESURE,
			"p50": NON_MESURE,
			"p95": NON_MESURE,
			"p99": NON_MESURE,
			"max": NON_MESURE
		}
	return calculer_statistiques(releves)


static func _formater_stat_cpu(stats: Dictionary, cle: String) -> String:
	var val: Variant = stats.get(cle, NON_MESURE)
	if val is String:
		return val
	return "%.2f ms" % float(val)


static func calculer_commandes_pilote(spec: Dictionary, temps_ecoule_s: float) -> Dictionary:
	var t := maxf(temps_ecoule_s, 0.0)
	var walk_forward := false
	var walk_back := false
	var look_left := false
	var look_right := false
	if bool(spec.get("marche", false)):
		var phase_marche := int(floor((t + 1e-6) / PHASE_MARCHE_S)) % 2
		walk_forward = phase_marche == 0
		walk_back = phase_marche == 1
	if bool(spec.get("tourner_camera", false)):
		var phase_rotation := int(floor((t + 1e-6) / PHASE_ROTATION_S)) % 2
		look_left = phase_rotation == 0
		look_right = phase_rotation == 1
	return {
		"walk_forward": walk_forward,
		"walk_back": walk_back,
		"look_left": look_left,
		"look_right": look_right
	}


static func resoudre_profil_f2(
	demande_profil_utilisateur: bool,
	mode_verify: bool,
	fichier_existe: bool,
	chargement_ok: bool,
	erreur_chargement: String = ""
) -> Dictionary:
	if demande_profil_utilisateur:
		if not fichier_existe:
			return {
				"source": "defaut_reproductible",
				"avertissement": "Profil F2 utilisateur introuvable (%s) : valeurs par défaut utilisées." % Config.FILE
			}
		if chargement_ok:
			return {"source": "profil_utilisateur", "avertissement": ""}
		return {
			"source": "defaut_reproductible",
			"avertissement": "Profil F2 utilisateur non chargé (%s) : valeurs par défaut utilisées." % erreur_chargement
		}
	if mode_verify:
		return {"source": "defaut_reproductible", "avertissement": ""}
	if fichier_existe and chargement_ok:
		return {
			"source": "profil_utilisateur",
			"avertissement": "Lancé sans --verify : le profil F2 local a été chargé au démarrage."
		}
	if fichier_existe:
		return {
			"source": "defaut_reproductible",
			"avertissement": "Lancé sans --verify : échec de chargement du profil F2 local (%s), valeurs par défaut utilisées." % erreur_chargement
		}
	return {
		"source": "defaut_reproductible",
		"avertissement": "Lancé sans --verify : aucun profil F2 local présent, valeurs par défaut utilisées."
	}


static func _verdict_fluidite(p95_ms: float, headless: bool, rendu_valide_gpu: bool) -> String:
	if headless:
		return "NON_MESURE_HEADLESS"
	if not rendu_valide_gpu:
		return "NON_MESURE_LOGICIEL"
	if p95_ms <= float(CIBLES.frame_p95_souhaite_60fps_ms):
		return "OK_60FPS"
	if p95_ms <= float(CIBLES.frame_p95_min_30fps_ms):
		return "OK_30FPS"
	return "HORS_CIBLE"


static func _formater_heure_virtuelle(minute: int) -> String:
	var m := posmod(minute, 1440)
	return "%02d:%02d" % [int(m / 60), m % 60]


static func moyenne_entiers(valeurs: Array[int]) -> float:
	if valeurs.is_empty():
		return 0.0
	var somme := 0.0
	for v in valeurs:
		somme += float(v)
	return snappedf(somme / float(valeurs.size()), 0.1)


static func max_entiers(valeurs: Array[int]) -> int:
	if valeurs.is_empty():
		return 0
	var m := valeurs[0]
	for v in valeurs:
		if v > m:
			m = v
	return m


func _initialize() -> void:
	call_deferred("_executer")


func _executer() -> void:
	var opts := parser_arguments(OS.get_cmdline_user_args())
	if not str(opts.erreur).is_empty():
		printerr("PERF • ", opts.erreur)
		quit(2)
		return

	var headless := DisplayServer.get_name() == "headless"
	if not headless:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if opts.synchro else DisplayServer.VSYNC_DISABLED
		)

	var orphelins_debut := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var debut_chargement_us := Time.get_ticks_usec()
	var packed = load(opts.scene)
	if packed == null:
		printerr("PERF • Scène introuvable : %s" % opts.scene)
		quit(2)
		return
	_world = packed.instantiate()
	if _world.get_script() == null:
		printerr("PERF • Le script de la scène n'a pas pu charger. Lancer d'abord : godot --headless --editor --path prototypes/ville_3d --import --quit")
		quit(2)
		return
	root.add_child(_world)
	for _i in range(4):
		await process_frame
	var demarrage_ms := snappedf(float(Time.get_ticks_usec() - debut_chargement_us) / 1000.0, 0.1)

	var profil_fichier_existe := FileAccess.file_exists(Config.FILE)
	var profil_charge_ok := false
	var profil_erreur := ""
	if opts.profil_utilisateur:
		if profil_fichier_existe:
			if _world.configuration.load_file():
				profil_charge_ok = true
				if _world.has_method("apply_modules"):
					_world.apply_modules()
				if _world.get("city") != null and _world.city.get("architecture") != null:
					_world.city.architecture.regler(_world.configuration.data.architecture)
				_appliquer_configuration_en_memoire(_world.configuration.data)
			else:
				profil_erreur = str(_world.configuration.last_error)
	elif not bool(opts.verify) and profil_fichier_existe:
		profil_erreur = str(_world.configuration.last_error)
		profil_charge_ok = profil_erreur.is_empty()
	var info_profil := resoudre_profil_f2(
		bool(opts.profil_utilisateur),
		bool(opts.verify),
		profil_fichier_existe,
		profil_charge_ok,
		profil_erreur
	)

	if not str(opts.csv).is_empty():
		_lignes_csv.append("qualite,scenario,trame,frame_ms,cpu_process_ms,cpu_physics_ms,appels_dessin,primitives,objets_rendus,memoire_statique_mo,memoire_video_mo")

	var resultats: Array = []
	for qualite in opts.qualites:
		for nom_scenario in opts.scenarios:
			var mesure := await _mesurer_scenario(int(qualite), str(nom_scenario), opts)
			resultats.append(mesure)

	_relacher_entrees()
	var orphelins_fin := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var rapport := _construire_rapport(opts, headless, demarrage_ms, orphelins_debut, orphelins_fin, resultats, info_profil)

	if not _ecrire_texte(str(opts.out), JSON.stringify(rapport, "\t") + "\n"):
		push_error("PERF • Impossible d'écrire le rapport JSON : %s" % opts.out)
		quit(1)
		return

	if not str(opts.csv).is_empty():
		if not _ecrire_texte(str(opts.csv), "\n".join(_lignes_csv) + "\n"):
			push_error("PERF • Impossible d'écrire le CSV : %s" % opts.csv)
			quit(1)
			return

	_afficher_resume(rapport)
	quit(0)


func _appliquer_configuration_en_memoire(donnees: Dictionary) -> void:
	# N'écrit jamais sur le disque : le profil F2 du joueur reste intact.
	var propose := Config.new()
	if not propose.apply(donnees):
		return
	_world.configuration = propose
	if _world.rendu != null:
		_world.rendu.regler(_world.configuration.data.graphics)
	_world.lighting_minute = -1
	_world.update_daylight()
	_world.update_rain(0.0)


func _reinitialiser_etat_scenario(spec: Dictionary) -> void:
	_relacher_entrees()
	if _world.has_method("actor"):
		var perso: CharacterBody3D = _world.actor()
		perso.position = spec.position
		perso.velocity = Vector3.ZERO
		if "direction" in perso:
			perso.direction = float(spec.heading)
	_world.heading = float(spec.heading)
	_world.pitch = float(spec.pitch)
	_world.clock_anchor_minute = int(spec.minute)
	_world.clock_anchor_elapsed = _world.time_elapsed
	_world.lighting_minute = -1
	_world.update_daylight()
	_world.update_rain(0.0)
	if _world.has_method("update_camera"):
		_world.update_camera(0.0)


func _appliquer_scenario(qualite: int, nom_scenario: String, opts: Dictionary) -> void:
	var spec: Dictionary = SCENARIOS[nom_scenario]
	var donnees: Dictionary = _world.configuration.data.duplicate(true)
	donnees.graphics.qualite = qualite
	donnees.graphics.actif = bool(opts.rendu_realiste)
	donnees.graphics.synchro = bool(opts.synchro)
	donnees.graphics.images_max = 0
	donnees.weather.mode = str(spec.meteo)
	_appliquer_configuration_en_memoire(donnees)
	_reinitialiser_etat_scenario(spec)


func _relacher_entrees() -> void:
	for action in ["walk_forward", "walk_back", "look_left", "look_right", "run"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _piloter_trame(spec: Dictionary, temps_ecoule_s: float) -> void:
	var cmd := calculer_commandes_pilote(spec, temps_ecoule_s)
	for action in ["walk_forward", "walk_back", "look_left", "look_right"]:
		if bool(cmd[action]):
			Input.action_press(action)
		else:
			Input.action_release(action)


func _mesurer_scenario(qualite: int, nom_scenario: String, opts: Dictionary) -> Dictionary:
	var spec: Dictionary = SCENARIOS[nom_scenario]
	_relacher_entrees()
	_appliquer_scenario(qualite, nom_scenario, opts)

	var chauffe_min_us := int(CHAUFFE_MIN_S * 1000000.0)
	var debut_chauffe_us := Time.get_ticks_usec()
	var trames_chauffe := 0
	while trames_chauffe < int(opts.warmup) or (Time.get_ticks_usec() - debut_chauffe_us) < chauffe_min_us:
		var temps_chauffe_s := float(Time.get_ticks_usec() - debut_chauffe_us) / 1000000.0
		_piloter_trame(spec, temps_chauffe_s)
		await process_frame
		trames_chauffe += 1
	var duree_chauffe_reelle_s := snappedf(float(Time.get_ticks_usec() - debut_chauffe_us) / 1000000.0, 0.001)

	# Remet position, orientation et horloge au départ après la chauffe (dont la durée varie).
	_reinitialiser_etat_scenario(spec)

	var frame_ms: Array[float] = []
	var cpu_process_ms: Array[float] = []
	var cpu_physics_ms: Array[float] = []
	var dernier_proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var dernier_phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var appels_dessin: Array[int] = []
	var primitives: Array[int] = []
	var objets_rendus: Array[int] = []
	var mem_statique_mo: Array[float] = []
	var mem_pic_max_mo := 0.0
	var mem_video_max_mo := 0.0
	var noeuds_max := 0

	var duree_cible_us := int(float(opts.duree) * 1000000.0)
	var frames_cible := int(opts.frames)
	var debut_mesure_us := Time.get_ticks_usec()
	var precedent_us := debut_mesure_us
	var indice := 0

	while true:
		var temps_scenario_s := float(Time.get_ticks_usec() - debut_mesure_us) / 1000000.0
		_piloter_trame(spec, temps_scenario_s)
		await process_frame
		var maintenant_us := Time.get_ticks_usec()
		var dt_ms := float(maintenant_us - precedent_us) / 1000.0
		precedent_us = maintenant_us

		var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var proc_renouvele := proc_ms != dernier_proc_ms
		if proc_renouvele:
			cpu_process_ms.append(proc_ms)
			dernier_proc_ms = proc_ms
		var phys_renouvele := phys_ms != dernier_phys_ms
		if phys_renouvele:
			cpu_physics_ms.append(phys_ms)
			dernier_phys_ms = phys_ms

		var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		var mem_s := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		var mem_p := Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0
		var mem_v := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var noeuds := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

		frame_ms.append(dt_ms)
		appels_dessin.append(draw_calls)
		primitives.append(prims)
		objets_rendus.append(objs)
		mem_statique_mo.append(mem_s)
		mem_pic_max_mo = maxf(mem_pic_max_mo, mem_p)
		mem_video_max_mo = maxf(mem_video_max_mo, mem_v)
		noeuds_max = maxi(noeuds_max, noeuds)

		if not str(opts.csv).is_empty():
			var proc_csv := "%.3f" % proc_ms if proc_renouvele else ""
			var phys_csv := "%.3f" % phys_ms if phys_renouvele else ""
			_lignes_csv.append("%d,%s,%d,%.3f,%s,%s,%d,%d,%d,%.2f,%.2f" % [
				qualite, nom_scenario, indice + 1, dt_ms, proc_csv, phys_csv,
				draw_calls, prims, objs, mem_s, mem_v
			])

		indice += 1
		if duree_cible_us > 0:
			if (maintenant_us - debut_mesure_us) >= duree_cible_us and indice >= 10:
				break
		elif indice >= frames_cible:
			break

	_relacher_entrees()
	var duree_reelle_s := snappedf(float(Time.get_ticks_usec() - debut_mesure_us) / 1000000.0, 0.001)
	var minute_fin := int(_world.game_minute()) if _world.has_method("game_minute") else int(spec.minute)
	var stats_trame := calculer_statistiques(frame_ms)
	var stats_proc := calculer_statistiques_cpu(cpu_process_ms)
	var stats_phys := calculer_statistiques_cpu(cpu_physics_ms)
	var stats_mem := calculer_statistiques(mem_statique_mo)
	var fps_moyen := snappedf(1000.0 / float(stats_trame.moyenne), 0.1) if float(stats_trame.moyenne) > 0.0 else 0.0
	var fps_1_bas := snappedf(1000.0 / float(stats_trame.p99), 0.1) if float(stats_trame.p99) > 0.0 else 0.0

	var g: Dictionary = _world.configuration.data.graphics
	var v: Dictionary = _world.configuration.data.visuals
	return {
		"scenario": nom_scenario,
		"titre": str(spec.titre),
		"qualite": qualite,
		"qualite_nom": Rendu.QUALITES[qualite],
		"reglages_f2": {
			"rendu_realiste": bool(g.actif),
			"echelle": float(g.echelle),
			"reflets": bool(g.reflets),
			"feuillage": float(g.feuillage),
			"synchro": bool(g.synchro),
			"distance_details_m": float(v.distance)
		},
		"meteo": str(spec.meteo),
		"heure_virtuelle": _formater_heure_virtuelle(int(spec.minute)),
		"heure_virtuelle_fin": _formater_heure_virtuelle(minute_fin),
		"trames_chauffe": trames_chauffe,
		"duree_chauffe_reelle_s": duree_chauffe_reelle_s,
		"trames_mesurees": indice,
		"duree_reelle_s": duree_reelle_s,
		"fps_moyen": fps_moyen,
		"fps_1_pourcent_bas": fps_1_bas,
		"frame_ms": stats_trame,
		"cpu_process_ms": stats_proc,
		"cpu_physics_ms": stats_phys,
		"rendu": {
			"appels_dessin_moyen": moyenne_entiers(appels_dessin),
			"appels_dessin_max": max_entiers(appels_dessin),
			"primitives_moyen": moyenne_entiers(primitives),
			"primitives_max": max_entiers(primitives),
			"objets_moyen": moyenne_entiers(objets_rendus),
			"objets_max": max_entiers(objets_rendus)
		},
		"memoire": {
			"statique_moyenne_mo": snappedf(float(stats_mem.moyenne), 0.01),
			"statique_max_mo": snappedf(float(stats_mem.max), 0.01),
			"pic_max_mo": snappedf(mem_pic_max_mo, 0.01),
			"video_max_mo": snappedf(mem_video_max_mo, 0.01)
		},
		"scene": {
			"noeuds_max": noeuds_max
		}
	}


func _est_rendu_logiciel(nom_gpu: String) -> bool:
	var n := nom_gpu.strip_edges().to_lower()
	if n.is_empty():
		return true
	for motif in ["llvmpipe", "lavapipe", "swiftshader", "microsoft basic render driver", "software"]:
		if motif in n:
			return true
	return false


func _construire_rapport(
	opts: Dictionary,
	headless: bool,
	demarrage_ms: float,
	orphelins_debut: int,
	orphelins_fin: int,
	resultats: Array,
	info_profil: Dictionary = {"source": "defaut_reproductible", "avertissement": ""}
) -> Dictionary:
	var adaptateur := RenderingServer.get_video_adapter_name()
	var logiciel := not headless and _est_rendu_logiciel(adaptateur)
	var rendu_valide_gpu := not headless and not logiciel
	var taille := root.size
	var avertissements: Array[String] = []
	if headless:
		avertissements.append("Exécution sans affichage (--headless) : mesure uniquement le temps CPU/simulation et la mémoire, PAS les performances GPU ni les appels de dessin réels.")
	elif logiciel:
		avertissements.append("Rendu logiciel ou adaptateur GPU absent (%s) : les mesures de rendu ne représentent pas un GPU matériel." % adaptateur)
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		avertissements.append("Méthode de rendu active (%s) différente de forward_plus." % RenderingServer.get_current_rendering_method())
	if not headless and (taille.x != 1920 or taille.y != 1080):
		avertissements.append("Résolution mesurée %dx%d différente de la cible de référence 1920x1080." % [taille.x, taille.y])
	var avert_profil := str(info_profil.get("avertissement", ""))
	if not avert_profil.is_empty():
		avertissements.append(avert_profil)

	var p95_pire := 0.0
	var mem_pire := 0.0
	var groupes_qualite: Dictionary = {}
	for r in resultats:
		var rp95 := float(r.frame_ms.p95)
		var rmem := float(r.memoire.pic_max_mo)
		p95_pire = maxf(p95_pire, rp95)
		mem_pire = maxf(mem_pire, rmem)
		var qnom := str(r.qualite_nom)
		if not groupes_qualite.has(qnom):
			groupes_qualite[qnom] = {
				"qualite": int(r.qualite),
				"p95": rp95,
				"mem": rmem
			}
		else:
			groupes_qualite[qnom].p95 = maxf(float(groupes_qualite[qnom].p95), rp95)
			groupes_qualite[qnom].mem = maxf(float(groupes_qualite[qnom].mem), rmem)

	var par_qualite: Dictionary = {}
	for qnom in groupes_qualite:
		var gq: Dictionary = groupes_qualite[qnom]
		par_qualite[qnom] = {
			"qualite": int(gq.qualite),
			"fluidite_gpu": _verdict_fluidite(float(gq.p95), headless, rendu_valide_gpu),
			"memoire_pic": "OK" if float(gq.mem) <= float(CIBLES.memoire_pic_max_mo) else "HORS_CIBLE",
			"pire_frame_p95_ms": snappedf(float(gq.p95), 0.001),
			"pic_memoire_mo": snappedf(float(gq.mem), 0.01)
		}

	var verdict_fps := _verdict_fluidite(p95_pire, headless, rendu_valide_gpu)

	return {
		"schema_version": SCHEMA_VERSION,
		"horodatage_utc": Time.get_datetime_string_from_system(true, true),
		"scene": str(opts.scene),
		"environnement": {
			"godot_version": str(Engine.get_version_info().get("string", "")),
			"os": OS.get_name(),
			"display_driver": DisplayServer.get_name(),
			"headless": headless,
			"rendu_valide_gpu": rendu_valide_gpu,
			"rendering_method": RenderingServer.get_current_rendering_method(),
			"gpu_nom": adaptateur,
			"gpu_vendeur": RenderingServer.get_video_adapter_vendor(),
			"gpu_api": RenderingServer.get_video_adapter_api_version(),
			"cpu_nom": OS.get_processor_name(),
			"cpu_coeurs": OS.get_processor_count(),
			"resolution": [taille.x, taille.y],
			"vsync": -1 if headless else int(DisplayServer.window_get_vsync_mode()),
			"engine_max_fps": Engine.max_fps,
			"profil_f2_source": str(info_profil.get("source", "defaut_reproductible"))
		},
		"parametres_protocole": {
			"warmup": int(opts.warmup),
			"chauffe_min_s": CHAUFFE_MIN_S,
			"phase_marche_s": PHASE_MARCHE_S,
			"phase_rotation_s": PHASE_ROTATION_S,
			"frames": int(opts.frames),
			"duree_s": float(opts.duree),
			"qualites": opts.qualites,
			"scenarios": opts.scenarios,
			"rendu_realiste": bool(opts.rendu_realiste),
			"synchro": bool(opts.synchro)
		},
		"demarrage_ms": demarrage_ms,
		"orphelins_debut": orphelins_debut,
		"orphelins_fin": orphelins_fin,
		"cibles_reference": CIBLES,
		"verdict": {
			"demarrage": "OK" if demarrage_ms <= float(CIBLES.demarrage_max_ms) else "HORS_CIBLE",
			"memoire_pic": "OK" if mem_pire <= float(CIBLES.memoire_pic_max_mo) else "HORS_CIBLE",
			"fluidite_gpu": verdict_fps,
			"pire_frame_p95_ms": snappedf(p95_pire, 0.001),
			"pic_memoire_mo": snappedf(mem_pire, 0.01),
			"par_qualite": par_qualite
		},
		"avertissements": avertissements,
		"mesures": resultats
	}


func _ecrire_texte(chemin: String, contenu: String) -> bool:
	var dossier := chemin.get_base_dir()
	if not dossier.is_empty() and dossier != "." and not DirAccess.dir_exists_absolute(dossier):
		DirAccess.make_dir_recursive_absolute(dossier)
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		return false
	fichier.store_string(contenu)
	fichier.close()
	return true


func _afficher_resume(rapport: Dictionary) -> void:
	var env: Dictionary = rapport.environnement
	print("PERF • Rapport écrit | Godot %s | %s | headless=%s | rendu_valide_gpu=%s | démarrage=%.1f ms" % [
		env.godot_version, env.rendering_method, str(env.headless), str(env.rendu_valide_gpu), float(rapport.demarrage_ms)
	])
	for m in rapport.mesures:
		print("PERF • [%s / %s] trames=%d | frame p50=%.2f ms p95=%.2f ms p99=%.2f ms | cpu_proc p95=%s cpu_phys p95=%s | fps_moy=%.1f | draw_max=%d | mem_pic=%.1f Mo" % [
			m.qualite_nom, m.scenario, int(m.trames_mesurees),
			float(m.frame_ms.p50), float(m.frame_ms.p95), float(m.frame_ms.p99),
			_formater_stat_cpu(m.cpu_process_ms, "p95"),
			_formater_stat_cpu(m.cpu_physics_ms, "p95"),
			float(m.fps_moyen), int(m.rendu.appels_dessin_max), float(m.memoire.pic_max_mo)
		])
	for msg in rapport.avertissements:
		print("PERF • AVERTISSEMENT : ", msg)
