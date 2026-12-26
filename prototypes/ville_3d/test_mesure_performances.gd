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

	# 2b. Filtrage des relevés CPU renouvelés et statut « non mesuré ».
	var brut_chargement: Array[float] = [10262.346, 10262.346, 11.689, 11.689, 11.689, 14.840, 14.840]
	var filtres := Mesure.filtrer_releves_renouveles(brut_chargement, 10262.346)
	check(filtres.size() == 2 and is_equal_approx(filtres[0], 11.689) and is_equal_approx(filtres[1], 14.840),
		"filtrage CPU écarte la valeur de chargement initiale et ne garde que les relevés renouvelés")

	var cpu_zero := Mesure.calculer_statistiques_cpu([] as Array[float])
	var cpu_un := Mesure.calculer_statistiques_cpu([11.689] as Array[float])
	var cpu_deux := Mesure.calculer_statistiques_cpu(filtres)
	check(int(cpu_zero.echantillons) == 0 and str(cpu_zero.p50) == Mesure.NON_MESURE and str(cpu_zero.p95) == Mesure.NON_MESURE
		and int(cpu_un.echantillons) == 1 and str(cpu_un.p50) == Mesure.NON_MESURE and str(cpu_un.p95) == Mesure.NON_MESURE and str(cpu_un.p99) == Mesure.NON_MESURE,
		"moins de 2 relevés CPU renouvelés produisent « non mesuré » au lieu d'un percentile")
	check(int(cpu_deux.echantillons) == 2 and float(cpu_deux.min) <= float(cpu_deux.p50)
		and float(cpu_deux.p50) <= float(cpu_deux.p95) and float(cpu_deux.p95) <= float(cpu_deux.max)
		and float(cpu_deux.max) < 100.0,
		"à partir de 2 relevés CPU renouvelés, les percentiles sont calculés sans valeur de chargement")

	# 3. Exécution réelle de mesure_performances.gd sur la scène principale.
	var base := ProjectSettings.globalize_path("res://")
	var tag := str(Time.get_ticks_usec())
	var json_path := base.path_join(".tmp_perf_%s.json" % tag)
	var csv_path := base.path_join(".tmp_perf_%s.csv" % tag)
	var sortie: Array = []

	# Rejet d'un argument invalide (code retour 2).
	var code_err := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", base, "--script", "mesure_performances.gd", "--quit-after", "600",
		"--", "--verify", "--scenarios=inconnu"
	], sortie, true)
	check(code_err == 2, "exécution CLI avec scénario inconnu retourne le code 2")

	# Exécution réelle des 4 scénarios avec --duree=3 : vérifie chauffe >= 1,5 s,
	# relevés CPU renouvelés uniquement, absence de temps CPU de chargement et cohérence CSV.
	sortie.clear()
	var code := OS.execute(OS.get_executable_path(), [
		"--headless", "--path", base, "--script", "mesure_performances.gd", "--quit-after", "3000",
		"--", "--verify", "--warmup=2", "--duree=3",
		"--out=" + json_path, "--csv=" + csv_path
	], sortie, true)
	check(code == 0, "exécution réelle des 4 scénarios réussie (code 0)")
	var texte_sortie := "\n".join(sortie)
	check(not ("SCRIPT ERROR:" in texte_sortie), "aucune erreur GDScript lors de la mesure")
	check(FileAccess.file_exists(json_path) and FileAccess.file_exists(csv_path),
		"fichiers JSON et CSV générés sur disque")

	var total_trames := 0
	var total_proc_ech := 0
	var total_phys_ech := 0
	if FileAccess.file_exists(json_path):
		var texte := FileAccess.get_file_as_string(json_path)
		var donnees: Variant = JSON.parse_string(texte)
		check(donnees is Dictionary, "rapport JSON lisible")
		if donnees is Dictionary:
			check(int(donnees.get("schema_version", 0)) == Mesure.SCHEMA_VERSION, "version de schéma conforme")
			var demarrage_ms := float(donnees.get("demarrage_ms", 0.0))
			check(demarrage_ms > 0.0, "temps de démarrage mesuré > 0 ms")
			var env: Dictionary = donnees.get("environnement", {})
			var verdict: Dictionary = donnees.get("verdict", {})
			check(bool(env.get("headless", false)) and not bool(env.get("rendu_valide_gpu", true))
				and str(verdict.get("fluidite_gpu", "")) == "NON_MESURE_HEADLESS",
				"mode headless déclaré honnêtement (rendu_valide_gpu=false, NON_MESURE_HEADLESS)")
			var mesures: Array = donnees.get("mesures", [])
			check(mesures.size() == 4, "4 scénarios mesurés dans le rapport")
			var coherent := mesures.size() == 4
			var chauffe_ok := mesures.size() == 4
			var cpu_renouveles_ok := mesures.size() == 4
			var sans_chargement := mesures.size() == 4
			for m in mesures:
				var f: Dictionary = m.frame_ms
				var proc: Dictionary = m.cpu_process_ms
				var phys: Dictionary = m.cpu_physics_ms
				var tm := int(m.trames_mesurees)
				total_trames += tm
				total_proc_ech += int(proc.echantillons)
				total_phys_ech += int(phys.echantillons)

				coherent = coherent and tm >= 10
				coherent = coherent and float(f.min) <= float(f.p50) + 0.002
				coherent = coherent and float(f.p50) <= float(f.p95) + 0.002
				coherent = coherent and float(f.p95) <= float(f.p99) + 0.002
				coherent = coherent and float(f.p99) <= float(f.max) + 0.002
				coherent = coherent and float(m.memoire.pic_max_mo) > 0.0

				chauffe_ok = chauffe_ok and float(m.get("duree_chauffe_reelle_s", 0.0)) >= Mesure.CHAUFFE_MIN_S

				cpu_renouveles_ok = cpu_renouveles_ok \
					and int(proc.echantillons) >= Mesure.ECHANTILLONS_CPU_MIN \
					and int(phys.echantillons) >= Mesure.ECHANTILLONS_CPU_MIN \
					and not (proc.p95 is String) and not (phys.p95 is String) \
					and float(proc.min) <= float(proc.p50) + 0.002 \
					and float(proc.p50) <= float(proc.p95) + 0.002 \
					and float(proc.p95) <= float(proc.max) + 0.002 \
					and float(phys.min) <= float(phys.p50) + 0.002 \
					and float(phys.p50) <= float(phys.p95) + 0.002 \
					and float(phys.p95) <= float(phys.max) + 0.002
				if float(m.duree_reelle_s) < float(tm) * 0.5:
					cpu_renouveles_ok = cpu_renouveles_ok \
						and int(proc.echantillons) < tm \
						and int(phys.echantillons) < tm

				# Un temps CPU issu du chargement (plusieurs secondes, proche de demarrage_ms
				# et très supérieur aux trames mesurées) doit faire échouer ce contrôle.
				var borne_cpu := maxf(float(f.max) * 3.0, 250.0)
				if not (proc.max is String) and not (phys.max is String):
					sans_chargement = sans_chargement \
						and float(proc.max) < borne_cpu \
						and float(phys.max) < borne_cpu \
						and float(proc.max) < demarrage_ms * 0.5 \
						and float(phys.max) < demarrage_ms * 0.5
				else:
					sans_chargement = false
			check(coherent, "percentiles monotones et mémoire positive pour chaque scénario")
			check(chauffe_ok, "chaque scénario chauffe au moins 1,5 s réelle en plus de --warmup")
			check(cpu_renouveles_ok, "--duree=3 produit au moins 2 relevés CPU renouvelés (sans doublons par trame)")
			check(sans_chargement, "aucun temps CPU de chargement n'entre dans le rapport (cpu_process_ms et cpu_physics_ms)")

	if FileAccess.file_exists(csv_path):
		var lignes := FileAccess.get_file_as_string(csv_path).strip_edges().split("\n")
		var nb_proc_csv := 0
		var nb_phys_csv := 0
		for i in range(1, lignes.size()):
			var cols := lignes[i].split(",")
			if cols.size() >= 6:
				if not cols[4].is_empty():
					nb_proc_csv += 1
				if not cols[5].is_empty():
					nb_phys_csv += 1
		check(lignes.size() == 1 + total_trames, "CSV contient l'en-tête + %d trames mesurées" % total_trames)
		check(nb_proc_csv == total_proc_ech and nb_phys_csv == total_phys_ech,
			"CSV ne consigne que les relevés CPU renouvelés (compte identique au JSON)")

	_supprimer_si_existe(json_path)
	_supprimer_si_existe(csv_path)

	print("BILAN PERF ", passed, " réussis / ", failed, " échecs")
	quit(1 if failed > 0 else 0)
