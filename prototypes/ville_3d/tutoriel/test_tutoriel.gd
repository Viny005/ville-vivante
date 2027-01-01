extends SceneTree
## Suite complète du module tutoriel de départ sans menu bloquant (T-133).
## Exécution : godot --headless --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd --quit-after 3000

const Schema = preload("res://reglages/schema.gd")
const VV = preload("res://interface/style.gd")
const Editor = preload("res://config_editor.gd")
const Reglages = preload("res://tutoriel/reglages.gd")
const Parcours = preload("res://tutoriel/parcours.gd")
const Affichage = preload("res://tutoriel/affichage.gd")
const Tutoriel = preload("res://tutoriel/tutoriel.gd")

var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ", message)
	else:
		failed += 1
		push_error("ÉCHEC : " + message)

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func _run() -> void:
	_tester_reglages_f2()
	_tester_parcours_pur()
	await _tester_affichage_et_chevauchements()
	await _tester_integration_monde_reel()
	print("BILAN TUTORIEL %d réussis / %d échecs" % [passed, failed])
	quit(1 if failed > 0 else 0)

# --- 1. Réglages F2 et contrat schema.gd ------------------------------------

func _tester_reglages_f2() -> void:
	var defauts: Dictionary = Reglages.defaults()
	var champs: Array = Reglages.schema()
	check(Reglages.CLE == "tutoriel" and not Reglages.TITRE.is_empty(), "identifiant et titre F2 du module tutoriel")
	check(Schema.valider(champs, defauts).is_empty(), "réglages par défaut valides selon schema.gd")
	var norm := Schema.normaliser(champs, defauts, defauts)
	check(Schema.normaliser(champs, defauts, {}) == norm, "normalisation d'un profil vide égale aux valeurs par défaut")
	check(Reglages.coherence(norm).is_empty(), "cohérence des réglages par défaut")

	# Migration : un profil partiel (message manquant ou étape omise) est complété proprement.
	var partiel := {"actif": true, "distance_marche": 6.5, "etapes": [defauts.etapes[0].duplicate(true)]}
	var migre := Schema.normaliser(champs, defauts, partiel)
	check(is_equal_approx(float(migre.distance_marche), 6.5) and migre.etapes.size() == 4 and Reglages.coherence(migre).is_empty(),
		"profil partiel migré avec les 4 étapes requises")

	# Tous les textes utilisateur sont éditables et conservés après normalisation.
	var edite: Dictionary = defauts.duplicate(true)
	edite.libelle_passer = "Ignorer l'aide"
	edite.libelle_rejouer = "Recommencer l'aide"
	edite.message_termine = "C'est bon, bonne balade à Akwa."
	edite.message_passe = "Aide masquée."
	edite.etapes[2].titre = "Plan du quartier"
	edite.etapes[2].consigne = "Appuie sur M pour voir les rues."
	edite.etapes[2].aide_clavier = "M"
	edite.etapes[2].aide_manette = "Select"
	edite.etapes[2].confirmation = "Carte repérée."
	check(Schema.valider(champs, edite).is_empty() and Reglages.coherence(Schema.normaliser(champs, defauts, edite)).is_empty(),
		"personnalisation complète des textes F2 acceptée")

	# Rejets de valeurs hors limites ou invalides.
	var cas_invalides := [
		["distance trop courte", func(d): d.distance_marche = 0.2],
		["distance trop grande", func(d): d.distance_marche = 50.0],
		["délai validation nul", func(d): d.delai_validation = 0.0],
		["délai fin trop long", func(d): d.delai_fin = 12.0],
		["libellé passer vide", func(d): d.libelle_passer = "   "],
		["message fin avec saut de ligne", func(d): d.message_termine = "Ligne 1\nLigne 2"],
		["titre d'étape vide", func(d): d.etapes[0].titre = ""],
		["consigne d'étape vide", func(d): d.etapes[1].consigne = "   "],
		["aide clavier vide", func(d): d.etapes[2].aide_clavier = ""],
		["aide manette vide", func(d): d.etapes[3].aide_manette = ""],
		["confirmation vide", func(d): d.etapes[3].confirmation = ""],
		["nombre d'étapes insuffisant", func(d): d.etapes.remove_at(3)],
		["identifiant d'étape en double", func(d): d.etapes[1].id = "marche"],
	]
	for cas in cas_invalides:
		var cand: Dictionary = defauts.duplicate(true)
		cas[1].call(cand)
		check(not Schema.valider(champs, cand).is_empty(), "F2 refuse : " + str(cas[0]))

	# Chemin précis d'une faute dans la liste des étapes.
	var chemin_faute: Array = []
	var fautif: Dictionary = defauts.duplicate(true)
	fautif.etapes[2].consigne = ""
	var msg_faute := Schema.valider(champs, fautif, chemin_faute)
	check(not msg_faute.is_empty() and chemin_faute == ["etapes", "carte", "consigne"],
		"la validation désigne le champ exact de l'étape fautive")

	# Cohérence : deux étapes avec le même titre ou une étape requise manquante.
	var dup_titre: Dictionary = defauts.duplicate(true)
	dup_titre.etapes[1].titre = "  PRENDRE LA RUE "
	check(not Reglages.coherence(Schema.normaliser(champs, defauts, dup_titre)).is_empty(),
		"cohérence F2 refuse deux titres d'étapes identiques")
	var id_inconnu: Dictionary = defauts.duplicate(true)
	id_inconnu.etapes[3].id = "autre"
	check(not Reglages.coherence(id_inconnu).is_empty(), "cohérence F2 refuse un identifiant hors contrat")

	# Compatibilité réelle avec le générateur de page F2 (config_editor.gd).
	var editeur := Editor.new()
	root.add_child(editeur)
	var conteneur := VBoxContainer.new()
	editeur.add_child(conteneur)
	var lecteur: Callable = editeur._champs(conteneur, champs, norm)
	var relu: Dictionary = Schema.normaliser(champs, defauts, lecteur.call())
	check(relu == norm, "l'atelier F2 construit et relit la page tutoriel sans écart")
	editeur.free()

