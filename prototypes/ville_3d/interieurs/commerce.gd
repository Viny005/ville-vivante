extends Node3D
## Petite alimentation fictive d'Akwa où l'on entre sans chargement, au rez-de-chaussée
## d'un immeuble du kit : city.gd vide la travée et donne sa place et sa largeur.
## Horaires et coupures viennent de city_conditions.gd.
## Aucun achat ici : l'argent appartient au module économique.
## Repère local : mètres, façade vers +Z, origine au sol, au milieu de la travée.

const Reglages = preload("res://interieurs/reglages.gd")
const Regles = preload("res://interieurs/regles.gd")
const Rayonnages = preload("res://interieurs/rayonnages.gd")
const Personne = preload("res://player.gd")

const FOND := -6.3
const SOL := .10              ## dessus du seuil : une petite marche, avec sa rampe
const PLAFOND := 2.74
const RIDEAU := Vector3(0,SOL,-.17)
const HAUTEUR_RIDEAU := 2.44  ## du seuil jusqu'au rouleau de l'immeuble
const COMPTOIR := Vector3(-.15,0,-1.9)
const DUREE_RIDEAU := 1.6     ## secondes
const DUREE_SORTIE := 5.0     ## rideau relevé pour laisser sortir quelqu'un
## Au-delà de cette ouverture, un adulte (1,76 m) passe debout sous le rideau.
const PASSAGE := .78
const MODELE_VENDEUSE := "ngo_vendeuse"
const TEXTURES := "res://architecture/textures/"
const BOIS := Color("#c9a47c")

var reglages: Dictionary = Reglages.defaults()
var conditions
var etat: Dictionary = {}
var rideau := 0.0             ## 0 baissé, 1 levé
var demi := 1.57              ## demi-largeur du local
var vendeuse: CharacterBody3D
var lampe: OmniLight3D
var lampe_fond: OmniLight3D
var secours: OmniLight3D
var sonde: ReflectionProbe
var seuil_avant: CollisionShape3D

var _solides: StaticBody3D
var _decor: Node3D
var _articles: Rayonnages
var _articles_fond: Rayonnages
var _rideau: MeshInstance3D
var _ardoise: Label3D
var _tube: StandardMaterial3D
var _lanterne: StandardMaterial3D
var _frigo: StandardMaterial3D
var _lots: Dictionary = {}
var _matieres: Dictionary = {}
var _minute := 0
var _pret := false
var _sortie_reste := 0.0
var _corps: Array = []

## À appeler une fois, après l'ajout à la scène.
func installer(les_conditions, place: Transform3D, largeur: float) -> void:
	conditions = les_conditions
	etat = Regles.etat(reglages,conditions,0)
	transform = place
	demi = largeur*.5
	_solides = StaticBody3D.new()
	_solides.name = "CollisionsCommerce"
	add_child(_solides)
	_decor = Node3D.new()
	_decor.name = "Interieur"
	add_child(_decor)
	_articles = Rayonnages.new()
	_decor.add_child(_articles)
	# Même rangement, tourné : le mur du fond regarde la rue.
	_articles_fond = Rayonnages.new(417)
	_articles_fond.rotation.y = -PI*.5
	_decor.add_child(_articles_fond)
	_murs()
	_seuil()
	_etageres()
	_comptoir()
	_boissons()
	_reserves()
	_affiches()
	_fermeture()
	_lumieres()
	_poser_lots()
	_articles.terminer()
	_articles_fond.terminer()
	_poser_vendeuse()
	regler(reglages)

func regler(donnees: Dictionary) -> void:
	reglages = donnees.duplicate(true)
	if vendeuse==null:
		return
	vendeuse.identity = str(reglages.vendeuse)
	for rayon in [_articles,_articles_fond]:
		rayon.garnir(float(reglages.stock))

func habiller(detaille: bool) -> void:
	vendeuse.habiller(MODELE_VENDEUSE if detaille else "")

# --- Lieux et interactions ----------------------------------------------------

