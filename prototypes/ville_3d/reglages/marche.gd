extends RefCounted
## Marché de rue d'Akwa, affiché dans la page « Affichage » de l'atelier F2.
## Commerces fictifs. Emplacements fictifs : le relevé docs/LIEUX_AKWA.md ne confirme aucune activité.
const GENRES := {"charrette_fruits":"Charrette de fruits","table_fruits":"Table de fruits et parasol","telephonie":"Accessoires de téléphone",
	"kiosque_monisawa":"Kiosque MoniSawa","bache_vivres":"Vivres sur bâche","paniers_tomates":"Paniers de tomates",
	"arachides":"Arachides","friperie":"Friperie et pagnes","livres_occasion":"Livres d'occasion",
	"beignets":"Beignets et haricots","braise_plantain":"Plantains et prunes braisés"}
const PANNEAUX := {"coiffure":"Coiffure Mireille","cordonnerie":"Cordonnerie du Carrefour","couture":"Élégance Couture",
	"beignets":"Chez Tante Rose","poisson":"Poisson braisé","photocopie":"Photocopie","telephones":"Docteur Phone","defense":"Défense d'uriner"}
const COTES := {"droite":"Droite","gauche":"Gauche"}
const PLACES := {"facade":"Contre les façades","chaussee":"Au bord de la chaussée"}
const POSES := {"chevalet":"Chevalet au sol","mural":"Fixée au mur"}
## Début et fin de chaque étal, vendeur compris, dans le repère du modèle (mètres).
const EMPRISES := {"charrette_fruits":[-.83,1.56],"table_fruits":[-1.36,.78],"telephonie":[-.59,1.19],"kiosque_monisawa":[-.58,.58],
	"bache_vivres":[-1.05,1.6],"paniers_tomates":[-.735,1.36],"arachides":[-.75,1.29],"friperie":[-1.0,1.56],"livres_occasion":[-.92,1.56],
	"beignets":[-1.095,1.055],"braise_plantain":[-.93,1.17]}
## Vide à garder entre deux étals.
const ECART := .3
## Collision commune au rendu et au contrôle F2.
const TAILLE_CHEVALET := Vector3(.8,.9,.4)
const ANGLE_CHEVALET := .22
## Ces étals restent en place, fermés, en dehors des horaires.
const FIXES := ["kiosque_monisawa"]
## Mobilier déjà présent : [position le long de la rue, demi-largeur].
const OBSTACLES := {"chaussee":[[-75.0,.3],[-53.0,.3],[-33.0,.2],[-25.0,.3],[3.5,.3],[29.0,.3],[48.0,.2],[56.0,.3],[78.0,.3]],
	"facade":[[-69.0,.6],[-62.0,.9],[-59.5,.3],[-39.0,.6],[-2.0,.6],[26.0,.6],[36.0,.3],[53.0,.9],[68.0,.6]]}

static func _etal(id: String, nom: String, genre: String, cote: String, place: String, z: float, ouvre: int, ferme: int) -> Dictionary:
	return {"id":id,"nom":nom,"genre":genre,"cote":cote,"place":place,"z":z,"ouverture":ouvre,"fermeture":ferme}

static func defaults() -> Dictionary:
	return {"marche_actif":true,"marche_vendeurs":true,"marche_lampes":true,"marche_etals":[
		_etal("fruits_1","Fruits de Joël","charrette_fruits","droite","chaussee",7.6,420,1140),
		_etal("telephone_1","Docteur Phone","telephonie","droite","chaussee",-5.6,510,1200),
		_etal("kiosque_1","MoniSawa du carrefour","kiosque_monisawa","droite","chaussee",-10.5,450,1230),
		_etal("fruits_2","Fruits de Nadine","table_fruits","droite","chaussee",33.0,420,1140),
		_etal("vivres_1","Vivres de Mama Ngo","bache_vivres","droite","facade",-5.4,390,1110),
		_etal("tomates_1","Tomates de Claudine","paniers_tomates","droite","facade",-9.0,390,1110),
		_etal("friperie_1","Friperie de Claudine","friperie","droite","facade",7.2,510,1110),
		_etal("arachides_1","Arachides de Nadine","arachides","droite","facade",22.6,480,1200),
		_etal("arachides_2","Arachides de Mama Ngo","arachides","droite","chaussee",11.0,480,1200),
		_etal("beignets_1","Chez Tante Rose","beignets","droite","facade",32.0,330,720),
		_etal("livres_1","Librairie du poteau","livres_occasion","droite","facade",-13.0,510,1080),
		_etal("fruits_3","Fruits de Claudine","table_fruits","gauche","chaussee",9.0,420,1140),
		_etal("fruits_4","Fruits d'Armand","charrette_fruits","gauche","chaussee",-6.5,420,1140),
		_etal("kiosque_2","MoniSawa Akwa","kiosque_monisawa","gauche","chaussee",24.0,450,1230),
		_etal("telephone_2","Accessoires Rodrigue","telephonie","gauche","chaussee",20.0,510,1200),
		_etal("braise_1","Braise de Mama Ngo","braise_plantain","gauche","facade",9.8,900,1350),
		_etal("friperie_2","Pagnes de Nadine","friperie","gauche","facade",5.2,510,1110),
		_etal("vivres_2","Vivres de Nadine","bache_vivres","gauche","facade",19.4,390,1110),
		_etal("tomates_2","Tomates de Mama Ngo","paniers_tomates","gauche","facade",-7.0,390,1110)],
		"marche_panneaux":[
		{"id":"p_coiffure","modele":"coiffure","pose":"chevalet","cote":"droite","z":.6},
		{"id":"p_couture","modele":"couture","pose":"mural","cote":"droite","z":10.4},
		{"id":"p_cordonnerie","modele":"cordonnerie","pose":"chevalet","cote":"gauche","z":1.8},
		{"id":"p_photocopie","modele":"photocopie","pose":"chevalet","cote":"droite","z":-15.8},
		{"id":"p_poisson","modele":"poisson","pose":"chevalet","cote":"gauche","z":13.2},
		{"id":"p_defense","modele":"defense","pose":"mural","cote":"droite","z":20.9}]}