# --- 2. Machine d'états pure (parcours.gd) ----------------------------------

func _tester_parcours_pur() -> void:
	var p := Parcours.new()
	var signaux := {"etapes": [], "termine": 0, "passe": 0, "rejoue": 0}
	p.etape_terminee.connect(func(id): signaux.etapes.append(id))
	p.tutoriel_termine.connect(func(): signaux.termine += 1)
	p.tutoriel_passe.connect(func(): signaux.passe += 1)
	p.tutoriel_rejoue.connect(func(): signaux.rejoue += 1)

	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "marche", "démarre sur l'étape marche")
	check(p.doit_afficher_bandeau(), "bandeau visible dès le départ quand actif")

	# Changement de personnage ou téléportation ne valide pas la marche.
	p.observer_position(Vector3(6.5, 0.12, 0.0), 0)
	p.observer_position(Vector3(-6.5, 0.12, -9.0), 1)   # changement de personnage
	p.observer_position(Vector3(-6.5, 0.12, 12.0), 1)   # téléportation > SAUT_MAX_TRAME
	check(is_equal_approx(p.distance_parcourue, 0.0) and not p.acquis.marche,
		"changement de personnage et téléportation non comptés comme marche")

	# Marche réelle progressive sur 4 m.
	var z := 12.0
	for _i in 4:
		z += 1.0
		p.observer_position(Vector3(-6.5, 0.12, z), 1)
	check(p.acquis.marche and p.etat == Parcours.ETAT_TRANSITION and signaux.etapes == ["marche"],
		"marche validée après la distance F2 avec confirmation brève")
	p.tick(1.0)
	check(p.etat == Parcours.ETAT_TRANSITION, "confirmation maintenue pendant delai_validation")
	p.tick(1.0)
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "telephone",
		"passage automatique à l'étape téléphone")

	# Étape téléphone.
	p.signaler_telephone()
	check(p.acquis.telephone and p.etat == Parcours.ETAT_TRANSITION, "téléphone validé en jouant")
	p.tick(2.0)
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "carte", "passage automatique à l'étape carte")

	# Étape carte.
	p.signaler_carte()
	check(p.acquis.carte and p.etat == Parcours.ETAT_TRANSITION, "carte validée en jouant")
	p.tick(2.0)
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "rencontre",
		"passage automatique à la première rencontre")

	# Étape première rencontre -> fin du tutoriel.
	p.signaler_rencontre()
	check(p.acquis.rencontre and p.etat == Parcours.ETAT_TRANSITION, "première rencontre validée")
	p.tick(2.0)
	check(p.etat == Parcours.ETAT_TERMINE and signaux.termine == 1 and p.doit_afficher_bandeau(),
		"tutoriel terminé après les 4 étapes, message final visible")
	p.tick(4.0)
	check(p.etat == Parcours.ETAT_TERMINE and not p.doit_afficher_bandeau(),
		"message final disparaît après delai_fin")

	# Rejouer depuis l'état terminé.
	p.rejouer()
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "marche" and p.nombre_acquis() == 0 and signaux.rejoue == 1,
		"rejouable depuis l'état terminé")

	# Apprentissage libre hors ordre : téléphone + carte faits pendant l'étape marche.
	p.signaler_carte()
	p.signaler_telephone()
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "marche" and p.acquis.carte and p.acquis.telephone,
		"actions faites en avance mémorisées sans interrompre l'étape en cours")
	p.signaler_marche(4.5)
	p.tick(2.0)
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "rencontre",
		"les étapes déjà apprises ne sont pas redemandées")

	# Passable à tout moment.
	check(p.passer() and p.etat == Parcours.ETAT_PASSE and signaux.passe == 1 and p.doit_afficher_bandeau(),
		"tutoriel passable en cours de route")
	check(not p.passer(), "passer deux fois ne réémet pas d'état")
	p.tick(4.0)
	check(not p.doit_afficher_bandeau(), "message après passage s'efface après delai_fin")

	# Rejouable après avoir été passé.
	p.rejouer()
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "marche" and signaux.rejoue == 2,
		"rejouable après avoir été passé")

	# Application à chaud des réglages F2 sans perdre l'avancement.
	p.signaler_marche(2.5)
	var perso := Reglages.defaults()
	perso.distance_marche = 2.0
	perso.etapes[1].titre = "Mon téléphone"
	perso.etapes[1].consigne = "Texte F2 personnalisé."
	perso.etapes[1].aide_clavier = "T"
	perso.etapes[1].aide_manette = "Y"
	p.regler(perso)
	check(p.acquis.marche and p.etat == Parcours.ETAT_TRANSITION,
		"baisser distance_marche dans F2 valide immédiatement une marche déjà suffisante")
	p.tick(2.0)
	var aff_clavier := p.donnees_affichage(false, false)
	var aff_manette := p.donnees_affichage(true, false)
	check(aff_clavier.titre == "Mon téléphone" and aff_clavier.texte == "Texte F2 personnalisé." and aff_clavier.touche == "T",
		"textes clavier modifiés dans F2 visibles aussitôt")
	check(aff_manette.touche == "Y", "texte manette modifié dans F2 visible aussitôt")

	# Désactivation et réactivation F2 : l'avancement est conservé.
	var desactive := perso.duplicate(true)
	desactive.actif = false
	p.regler(desactive)
	check(p.etat == Parcours.ETAT_INACTIF and not p.doit_afficher_bandeau(), "désactivation F2 masque les conseils")
	p.regler(perso)
	check(p.etat == Parcours.ETAT_ACTIF and p.id_etape_courante() == "telephone" and p.acquis.marche,
		"réactivation F2 reprend à l'étape suivante sans perdre les acquis")

	# Adaptation QWERTY sur le libellé par défaut de marche.
	var p_qwerty := Parcours.new()
	check(p_qwerty.donnees_affichage(false, false).touche == "ZQSD / WASD" and p_qwerty.donnees_affichage(false, true).touche == "WASD / ZQSD",
		"libellé de marche adapté AZERTY / QWERTY")

	# Sérialisation / restauration JSON.
	var snap := p.instantane()
	var json_str := JSON.stringify(snap)
	var relu_json: Variant = JSON.parse_string(json_str)
	var p2 := Parcours.new(perso)
	check(p2.restaurer(relu_json) and p2.etat == p.etat and p2.index == p.index and p2.acquis == p.acquis,
		"instantané JSON restauré à l'identique")
	check(not p2.restaurer("invalide") and not p2.restaurer({"etat": "inconnu"}),
		"restauration rejette les données corrompues")

