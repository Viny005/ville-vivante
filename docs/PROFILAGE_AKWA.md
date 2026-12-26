# Profilage de la rue d'Akwa en qualité basse (T-157)

**État : aucune mesure par poste n'a été faite.** Les 20 ms ne sont pas encore expliquées. Ce document donne les pistes trouvées dans le code et l'essai à lancer pour trancher.

Rédigé le 26 décembre 2026 par claude-code, sans terminal : ni Godot, ni git. Le code lu est celui de la branche `claude-code/local`, **pas celui de `c25e1d5`** (PR 30). Chaque constat est donc à revérifier sur ce commit.

## Ce qui est déjà mesuré

Relevé publié sur la PR 30 pour `c25e1d5` : Intel Iris Xe, 1920x1080, Forward+, Godot 4.8, qualité basse, rue de jour.

| Donnée | Valeur |
|---|---|
| Images par seconde, deux essais | 16,5 puis 16,2, soit environ 61 ms par image |
| Carte graphique | 29 ms |
| Rendu processeur | 9 ms |
| Reste, par soustraction | environ 23 ms, annoncé « environ 20 » |

Cette soustraction suppose que les temps s'ajoutent. Or le processeur et la carte graphique travaillent en partie en même temps. Le reste peut donc être plus grand que 23 ms.

## Pistes, par ordre de vérification

### 1. Le téléphone rangé est dessiné à chaque image

`interface/composants/telephone.gd` crée deux vues en `UPDATE_ALWAYS` (lignes 19 et 29). Ranger le téléphone masque le `Control`, mais ne change pas ce mode. La vue 3D fait 1160x1740 pixels, avec MSAA 4x et une lumière à ombre.

Cela représente environ 2,0 millions de pixels, contre 1,2 million pour la rue à l'échelle interne de 77 % (valeur par défaut ici). La scène du téléphone est bien plus simple : ce rapport ne donne pas son coût.

Godot mesure le temps de rendu **vue par vue**. Si le banc n'a lu que la vue principale, le téléphone et la mini-carte manquent dans les 29 et 9 ms. C'est à vérifier dans `mesurer_fluidite.gd`.

### 2. La logique tourne plusieurs fois par image

`world.gd:288` place presque toute la logique dans `_physics_process`, réglé à 60 pas par seconde. À 61 ms par image, Godot doit faire en moyenne 3,7 pas par image (61 / 16,7).

Chaque milliseconde de logique par pas coûte donc environ 3,7 ms par image. Il suffirait d'environ 6 ms par pas pour remplir les 23 ms. C'est un calcul, pas une mesure.

À chaque pas, le code exécute notamment :

- `drive()` et son `move_and_slide()` pour 3 protagonistes, 10 passants et jusqu'à 14 habitants ;
- `gap_ahead()` pour chaque véhicule, qui parcourt toutes ces personnes ;
- `update_hud()` : l'ancien affichage, invisible mais toujours calculé, puis le nouveau.

### 3. Les animations et les visages

Chaque modèle détaillé visible a un `AnimationPlayer`, et `personnage_realiste.gd:107` cherche dix expressions par nom, à chaque image et pour chaque maillage de visage. Une partie du coût des squelettes échappe aux scripts.

### 4. La synchronisation verticale

Elle est active par défaut et peut ajouter de l'attente. Vérifier si le banc la coupait.

### Peu probable de jour : la pluie

Par temps sec, `update_rain()` s'arrête avant la boucle des gouttes (`rain_visual.gd:44`). L'écart attendu est proche de zéro.

## Essai à lancer

Le script ci-dessous **n'a jamais été exécuté**. Il coupe un seul poste par lancement et additionne les temps de rendu de toutes les vues.

1. Prendre une copie de travail de `c25e1d5` avec tous ses objets Git, et importer le projet.
2. Copier le script dans `prototypes/ville_3d/profiler_akwa.gd`, sans le publier.
3. Brancher l'ordinateur, fermer les autres programmes, garder la fenêtre visible.
4. Lancer chaque poste trois fois, en alternant l'ordre, avec 3 minutes au plus par lancement :

```powershell
& $env:GODOT --path prototypes/ville_3d --resolution 1920x1080 --script res://profiler_akwa.gd -- --verify --couper=temoin
```

