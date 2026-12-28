extends SceneTree
## godot --headless --path prototypes/ville_3d --script apparence/test_voisinage.gd
## Règle seule, sur une rue calculée. Les corps du jeu se contrôlent dans test_tenues.gd.
const Voisinage = preload("res://apparence/voisinage.gd")
const ALLEE := 6.35
const ARRET := 7.55
const BOUT := 79.0
const RAYON := Voisinage.RAYON
var passed := 0
var failed := 0

func _initialize() -> void:
    arrivees()
    rapprochement()
    rue(RAYON)
    rue(0.0)
    print("BILAN VOISINAGE ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)

func fixe(z: float, x: float = ARRET) -> Rect2:
    return Voisinage.zone([Vector3(x, 0, z)])

func arrivees() -> void:
    var presents := {1:{"tenue":"salopette", "zone":fixe(0.0)}}
    var second := {"id":2, "variantes":["salopette", "salopette"], "zone":fixe(0.0)}
    var autre := {"id":3, "variantes":["chemise"], "zone":fixe(2.0)}
    # Cas de la relecture : second mécanicien, seul candidat, même endroit.
    check(Voisinage.arrivee([second], presents, RAYON).is_empty(), "le second mécanicien attend")
    # Attendu par son partenaire, il est en tête de file : aucune dispense.
    check(Voisinage.arrivee([second, autre], presents, RAYON).get("id", -1) == 3, "un partenaire en conflit laisse passer le suivant")
    var varie := {"id":2, "variantes":["salopette", "chemise"], "zone":fixe(0.0)}
    check(Voisinage.arrivee([varie], presents, RAYON).get("tenue", "") == "chemise", "une variante compatible évite l'attente")
    var loin := {"id":2, "variantes":["salopette"], "zone":fixe(40.0)}
    check(Voisinage.arrivee([loin], presents, RAYON).get("id", -1) == 2, "la même tenue reste permise au loin")
    var en_face := {"id":2, "variantes":["salopette"], "zone":fixe(0.0, -ARRET)}
    check(Voisinage.arrivee([en_face], presents, RAYON).get("id", -1) == 2, "la même tenue reste permise sur l'autre trottoir")
    check(Voisinage.arrivee([second], presents, 0.0).get("id", -1) == 2, "un rayon nul désactive la règle")
    var simple := {2:{"tenue":"", "zone":fixe(0.0)}}
    check(Voisinage.libre("", fixe(0.0), simple, RAYON), "les silhouettes simples ne sont pas contrôlées")
    # Le but est loin, mais le chemin pour y aller passe devant le premier.
    var croise := {"id":2, "variantes":["salopette"], "zone":Voisinage.trajet(Vector3(ALLEE, 0, -BOUT), Vector3(ARRET, 0, 40), false, ALLEE, BOUT)}
    check(Voisinage.arrivee([croise], presents, RAYON).is_empty(), "un trajet qui croise la même tenue attend")
    var marcheur := {"id":2, "variantes":["salopette"], "zone":Voisinage.trajet(Vector3(ALLEE, 0, BOUT), Vector3(ARRET, 0, 60), true, ALLEE, BOUT)}
    check(Voisinage.arrivee([marcheur], presents, RAYON).is_empty(), "un marcheur occupe tout son trottoir")

## Deux passants déjà là, assez loin, puis l'un veut partir.
func rapprochement() -> void:
    var presents := {1:{"tenue":"salopette", "zone":fixe(0.0)}, 2:{"tenue":"salopette", "zone":fixe(30.0)}}
    var vers_autre := Voisinage.trajet(Vector3(ARRET, 0, 0), Vector3(ALLEE, 0, BOUT), false, ALLEE, BOUT)
    var oppose := Voisinage.trajet(Vector3(ARRET, 0, 0), Vector3(ALLEE, 0, -BOUT), false, ALLEE, BOUT)
    check(Voisinage.depart(1, [vers_autre, oppose], presents, RAYON) == 1, "il part du côté libre")
    check(Voisinage.depart(1, [vers_autre], presents, RAYON) == -1, "sans côté libre, il attend sur place")
    presents[2].tenue = "chemise"
    check(Voisinage.depart(1, [vers_autre], presents, RAYON) == 0, "une autre tenue ne bloque pas")
    var visibles := {1:{"tenue":"salopette", "position":Vector3(ARRET, 0, 0)}, 2:{"tenue":"salopette", "position":Vector3(ALLEE, 0, 5)}, 3:{"tenue":"salopette", "position":Vector3(ARRET, 0, 40)}}
    check(Voisinage.paires(visibles, RAYON) == [[1, 2]], "seule la paire proche est relevée")

## Rue simulée : arrivées, arrêts, départs et demi-tours, contrôlés à chaque pas.
func rue(rayon: float) -> void:
    var hasard := RandomNumberGenerator.new()
    hasard.seed = 193
    var gens := {}
    var prochain := 0
    var sorties := 0
    var conflits := 0
    for pas in 6000:
        if gens.size() < 14:
            var cote := 1.0 if hasard.randf() < .5 else -1.0
            var debut := Vector3(cote*ALLEE, 0, BOUT if hasard.randf() < .5 else -BOUT)
            var but := Vector3(cote*ARRET, 0, hasard.randf_range(-70.0, 70.0))
            var marche := hasard.randf() < .3
            var preferee := hasard.randi_range(0, 5)
            var variantes := ["tenue%d" % preferee, "tenue%d" % ((preferee+1)%6)]
            var choix := Voisinage.arrivee([{"id":prochain, "variantes":variantes, "zone":Voisinage.trajet(debut, but, marche, ALLEE, BOUT)}], gens, rayon)
            if not choix.is_empty():
                gens[prochain] = {"tenue":choix.tenue, "zone":choix.zone, "position":debut, "etapes":[Vector3(debut.x, 0, but.z), but] if not marche else [Vector3(debut.x, 0, -debut.z), debut], "part":marche}
                prochain += 1
        for id in gens.keys():
            var actor: Dictionary = gens[id]
            if not actor.etapes.is_empty():
                actor.position = actor.position.move_toward(actor.etapes[0], 1.0)
                if actor.position.is_equal_approx(actor.etapes[0]):
                    actor.etapes.pop_front()
            elif actor.part:
                gens.erase(id)
                sorties += 1
            else:
                actor.zone = Voisinage.zone([actor.position])
                if hasard.randf() < .02:
                    var x := signf(actor.position.x)*ALLEE
                    var bouts := [Vector3(x, 0, BOUT), Vector3(x, 0, -BOUT)]
                    var trajets := bouts.map(func(fin): return Voisinage.trajet(actor.position, fin, false, ALLEE, BOUT))
                    var rang := Voisinage.depart(id, trajets, gens, rayon)
                    if rang >= 0:
                        actor.zone = trajets[rang]
                        actor.etapes = [Vector3(x, 0, actor.position.z), bouts[rang]]
                        actor.part = true
        conflits += Voisinage.paires(gens, RAYON).size()
    if rayon > 0.0:
        check(conflits == 0, "aucune paire proche en 6000 pas (%d relevées)" % conflits)
        check(sorties > 50, "la rue continue de se renouveler (%d sorties)" % sorties)
    else:
        check(conflits > 0, "témoin sans la règle : le contrôle relève bien des paires (%d)" % conflits)
