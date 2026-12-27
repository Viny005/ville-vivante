extends Node3D
## Marchandises de la boutique, sans marque : quelques formes et beaucoup de copies.
## Une forme = un seul appel de dessin. Les produits sont rangés par séries, comme
## sur de vrais rayons. Repère : base de l'objet au sol, taille en mètres.
const MATIERE := preload("res://interieurs/produits.gdshader")
const SEGMENTS := 10
## Ne se dessine plus au-delà de cette distance (m).
const PORTEE := 26.0

## forme, taille (l, h, p), étages empilés, première couleur, seconde couleur, motif
const ARTICLES := {
	"tomate":["conserve",Vector3(.07,.085,.07),3,"#a92a20","#e0b23c",0],
	"lait":["conserve",Vector3(.075,.08,.075),3,"#d9d6c8","#28558c",3],
	"pois":["conserve",Vector3(.075,.11,.075),2,"#3e7440","#dcd4b8",4],
	"sardine":["boite",Vector3(.107,.028,.076),6,"#c39a2c","#a1281f",2],
	"sucre":["boite",Vector3(.10,.17,.06),1,"#dfe0dc","#2f6ba0",0],
	"savon":["boite",Vector3(.10,.055,.065),4,"#c9a76a","#7a5530",2],
	"the":["boite",Vector3(.13,.075,.07),3,"#c8a12e","#9b2a22",1],
	"biscuit":["boite",Vector3(.18,.055,.07),4,"#8a4a26","#e2c98a",1],
	"allumettes":["boite",Vector3(.12,.075,.08),3,"#b43a28","#e0c050",4],
	"bougies":["boite",Vector3(.08,.19,.05),1,"#2f5c94","#d9d3bf",0],
	"huile":["bouteille",Vector3(.075,.27,.075),1,"#c9952a","#a82a20",0],
	"eau":["bouteille",Vector3(.072,.30,.072),1,"#a9c3c9","#2a62a0",0],
	"jus":["bouteille",Vector3(.062,.21,.062),1,"#a5401c","#d8a52c",0],
	"bocal":["bocal",Vector3(.08,.125,.08),2,"#d8cfae","#3a6a9c",0],
	"pates":["sachet",Vector3(.09,.27,.05),1,"#d9b54a","#2c5a92",3],
	"lessive":["sachet",Vector3(.14,.20,.06),1,"#2c62a4","#e4dcc8",2],
	"farine":["sachet",Vector3(.13,.19,.08),1,"#ddd6c4","#a93a2a",0],
	"chips":["sachet",Vector3(.15,.20,.07),1,"#c26a24","#e2cf80",2]}
## Trois teintes de plus par article : un rayon n'est jamais d'une seule couleur.
const VARIANTES := ["#a92a20","#2c62a4","#3e7440","#c39a2c","#7a3a6c","#d8d2c0","#c26a24","#2a7a7c"]

var _formes := {}
var _lots := {}
var _poses: Array[MultiMeshInstance3D] = []
var _hasard := RandomNumberGenerator.new()

func _init(graine := 1280) -> void:
	_hasard.seed = graine

func poser(forme: String, base: Vector3, taille: Vector3, une: Color, deux: Color, motif: int, angle := 0.0, penche := 0.0) -> void:
	if not _lots.has(forme):
		_lots[forme] = []
	var sens := Basis.from_euler(Vector3(penche,angle,0))*Basis.from_scale(taille)
	_lots[forme].append([Transform3D(sens,base),une,Color(deux.r,deux.g,deux.b,(clampi(motif,0,6)+_hasard.randf_range(.05,.95))/7.0)])