```gdscript
extends SceneTree
const CHAUFFE := 10.0
const DUREE := 20.0

class Borne extends Node:
	var noter: Callable
	func _process(_d: float) -> void:
		noter.call("scripts")
	func _physics_process(_d: float) -> void:
		noter.call("pas")

var debut := {"scripts":0, "pas":0}
var cumul := {"scripts":0, "pas":0}
var nombre_pas := 0

func _initialize() -> void:
	var poste := "temoin"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--couper="):
			poste = a.get_slice("=",1)
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var reglages: Dictionary = world.configuration.data.duplicate(true)
	reglages.graphics.qualite = 0
	world.apply_configuration(reglages)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	borne(-1000000, func(q): debut[q] = Time.get_ticks_usec())
	borne(1000000, finir)
	if not couper(world,poste):
		push_error("Poste inconnu : "+poste)
		quit(2)
		return
	var vues: Array[Viewport] = [root]
	for v in root.find_children("*","SubViewport",true,false):
		vues.append(v)
	for v in vues:
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),true)
	await create_timer(CHAUFFE,true,false,true).timeout
	await process_frame
	cumul = {"scripts":0, "pas":0}
	nombre_pas = 0
	var images: Array[float] = []
	var gpu := {}
	var cpu := {}
	var preparation := 0.0
	var depart := Time.get_ticks_usec()
	var avant := depart
	while avant-depart < DUREE*1000000.0:
		await process_frame
		var t := Time.get_ticks_usec()
		images.append((t-avant)/1000.0)
		avant = t
		preparation += RenderingServer.get_frame_setup_time_cpu()
		for v in vues:
			var rid := v.get_viewport_rid()
			var nom := str(v.get_path())
			gpu[nom] = gpu.get(nom,0.0)+RenderingServer.viewport_get_measured_render_time_gpu(rid)
			cpu[nom] = cpu.get(nom,0.0)+RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var n := float(images.size())
	images.sort()
	print("poste=",poste," images=",images.size()," taille=",root.size," qualite=",world.rendu.reglages.qualite)
	print("image_ms=",(avant-depart)/1000.0/n," mediane=",images[int(n/2.0)]," p95=",images[int(n*.95)])
	print("pas_par_image=",nombre_pas/n," scripts_physiques_ms=",cumul.pas/1000.0/n," scripts_image_ms=",cumul.scripts/1000.0/n)
	print("preparation_rendu_ms=",preparation/n)
	for nom in gpu:
		print("vue=",nom," gpu_ms=",gpu[nom]/n," cpu_ms=",cpu[nom]/n)
	quit()

func borne(rang: int, noter: Callable) -> void:
	var b := Borne.new()
	b.noter = noter
	b.process_priority = rang
	b.process_physics_priority = rang
	root.add_child(b)

func finir(quoi: String) -> void:
	cumul[quoi] += Time.get_ticks_usec()-debut[quoi]
	if quoi=="pas":
		nombre_pas += 1

## Les corps restent affichés : seule leur logique s'arrête.
func couper(world, poste: String) -> bool:
	match poste:
		"temoin":
			pass
		"logique":
			world.set_physics_process(false)
		"passants":
			world.pedestrians.walker_states.clear()
			world.pedestrians.conversations.clear()
		"habitants":
			world.residents.limit = 0
			world.residents.cast.clear()
		"circulation":
			world.traffic.vehicles.clear()
		"pluie":
			world.configuration.data.weather.rain_visible = false
		"animations":
			for corps in world.characters+world.pedestrians.people+world.residents.people:
				if corps.realiste!=null:
					corps.realiste.process_mode = Node.PROCESS_MODE_DISABLED
		"telephone":
			for v in world.ui.telephone.find_children("*","SubViewport",true,false):
				v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		"interface":
			world.ui.visible = false
			world.ui.process_mode = Node.PROCESS_MODE_DISABLED
			world.ui = null
			world.phone_panel = null
		"un_pas":
			Engine.max_physics_steps_per_frame = 1
		"physique":
			PhysicsServer3D.set_active(false)
		"pixels":
			root.scaling_3d_scale = .25
		_:
			return false
	return true
```

### Lire les résultats

| Poste coupé | Ce que l'écart avec `temoin` indique |
|---|---|
| `logique` | Toute la logique du monde, déplacements compris |
| `passants`, `habitants`, `circulation`, `pluie`, `interface` | Chaque part. Leur somme peut différer de `logique` |
| `physique` | Étape du moteur physique ; vérifier que les corps se comportent encore normalement |
| `un_pas` | Coût du rattrapage. Le jeu ralentit : c'est un diagnostic, pas une correction |
| `animations` | Animations, visages et squelettes, y compris sur la carte graphique |
| `telephone` | Coût du téléphone rangé (piste 1) |
| `pixels` | Si l'image raccourcit nettement, la carte graphique limite |

Précautions :

- `move_and_slide()` est compté dans les scripts, pas dans l'étape du moteur physique.
- Un poste coupé raccourcit l'image, donc réduit aussi le nombre de pas. Comparer `pas_par_image` avant de conclure.
- Les personnes arrêtées gardent leur dernière position : contrôler que la vue reste comparable.
- Si le témoin s'éloigne beaucoup de 61 ms, expliquer d'abord l'écart (synchronisation, trajet du banc, température).
- Ne pas utiliser `TIME_PROCESS` et `TIME_PHYSICS_PROCESS` comme moyennes : ce sont des maximums par seconde.

## Résultats à compléter

| Poste coupé | Image (ms), 3 essais | Écart avec témoin | Pas par image | Processeur, rendu | Carte graphique, toutes vues |
|---|---|---|---|---|---|
| Tous | non mesuré | non mesuré | non mesuré | non mesuré | non mesuré |

## Reste à faire pour terminer T-157

1. Vérifier les quatre pistes dans le code de `c25e1d5`.
2. Lancer l'essai et remplir le tableau.
3. Écrire d'où viennent les 20 ms, ou quelle part reste inexpliquée.

Le registre cite aussi un commit de reprise de codex, `8f473a8`. Il n'a pas pu être lu ici : comparer ce fichier avec sa version avant de fusionner.
