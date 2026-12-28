extends SceneTree
## Tutoriel : règles, réglages, puis partie jouée dans la vraie scène d'Akwa avec
## de vrais événements de clavier et de manette.
## godot --headless --fixed-fps 60 --quit-after 6000 --path prototypes/ville_3d --script tutoriel/test_tutoriel.gd -- --verify
## Sans ligne « BILAN TUTORIEL », le test n'est pas allé au bout : c'est un échec.
const Tutoriel = preload("res://tutoriel/tutoriel.gd")
const Reglages = preload("res://tutoriel/reglages.gd")
const Regles = preload("res://tutoriel/regles.gd")
const Schema = preload("res://reglages/schema.gd")
const RIEN := {"pas":0.0,"telephone":false,"carte":false,"rencontre":""}
var passed := 0
var failed := 0
var world
var tuto
var apprises: Array = []
var fins: Array = []
var chemin := "user://vv_tutoriel_essai_%d" % Time.get_ticks_usec()

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func frames(nombre: int) -> void:
	for _i in nombre:
		await physics_frame

func run() -> void:
	regles()
	reglages()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await frames(10)
	# Déjà branché dans le jeu, ou ajouté ici si ce n'est pas encore fait.
	tuto = world.get_node_or_null("Tutoriel")
	print("TUTORIEL BRANCHÉ DANS LE JEU : ","oui" if tuto!=null else "non, ajouté par le test")
	if tuto==null:
		tuto = Tutoriel.new()
		world.add_child(tuto)
		tuto.installer(world)
	var r := Reglages.defaults()
	r.metres = 3
	tuto.regler(r)
	tuto.etape_apprise.connect(func(id): apprises.append(id))
	tuto.termine.connect(func(tout_passe): fins.append(tout_passe))
	# Seuls les passants aux trajets connus restent dans la rue.
	world.residents.limit = 0
	for id in world.residents.cast.keys():
		world.residents._release(id)
	await parcours()
	await lancement()
	await passer()
	await autres_cas()
	if FileAccess.file_exists(chemin):
		DirAccess.remove_absolute(chemin)
	print("BILAN TUTORIEL ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

# --- Sans la scène -----------------------------------------------------------

func vu(changements: Dictionary) -> Dictionary:
	return RIEN.merged(changements,true)

func regles() -> void:
	var g := Regles.new()
	check(g.observer(vu({"carte":true})).is_empty(),"rien n'est retenu avant le début")
	g.commencer()
	check(g.courante()=="marche" and g.rang()==1,"la marche d'abord")
	g.observer(vu({"pas":5.9}))
	check(g.courante()=="marche","5,9 m ne suffisent pas")
	check(g.observer(vu({"pas":.2}))==["marche"] and g.courante()=="telephone","6 m : marche apprise")
	check(g.observer(vu({"carte":true}))==["carte"] and g.courante()=="telephone","carte ouverte en avance : retenue")
	check(g.observer(vu({"telephone":true})).is_empty() and g.suite(),"téléphone sorti : il reste à le ranger")
	check(g.observer(RIEN)==["telephone"] and g.courante()=="rencontre","téléphone rangé, carte déjà vue")
	check(g.observer(vu({"rencontre":"none"})).is_empty() and not g.suite(),"salut dans le vide : rien")
	check(g.observer(vu({"rencontre":"ignored"})).is_empty() and g.suite(),"personne occupée : deuxième phrase")
	check(g.observer(vu({"rencontre":"declined"}))==["rencontre"] and g.courante().is_empty(),"un refus parlé est une rencontre")
	g.commencer()
	check(g.courante()=="marche" and g.parcouru==0.0 and not g.refus,"recommencer efface tout")
	g.actives = ["carte"]
	check(g.courante()=="carte","étapes désactivées sautées")
	g.passer()
	check(g.courante().is_empty() and g.faites.carte==false,"étape passée, pas apprise")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Schema.normaliser(Reglages.schema(),r,{})==r,"réglages F2 par défaut valides")
	check(r.etapes.map(func(e): return e.id)==Regles.ETAPES,"un texte F2 pour chaque étape")
	for faux: Array in [["lancement","parfois"],["bouton","start"],["metres",0],["fin",""],["montrer_personne",1]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))
	r.etapes[0].texte = "  "
	check(not Schema.valider(Reglages.schema(),r).is_empty(),"conseil vide refusé")

# --- Outils ------------------------------------------------------------------

