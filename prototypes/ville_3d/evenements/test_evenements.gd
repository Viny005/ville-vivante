extends SceneTree
## Événements de quartier à graine fixe : règles, réglages, puis mise en scène dans Akwa.
## godot --headless --fixed-fps 60 --quit-after 30000 --path prototypes/ville_3d --script evenements/test_evenements.gd -- --verify
## Sans ligne « BILAN EVENEMENTS », le test n'est pas allé au bout : c'est un échec.
const Evenements = preload("res://evenements/evenements.gd")
const Reglages = preload("res://evenements/reglages.gd")
const Regles = preload("res://evenements/regles.gd")
const Schema = preload("res://reglages/schema.gd")
const Conditions = preload("res://city_conditions.gd")
const PAS := 1.0/60.0
const IDS := ["match_rue","soir_match","fete","marche"]
## Joueur à une vingtaine de mètres : les gens doivent arriver à pied.
const POINTS := {"terrain":Vector3(2,0,-42.25),"snack_du_coin":Vector3(7,0,-37),"cafe":Vector3(7,0,57),
	"cour_fete":Vector3(-8,0,60),"marche":Vector3(-7,0,11)}
var passed := 0
var failed := 0
var pluie := 0.0
var world
var ev
var conditions
var vus: Array = []

func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("OK • ",message)
	else:
		failed += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	calendrier()
	match_du_soir()
	reglages()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	# Seul le décor sert ici : le monde ne tourne pas, ce test fixe l'heure et la pluie.
	world.set_physics_process(false)
	conditions = Conditions.new()
	ev = Evenements.new()
	world.add_child(ev)
	ev.installer(conditions,func(_minute): return pluie)
	ev.but_vu.connect(func(lieu,camp): vus.append([lieu,camp]))
	await soir()
	await terrain()
	await arrivees()
	print("BILAN EVENEMENTS ",passed," réussis / ",failed," échecs")
	quit(1 if failed>0 else 0)

## Réglages de test : tout a lieu chaque jour, sauf ce que le test change.
func toujours() -> Dictionary:
	var r := Reglages.defaults()
	for e: Dictionary in r.evenements:
		e.frequence = 1.0
		e.jours = [0,1,2,3,4,5,6]
	r.avantage = 1.0
	r.klaxons = 1.0
	return r

func ligne(r: Dictionary, jours: int) -> String:
	var res := ""
	for jour: int in jours:
		for id: String in IDS:
			res += "1" if Regles.prevu(r,id,jour) else "0"
		res += str(Regles.buts(r,jour))
	return res

func calendrier() -> void:
	var sec := func(_m): return 0.0
	var r := Reglages.defaults()
	var temoin := ligne(r,84)
	check(ligne(Reglages.defaults(),84)==temoin,"graine fixe : même calendrier et mêmes buts sur 84 jours")
	r.graine = 1972
	check(ligne(r,84)!=temoin,"autre graine : autre calendrier")
	r = Reglages.defaults()
	var respecte := true
	var fois := 0
	for jour: int in 700:
		for id: String in IDS:
			if Regles.prevu(r,id,jour):
				respecte = respecte and Regles.fiche(r,id).jours.has(jour%7)
				fois += 1 if id=="match_rue" else 0
	check(respecte,"seulement les jours choisis dans F2")
	check(fois>180 and fois<240,"fréquence de 70 %% suivie : %d matchs de rue sur 300 jours possibles" % fois)
	r = toujours()
	check(range(28).all(func(j): return Regles.prevu(r,"fete",j)),"fréquence de 100 % : tous les jours possibles")
	Regles.fiche(r,"fete").frequence = 0.0
	check(not range(28).any(func(j): return Regles.prevu(r,"fete",j)),"fréquence de 0 % : jamais")
	Regles.fiche(r,"marche").actif = false
	check(not Regles.prevu(r,"marche",1),"un événement désactivé seul")
	r.actifs = false
	check(not IDS.any(func(id): return Regles.prevu(r,id,2)),"tous désactivés d'un coup")
	r = toujours()
	check(Regles.etat(r,"match_rue",1440+959,sec).etat=="aucun" and Regles.etat(r,"match_rue",1440+960,sec).etat=="actif","début à l'heure réglée")
	check(Regles.etat(r,"match_rue",1440+1064,sec).etat=="actif" and Regles.etat(r,"match_rue",1440+1065,sec).etat=="aucun","fin après la durée réglée")
	check(Regles.etat(r,"match_rue",1000,func(_m): return .6).etat=="annule","pluie au début : match de rue annulé")
	check(Regles.etat(r,"match_rue",1000,func(m): return .6 if m>=990 else 0.0).etat=="pause","pluie en cours de match : interruption")
	check(Regles.etat(r,"soir_match",1210,func(_m): return .6).etat=="actif","le soir de match supporte la pluie")

