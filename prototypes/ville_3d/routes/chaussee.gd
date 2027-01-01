extends Node3D
## Rue d'Akwa : chaussée, bordures, trottoirs, caniveaux et petits débris.
## Remplace l'aspect de l'ancienne chaussée de city.gd, sans aucune collision :
## le sol physique, les trajets et les lieux de mission ne changent pas.
## Références et ce qui reste supposé : docs/REFERENCES_ROUTES_CAMEROUN.md
const Reglages = preload("res://reglages/routes.gd")
const DEMI_VOIE := 4.5
const FIN_VOIE := 81.0
const CARREFOUR := 85.0       ## axe des deux rues transversales
const TROTTOIR := 87.0
const FACADE := 9.55
const CANIVEAU := 5.63        ## milieu du caniveau
const DALLE := .5
const RANGS := 348
const PASSAGES := [-47.0,64.0]
const GRILLES := [-60.0,-23.0,31.0,69.0]
const TAMPONS := [Vector2(1.05,-12.5),Vector2(-2.1,-52.0),Vector2(2.2,41.0),Vector2(-.7,20.0)]
const ARBRES := [-69.0,-39.0,-2.0,26.0,68.0]
const SECTEURS := ["bureaux","commerces","cour"]

var reglages: Array = Reglages.defaults()
var detail := true
var matieres: Array[ShaderMaterial] = []
var rangs_dalles: Image       ## ordre dans lequel les dalles disparaissent
var dalles: Image             ## 1 = manquante ; la même image sert au jeu et au shader
var pierres: MultiMeshInstance3D
var dechets: MultiMeshInstance3D

func construire() -> void:
	name = "Routes"
	var sol := _matiere("chaussee","bitume")
	var texture: Texture2D = load("res://routes/etat_chaussee.webp")
	sol.set_shader_parameter("etat_tex",texture)
	_poser(_maillage_chaussee(),sol,"Chaussee")
	var ciment := _matiere("trottoir","beton")
	rangs_dalles = _rangs_dalles()
	dalles = Image.create(RANGS,2,false,Image.FORMAT_L8)
	_poser(_maillage_trottoirs(),ciment,"Trottoirs")
	pierres = _lot("Gravats",_caillou(),40.0)
	dechets = _lot("Dechets",_papier(),32.0)
	regler(reglages,true,true)

## Applique les réglages F2 d'un secteur à l'autre. « fin » est faux en qualité basse.
func regler(valeurs: Array, fin: bool, forcer := false) -> void:
	if not forcer and fin==detail and valeurs==reglages:
		return
	reglages = valeurs.duplicate(true)
	detail = fin
	var etat := PackedVector4Array()
	for id in SECTEURS:
		var s := secteur(id)
		etat.append(Vector4(s.usure,s.trous,s.sable,s.marquage))
	for m in matieres:
		m.set_shader_parameter("etat",etat)
		m.set_shader_parameter("detail",detail)
	_ouvrir_dalles()
	_semer()

func secteur(id: String) -> Dictionary:
	for s in reglages:
		if s.id==id:
			return s
	return Reglages.defaults()[SECTEURS.find(id)]

## Mélange entre secteurs, identique à poids_secteurs() du shader.
func valeur(champ: String, z: float) -> float:
	var sud := smoothstep(21.0,33.0,z)
	var nord := 1.0-smoothstep(-34.0,-22.0,z)
	return secteur("bureaux")[champ]*nord+secteur("commerces")[champ]*(1.0-nord-sud)+secteur("cour")[champ]*sud

## Vrai si la dalle de caniveau située en z manque de ce côté (-1 ou 1).
func dalle_ouverte(cote: float, z: float) -> bool:
	var rang := clampi(int(floorf((z+TROTTOIR)/DALLE)),0,RANGS-1)
	return dalles.get_pixel(rang,1 if cote<0.0 else 0).r>.5

## Une dalle est ouverte ou fermée en entier : le réglage est lu en son milieu.
func _ouvrir_dalles() -> void:
	for rang in RANGS:
		var seuil := valeur("dalles",-TROTTOIR+(rang+.5)*DALLE)-.0001
		for ligne in 2:
			dalles.set_pixel(rang,ligne,Color.WHITE if rangs_dalles.get_pixel(rang,ligne).r<seuil else Color.BLACK)
	matieres[1].set_shader_parameter("dalles_tex",ImageTexture.create_from_image(dalles))