# --- 3. Affichage non bloquant et sans chevauchement HUD --------------------

func _tester_affichage_et_chevauchements() -> void:
	var p := Parcours.new()
	var aff := Affichage.new()
	root.add_child(aff)
	await process_frame
	check(aff.mouse_filter == Control.MOUSE_FILTER_IGNORE and aff.focus_mode == Control.FOCUS_NONE,
		"bandeau tutoriel non bloquant (mouse_filter IGNORE, aucun focus)")
	check(not paused, "le bandeau ne met jamais l'arbre en pause")

	var echelle_memo := VV.echelle_texte
	var contraste_memo := VV.contraste_fort
	var sans_collision := true
	for resolution in [Vector2(1280, 720), Vector2(1920, 1080)]:
		aff.size = resolution
		for echelle in [1.0, 1.2, 1.4]:
			VV.echelle_texte = echelle
			for contraste in [false, true]:
				VV.contraste_fort = contraste
				aff.actualiser(p.donnees_affichage(false, false), false)
				await process_frame
				var r := aff.rect_occupe()
				var mini_carte := Rect2(34.0, resolution.y - 290.0 - 112.0, 430.0, 290.0)
				var sous_titres := Rect2(resolution.x * 0.5 - 490.0, resolution.y - 160.0, 980.0, 140.0)
				var notif_appel := Rect2(resolution.x - 280.0, resolution.y - 80.0, 260.0, 52.0)
				var objectif := Rect2(resolution.x - 420.0, 40.0, 380.0, 100.0)
				if r.size.x <= 0.0 or r.size.y <= 0.0 or r.end.x > resolution.x or r.end.y > resolution.y:
					sans_collision = false
				if r.intersects(mini_carte) or r.intersects(sous_titres) or r.intersects(notif_appel) or r.intersects(objectif):
					sans_collision = false
	VV.echelle_texte = echelle_memo
	VV.contraste_fort = contraste_memo
	check(sans_collision, "aucun chevauchement avec mini-carte, sous-titres, notification d'appel ni objectif (720p/1080p, échelles 1.0–1.4)")

	# Masquage propre quand un menu est ouvert.
	aff.actualiser(p.donnees_affichage(false, false), true)
	check(not aff.visible and aff.rect_occupe() == Rect2(), "bandeau masqué proprement quand un menu plein cadre est ouvert")
	aff.queue_free()
	await process_frame