func match_du_soir() -> void:
	var r := Reglages.defaults()
	r.buts_max = 9
	var juste := true
	var total := 0
	for jour: int in 200:
		var avant := 0
		var liste := Regles.buts(r,jour)
		juste = juste and liste.size()<=9
		for but: Dictionary in liste:
			juste = juste and but.ecoule>=avant and but.ecoule<105 and not Regles.mi_temps(r,but.ecoule)
			avant = but.ecoule
			total += 1
	check(juste and total>0,"buts dans l'ordre, pendant le jeu et sans dépasser le maximum")
	r.buts_max = 0
	check(Regles.buts(r,3).is_empty(),"aucun but si le maximum est zéro")
	r = Reglages.defaults()
	check(Regles.image(r,true,0)=="tele" and Regles.image(r,false,50)=="rien","coupure : écran noir par défaut")
	r.coupure = "telephone"
	check(Regles.image(r,false,0)=="telephone","coupure : suivi au téléphone au choix")
	r.coupure = "groupe"
	check(Regles.image(r,false,11)=="rien" and Regles.image(r,false,12)=="groupe","groupe électrogène après son délai")

func reglages() -> void:
	var r := Reglages.defaults()
	check(Schema.valider(Reglages.schema(),r).is_empty() and Reglages.coherence(r).is_empty(),"réglages par défaut valides")
	check(Schema.normaliser(Reglages.schema(),r,{})==r,"ancien profil complété par les valeurs par défaut")
	for faux: Array in [["distance",5],["personnes_max",90],["coupure","autre"],["equipe",""],["klaxons",2.0]]:
		var essai := r.duplicate(true)
		essai[faux[0]] = faux[1]
		check(not Schema.valider(Reglages.schema(),essai).is_empty(),"réglage refusé : "+str(faux[0]))
	r.evenements[2].duree = 400
	check(not Reglages.coherence(r).is_empty(),"événement qui dépasse minuit refusé")

func avancer(images: int, minute: int, joueur: Vector3) -> void:
	for _i: int in images:
		await physics_frame
		ev.tick(PAS,minute,joueur,world.traffic.vehicles)

func presents(scene: Dictionary) -> Array:
	return scene.gens.filter(func(f): return not f.part)

## Un jour avec deux buts assez espacés pour y placer une coupure.
func jour_de_match(r: Dictionary) -> Dictionary:
	for jour: int in 400:
		var liste := Regles.buts(r,jour)
		if liste.size()==2 and liste[1].ecoule-liste[0].ecoule>=6 and liste[1].ecoule<95:
			return {"jour":jour,"un":int(liste[0].ecoule),"deux":int(liste[1].ecoule)}
	return {}

func soir() -> void:
	var r := toujours()
	Regles.fiche(r,"fete").actif = false
	ev.regler(r)
	var j := jour_de_match(r)
	check(not j.is_empty(),"un jour avec deux buts trouvé avec cette graine")
	if j.is_empty():
		return
	var debut: int = int(j.jour)*1440+1200
	var joueur := Vector3(6.5,0,-26)
	var scene: Dictionary = ev.scenes["snack_du_coin"]
	await avancer(5,debut-60,joueur)
	check(ev.personnes().is_empty() and scene.decor==null,"rien avant l'heure")
	await avancer(240,debut+1,joueur)
	check(presents(scene).size()==8,"du monde devant le snack")
	check(scene.pieces.lampe.visible and scene.image=="tele","écran allumé")
	check(ev.scenes["cafe"].gens.is_empty(),"rien de créé au café, trop loin")
	await avancer(5,debut+int(j.un),joueur)
	check(vus==[["snack_du_coin","nous"]] and scene.joie>0.0,"but : le snack explose de joie")
	check(ev.klaxons_donnes>=world.traffic.vehicles.size()*2,"klaxons des voitures après le but")
	check(ev._file.any(func(s): return s.son=="vuvuzela") and ev._file.any(func(s): return s.son=="klaxon"),"vuvuzelas et klaxons prévus")
	check(ev.phrase(scene.lieu.centre).contains(" : ") and ev.phrase(Vector3(-30,0,0)).is_empty(),"phrases entendues sur place seulement")
	await avancer(120,debut+int(j.un)+1,joueur)
	check(ev._voix.any(func(v): return v.stream!=null),"sons envoyés aux haut-parleurs")
	# Coupure dans ce secteur, juste avant le second but.
	var klaxons: int = ev.klaxons_donnes
	conditions.schedule_event("bureaux","power",debut+int(j.deux)-1,5)
	await avancer(5,debut+int(j.deux)-1,joueur)
	check(not scene.pieces.lampe.visible and scene.peine>0.0,"coupure : écran noir et déception")
	await avancer(5,debut+int(j.deux),joueur)
	check(vus.size()==1 and scene.connu==1,"but marqué pendant la coupure : ignoré au snack")
	check(ev.klaxons_donnes>klaxons,"but marqué pendant la coupure : les voitures klaxonnent quand même")
	await avancer(5,debut+int(j.deux)+4,joueur)
	check(vus.size()==2 and scene.connu==2 and scene.pieces.lampe.visible,"retour du courant : le but est découvert")
	r.personnes_max = 5
	ev.regler(r)
	await avancer(5,debut+int(j.deux)+5,joueur)
	check(ev.personnes().size()==5,"plafond de personnes appliqué depuis F2")
	await avancer(5,debut+106,joueur)
	check(ev.personnes().is_empty() and not scene.decor.visible,"tout est parti après le match")
	conditions.events.clear()