## Volume couvert, dans le monde.
func volume() -> AABB:
	return global_transform*AABB(Vector3(-demi,-.2,FOND),Vector3(demi*2.0,PLAFOND+.2,-FOND-.1))

func dedans(point: Vector3) -> bool:
	var p := to_local(point)
	return absf(p.x)<demi and p.z<-.3 and p.z>FOND and p.y>-.5 and p.y<PLAFOND

func _proche(point: Vector3, lieu: Vector3, rayon: float) -> float:
	var p := to_local(point)
	var ecart := Vector2(p.x-lieu.x,p.z-lieu.z).length()
	return ecart if ecart<=rayon and absf(p.y)<1.5 else INF

## Une seule action à la fois : la plus proche.
func _cible(point: Vector3) -> String:
	var distances := {}
	if not seuil_avant.disabled and _sortie_reste<=0.0:
		distances["sortir" if dedans(point) else "horaires"] = _proche(point,RIDEAU,2.0)
	if dedans(point) and vendeuse.visible:
		distances["parler"] = _proche(point,COMPTOIR,1.5)
	var choix := ""
	var meilleure := INF
	for cle: String in distances:
		var ecart: float = distances[cle]
		if ecart<meilleure:
			meilleure = ecart
			choix = cle
	return choix

## Aide à afficher : {} ou {"verbe","point"}, le point étant dans le monde.
func indication(point: Vector3) -> Dictionary:
	match _cible(point):
		"sortir": return {"verbe":"Sortir","point":to_global(RIDEAU+Vector3(0,1.4,0))}
		"horaires": return {"verbe":"Lire les horaires","point":to_global(RIDEAU+Vector3(0,1.4,.2))}
		"parler": return {"verbe":"Parler à "+str(reglages.vendeuse),"point":to_global(vendeuse.position+Vector3(0,1.6,0))}
	return {}

## « fait » : l'appui a servi ici, le jeu ne doit pas l'utiliser ailleurs.
func interagir(point: Vector3) -> Dictionary:
	var texte := ""
	match _cible(point):
		"sortir":
			_sortie_reste = DUREE_SORTIE
			texte = str(reglages.vendeuse)+" : Je te relève le rideau."
		"horaires":
			texte = Regles.panneau(reglages,conditions,_minute)
		"parler":
			vendeuse.faire_geste(&"Salut",2.6)
			var phrase: String = reglages.accueil
			if not bool(etat.ouvert) or bool(etat.bientot_ferme):
				phrase = reglages.texte_fermeture
			elif not bool(etat.courant):
				phrase = reglages.texte_coupure
			texte = str(reglages.vendeuse)+" : "+phrase
		_:
			return {"fait":false,"texte":""}
	return {"fait":true,"texte":texte}

# --- Chaque image physique ----------------------------------------------------

## corps : tous ceux qui peuvent se trouver dans l'entrée (les protagonistes).
func tick(delta: float, minute: int, joueur: Node3D, corps: Array) -> void:
	_minute = minute
	_corps = corps
	_sortie_reste = maxf(0.0,_sortie_reste-delta)
	etat = Regles.etat(reglages,conditions,minute)
	var occupe := false
	for personne: Node3D in corps:
		occupe = occupe or dedans(personne.global_position)
	# Le rideau ne descend jamais sur quelqu'un : il remonte et attend.
	var lever := bool(etat.ouvert) or _sortie_reste>0.0 or (rideau>0.0 and _encombre(RIDEAU,Vector2(demi+.35,.55)))
	var but := 1.0 if lever else 0.0
	rideau = move_toward(rideau,but,delta/DUREE_RIDEAU) if _pret else but
	_pret = true
	seuil_avant.disabled = rideau>=PASSAGE
	_rideau.scale.y = lerpf(1.0,.03,rideau)
	_ardoise.text = "OUVERT" if bool(etat.ouvert) else "FERMÉ"
	# Rideau baissé, rien ne se voit de la rue : l'intérieur n'est plus dessiné.
	var pres := joueur.global_position.distance_to(to_global(Vector3(0,0,-3)))<float(reglages.distance)
	_decor.visible = pres and (rideau>0.0 or occupe)
	_eclairer(bool(etat.ouvert) or occupe)
	vendeuse.visible = pres and (bool(etat.ouvert) or occupe)
	if vendeuse.visible:
		vendeuse.drive(Vector2.ZERO,0.0,false,delta,false)