func touche(code: int, presse: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = presse
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func taper(code: int, duree: int = 2) -> void:
	touche(code,true)
	await frames(duree)
	touche(code,false)
	await frames(4)

func bouton(indice: int, duree: int = 2) -> void:
	for presse: bool in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index = indice
		e.pressed = presse
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(duree)

## Place Joël sur son trajet et le joueur à côté de lui.
func rejoindre_joel(z: float) -> void:
	world.pedestrians.par_id.estelle.position.z = -9.0
	var joel: CharacterBody3D = world.pedestrians.par_id.joel
	for etat in world.pedestrians.walker_states:
		if etat.body==joel:
			etat.sign = 1
			etat.pause = 0.0
	joel.position.z = z
	world.actor().global_position = joel.global_position+Vector3(.9,0,0)

# --- Dans la scène -----------------------------------------------------------

func parcours() -> void:
	check(not tuto.regles.en_cours and tuto.memoire.is_empty(),"essai automatique : ni départ seul, ni fichier")
	tuto.memoire = chemin
	tuto.decider()
	check(tuto.regles.en_cours and tuto.regles.courante()=="marche","première partie : les conseils commencent")
	await frames(2)
	check(tuto._calque.visible and not paused and not world.menu_open,"conseil affiché, sans pause ni menu")
	# Un déplacement décidé par le jeu n'est pas de la marche.
	world.actor().global_position.z += 8.0
	await frames(3)
	check(tuto.regles.parcouru==0.0,"être déplacé ne compte pas")
	var temps: float = world.time_elapsed
	touche(KEY_Z,true)
	for _i in 240:
		if "marche" in apprises:
			break
		await frames(1)
	touche(KEY_Z,false)
	await frames(3)
	check(apprises==["marche"] and world.time_elapsed>temps,"Z : quelques pas suffisent, la rue continue")
	await taper(KEY_TAB)
	check(world.phone_open and tuto.regles.suite() and tuto._calque.visible,"TAB : téléphone sorti, le conseil dit de le ranger")
	await taper(KEY_TAB)
	check(not world.phone_open and apprises==["marche","telephone"],"TAB : téléphone rangé, étape apprise")
	await taper(KEY_M)
	check(world.ui.nom_ecran=="Carte" and "carte" in apprises,"M : carte ouverte, étape apprise")
	check(not tuto._calque.visible,"rien par-dessus la carte")
	await taper(KEY_ESCAPE)
	check(world.ui.ecran==null and tuto._calque.visible and tuto.regles.courante()=="rencontre","retour à la rue : reste la rencontre")
	world.actor().global_position = Vector3(6.5,.12,-60)
	await frames(2)
	check(world.pedestrians.nearest(world.actor().global_position,2.2)==null,"personne autour")
	await taper(KEY_G)
	check(not "rencontre" in apprises and not tuto.regles.refus,"G dans le vide : rien ne se passe")
	rejoindre_joel(-22.0)
	await taper(KEY_G)
	check(not "rencontre" in apprises and tuto.regles.refus,"Joël est pressé : le conseil propose de réessayer")
	await frames(180)
	rejoindre_joel(-32.0)
	await taper(KEY_G)
	check(apprises==["marche","telephone","carte","rencontre"],"Joël répond : rencontre apprise")
	check(not tuto.regles.en_cours and fins==[false] and tuto._message==tuto.reglages.fin,"message de fin")
	check(FileAccess.file_exists(chemin),"noté comme vu")

func lancement() -> void:
	tuto.decider()
	check(not tuto.regles.en_cours,"deuxième lancement : pas de conseils")
	tuto.reglages.lancement = "toujours"
	tuto.decider()
	check(tuto.regles.en_cours,"« À chaque lancement » : ils reviennent")
	tuto.passer_tout()
	DirAccess.remove_absolute(chemin)
	tuto.reglages.lancement = "jamais"
	tuto.decider()
	check(not tuto.regles.en_cours,"« Jamais » : rien au lancement")
	await taper(KEY_T,75)
	check(tuto.regles.en_cours and tuto.regles.courante()=="marche","T maintenu : revoir depuis le début")

func passer() -> void:
	await taper(KEY_T)
	check(tuto.regles.courante()=="telephone" and tuto.regles.faites.marche==false,"T : ce conseil est passé")
	await taper(KEY_T,36)
	check(tuto.regles.courante()=="telephone","appui ni court ni long : rien")
	fins.clear()
	await taper(KEY_T,75)
	check(not tuto.regles.en_cours and fins==[true] and FileAccess.file_exists(chemin),"T maintenu : tout est passé, et noté")
	tuto.commencer()
	await bouton(JOY_BUTTON_DPAD_DOWN)
	check(tuto.regles.courante()=="telephone" and tuto.touche("passer")=="Croix bas","manette : la croix passe un conseil")
	Input.action_press("configure_game")
	await frames(3)
	Input.action_release("configure_game")
	check(world.config_editor.visible and not tuto._calque.visible,"F2 ouvert : conseil effacé")
	await taper(KEY_T)
	await taper(KEY_T,75)
	check(tuto.regles.en_cours and tuto.regles.courante()=="telephone","écrire un T dans F2 ne passe rien")
	world.close_config_editor()
	await frames(3)
	check(tuto._calque.visible,"F2 fermé : conseil de retour")

func autres_cas() -> void:
	# Quelqu'un aborde le joueur et reçoit une réponse : c'est aussi une rencontre.
	tuto.commencer()
	apprises.clear()
	world.encounters.history["salut_soir"] = {"minute":1,"outcome":"accepted","speaker":"Joël","owner":world.player_index}
	await frames(2)
	check(apprises==["rencontre"],"répondre à une interpellation compte")
	# Textes et étapes changés dans F2 pendant le tutoriel.
	var r := Reglages.defaults()
	r.etapes[0].actif = false
	r.etapes[1].titre = "Ton téléphone sonne"
	tuto.regler(r)
	await frames(2)
	check(tuto.regles.courante()=="telephone" and tuto.fiche("telephone").titre=="Ton téléphone sonne","F2 : conseil retiré, texte changé en direct")
	touche(KEY_SHIFT,true)
	touche(KEY_SHIFT,false)
	var choix: Dictionary = world.ui.etat.lire("reglages").duplicate()
	check(tuto.touche("marche")=="ZQSD","clavier AZERTY : ZQSD")
	world.ui.etat.definir({"reglages":choix.merged({"clavier":1},true)})
	check(tuto.touche("marche")=="WASD","clavier QWERTY : WASD")
	world.ui.etat.definir({"reglages":choix})
	world.switch_person()
	await frames(3)
	check(tuto.regles.en_cours and tuto.regles.parcouru==0.0,"changer de personnage garde le tutoriel et ne compte pas de pas")
	for e in r.etapes:
		e.actif = false
	tuto.passer_tout()
	tuto.regler(r)
	tuto.commencer()
	check(not tuto.regles.en_cours,"tous les conseils retirés : rien ne démarre")