func _matiere(shader: String, texture: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://routes/%s.gdshader" % shader)
	m.set_shader_parameter("couleur_tex",load("res://materiaux/%s_couleur.jpg" % texture))
	m.set_shader_parameter("normale_tex",load("res://materiaux/%s_normale.png" % texture))
	m.set_shader_parameter("taches_tex",load("res://materiaux/taches.png"))
	matieres.append(m)
	return m

func _poser(maillage: ArrayMesh, matiere: Material, nom: String) -> void:
	maillage.surface_set_material(0,matiere)
	var noeud := MeshInstance3D.new()
	noeud.name = nom
	noeud.mesh = maillage
	# Rien ne dépasse de dix centimètres : aucune ombre utile à calculer.
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(noeud)

## Quatre coins vus du dessus dans le sens horaire de Godot.
static func _quad(outil: SurfaceTool, coins: Array, normale: Vector3, couleur: Color, uv: Array, uv2: Array) -> void:
	for i in [0,1,2,0,2,3]:
		outil.set_normal(normale)
		outil.set_color(couleur)
		outil.set_uv(uv[i])
		outil.set_uv2(uv2[i])
		outil.add_vertex(coins[i])

# --- Chaussée -----------------------------------------------------------------

## Bombement : l'eau file vers les bordures. Les roues roulent à la même hauteur
## qu'avant, à deux centimètres du sol physique.
static func hauteur(x: float) -> float:
	return lerpf(.030,.013,pow(clampf(absf(x)/DEMI_VOIE,0,1),2.0))

func _maillage_chaussee() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bandes := [-4.52,-3.4,-1.8,0.0,1.8,3.4,4.52]
	for i in bandes.size()-1:
		for k in 27:
			var z0 := -FIN_VOIE+6.0*k
			_dalle_sol(outil,Vector2(bandes[i],z0),Vector2(bandes[i+1],z0+6.0),false,0.0)
	for zc in [-CARREFOUR,CARREFOUR]:
		for i in 4:
			for k in 10:
				var x0 := -29.0+5.8*k
				# Pas d'amas de sable au milieu du carrefour.
				_dalle_sol(outil,Vector2(x0,-4.0+2.0*i),Vector2(x0+5.8,-2.0+2.0*i),true,zc)
	return outil.commit()

func _dalle_sol(outil: SurfaceTool, a: Vector2, b: Vector2, travers: bool, zc: float) -> void:
	for c in [a,Vector2(b.x,a.y),b,a,b,Vector2(a.x,b.y)]:
		var bord := 1.0
		if travers:
			outil.set_normal(Vector3.UP)
			var u: float = c.y*DEMI_VOIE/4.0
			# Au croisement, le côté qui rejoint la rue reste roulé, donc propre.
			if signf(c.y)!=signf(zc):
				bord = smoothstep(4.6,8.0,absf(c.x))
			outil.set_uv(Vector2(u/10.24+.5,(c.x+signf(zc)*41.0)/178.0+.5))
			outil.set_uv2(Vector2(u,c.x))
			outil.set_color(Color(bord,0,0))
			outil.add_vertex(Vector3(c.x,.021,zc+c.y))
		else:
			bord = 1.0-smoothstep(76.0,81.0,absf(c.y))
			outil.set_normal(Vector3(c.x*.0017,1,0).normalized())
			outil.set_uv(Vector2(c.x/10.24+.5,c.y/178.0+.5))
			outil.set_uv2(c)
			outil.set_color(Color(bord,1,0))
			outil.add_vertex(Vector3(c.x,hauteur(c.x),c.y))

# --- Trottoirs, bordures, grilles ---------------------------------------------

func _maillage_trottoirs() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 50917
	var nul := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	for s in [-1.0,1.0]:
		for k in 29:
			var z0 := -TROTTOIR+6.0*k
			_a_plat(outil,s,4.66,FACADE+.05,z0,z0+6.0,.05,Color(1,0,0),nul)
		# Bordures d'un mètre, posées une à une : affaissées, cassées ou absentes.
		var z := -FIN_VOIE
		while z<FIN_VOIE-.01:
			var haut := .092+rng.randf_range(-.008,.006)
			var avance := rng.randf_range(-.012,.012)
			var hasard := rng.randf()
			var pres_passage: bool = PASSAGES.any(func(p): return absf(z+.5-p)<1.6)
			var pres_grille: bool = GRILLES.any(func(p): return absf(z+.5-p)<.6)
			if pres_passage:
				haut = .055             # bordure basse devant un passage piéton
			elif hasard<.06:
				haut = .035             # bloc arraché
			elif hasard<.16:
				haut = rng.randf_range(.052,.075)
			var fin := z+1.0
			var teinte := Color(0,0,rng.randf(),.16 if pres_grille else 1.0)
			if pres_grille:
				haut = .088             # avaloir : bouche noire sous la bordure
			_bordure(outil,s,z,fin,4.5+avance,4.7,haut,teinte,nul)
			z = fin
		for g in GRILLES:
			var uv := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
			_a_plat(outil,s,4.02,4.44,g-.5,g+.5,.026,Color(0,1,0),uv)
	for t in TAMPONS:
		var uv := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		_a_plat(outil,1.0,t.x-.33,t.x+.33,t.y-.33,t.y+.33,hauteur(t.x)+.007,Color(0,1,1),uv)
	return outil.commit()

func _a_plat(outil: SurfaceTool, s: float, a: float, b: float, z0: float, z1: float, y: float, couleur: Color, uv2: Array) -> void:
	var x0 := minf(s*a,s*b)
	var x1 := maxf(s*a,s*b)
	var nul := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	_quad(outil,[Vector3(x0,y,z0),Vector3(x1,y,z0),Vector3(x1,y,z1),Vector3(x0,y,z1)],Vector3.UP,couleur,nul,uv2)

func _bordure(outil: SurfaceTool, s: float, z0: float, z1: float, a: float, b: float, haut: float, couleur: Color, nul: Array) -> void:
	var dessus := Color(couleur.r,couleur.g,couleur.b,1.0)
	# Arête cassée à 45 degrés : elle accroche la lumière comme un vrai bloc usé.
	var arete := .018
	_a_plat(outil,s,a+arete,b,z0,z1,haut,dessus,nul)
	var bas := Vector3(s*a,0,0)
	var mi := Vector3(s*a,haut-arete,0)
	var top := Vector3(s*(a+arete),haut,0)
	_face(outil,s,bas,mi,z0,z1,Vector3(-s,0,0),couleur,nul)
	_face(outil,s,mi,top,z0,z1,Vector3(-s,1,0).normalized(),dessus,nul)
	if haut>.05:
		_face(outil,-s,Vector3(s*b,.05,0),Vector3(s*b,haut,0),z0,z1,Vector3(s,0,0),dessus,nul)

func _face(outil: SurfaceTool, s: float, bas: Vector3, haut: Vector3, z0: float, z1: float, normale: Vector3, couleur: Color, nul: Array) -> void:
	var za := z0 if s>0.0 else z1
	var zb := z1 if s>0.0 else z0
	_quad(outil,[Vector3(bas.x,bas.y,za),Vector3(haut.x,haut.y,za),Vector3(haut.x,haut.y,zb),Vector3(bas.x,bas.y,zb)],normale,couleur,nul,nul)

## Rang d'ouverture de chaque dalle, de 0 à 1 : le réglage F2 ouvre les plus bas.
## Des dalles voisines manquent souvent ensemble ; jamais devant un passage piéton.
func _rangs_dalles() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8123
	var image := Image.create(RANGS,2,false,Image.FORMAT_RF)
	for cote in 2:
		var rangs := []
		for i in RANGS:
			rangs.append(rng.randf())
		for i in range(1,RANGS):
			if rangs[i-1]<.06 and rng.randf()<.45:
				rangs[i] = rangs[i-1]+.001
		for i in RANGS:
			var z := -TROTTOIR+(i+.5)*DALLE
			if absf(z)>80.0 or PASSAGES.any(func(p): return absf(z-p)<3.0):
				rangs[i] = 1.0
			image.set_pixel(i,cote,Color(rangs[i],0,0))
	return image

# --- Débris -------------------------------------------------------------------

func _lot(nom: String, maillage: Mesh, portee: float) -> MultiMeshInstance3D:
	var noeud := MultiMeshInstance3D.new()
	noeud.name = nom
	noeud.multimesh = MultiMesh.new()
	noeud.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	noeud.multimesh.use_colors = true
	noeud.multimesh.mesh = maillage
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	noeud.set_meta("portee",portee)
	add_child(noeud)
	return noeud

static func _matiere_simple(rugosite: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rugosite
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _caillou() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	outil.set_smooth_group(-1)
	var tour: Array[Vector3] = []
	for i in 6:
		var a := TAU*i/6.0
		tour.append(Vector3(cos(a),0,sin(a))*rng.randf_range(.36,.55))
	for i in 6:
		var p := tour[i]
		var q := tour[(i+1)%6]
		var hp := p*.72+Vector3(0,.42+.1*(i%3),0)
		var hq := q*.72+Vector3(0,.42+.1*((i+1)%6%3),0)
		for v in [p,hp,hq,p,hq,q,hp,Vector3(.05,.60,0),hq]:
			outil.add_vertex(v)
	outil.generate_normals()
	var maillage := outil.commit()
	maillage.surface_set_material(0,_matiere_simple(.95))
	return maillage

## Papier ou sachet froissé : quatre triangles dont le centre se soulève.
static func _papier() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	outil.set_smooth_group(-1)
	var coins := [Vector3(-.5,.02,-.38),Vector3(.46,.10,-.5),Vector3(.5,0,.42),Vector3(-.42,.14,.5)]
	for i in 4:
		for v in [coins[i],coins[(i+1)%4],Vector3(.06,.24,-.04)]:
			outil.add_vertex(v)
	outil.generate_normals()
	var maillage := outil.commit()
	maillage.surface_set_material(0,_matiere_simple(.6))
	return maillage

func _semer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60211
	var places: Array[Transform3D] = []
	var couleurs: Array[Color] = []
	# Morceaux de dalle au bord des ouvertures.
	for i in RANGS:
		for cote in [1.0,-1.0]:
			var z := -TROTTOIR+(i+.5)*DALLE
			if not dalle_ouverte(cote,z):
				continue
			for k in 2:
				var t := rng.randf_range(.07,.24)
				var x: float = cote*(CANIVEAU+(.42+rng.randf()*.16)*(-1.0 if k==0 else 1.0))
				places.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(t*1.5,t*.6,t)),Vector3(x,.05,z+rng.randf_range(-.3,.3))))
				couleurs.append(Color("#7d766a").darkened(rng.randf()*.3))
	# Gravier roulé contre la bordure.
	for i in 220:
		var z := rng.randf_range(-80,80)
		var garde: bool = rng.randf()<valeur("usure",z)
		var cote: float = rng.randi_range(0,1)*2.0-1.0
		var t := rng.randf_range(.02,.055)
		var base := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(t*1.4,t,t))
		var ou := Vector3(cote*(4.46-absf(rng.randfn(0,.28))),.014,z)
		if garde:
			places.append(Transform3D(base,ou))
			couleurs.append(Color("#6f675b").lightened(rng.randf()*.15))
	_remplir(pierres,places,couleurs)
	places = []
	couleurs = []
	var teintes := [Color("#1d1d20"),Color("#1d1d20"),Color("#33507e"),Color("#cfd2cd"),Color("#d9dedb"),Color("#8d6b45"),Color("#a59a86"),Color("#7d2f27")]
	for i in 230:
		var z := rng.randf_range(-80,80)
		var garde: bool = rng.randf()<valeur("dechets",z)
		var cote: float = rng.randi_range(0,1)*2.0-1.0
		var tirage := rng.randf()
		var x := 4.42-absf(rng.randfn(0,.10)) if tirage<.55 else 4.86+rng.randf()*.35 if tirage<.75 else FACADE-.25-absf(rng.randfn(0,.2))
		var t := rng.randf_range(.07,.20)
		var base := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(t,t*rng.randf_range(.5,1.3),t*.8))
		var teinte: Color = teintes[rng.randi_range(0,teintes.size()-1)]
		if garde:
			places.append(Transform3D(base,Vector3(cote*x,.016 if x<4.5 else .052,z)))
			couleurs.append(teinte)
	# Feuilles sèches sous les arbres du trottoir.
	for z in ARBRES:
		for i in 26:
			var cote: float = rng.randi_range(0,1)*2.0-1.0
			var x := clampf(8.4+rng.randfn(0,1.7),4.75,9.4)
			var t := rng.randf_range(.05,.11)
			places.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(t,t*.5,t*.55)),Vector3(cote*x,.051,z+rng.randfn(0,1.8))))
			couleurs.append(Color("#6b4a26").lerp(Color("#8d7a33"),rng.randf()))
	_remplir(dechets,places,couleurs)

func _remplir(noeud: MultiMeshInstance3D, places: Array[Transform3D], couleurs: Array[Color]) -> void:
	noeud.multimesh.instance_count = 0
	noeud.multimesh.instance_count = places.size()
	for i in places.size():
		noeud.multimesh.set_instance_transform(i,places[i])
		noeud.multimesh.set_instance_color(i,couleurs[i])