func _encombre(centre: Vector3, moitie: Vector2) -> bool:
	for personne: Node3D in _corps:
		var p := to_local(personne.global_position)
		if absf(p.x-centre.x)<moitie.x and absf(p.z-centre.z)<moitie.y and absf(p.y)<2.5:
			return true
	return false

func _eclairer(actif: bool) -> void:
	var courant := bool(etat.courant)
	var force: float = reglages.lumiere
	lampe.visible = actif and courant and force>0.0
	lampe_fond.visible = lampe.visible
	secours.visible = actif and bool(etat.lampe)
	lampe.light_energy = 1.5*force
	lampe_fond.light_energy = .9*force
	_tube.emission_energy_multiplier = 3.0*force if lampe.visible else 0.0
	_lanterne.emission_energy_multiplier = 2.5 if secours.visible else 0.0
	_frigo.emission_energy_multiplier = .8 if courant and actif else 0.0
	# Lumière du jour qui entre par la porte ; presque rien quand le tube est éteint la nuit.
	var t := _minute%1440
	var jour := smoothstep(330.0,450.0,float(t))*(1.0-smoothstep(1050.0,1140.0,float(t)))
	sonde.ambient_color_energy = .025+.13*jour*rideau+(.10*force if lampe.visible else 0.0)

# --- Construction -------------------------------------------------------------

func _matiere(genre: String, couleur: Color) -> StandardMaterial3D:
	var cle := genre+couleur.to_html()
	if not _matieres.has(cle):
		var matiere := StandardMaterial3D.new()
		matiere.albedo_color = couleur
		matiere.roughness = .85
		if genre!="uni":
			matiere.albedo_texture = load(TEXTURES+genre+"_color.jpg")
			matiere.normal_enabled = true
			matiere.normal_scale = .35 if genre=="enduit" else .7
			matiere.normal_texture = load(TEXTURES+genre+"_normal.jpg")
			matiere.uv1_triplanar = true
			matiere.uv1_world_triplanar = true
			matiere.uv1_scale = Vector3.ONE*(1.6 if genre=="carrelage" else .5)
		_matieres[cle] = matiere
	return _matieres[cle]