## Remplit une planche de debut à fin (selon z local) avec des séries d'articles.
## x : devant de la planche, sens : +1 si le client regarde vers -X, fond : profondeur.
func planche(x: float, y: float, debut: float, fin: float, fond: float, libre: float, sens: float, choix: Array) -> void:
	var possibles := choix.filter(func(nom: String) -> bool: return ARTICLES[nom][1].y<=libre-.03 and ARTICLES[nom][1].z<=fond)
	var z := debut
	while z<fin-.05 and not possibles.is_empty():
		var nom: String = possibles[_hasard.randi()%possibles.size()]
		var a: Array = ARTICLES[nom]
		var taille: Vector3 = a[1]
		var une := Color(str(a[3]))
		var deux := Color(str(a[4]))
		if _hasard.randf()<.45 and a[0]!="bocal":
			une = Color(VARIANTES[_hasard.randi()%VARIANTES.size()])
		var pas := taille.x+.008
		var faces := _hasard.randi_range(3,7) if taille.x<.1 else _hasard.randi_range(2,4)
		var etages := mini(int(a[2]),floori((libre-.03)/taille.y))
		for i: int in faces:
			if z+pas>fin:
				break
			# Un vide de temps en temps : quelqu'un vient d'acheter.
			var pile := etages if _hasard.randf()>.16 else _hasard.randi_range(0,etages-1)
			for rang: int in floori(fond/(taille.z+.006)):
				if rang>1:
					break
				for e: int in (pile if rang==0 else etages):
					var recul := .012+taille.z*.5+rang*(taille.z+.006)+_hasard.randf_range(0,.008)
					poser(a[0],Vector3(x-sens*recul,y+e*taille.y,z+pas*.5+_hasard.randf_range(-.003,.003)),taille,une,deux,a[5],PI*.5*sens+_hasard.randf_range(-.07,.07))
			z += pas
		z += _hasard.randf_range(.005,.03)

