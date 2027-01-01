extends RefCounted
## Réglages F2 du tutoriel de départ sans menu bloquant (T-133).
## Respecte strictement le contrat res://reglages/schema.gd et res://reglages/registre.gd.
const CLE := "tutoriel"
const TITRE := "Conseils de départ"
const ETAPES_REQUISES := ["marche", "telephone", "carte", "rencontre"]

static func defaults() -> Dictionary:
	return {
		"actif": true,
		"distance_marche": 4.0,
		"delai_validation": 1.8,
		"delai_fin": 3.5,
		"libelle_passer": "Passer les conseils",
		"libelle_rejouer": "Rejouer les conseils",
		"message_termine": "Tu as pris tes repères. Douala t'attend.",
		"message_passe": "Conseils mis de côté. Tu peux les relancer quand tu veux.",
		"etapes": [
			{
				"id": "marche",
				"titre": "Prendre la rue",
				"consigne": "Fais quelques pas sur l'avenue et regarde autour de toi.",
				"aide_clavier": "ZQSD / WASD",
				"aide_manette": "Stick gauche",
				"confirmation": "Bien. Tu te déplaces librement.",
			},
			{
				"id": "telephone",
				"titre": "Le téléphone",
				"consigne": "Ouvre ton téléphone pour voir l'appel ou les messages sans t'arrêter.",
				"aide_clavier": "TAB",
				"aide_manette": "Croix haut",
				"confirmation": "Le téléphone s'ouvre sans couper la rue.",
			},
			{
				"id": "carte",
				"titre": "La carte d'Akwa",
				"consigne": "Ouvre la carte pour repérer le quartier et les trajets.",
				"aide_clavier": "M",
				"aide_manette": "Vue / Select",
				"confirmation": "Tu peux ouvrir la carte à tout moment.",
			},
			{
				"id": "rencontre",
				"titre": "Première rencontre",
				"consigne": "Approche un passant pour le saluer ou réponds à une interpellation.",
				"aide_clavier": "G ou H",
				"aide_manette": "X ou A",
				"confirmation": "Premier contact noué dans la rue.",
			},
		],
	}

static func schema() -> Array:
	return [
		{"id": "actif", "titre": "Afficher les conseils au départ", "type": "bool",
			"aide": "Sans pause ni fenêtre bloquante ; passables et rejouables à tout moment"},
		{"id": "distance_marche", "titre": "Distance de marche à parcourir (m)", "type": "nombre",
			"min": 1.0, "max": 30.0, "pas": 0.5, "entier": false},
		{"id": "delai_validation", "titre": "Durée d'affichage après une étape (s)", "type": "nombre",
			"min": 0.2, "max": 6.0, "pas": 0.2, "entier": false},
		{"id": "delai_fin", "titre": "Durée du message final (s)", "type": "nombre",
			"min": 0.5, "max": 8.0, "pas": 0.5, "entier": false},
		{"id": "libelle_passer", "titre": "Libellé pour passer", "type": "texte", "max": 60},
		{"id": "libelle_rejouer", "titre": "Libellé pour rejouer", "type": "texte", "max": 60},
		{"id": "message_termine", "titre": "Message de fin", "type": "texte", "max": 160},
		{"id": "message_passe", "titre": "Message si le joueur passe", "type": "texte", "max": 160},
		{
			"id": "etapes",
			"titre": "Étapes des conseils",
			"type": "liste",
			"nom": "titre",
			"ajout": false,
			"min_lignes": 4,
			"max_lignes": 4,
			"champs": [
				{"id": "titre", "titre": "Titre de l'étape", "type": "texte", "max": 50},
				{"id": "consigne", "titre": "Consigne affichée en jouant", "type": "texte", "max": 180},
				{"id": "aide_clavier", "titre": "Touche clavier affichée", "type": "texte", "max": 40},
				{"id": "aide_manette", "titre": "Bouton manette affiché", "type": "texte", "max": 40},
				{"id": "confirmation", "titre": "Message quand l'étape réussit", "type": "texte", "max": 140},
			],
		},
	]

static func coherence(v: Dictionary) -> String:
	var etapes: Variant = v.get("etapes", [])
	if not etapes is Array or etapes.size() != ETAPES_REQUISES.size():
		return "Les quatre étapes de départ doivent rester présentes."
	var vus_id := {}
	var vus_titres := {}
	for e in etapes:
		if not e is Dictionary:
			return "Étape de conseil illisible."
		var id: String = str(e.get("id", ""))
		if not id in ETAPES_REQUISES or vus_id.has(id):
			return "Identifiant d'étape invalide ou en double : %s." % id
		vus_id[id] = true
		var clef_titre: String = str(e.get("titre", "")).strip_edges().to_lower()
		if vus_titres.has(clef_titre):
			return "Deux étapes ne peuvent pas porter le même titre."
		vus_titres[clef_titre] = true
	for requis in ETAPES_REQUISES:
		if not vus_id.has(requis):
			return "Étape requise absente : %s." % requis
	return ""