# --- 4. Intégration réelle dans la scène main.tscn (Akwa) -------------------

func _tester_integration_monde_reel() -> void:
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await frames(8)

	var tuto := Tutoriel.new()
	world.add_child(tuto)
	await process_frame

	check(InputMap.has_action(Tutoriel.ACTION_PASSER) and InputMap.has_action(Tutoriel.ACTION_REJOUER),
		"actions clavier/manette du tutoriel enregistrées dans InputMap")
	check(InputMap.has_action("walk_forward") and InputMap.has_action("phone") and InputMap.has_action("greet") and InputMap.has_action("configure_game"),
		"aucune commande existante de world.gd écrasée")
	check(tuto.est_visible() and not paused and not world.menu_open,
		"tutoriel visible dans Akwa sans bloquer ni figer le jeu")

	# Changement de personnage (C) ne doit pas valider la marche.
	tuto.observer_monde(world, 0.016)
	world.switch_person()
	await frames(2)
	tuto.observer_monde(world, 0.016)
	check(not tuto.parcours.acquis.marche and tuto.etape_courante().id == "marche",
		"changer de personnage dans Akwa ne valide pas faussement la marche")

	# Revenir au protagoniste 0 et marcher réellement dans la rue.
	world.switch_person()
	world.switch_person()
	await frames(2)
	tuto.observer_monde(world, 0.016)
	var depart: Vector3 = world.actor().global_position
	Input.action_press("walk_forward")
	for _i in 90:
		await physics_frame
		tuto.observer_monde(world, 1.0 / 60.0)
		if tuto.parcours.acquis.marche:
			break
	Input.action_release("walk_forward")
	var deplacement := Vector2(world.actor().global_position.x - depart.x, world.actor().global_position.z - depart.z).length()
	check(deplacement >= 3.8 and tuto.parcours.acquis.marche,
		"marche réelle dans Akwa libre et détectée automatiquement (%.1f m)" % deplacement)

	# Laisser passer la transition vers le téléphone.
	tuto.observer_monde(world, 2.0)
	check(tuto.etape_courante().id == "telephone", "étape suivante : téléphone")

	# Ouvrir le téléphone en jouant (TAB) sans pause.
	Input.action_press("phone")
	await frames(2)
	Input.action_release("phone")
	tuto.observer_monde(world, 0.016)
	check(world.phone_open and not paused and tuto.parcours.acquis.telephone,
		"ouverture réelle du téléphone détectée sans pause")
	Input.action_press("phone")
	await frames(2)
	Input.action_release("phone")
	tuto.observer_monde(world, 2.0)
	check(tuto.etape_courante().id == "carte", "étape suivante : carte")

	# Ouvrir la carte (M) : le bandeau se masque pour laisser l'écran Carte propre, et l'étape se valide.
	var ev_m := InputEventKey.new()
	ev_m.keycode = KEY_M
	ev_m.pressed = true
	world._unhandled_input(ev_m)
	await frames(2)
	tuto.observer_monde(world, 0.016)
	check(world.ui.nom_ecran == "Carte" and not tuto.est_visible() and tuto.parcours.acquis.carte,
		"carte ouverte : bandeau masqué proprement et étape carte validée")
	var ev_esc := InputEventKey.new()
	ev_esc.keycode = KEY_ESCAPE
	ev_esc.pressed = true
	world._unhandled_input(ev_esc)
	await frames(2)
	tuto.observer_monde(world, 2.0)
	check(world.ui.ecran == null and tuto.est_visible() and tuto.etape_courante().id == "rencontre",
		"retour à la rue : bandeau réapparaît sur la première rencontre")

	# L'ouverture de F2 masque aussi le bandeau sans perdre l'avancement.
	world.toggle_config_editor()
	await frames(2)
	tuto.observer_monde(world, 0.016)
	check(world.config_editor.visible and not tuto.est_visible(), "F2 ouvert : bandeau tutoriel masqué")
	world.close_config_editor()
	await frames(2)
	tuto.observer_monde(world, 0.016)
	check(tuto.est_visible() and tuto.etape_courante().id == "rencontre",
		"F2 fermé : bandeau tutoriel rétabli sur la même étape")

	# Bruit ambiant d'habitant (social_time <= 0.5 s) ne doit pas valider la rencontre.
	world.social_reply = "Quelqu'un parle au loin"
	world.social_time = 0.5
	tuto.observer_monde(world, 0.016)
	check(not tuto.parcours.acquis.rencontre, "bruit ambiant de rue ignoré par l'étape rencontre")

	# Placer le personnage près d'un passant et saluer réellement avec G.
	var passant: CharacterBody3D = world.pedestrians.people[0]
	world.actor().global_position = passant.global_position + Vector3(0.0, 0.0, 1.2)
	world.social_time = 0.0
	world.social_reply = ""
	tuto.observer_monde(world, 0.016)
	Input.action_press("greet")
	await frames(2)
	Input.action_release("greet")
	tuto.observer_monde(world, 0.016)
	check(not world.social_reply.is_empty() and tuto.parcours.acquis.rencontre,
		"salut réel d'un passant (G) valide la première rencontre")
	tuto.observer_monde(world, 2.0)
	check(tuto.etat_courant() == Parcours.ETAT_TERMINE, "parcours complet validé dans Akwa")

	# Rejouer via touche F9 puis passer et rejouer à la manette.
	var ev_f9 := InputEventKey.new()
	ev_f9.keycode = KEY_F9
	ev_f9.pressed = true
	check(tuto.traiter_entree(ev_f9) and tuto.etat_courant() == Parcours.ETAT_ACTIF and tuto.etape_courante().id == "marche",
		"rejouer au clavier (F9) relance le parcours depuis le début")

	# Bascule affichage manette puis passer (croix gauche) et rejouer (croix bas).
	var ev_pad_a := InputEventJoypadButton.new()
	ev_pad_a.button_index = JOY_BUTTON_A
	ev_pad_a.pressed = true
	tuto.traiter_entree(ev_pad_a)
	check(tuto.mode_manette and tuto.affichage.donnees.touche == "Stick gauche",
		"passage automatique à l'affichage manette")

	var ev_pad_skip := InputEventJoypadButton.new()
	ev_pad_skip.button_index = JOY_BUTTON_DPAD_LEFT
	ev_pad_skip.pressed = true
	check(tuto.traiter_entree(ev_pad_skip) and tuto.etat_courant() == Parcours.ETAT_PASSE,
		"passer le tutoriel à la manette")

	var ev_pad_replay := InputEventJoypadButton.new()
	ev_pad_replay.button_index = JOY_BUTTON_DPAD_DOWN
	ev_pad_replay.pressed = true
	check(tuto.traiter_entree(ev_pad_replay) and tuto.etat_courant() == Parcours.ETAT_ACTIF,
		"rejouer le tutoriel à la manette")

	# Modification F2 en direct reflétée dans le bandeau actif.
	var custom := Reglages.defaults()
	custom.etapes[0].titre = "Marcher sur l'avenue"
	custom.etapes[0].consigne = "Avance librement dans Akwa."
	tuto.regler(custom)
	check(tuto.affichage.donnees.titre == "Marcher sur l'avenue" and tuto.affichage.donnees.texte == "Avance librement dans Akwa.",
		"modification F2 appliquée en direct dans la scène réelle")

	# Nettoyage de l'état d'entrée.
	world.queue_free()
	await process_frame