func terminer() -> void:
	var matiere := ShaderMaterial.new()
	matiere.shader = MATIERE
	for forme: String in _lots:
		var places: Array = _lots[forme]
		# Ordre mêlé, mais toujours le même : garnir() retire ensuite les derniers.
		for i: int in range(places.size()-1,0,-1):
			var j := _hasard.randi()%(i+1)
			var garde: Array = places[i]
			places[i] = places[j]
			places[j] = garde
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.use_colors = true
		lot.use_custom_data = true
		lot.mesh = _forme(forme)
		lot.instance_count = places.size()
		for i: int in places.size():
			lot.set_instance_transform(i,places[i][0])
			lot.set_instance_color(i,(places[i][1] as Color).srgb_to_linear())
			var deux: Color = places[i][2]
			var lineaire := deux.srgb_to_linear()
			lot.set_instance_custom_data(i,Color(lineaire.r,lineaire.g,lineaire.b,deux.a))
		var noeud := MultiMeshInstance3D.new()
		noeud.name = forme.capitalize()
		noeud.multimesh = lot
		noeud.material_override = matiere
		noeud.visibility_range_end = PORTEE
		noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if forme in ["sac","bassine","casier","bidon"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(noeud)
		_poses.append(noeud)
	_lots.clear()

## part : 0 rayons vides, 1 rayons pleins. Sacs, casiers et bidons restent.
func garnir(part: float) -> void:
	for noeud in _poses:
		var tout := noeud.multimesh.instance_count
		var fixe := noeud.name.to_lower() in ["sac","bassine","casier","bidon"]
		noeud.multimesh.visible_instance_count = -1 if fixe or part>=1.0 else roundi(tout*clampf(part,0,1))

func nombre() -> int:
	var total := 0
	for noeud in _poses:
		var vus := noeud.multimesh.visible_instance_count
		total += noeud.multimesh.instance_count if vus<0 else vus
	return total

# --- Formes, dans un cube d'un mètre posé au sol ------------------------------

func _forme(nom: String) -> ArrayMesh:
	if not _formes.has(nom):
		match nom:
			"boite": _formes[nom] = _pave()
			"casier": _formes[nom] = _pave(2.0)
			"sachet": _formes[nom] = _coussin()
			"conserve": _formes[nom] = _tour([[0,0,1],[.47,0,1],[.5,.04,1],[.485,.06,0],[.485,.94,0],[.5,.96,1],[.47,1,1],[.44,.96,1],[0,.96,1]])
			"bocal": _formes[nom] = _tour([[.42,0,2],[.5,.06,2],[.5,.12,0],[.5,.70,0],[.5,.76,2],[.43,.82,2],[.45,.82,1],[.45,1,1],[0,1,1]])
			"bouteille": _formes[nom] = _tour([[.42,0,2],[.5,.04,2],[.5,.24,0],[.5,.54,0],[.5,.64,2],[.36,.78,2],[.18,.88,2],[.17,.92,1],[.2,.92,1],[.2,1,1],[0,1,1]])
			"sac": _formes[nom] = _tour([[.40,0,0],[.5,.14,0],[.49,.55,0],[.44,.80,0],[.47,.88,2],[.45,.94,2],[.40,.90,2],[.38,.82,3],[.20,.92,3],[0,.97,3]])
			"bassine": _formes[nom] = _tour([[.34,0,2],[.46,.85,2],[.5,.92,2],[.49,1,2],[.44,.92,2],[.42,.75,3],[0,.95,3]])
			"bidon": _formes[nom] = _tour([[.44,0,2],[.5,.05,2],[.5,.72,2],[.36,.84,2],[.16,.88,2],[.15,.91,1],[.17,.91,1],[.17,1,1],[0,1,1]],8)
			"oeuf": _formes[nom] = _tour([[0,0,2],[.28,.06,2],[.45,.25,2],[.5,.42,2],[.42,.68,2],[.24,.90,2],[0,1,2]],10,true)
			"pain": _formes[nom] = _tour([[0,0,2],[.30,.03,2],[.5,.14,2],[.5,.86,2],[.30,.97,2],[0,1,2]],10,true)
	return _formes[nom]

## Solide de révolution. profil : [rayon, hauteur, zone de matière].
## lisse : une seule courbe continue, sans arête entre les anneaux.
func _tour(profil: Array, segments := SEGMENTS, lisse := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for k: int in profil.size()-1:
		var a: Array = profil[k]
		var b: Array = profil[k+1]
		var pentes: Array[Vector2] = []
		for bout: int in [k,k+1]:
			var avant: Array = profil[maxi(bout-1,0)] if lisse else a
			var apres: Array = profil[mini(bout+1,profil.size()-1)] if lisse else b
			pentes.append(Vector2(apres[1]-avant[1],avant[0]-apres[0]).normalized())
		for i: int in segments+1:
			var t := TAU*i/segments
			for cote: int in 2:
				var bout: Array = [a,b][cote]
				st.set_normal(Vector3(cos(t)*pentes[cote].x,pentes[cote].y,sin(t)*pentes[cote].x))
				# L'étiquette se répète deux fois autour de l'objet.
				st.set_uv(Vector2(2.0*i/segments,1.0-float(bout[1])))
				st.set_uv2(Vector2(minf(a[2],b[2]) if a[2]==0 and b[2]==0 else maxf(a[2],b[2]),0))
				st.add_vertex(Vector3(cos(t)*bout[0],bout[1],sin(t)*bout[0]))
		for i: int in segments:
			var p := n+i*2
			for d: int in [0,2,1,1,2,3]:
				st.add_index(p+d)
		n += (segments+1)*2
	return st.commit()

func _pave(zone := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for face: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN]:
		var haut := Vector3.UP if absf(face.y)<.5 else Vector3.BACK
		var droite := haut.cross(face)
		for coin: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			st.set_normal(face)
			st.set_uv(Vector2(coin.x,1.0-coin.y))
			st.set_uv2(Vector2(zone,0))
			st.add_vertex(Vector3(0,.5,0)+face*.5+droite*(coin.x-.5)+haut*(coin.y-.5))
		for d: int in [0,2,1,0,3,2]:
			st.add_index(n+d)
		n += 4
	return st.commit()

## Sachet gonflé, soudé en haut et en bas.
func _coussin() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pas := 5
	var n := 0
	for cote: float in [1.0,-1.0]:
		for j: int in pas+1:
			for i: int in pas+1:
				var u := float(i)/pas
				var v := float(j)/pas
				var gonfle := pow(sin(PI*u),.6)*pow(sin(PI*clampf((v-.05)/.9,0,1)),.5)
				st.set_uv(Vector2(u if cote>0 else 1.0-u,1.0-v))
				st.set_uv2(Vector2.ZERO)
				st.set_smooth_group(0 if cote>0 else 1)
				st.add_vertex(Vector3(u-.5,v,cote*.5*gonfle))
		for j: int in pas:
			for i: int in pas:
				var p := n+j*(pas+1)+i
				var ordre := [0,pas+1,1,1,pas+1,pas+2] if cote>0 else [0,1,pas+1,1,pas+2,pas+1]
				for d: int in ordre:
					st.add_index(p+d)
		n += (pas+1)*(pas+1)
	st.generate_normals()
	return st.commit()