static func champs() -> Array:
	return [
		{"id":"marche_actif","titre":"Marché de rue","type":"bool"},
		{"id":"marche_vendeurs","titre":"Vendeuses et vendeurs visibles","type":"bool"},
		{"id":"marche_lampes","titre":"Lampes des étals la nuit","type":"bool"},
		{"id":"marche_etals","titre":"Étals du marché","type":"liste","nom":"nom","ajout":true,"max_lignes":30,"champs":[
			{"id":"nom","titre":"Nom de l'étal","type":"texte","max":40,"defaut":"Nouvel étal"},
			{"id":"genre","titre":"Marchandise","type":"choix","choix":GENRES},
			{"id":"cote","titre":"Côté de la rue","type":"choix","choix":COTES},
			{"id":"place","titre":"Emplacement sur le trottoir","type":"choix","choix":PLACES},
			{"id":"z","titre":"Position le long de la rue (m)","type":"nombre","min":-80,"max":80,"pas":.1,"entier":false,"defaut":-22.0},
			{"id":"ouverture","titre":"Installation","type":"heure","defaut":420},
			{"id":"fermeture","titre":"Départ","type":"heure","defaut":1140}]},
		{"id":"marche_panneaux","titre":"Enseignes peintes","type":"liste","nom":"modele","ajout":true,"max_lignes":20,"champs":[
			{"id":"modele","titre":"Enseigne","type":"choix","choix":PANNEAUX},
			{"id":"pose","titre":"Pose","type":"choix","choix":POSES},
			{"id":"cote","titre":"Côté de la rue","type":"choix","choix":COTES},
			{"id":"z","titre":"Position le long de la rue (m)","type":"nombre","min":-80,"max":80,"pas":.1,"entier":false,"defaut":-20.0}]}]

## Tronçon de rue occupé par un étal, d'après son sens de pose.
static func emprise(e: Dictionary) -> Array:
	var sens := 1.0 if (e.cote=="droite")==(e.place=="facade") else -1.0
	var a: float = e.z+sens*EMPRISES[e.genre][0]
	var b: float = e.z+sens*EMPRISES[e.genre][1]
	return [minf(a,b),maxf(a,b)]

static func se_touchent(a: Dictionary, b: Dictionary) -> bool:
	if a.cote!=b.cote or a.place!=b.place:
		return false
	var u := emprise(a)
	var v := emprise(b)
	return u[0]<v[1]+ECART and v[0]<u[1]+ECART

static func coherence(v: Dictionary) -> String:
	var etals: Array = v.marche_etals
	for i in etals.size():
		var e: Dictionary = etals[i]
		if e.ouverture>=e.fermeture:
			return "%s : le départ doit suivre l'installation." % e.nom
		for o: Array in OBSTACLES[e.place]:
			if emprise(e)[0]<o[0]+o[1] and o[0]-o[1]<emprise(e)[1]:
				return "%s : place déjà prise par un arbre, un banc ou un poteau. Décale l'étal de quelques mètres." % e.nom
		for j in i:
			var a: Dictionary = etals[j]
			var ensemble: bool = a.ouverture<e.fermeture and e.ouverture<a.fermeture
			if se_touchent(a,e) and (ensemble or a.genre in FIXES or e.genre in FIXES):
				return "%s et %s se gênent : éloigne l'un des deux étals." % [a.nom,e.nom]
	var panneaux: Array = v.marche_panneaux
	for i in panneaux.size():
		var p: Dictionary = panneaux[i]
		if p.pose=="chevalet":
			for j in i:
				var autre: Dictionary = panneaux[j]
				if autre.pose!="chevalet" or autre.cote!=p.cote:
					continue
				# Deux boîtes parallèles, décalées uniquement le long de la rue.
				var dz := absf(p.z-autre.z)
				if dz*cos(ANGLE_CHEVALET)<TAILLE_CHEVALET.z and dz*sin(ANGLE_CHEVALET)<TAILLE_CHEVALET.x:
					return "Éloigne les chevalets « %s » et « %s »." % [PANNEAUX[autre.modele],PANNEAUX[p.modele]]
			# Un chevalet reste en place jour et nuit : ni dans un étal, ni dans un arbre ou un banc.
			var demi: float = (TAILLE_CHEVALET.x*sin(ANGLE_CHEVALET)+TAILLE_CHEVALET.z*cos(ANGLE_CHEVALET))*.5
			for e: Dictionary in etals:
				if e.cote==p.cote and e.place=="facade" and emprise(e)[0]<p.z+demi and p.z-demi<emprise(e)[1]:
					return "Le chevalet « %s » gêne %s : décale l'un des deux." % [PANNEAUX[p.modele],e.nom]
			for o: Array in OBSTACLES.facade:
				if absf(p.z-o[0])<o[1]+demi:
					return "Chevalet « %s » : place déjà prise par un arbre, un banc ou un poteau." % PANNEAUX[p.modele]
		if p.modele=="defense" and p.pose=="chevalet":
			return "L'enseigne « Défense d'uriner » se fixe au mur."
		if p.modele in ["beignets","poisson"] and p.pose=="mural":
			return "L'enseigne « %s » existe seulement sur chevalet." % PANNEAUX[p.modele]
	return ""
