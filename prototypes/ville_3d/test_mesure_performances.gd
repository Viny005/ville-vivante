extends SceneTree
## Contrôles du protocole de mesure des performances (mesure_performances.gd).
const Mesure = preload("res://mesure_performances.gd")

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


func _supprimer_si_existe(chemin: String) -> void:
	if FileAccess.file_exists(chemin):
		DirAccess.remove_absolute(chemin)


func run() -> void:
	# 1. Analyse des arguments en ligne de commande.
	var defaut := Mesure.parser_arguments(PackedStringArray(["--verify"]))
	check(str(defaut.erreur).is_empty() and defaut.verify and defaut.qualites == [1] and defaut.scenarios == Mesure.SCENARIOS_ORDRE,
		"options par défaut valides (qualité Moyenne, 4 scénarios)")

	var perso := Mesure.parser_arguments(PackedStringArray([
		"--verify", "--warmup=2", "--frames=10", "--qualites=0,2",
		"--scenarios=jour_clair,nuit_orage", "--rendu-realiste=non", "--synchro=oui",
		"--out=test.json", "--csv=test.csv"
	]))
	check(str(perso.erreur).is_empty() and perso.warmup == 2 and perso.frames == 10
		and perso.qualites == [0, 2] and perso.scenarios == ["jour_clair", "nuit_orage"]
		and not perso.rendu_realiste and perso.synchro and perso.out == "test.json" and perso.csv == "test.csv",
		"options personnalisées reconnues")

	var invalides := [
		PackedStringArray(["--frames=0"]),
		PackedStringArray(["--warmup=-1"]),
		PackedStringArray(["--qualites=5"]),
		PackedStringArray(["--qualites=1,1"]),
		PackedStringArray(["--scenarios=inexistant"]),
		PackedStringArray(["--scenarios=jour_clair,jour_clair"]),
		PackedStringArray(["--rendu-realiste=peut-etre"]),
		PackedStringArray(["--option-inconnue"])
	]
	var nb_refus := 0
	for args in invalides:
		if not str(Mesure.parser_arguments(args).erreur).is_empty():
			nb_refus += 1
	check(nb_refus == invalides.size(), "%d arguments invalides rejetés" % invalides.size())

	# 2. Statistiques et percentiles.
	var serie: Array[float] = [10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0]
	var stats := Mesure.calculer_statistiques(serie)
	check(stats.echantillons == 10 and is_equal_approx(float(stats.min), 10.0)
		and is_equal_approx(float(stats.max), 100.0) and is_equal_approx(float(stats.moyenne), 55.0)
		and is_equal_approx(float(stats.p50), 55.0) and float(stats.p95) >= 95.0 and float(stats.p99) >= float(stats.p95),
		"statistiques et percentiles exacts sur une série connue")

	var vide := Mesure.calculer_statistiques([] as Array[float])
	check(vide.echantillons == 0 and is_equal_approx(float(vide.moyenne), 0.0), "série vide gérée sans erreur")

	# 3. Exécution réelle de mesure_performances.gd sur la scène principale.
	var base := ProjectSettings.globalize_path("res://")
	var tag := str(Time.get_ticks_usec())
	var json_path := base.path_join(".tmp_perf_%s.json" % tag)
	var csv_path := base.path_join(".tmp_perf_%s.csv" % tag)
	var sortie: Array = []

	# Rejet d'un argument invalide (code retour 2).
	var code_err := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", base, "--script", "mesure_performances.gd",
		"--", "--verify", "--scenarios=inconnu"
	], sortie, true)
	check(code_err == 2, "exécution CLI avec scénario inconnu retourne le code 2")

	# Exécution complète courte des 4 scénarios en mode headless.
	sortie.clear()
	var code := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", base, "--script", "mesure_performances.gd",
		"--", "--verify", "--warmup=2", "--frames=6",
		"--out=" + json_path, "--csv=" + csv_path
	], sortie, true)
	check(code == 0, "exécution réelle des 4 scénarios réussie (code 0)")
	var texte_sortie := "\n".join(sortie)
	check(not ("SCRIPT ERROR:" in texte_sortie), "aucune erreur GDScript lors de la mesure")
	check(FileAccess.file_exists(json_path) and FileAccess.file_exists(csv_path),
		"fichiers JSON et CSV générés sur disque")

	if FileAccess.file_exists(json_path):
		var texte := FileAccess.get_file_as_string(json_path)
		var donnees: Variant = JSON.parse_string(texte)
		check(donnees is Dictionary, "rapport JSON lisible")
		if donnees is Dictionary:
			check(int(donnees.get("schema_version", 0)) == Mesure.SCHEMA_VERSION, "version de schéma conforme")
			check(float(donnees.get("demarrage_ms", 0.0)) > 0.0, "temps de démarrage mesuré > 0 ms")
			var env: Dictionary = donnees.get("environnement", {})
			var verdict: Dictionary = donnees.get("verdict", {})
			check(bool(env.get("headless", false)) and not bool(env.get("rendu_valide_gpu", true))
				and str(verdict.get("fluidite_gpu", "")) == "NON_MESURE_HEADLESS",
				"mode headless déclaré honnêtement (rendu_valide_gpu=false, NON_MESURE_HEADLESS)")
			var mesures: Array = donnees.get("mesures", [])
			check(mesures.size() == 4, "4 scénarios mesurés dans le rapport")
			var coherent := mesures.size() == 4
			for m in mesures:
				var f: Dictionary = m.frame_ms
				coherent = coherent and int(m.trames_mesurees) == 6
				coherent = coherent and float(f.min) <= float(f.p50) + 0.002
				coherent = coherent and float(f.p50) <= float(f.p95) + 0.002
				coherent = coherent and float(f.p95) <= float(f.p99) + 0.002
				coherent = coherent and float(f.p99) <= float(f.max) + 0.002
				coherent = coherent and float(m.memoire.pic_max_mo) > 0.0
			check(coherent, "percentiles monotones et mémoire positive pour chaque scénario")

	if FileAccess.file_exists(csv_path):
		var lignes := FileAccess.get_file_as_string(csv_path).strip_edges().split("\n")
		check(lignes.size() == 1 + 4 * 6, "CSV contient l'en-tête + 24 trames mesurées")

	_supprimer_si_existe(json_path)
	_supprimer_si_existe(csv_path)

	print("BILAN PERF ", passed, " réussis / ", failed, " échecs")
	quit(1 if failed > 0 else 0)