func terrain() -> void:
	ev.regler(toujours())
	var scene: Dictionary = ev.scenes["terrain"]
	var joueur := Vector3(6.5,0,-30)
	await avancer(200,1440+965,joueur)
	check(presents(scene).size()==8,"six joueurs et deux spectateurs")
	var chemin := 0.0
	var dedans := true
	var avant: Vector3 = scene.foot.pos
	for _i: int in 2400:
		await avancer(1,1440+970,joueur)
		var pos: Vector3 = scene.foot.pos
		chemin += minf(pos.distance_to(avant),.5)
		avant = pos
		dedans = dedans and absf(pos.x)<=6.01 and absf(pos.z)<=3.31
		for f: Dictionary in scene.gens:
			var local: Vector3 = f.corps.global_position-scene.lieu.centre
			dedans = dedans and absf(local.x)<7.0 and absf(local.z)<4.2
	check(chemin>20.0,"le ballon circule (%.0f m en 40 s)" % chemin)
	check(dedans,"ballon et joueurs restent sur le terrain")
	pluie = .8
	# La pluie commence en cours de match : elle était absente au début.
	ev._pluie = func(m): return pluie if m>=1440+975 else 0.0
	await avancer(5,1440+980,joueur)
	avant = scene.foot.pos
	await avancer(60,1440+980,joueur)
	check(scene.etat=="pause" and avant==scene.foot.pos,"averse : le match s'interrompt")
	pluie = 0.0
	ev._pluie = func(_m): return pluie
	await avancer(5,1440+1066,Vector3(6.5,0,40))
	check(scene.gens.is_empty(),"terrain vidé quand le joueur s'éloigne")

## Les gens viennent à pied depuis derrière les façades, sans rester coincés.
func arrivees() -> void:
	for id: String in POINTS:
		var r := toujours()
		ev.regler(r)
		var scene: Dictionary = ev.scenes[id]
		var fiche := Regles.fiche(r,scene.lieu.evenement)
		for autre: Dictionary in r.evenements:
			autre.actif = autre.id==fiche.id
		ev.regler(r)
		var minute: int = 2*1440+int(fiche.debut)+3
		await avancer(30,minute,POINTS[id])
		check(scene.decor!=null and scene.decor.visible and scene.gens.size()>0,"lieu installé : "+id)
		check(scene.gens.all(func(f): return Evenements._ecart(f.corps.global_position,scene.lieu.chemin[0])<3.0),"arrivée depuis un point caché : "+id)
		await avancer(2400,minute,POINTS[id])
		var arrives := presents(scene).filter(func(f): return f.trajet.is_empty())
		check(arrives.size()==int(fiche.monde),"tout le monde est arrivé : %s (%d sur %d)" % [id,arrives.size(),int(fiche.monde)])
		if id!="terrain":
			var places := arrives.filter(func(f): return Evenements._ecart(f.corps.global_position,f.place)<.6)
			# Au marché, les quatre clients changent d'étal : seules les vendeuses sont fixes.
			check(places.size()>=arrives.size()-(4 if id=="marche" else 0),"chacun atteint sa place : "+id)
		if id=="cour_fete":
			check(scene.pieces.musique.playing and scene.pieces.lampe.visible,"fête : musique et lumières")
			conditions.schedule_event("cour","power",minute,30)
			await avancer(5,minute,POINTS[id])
			check(not scene.pieces.musique.playing and not scene.pieces.lampe.visible,"fête : la coupure arrête musique et lumières")
			conditions.events.clear()
		if id=="marche":
			pluie = .4
			await avancer(5,minute,POINTS[id])
			check(scene.pieces.baches.visible and presents(scene).size()==5,"marché sous la pluie : bâches, moins de clients")
			pluie = 0.0
		await avancer(5,minute,POINTS[id]+Vector3(0,0,200))
		check(scene.gens.is_empty() and not scene.decor.visible,"lieu libéré quand le joueur est loin : "+id)
