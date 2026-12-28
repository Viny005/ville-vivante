extends RefCounted
## Page F2 du tutoriel. Même contrat que les modules de reglages/.
const CLE := "tutoriel"
const TITRE := "Conseils de départ"
const LANCEMENTS := {"une_fois":"À la première partie","toujours":"À chaque lancement","jamais":"Jamais"}
const BOUTONS := {"croix_bas":"Croix, bas","croix_haut":"Croix, haut","croix_gauche":"Croix, gauche","croix_droite":"Croix, droite","aucun":"Aucun"}

static func _e(id: String, titre: String, texte: String, suite: String = "") -> Dictionary:
	return {"id":id,"actif":true,"titre":titre,"texte":texte,"suite":suite}

static func defaults() -> Dictionary:
	return {"lancement":"une_fois","bouton":"croix_bas","metres":6,"montrer_personne":true,
		"etapes":[
			_e("marche","Fais quelques pas","Marche dans la rue. La souris tourne la caméra, Maj fait courir."),
			_e("telephone","Regarde ton téléphone","Sors ton téléphone. La rue continue pendant ce temps.",
				"Réponds si tu veux, puis range-le avec la même touche."),
			_e("carte","Repère-toi","Ouvre la carte de Douala. Échap te ramène dans la rue."),
			_e("rencontre","Salue quelqu'un","Approche-toi d'une personne et dis-lui bonjour.",
				"Cette personne est occupée. Attends un peu, ou essaie avec quelqu'un d'autre.")],
		"reussi":"C'est fait","fin":"Akwa est à toi","passe":"Conseils passés"}

static func schema() -> Array:
	return [
		{"id":"lancement","titre":"Montrer les conseils","type":"choix","choix":LANCEMENTS,"aide":"Pris en compte au prochain lancement. En jeu, maintenir T les relance"},
		{"id":"bouton","titre":"Passer, à la manette","type":"choix","choix":BOUTONS,"aide":"Appui court : ce conseil. Maintenir : tous. Au clavier : T"},
		{"id":"metres","titre":"Distance à marcher (m)","type":"nombre","min":1,"max":50,"pas":1},
		{"id":"montrer_personne","titre":"Montrer la personne la plus proche","type":"bool"},
		{"id":"etapes","titre":"Conseils","type":"liste","nom":"titre","champs":[
			{"id":"actif","titre":"Montrer ce conseil","type":"bool"},
			{"id":"titre","titre":"Titre","type":"texte","max":40},
			{"id":"texte","titre":"Conseil","type":"texte","max":160,"aide":"La touche est ajoutée devant par le jeu"},
			{"id":"suite","titre":"Deuxième phrase","type":"texte","max":160,"vide":true,"aide":"Téléphone sorti, ou personne occupée. Sans effet pour la marche et la carte"}]},
		{"id":"reussi","titre":"Conseil suivi","type":"texte","max":40},
		{"id":"fin","titre":"Message de fin","type":"texte","max":60},
		{"id":"passe","titre":"Message si tout est passé","type":"texte","max":60}
	]
