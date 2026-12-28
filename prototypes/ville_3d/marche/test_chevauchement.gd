extends SceneTree
## godot --headless --quit-after 600 --path prototypes/ville_3d --script marche/test_chevauchement.gd
## Règle seule, avec des tailles d'exemple. Les vrais réglages se contrôlent dans test_marche.gd.
const Chevauchement = preload("res://marche/chevauchement.gd")
const CHEVALET := Vector3(0.6, 1.0, 0.5)
var passed := 0
var failed := 0

func _initialize() -> void:
    var coiffure := emprise("Coiffure", Vector3(6, 0.5, 0.6))
    # Cas de la relecture : cordonnerie réglée au même endroit que coiffure.
    check(refuse(coiffure, emprise("Cordonnerie", Vector3(6, 0.5, 0.6))), "deux chevalets confondus sont refusés")
    check(refuse(coiffure, emprise("Cordonnerie", Vector3(6.4, 0.5, 0.6))), "un chevauchement partiel est refusé")
    check(not refuse(coiffure, emprise("Cordonnerie", Vector3(6.6, 0.5, 0.6))), "deux chevalets qui se touchent sont permis")
    check(refuse(coiffure, emprise("Cordonnerie", Vector3(6.6, 0.5, 0.6)), 0.2), "la marge demandée est respectée")
    check(not refuse(coiffure, emprise("Cordonnerie", Vector3(-6, 0.5, 0.6))), "l'autre trottoir est permis")
    check(not refuse(coiffure, emprise("Enseigne", Vector3(6, 3.0, 0.6))), "une enseigne en hauteur est permise")

    # Droit, l'objet passe à 5 cm ; tourné de 45 degrés, son coin entre dans l'autre.
    var carre := Vector3(0.6, 1.0, 0.6)
    var pose := Vector3(6, 0.5, 0)
    var voisin := Vector3(6.65, 0.5, 0)
    check(not refuse(emprise("A", pose, 0.0, carre), emprise("B", voisin, 0.0, carre)), "deux objets droits à 5 cm sont permis")
    check(refuse(emprise("A", pose, 0.0, carre), emprise("B", voisin, PI/4, carre)), "la rotation est prise en compte")
    # Les rectangles droits qui les entourent se touchent, pas les objets eux-mêmes.
    check(not refuse(emprise("A", pose, PI/4, carre), emprise("B", Vector3(6.55, 0.5, 0.55), PI/4, carre)), "deux objets en biais côte à côte sont permis")

    var message := Chevauchement.coherence([emprise("Pagne", Vector3(-6, 0.5, 9)), coiffure, emprise("Cordonnerie", Vector3(6, 0.5, 0.6))])
    check("Coiffure" in message and "Cordonnerie" in message and not "Pagne" in message, "le message nomme les deux objets en cause")
    check(Chevauchement.coherence([]).is_empty() and Chevauchement.coherence([coiffure]).is_empty(), "liste vide ou objet seul acceptés")
    print("BILAN CHEVAUCHEMENT ", passed, " réussis / ", failed, " échecs")
    quit(1 if failed > 0 else 0)

func emprise(nom: String, centre: Vector3, angle: float = 0.0, taille: Vector3 = CHEVALET) -> Dictionary:
    return {"nom":nom, "pose":Transform3D(Basis(Vector3.UP, angle), centre), "taille":taille}

## Vérifie aussi que l'ordre des deux objets ne change rien.
func refuse(a: Dictionary, b: Dictionary, marge: float = 0.0) -> bool:
    var resultat := Chevauchement.superposees(a, b, marge)
    check(resultat == Chevauchement.superposees(b, a, marge), "même réponse dans les deux sens : %s, %s" % [a.nom, b.nom])
    return resultat

func check(condition: bool, message: String) -> void:
    if condition:
        passed += 1
        print("OK • ", message)
    else:
        failed += 1
        push_error(message)