func _lumineuse(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.emission_enabled = true
	matiere.emission = couleur
	matiere.emission_energy_multiplier = 0.0
	return matiere

func _solide(centre: Vector3, taille: Vector3) -> CollisionShape3D:
	var forme := BoxShape3D.new()
	forme.size = taille
	var noeud := CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = centre
	_solides.add_child(noeud)
	return noeud

func _ranger(centre: Vector3, taille: Vector3, matiere: Material, rond: bool, interieur: bool) -> void:
	var cle := [matiere,rond,interieur]
	if not _lots.has(cle):
		_lots[cle] = []
	_lots[cle].append(Transform3D(Basis.from_scale(taille),centre))

func _boite(centre: Vector3, taille: Vector3, genre: String, couleur: Color, solide := false, interieur := false) -> void:
	_ranger(centre,taille,_matiere(genre,couleur),false,interieur)
	if solide:
		_solide(centre,taille)

func _cylindre(centre: Vector3, taille: Vector3, couleur: Color) -> void:
	_ranger(centre,taille,_matiere("uni",couleur),true,true)

## Un seul appel de dessin par matière et par forme.
func _poser_lots() -> void:
	for cle: Array in _lots:
		var maille: PrimitiveMesh
		if cle[1]:
			var cylindre := CylinderMesh.new()
			cylindre.top_radius = .5
			cylindre.bottom_radius = .5
			cylindre.height = 1.0
			cylindre.radial_segments = 12
			cylindre.rings = 1
			maille = cylindre
		else:
			maille = BoxMesh.new()
		maille.material = cle[0]
		var places: Array = _lots[cle]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = maille
		multi.instance_count = places.size()
		for i: int in places.size():
			multi.set_instance_transform(i,places[i])
		var noeud := MultiMeshInstance3D.new()
		noeud.multimesh = multi
		if cle[2]:
			_decor.add_child(noeud)
		else:
			add_child(noeud)
	_lots.clear()

func _piece(parent: Node3D, centre: Vector3, taille: Vector3, matiere: Material) -> MeshInstance3D:
	var maille := BoxMesh.new()
	maille.size = taille
	maille.material = matiere
	var noeud := MeshInstance3D.new()
	noeud.mesh = maille
	noeud.position = centre
	parent.add_child(noeud)
	return noeud

func _murs() -> void:
	var haut := Color("#a9c0b0")
	var bas := Color("#4f7468")
	var long := -FOND-.3
	var milieu := FOND*.5-.15
	for s: float in [-1.0,1.0]:
		_boite(Vector3(s*(demi-.01),1.92,milieu),Vector3(.02,1.66,long),"enduit",haut,false,true)
		_boite(Vector3(s*(demi-.015),.6,milieu),Vector3(.03,1.0,long),"enduit",bas,false,true)
	_boite(Vector3(0,1.92,FOND+.01),Vector3(demi*2,1.66,.02),"enduit",haut,false,true)
	_boite(Vector3(0,.6,FOND+.015),Vector3(demi*2,1.0,.03),"enduit",bas,false,true)
	_boite(Vector3(0,PLAFOND-.01,milieu),Vector3(demi*2,.02,long),"enduit",Color("#c4c0b2"),false,true)

## Une marche de dix centimètres, comme devant les vraies boutiques, avec une rampe
## de ciment : aucun saut pour entrer.
func _seuil() -> void:
	_boite(Vector3(0,SOL*.5,FOND*.5),Vector3(demi*2,SOL,-FOND),"carrelage",Color("#c9bda6"),true)
	var pente := .62
	var angle := atan2(SOL,pente)
	var rampe := _solide(Vector3(0,SOL*.5-.04*cos(angle),pente*.5-.04*sin(angle)),Vector3(demi*2,.08,pente/cos(angle)))
	rampe.rotation.x = angle
	var maille := PrismMesh.new()
	maille.left_to_right = 0.0
	maille.size = Vector3(pente,SOL+.004,demi*2-.1)
	maille.material = _matiere("beton",Color("#a39c8f"))
	var noeud := MeshInstance3D.new()
	noeud.mesh = maille
	# Le prisme est haut à sa gauche : tourné, il monte vers la boutique.
	noeud.rotation.y = -PI*.5
	noeud.position = Vector3(0,(SOL+.004)*.5,pente*.5)
	add_child(noeud)

func _etageres() -> void:
	var sombre := BOIS.darkened(.14)
	# Grand rayonnage à gauche, chargé jusqu'au plafond.
	var x := -demi+.03
	var debut := -5.85
	var long := -.62-debut
	_solide(Vector3(x+.15,1.35,debut+long*.5),Vector3(.30,2.5,long))
	var hauteurs: Array[float] = [.24,.60,.94,1.27,1.60,1.92,2.24]
	var rayons := [["lessive","farine","huile","savon"],["huile","lessive","farine","sucre","pates"],["tomate","lait","pois","sardine","bocal"],
		["sardine","tomate","lait","the","sucre","allumettes"],["biscuit","the","bocal","bougies","pois"],["chips","pates","jus","biscuit"],["chips","lessive","biscuit","the"]]
	for i: int in hauteurs.size():
		var y := hauteurs[i]
		var libre: float = (hauteurs[i+1] if i+1<hauteurs.size() else 2.66)-y-.03
		_boite(Vector3(x+.15,y-.011,debut+long*.5),Vector3(.30,.022,long),"bois",BOIS,false,true)
		_articles.planche(x+.30,y,debut+.03,debut+long-.03,.27,libre,1.0,rayons[i])
	for i: int in 6:
		_boite(Vector3(x+.15,1.36,debut+i*long/5.0),Vector3(.305,2.52,.025),"bois",sombre,false,true)
	# Petit rayonnage derrière la vendeuse.
	var mur := demi-.03
	_solide(Vector3(mur-.10,1.35,-1.95),Vector3(.20,2.5,2.6))
	rayons = [["lait","tomate","bocal"],["the","sucre","savon","allumettes"],["bocal","lait","bougies","sardine"],["biscuit","pois","savon"],["biscuit","the","allumettes"]]
	for i: int in 5:
		var y := .92+i*.36
		_boite(Vector3(mur-.10,y-.01,-1.95),Vector3(.20,.02,2.6),"bois",BOIS,false,true)
		_articles.planche(mur-.20,y,-3.22,-.68,.18,.33,-1.0,rayons[i])
	for z: float in [-3.25,-1.95,-.65]:
		_boite(Vector3(mur-.10,1.36,z),Vector3(.205,2.52,.025),"bois",sombre,false,true)
	# Mur du fond, face à la rue : rayons à droite, réserve à gauche.
	var large := demi+.40
	_solide(Vector3(demi-large*.5,1.35,FOND+.17),Vector3(large,2.5,.30))
	rayons = [["huile","eau"],["lessive","farine","sucre"],["tomate","pois","lait"],["the","biscuit","savon"],["pates","jus","sucre"],["chips","lessive"]]
	for i: int in 6:
		var y := .52+i*.36
		_boite(Vector3(demi-large*.5,y-.01,FOND+.17),Vector3(large,.02,.28),"bois",BOIS,false,true)
		_articles_fond.planche(FOND+.31,y,-demi+.04,large-demi-.03,.26,.33,1.0,rayons[i])
	for i: int in 4:
		_boite(Vector3(demi-.013-(large-.026)*i/3.0,1.36,FOND+.17),Vector3(.025,2.52,.285),"bois",sombre,false,true)

func _comptoir() -> void:
	var sombre := BOIS.darkened(.25)
	# Le comptoir et ses deux retours ferment la place de la vendeuse.
	_boite(Vector3(.45,.56,-1.85),Vector3(.40,.94,2.7),"bois",BOIS,true,true)
	_boite(Vector3(.45,1.045,-1.85),Vector3(.48,.035,2.76),"bois",sombre,false,true)
	_boite(Vector3((demi+.65)*.5,.56,-.55),Vector3(demi-.65,.94,.10),"bois",BOIS,true,true)
	_boite(Vector3((demi+.65)*.5,.50,-3.32),Vector3(demi-.65,.82,.06),"bois",sombre,true,true)
	var y := 1.063
	# Œufs en plateaux, près de la rue.
	for plateau: int in 3:
		var bas := y+plateau*.052
		_boite(Vector3(.45,bas+.014,-.72),Vector3(.29,.028,.29),"uni",Color("#8d8577"),false,true)
		for i: int in 30:
			if plateau<2 and i%6 in [1,2,3,4] and i/6 in [1,2,3]:
				continue
			_articles.poser("oeuf",Vector3(.336+(i%6)*.0456,bas+.012,-.834+floori(i/6.0)*.057),Vector3(.042,.054,.042),Color("#b98a62").lightened(.05*(i%3)),Color.WHITE,0)
	# Pain du jour sous une vitre.
	_boite(Vector3(.45,y+.01,-1.16),Vector3(.34,.02,.46),"bois",sombre,false,true)
	for i: int in 9:
		_articles.poser("pain",Vector3(.31+(i%3)*.075+.03*(i/3),y+.055+floori(i/3.0)*.06,-1.36),Vector3(.066,.40,.058),Color("#b27a3c").darkened(.06*(i%3)),Color.WHITE,0,0,PI*.5)
	var verre := _verre()
	for cote: Array in [[Vector3(.28,y+.13,-1.16),Vector3(.004,.26,.46)],[Vector3(.62,y+.13,-1.16),Vector3(.004,.26,.46)],[Vector3(.45,y+.26,-1.16),Vector3(.344,.004,.46)]]:
		_piece(_decor,cote[0],cote[1],verre).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bonbons, cahier de comptes, calculette.
	var bonbons: Array[Color] = [Color("#c23a55"),Color("#d9a02c"),Color("#3f8f6a"),Color("#d8d0bd")]
	for i: int in 4:
		_articles.poser("bocal",Vector3(.36+(i%2)*.17,y,-1.56-floori(i/2.0)*.17),Vector3(.145,.21,.145),bonbons[i],Color("#a8322a"),6)
	_boite(Vector3(.40,y+.008,-2.35),Vector3(.21,.016,.29),"uni",Color("#2c4a6b"),false,true)
	_boite(Vector3(.40,y+.018,-2.35),Vector3(.20,.006,.28),"uni",Color("#d9d4c4"),false,true)
	_boite(Vector3(.58,y+.01,-2.33),Vector3(.075,.02,.13),"uni",Color("#24282a"),false,true)
	# Balance : plateau, socle et cadran.
	_boite(Vector3(.47,y+.05,-2.85),Vector3(.22,.10,.26),"uni",Color("#b9462f"),false,true)
	_cylindre(Vector3(.47,y+.125,-2.85),Vector3(.27,.012,.27),Color("#b8b8b0"))
	_cylindre(Vector3(.47,y+.107,-2.85),Vector3(.05,.03,.05),Color("#7d7d78"))
	# Lampe de secours, posée là pour les coupures.
	_lanterne = _lumineuse(Color("#eaf2ff"))
	_piece(_decor,Vector3(.52,y+.12,-1.98),Vector3(.075,.15,.075),_lanterne)
	_boite(Vector3(.52,y+.022,-1.98),Vector3(.10,.044,.10),"uni",Color("#2e5c49"),false,true)
	_boite(Vector3(.52,y+.21,-1.98),Vector3(.10,.03,.10),"uni",Color("#2e5c49"),false,true)
	# Sachets et dosettes suspendus au-dessus du retour, face à la rue.
	_boite(Vector3((demi+.24)*.5,2.52,-.55),Vector3(demi-.24,.02,.02),"uni",Color("#6b6d68"),false,true)
	var teintes: Array[Color] = [Color("#b8402f"),Color("#2c62a4"),Color("#c39a2c"),Color("#3e7440"),Color("#d8d2c0"),Color("#7a3a6c")]
	for bande: int in 8:
		var ici := .33+bande*(demi-.46)/7.0
		for i: int in 5+bande%3:
			_articles.poser("sachet",Vector3(ici,2.38-i*.118,-.55),Vector3(.085,.115,.012),teintes[(bande*5)%6],teintes[(bande*3+2)%6],bande%5,.05*sin(bande*2.0+i))

func _verre() -> StandardMaterial3D:
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(.82,.90,.88,.13)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.roughness = .08
	return verre

## Réfrigérateur vitré : éclairé tant qu'il y a du courant.
func _boissons() -> void:
	var c := Vector3(demi-.33,SOL,-3.80)
	var blanc := Color("#c9ccc6")
	_solide(c+Vector3(0,.95,0),Vector3(.60,1.9,.70))
	_boite(c+Vector3(0,.10,0),Vector3(.60,.20,.70),"uni",Color("#2f3a3c"),false,true)
	_boite(c+Vector3(0,1.80,0),Vector3(.60,.20,.70),"uni",Color("#8f2c26"),false,true)
	for s: float in [-1.0,1.0]:
		_boite(c+Vector3(0,.95,s*.335),Vector3(.60,1.52,.03),"uni",blanc,false,true)
	_frigo = _lumineuse(Color("#cfe2e4"))
	_piece(_decor,c+Vector3(.27,.95,0),Vector3(.02,1.5,.64),_frigo)
	var boissons := ["jus","eau","jus","eau"]
	for i: int in 4:
		var y := c.y+.22+i*.36
		_boite(Vector3(c.x,y-.006,c.z),Vector3(.50,.01,.64),"uni",Color("#9aa09c"),false,true)
		_articles.planche(c.x-.22,y,c.z-.31,c.z+.31,.27,.34,-1.0,[boissons[i]])
	_piece(_decor,c+Vector3(-.295,.95,0),Vector3(.006,1.5,.64),_verre()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boite(c+Vector3(-.31,.95,-.29),Vector3(.02,.42,.02),"uni",Color("#4c5150"),false,true)

func _reserves() -> void:
	# Sacs ouverts : riz, haricots, arachides, farine de maïs.
	var grains: Array[Color] = [Color("#ddd6bf"),Color("#7a3526"),Color("#b07a4c"),Color("#d9bd6a")]
	for i: int in 4:
		var place := Vector3(demi-.30-(i%2)*.50,SOL,-4.52-floori(i/2.0)*.52)
		_articles.poser("sac",place,Vector3(.47,.56-.05*(i%3),.47),Color("#c9c0a6"),grains[i],3,i*1.3)
		_solide(place+Vector3(0,.27,0),Vector3(.44,.54,.44))
	# Porte de la réserve, fermée par un pagne plissé.
	var x := -demi+.70
	for s: float in [-1.0,1.0]:
		_boite(Vector3(x+s*.40,1.14,FOND+.05),Vector3(.06,2.08,.08),"bois",BOIS.darkened(.3),false,true)
	_boite(Vector3(x,2.17,FOND+.05),Vector3(.86,.06,.08),"bois",BOIS.darkened(.3),false,true)
	_boite(Vector3(x,1.12,FOND+.035),Vector3(.76,2.04,.01),"uni",Color("#1b1714"),false,true)
	for i: int in 12:
		var teinte := Color("#8c3a2c") if i%3!=1 else Color("#c4933a")
		_cylindre(Vector3(x-.345+i*.063,1.14,FOND+.075+.012*(i%2)),Vector3(.085,1.96,.05),teinte.darkened(.08*(i%2)))
	# Casiers consignés et bidons, contre le rayonnage du fond.
	for i: int in 3:
		_articles.poser("casier",Vector3(-.12,SOL+i*.27,FOND+.55),Vector3(.40,.26,.30),[Color("#8f2c26"),Color("#2c6a4a"),Color("#8f2c26")][i],Color.WHITE,0,.04*i)
	_solide(Vector3(-.12,SOL+.40,FOND+.55),Vector3(.42,.82,.32))

func _texte(contenu: String, lieu: Vector3, corps: int, couleur: Color, angle: float) -> Label3D:
	var texte := Label3D.new()
	texte.text = contenu
	texte.font_size = corps
	texte.pixel_size = .0016
	texte.modulate = couleur
	texte.shaded = true
	texte.outline_size = 0
	texte.position = lieu
	texte.rotation.y = angle
	return texte

func _affiches() -> void:
	# Cartons écrits à la main, sans marque ni prix.
	_boite(Vector3(.45,.72,-.492),Vector3(.36,.24,.006),"uni",Color("#b89a6c"),false,true)
	_boite(Vector3(1.02,.72,-.494),Vector3(.62,.30,.006),"uni",Color("#d8d2bf"),false,true)
	_decor.add_child(_texte("PAIN\nŒUFS",Vector3(.45,.72,-.486),52,Color("#2a2320"),0))
	_decor.add_child(_texte("LE CRÉDIT\nEST MORT",Vector3(1.02,.72,-.488),66,Color("#8f2018"),0))
	# Ardoise d'ouverture sur le pilier de l'immeuble.
	_boite(Vector3(demi+.17,1.62,.035),Vector3(.27,.15,.02),"uni",Color("#22302d"))
	_ardoise = _texte("",Vector3(demi+.17,1.62,.048),38,Color("#e8e4d4"),0)
	add_child(_ardoise)

func _fermeture() -> void:
	var tole := _matiere("rideau",Color("#8fa39f"))
	var maille := BoxMesh.new()
	maille.size = Vector3(demi*2-.05,HAUTEUR_RIDEAU,.03)
	# Pivot en haut : le rideau s'enroule vers le linteau. Texture calée sur le
	# monde : les lames gardent leur taille pendant la montée.
	var donnees := maille.get_mesh_arrays()
	var points: PackedVector3Array = donnees[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].y -= HAUTEUR_RIDEAU*.5
	donnees[Mesh.ARRAY_VERTEX] = points
	var pivot := ArrayMesh.new()
	pivot.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,donnees)
	pivot.surface_set_material(0,tole)
	_rideau = MeshInstance3D.new()
	_rideau.mesh = pivot
	_rideau.position = RIDEAU+Vector3(0,HAUTEUR_RIDEAU,0)
	add_child(_rideau)
	for s: float in [-1.0,1.0]:
		_boite(Vector3(s*(demi-.025),1.35,RIDEAU.z),Vector3(.05,2.5,.07),"uni",Color("#6d716c"))
	seuil_avant = _solide(Vector3(0,1.4,RIDEAU.z),Vector3(demi*2,2.8,.2))

func _omni(lieu: Vector3, couleur: Color, portee: float, ombre: bool) -> OmniLight3D:
	var lumiere := OmniLight3D.new()
	lumiere.position = lieu
	lumiere.light_color = couleur
	lumiere.omni_range = portee
	lumiere.shadow_enabled = ombre
	# Ombres calculées seulement pour qui est devant ou dans la boutique.
	lumiere.distance_fade_enabled = true
	lumiere.distance_fade_begin = 40.0
	lumiere.distance_fade_shadow = 9.0
	lumiere.distance_fade_length = 4.0
	lumiere.visible = false
	_decor.add_child(lumiere)
	return lumiere

func _lumieres() -> void:
	var blanc := Color("#e6f0e4")
	_tube = _lumineuse(blanc)
	lampe = _omni(Vector3(-.35,2.45,-2.0),blanc,4.6,true)
	lampe_fond = _omni(Vector3(-.2,2.45,-4.9),blanc,3.6,false)
	secours = _omni(Vector3(.50,1.45,-1.98),Color("#dfeaff"),4.2,false)
	secours.light_energy = .55
	for z: float in [-2.0,-4.9]:
		_boite(Vector3(-.35,2.70,z),Vector3(.06,.05,1.24),"uni",Color("#d5d5cc"),false,true)
		_piece(_decor,Vector3(-.35,2.66,z),Vector3(.028,.028,1.18),_tube).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fil apparent d'un tube à l'autre.
	_boite(Vector3(-.35,2.722,-3.45),Vector3(.012,.012,1.7),"uni",Color("#2c2c2a"),false,true)
	# Le jour de la rue n'entre pas à travers les murs.
	sonde = ReflectionProbe.new()
	sonde.size = Vector3(demi*2,PLAFOND,-FOND-.3)
	sonde.position = Vector3(0,PLAFOND*.5,FOND*.5-.15)
	sonde.interior = true
	sonde.box_projection = true
	sonde.intensity = .35
	sonde.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	sonde.ambient_color = Color("#d8dccf")
	_decor.add_child(sonde)

func _poser_vendeuse() -> void:
	vendeuse = Personne.new()
	vendeuse.configure("Vendeuse",Color("#b9603a"),Color("#4a3a52"),Color("#5d3928"))
	# Comme les passants : elle tient au sol sans pousser personne.
	vendeuse.collision_layer = 0
	vendeuse.position = Vector3(1.0,SOL+.02,-1.9)
	add_child(vendeuse)
	vendeuse.figure.rotation.y = PI*.5   # vers le comptoir
