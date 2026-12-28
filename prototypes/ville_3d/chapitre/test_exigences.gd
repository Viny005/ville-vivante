extends SceneTree
## godot --headless --quit-after 600 --path prototypes/ville_3d --script chapitre/test_exigences.gd
## Règle seule. Le passage réel chez Sylvie se contrôle dans test_chapitre.gd.
const Exigences = preload("res://chapitre/exigences.gd")
var passed := 0
var failed := 0

func _initialize() -> void:
	# Cas de la relecture : la rallonge est posée loin de la boutique, puis on parle à Sylvie.
	var sylvie := {"id":"sylvie", "donne":"costumes_epingles", "exige":"rallonge"}
	var modele := sylvie.duplicate(true)
	var sac: Array = ["costumes_epingles", "rallonge"]
	check(Exigences.manquants(sylvie, sac).is_empty(), "avec les costumes et la rallonge, Sylvie peut coudre")
	check(sac == ["costumes_epingles", "rallonge"], "la règle ne retire rien du sac")
	check(sylvie == modele, "la règle ne modifie pas l'étape")

	sac.erase("rallonge")
	check(Exigences.manquants(sylvie, sac) == ["rallonge"], "sans la rallonge, l'étape est refusée")
	check(sac == ["costumes_epingles"], "un refus laisse les costumes dans le sac")
	sac.append("rallonge")
	check(Exigences.manquants(sylvie, sac).is_empty(), "la rallonge ramassée débloque l'étape")
	check(Exigences.manquants(sylvie, ["rallonge"]) == ["costumes_epingles"], "la rallonge seule ne suffit pas")
	check(Exigences.manquants(sylvie, []) == ["costumes_epingles", "rallonge"], "tous les objets absents sont cités")

	check(Exigences.manquants({"id":"libre"}, []).is_empty(), "une étape sans objet reste ouverte")
	check(Exigences.manquants({"donne":"", "exige":[]}, []).is_empty(), "des champs vides ne bloquent rien")
	check(Exigences.manquants({"donne":"cle", "exige":"cle"}, ["cle"]).is_empty(), "un objet remis et exigé est demandé une fois")
	check(Exigences.manquants({"donne":["ticket", "ticket"]}, ["ticket"]) == ["ticket"], "deux exemplaires à remettre en demandent deux")

	check(Exigences.message(["rallonge"], {"rallonge":"la rallonge"}) == "Il te manque : la rallonge.", "le message nomme l'objet")
	check(Exigences.message(["rallonge"], {}, "Reviens avec {objets}.") == "Reviens avec rallonge.", "le texte de F2 est utilisé")
	check(Exigences.message([]).is_empty(), "aucun message quand rien ne manque")

	check(Exigences.coherence([sylvie], ["costumes_epingles", "rallonge"]).is_empty(), "F2 accepte un objet exigé qui s'obtient")
	var erreur := Exigences.coherence([sylvie], ["costumes_epingles"])
	check("sylvie" in erreur and "rallonge" in erreur, "F2 nomme l'étape et l'objet impossible à obtenir")
	print("BILAN EXIGENCES ", passed, " réussis / ", failed, " échecs")
	quit(1 if failed > 0 else 0)

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
		print("OK • ", message)
	else:
		failed += 1
		push_error(message)
