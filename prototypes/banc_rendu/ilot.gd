class_name IlotDouala
extends Node3D
## Construit un îlot à partir du JSON de tools/importer_douala.py.
## Les maillages sont regroupés par dalles de 80 m : culling et streaming futurs.

const DALLE := 80.0
const HAUT_TROTTOIR := 0.14
const ENSEIGNES := ["ALIMENTATION", "QUINCAILLERIE", "CALL BOX", "PRESSING", "COIFFURE", "PHARMACIE",
	"BOULANGERIE", "TISSUS", "PIÈCES AUTO", "PHOTO", "LIBRAIRIE", "SNACK BAR", "TÉLÉPHONIE", "FROID"]

var donnees: Dictionary
var bruit: Texture2D
var nombre_batiments := 0
var _surfaces := {}
var _materiaux := {}

func charger(chemin: String) -> bool:
	var contenu = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	if not contenu is Dictionary or contenu.get("format") != 1:
		push_error("Îlot illisible : " + chemin)
		return false
	donnees = contenu
	return true

func construire() -> void:
	_creer_materiaux()
	_sol()
	for b in donnees.batiments:
		_batiment(b)
	_poteaux()
	for cle in _surfaces:
		var outil: SurfaceTool = _surfaces[cle]
		var noeud := MeshInstance3D.new()
		noeud.mesh = outil.commit()
		noeud.material_override = _materiaux[cle[0]]
		noeud.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		add_child(noeud)
		if cle[0] in ["facade", "chaussee", "trottoir", "terre"]:
			noeud.create_trimesh_collision()
	_surfaces.clear()

func _creer_materiaux() -> void:
	for nom in ["chaussee", "trottoir", "terre"]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/chaussee.gdshader")
		var base := "res://textures/" + ("asphalt" if nom == "chaussee" else "concrete")
		m.set_shader_parameter("albedo_tex", load(base + "_color.png"))
		m.set_shader_parameter("normale_tex", load(base + "_normal.png"))
		m.set_shader_parameter("bruit_tex", bruit)
		_materiaux[nom] = m
	_materiaux.chaussee.set_shader_parameter("teinte", Color(0.33, 0.325, 0.315))
	_materiaux.trottoir.set_shader_parameter("teinte", Color(0.66, 0.62, 0.56))
	_materiaux.trottoir.set_shader_parameter("quantite_poussiere", 0.5)
	_materiaux.trottoir.set_shader_parameter("fissures", 0.4)
	_materiaux.terre.set_shader_parameter("teinte", Color(0.50, 0.33, 0.22))
	_materiaux.terre.set_shader_parameter("quantite_poussiere", 0.9)
	_materiaux.terre.set_shader_parameter("fissures", 0.0)
	var facade := ShaderMaterial.new()
	facade.shader = preload("res://shaders/facade.gdshader")
	facade.set_shader_parameter("enduit_tex", load("res://textures/plaster_color.png"))
	facade.set_shader_parameter("enduit_normale", load("res://textures/plaster_normal.png"))
	facade.set_shader_parameter("bruit_tex", bruit)
	_materiaux.facade = facade
	var toit := ShaderMaterial.new()
	toit.shader = preload("res://shaders/toit.gdshader")
	toit.set_shader_parameter("bruit_tex", bruit)
	_materiaux.toit = toit
	var beton := StandardMaterial3D.new()
	beton.vertex_color_use_as_albedo = true
	beton.vertex_color_is_srgb = true
	beton.roughness = 0.85
	beton.albedo_texture = load("res://textures/concrete_color.png")
	beton.uv1_triplanar = true
	beton.uv1_world_triplanar = true
	beton.uv1_scale = Vector3.ONE * 0.4
	_materiaux.volume = beton
	var grille := ShaderMaterial.new()
	grille.shader = preload("res://shaders/grille.gdshader")
	_materiaux.grille = grille
	var marquage := StandardMaterial3D.new()
	marquage.albedo_color = Color(0.72, 0.70, 0.64, 0.75)
	marquage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marquage.roughness = 0.7
	_materiaux.marquage = marquage

func _surface(genre: String, x: float, z: float) -> SurfaceTool:
	var cle := [genre, floori(x / DALLE), floori(z / DALLE)]
	if not _surfaces.has(cle):
		var outil := SurfaceTool.new()
		outil.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[cle] = outil
	return _surfaces[cle]

func _quad(outil: SurfaceTool, points: Array, normale: Vector3, uvs := [], uv2 := Vector2.ZERO, couleur := Color.WHITE) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		outil.set_normal(normale)
		outil.set_color(couleur)
		outil.set_uv(uvs[i] if not uvs.is_empty() else Vector2.ZERO)
		outil.set_uv2(uv2)
		outil.add_vertex(points[i])

func _boite(centre: Vector3, taille: Vector3, axe: Vector3, couleur: Color, genre := "volume") -> void:
	var outil := _surface(genre, centre.x, centre.z)
	var x := axe.normalized() * taille.x * 0.5
	var y := Vector3.UP * taille.y * 0.5
	var z := axe.normalized().cross(Vector3.UP) * taille.z * 0.5
	for f in [[x, y, z], [-x, y, -z], [z, y, -x], [-z, y, x], [y, z, x], [-y, z, -x]]:
		var n: Vector3 = f[0]
		var a: Vector3 = f[1]
		var b: Vector3 = f[2]
		var c := centre + n
		var points := [c - a - b, c - a + b, c + a + b, c + a - b]
		# Godot attend les faces avant en sens horaire.
		if (points[1] - points[0]).cross(points[2] - points[0]).dot(n) > 0.0:
			points.reverse()
		_quad(outil, points, n.normalized(), [], Vector2.ZERO, couleur)

func _sol() -> void:
	var demi: float = donnees.cote_m * 0.5
	var n := ceili(demi / DALLE)
	for i in range(-n, n):
		for j in range(-n, n):
			var o := Vector3(i * DALLE, -0.03, j * DALLE)
			_quad(_surface("terre", o.x + 1.0, o.z + 1.0), [o, o + Vector3(DALLE, 0, 0), o + Vector3(DALLE, 0, DALLE), o + Vector3(0, 0, DALLE)], Vector3.UP)
	for genre in ["chaussee", "trottoir"]:
		var t: Array = donnees[genre + "_triangles"]
		var y := 0.0 if genre == "chaussee" else HAUT_TROTTOIR
		for i in range(0, t.size(), 6):
			var outil := _surface(genre, t[i], t[i + 1])
			for k in [0, 2, 4]:
				outil.set_normal(Vector3.UP)
				outil.set_color(Color.WHITE)
				outil.set_uv(Vector2.ZERO)
				outil.set_uv2(Vector2.ZERO)
				outil.add_vertex(Vector3(t[i + k], y, t[i + k + 1]))
	# Nez de bordure en béton, visible des deux côtés.
	for bord in donnees.trottoir_bords:
		for i in bord.size() - 1:
			var a := Vector3(bord[i][0], 0, bord[i][1])
			var b := Vector3(bord[i + 1][0], 0, bord[i + 1][1])
			if a.distance_to(b) > 0.15:
				_boite((a + b) * 0.5 + Vector3(0, HAUT_TROTTOIR * 0.5, 0), Vector3(a.distance_to(b) + 0.06, HAUT_TROTTOIR + 0.012, 0.16), b - a, Color(0.62, 0.60, 0.55))
	for v in donnees.voies:
		if v.classe in ["primary", "secondary", "tertiary"]:
			_marquage(v.axe)

func _marquage(axe: Array) -> void:
	var reste := 0.0
	for i in axe.size() - 1:
		var a := Vector3(axe[i][0], 0.012, axe[i][1])
		var b := Vector3(axe[i + 1][0], 0.012, axe[i + 1][1])
		var d := (b - a).normalized()
		var s := d.cross(Vector3.UP) * 0.07
		var t := reste
		while t + 2.5 < a.distance_to(b):
			var p := a + d * t
			var q := p + d * 2.5
			_quad(_surface("marquage", p.x, p.z), [p + s, p - s, q - s, q + s], Vector3.UP)
			t += 8.0
		reste = maxf(0.0, t - a.distance_to(b))

func _batiment(b: Dictionary) -> void:
	var contour: Array = b.contour
	var n := contour.size()
	var hauteur: float = b.hauteur
	var graine: float = b.graine
	var couleur := Color(graine, b.etages / 20.0, 1.0 if b.sur_rue else 0.0)
	nombre_batiments += 1
	for i in n:
		var a := Vector3(contour[i][0], 0, contour[i][1])
		var c := Vector3(contour[(i + 1) % n][0], 0, contour[(i + 1) % n][1])
		var longueur := a.distance_to(c)
		if longueur < 0.05:
			continue
		var d := (c - a) / longueur
		var dehors := Vector3(d.z, 0, -d.x)
		var h := Vector3(0, hauteur, 0)
		var milieu := (a + c) * 0.5
		_quad(_surface("facade", milieu.x, milieu.z), [a, c, c + h, a + h], dehors,
			[Vector2(longueur, 0), Vector2(0, 0), Vector2(0, hauteur), Vector2(longueur, hauteur)], Vector2(longueur, hauteur), couleur)
		if longueur > 2.5:
			_relief(b, a, d, dehors, longueur)
	var points := PackedVector2Array()
	for p in contour:
		points.append(Vector2(p[0], p[1]))
	var petit: bool = b.surface < 140.0 and b.etages <= 2
	var toit := _surface("toit", points[0].x, points[0].y)
	var y := hauteur if petit else hauteur - 0.75
	var indices := Geometry2D.triangulate_polygon(points)
	for i in range(0, indices.size(), 3):
		var tri := [points[indices[i]], points[indices[i + 1]], points[indices[i + 2]]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
			tri.reverse()
		for p in tri:
			toit.set_normal(Vector3.UP)
			toit.set_color(Color(graine, 0, 1.0 if petit else 0.0))
			toit.set_uv(Vector2.ZERO)
			toit.set_uv2(Vector2.ZERO)
			toit.add_vertex(Vector3(p.x, y, p.y))

## Volumes réels en saillie : dalles, balcons, climatiseurs, auvents, enseignes.
func _relief(b: Dictionary, a: Vector3, d: Vector3, dehors: Vector3, longueur: float) -> void:
	var tirage := RandomNumberGenerator.new()
	tirage.seed = hash(b.id) + int(a.x * 100.0) * 31 + int(a.z * 100.0)
	var milieu := a + d * longueur * 0.5
	var beton := Color(0.60, 0.58, 0.53).darkened(tirage.randf() * 0.25)
	var balcon: bool = b.graine > 0.55 and b.sur_rue and longueur > 5.0
	for etage in range(1, int(b.etages)):
		var y := etage * 3.1
		var avancee := 0.95 if balcon else 0.14
		_boite(milieu + dehors * avancee * 0.5 + Vector3(0, y, 0), Vector3(longueur, 0.16, avancee), d, beton)
		if balcon:
			_boite(milieu + dehors * 0.90 + Vector3(0, y + 0.98, 0), Vector3(longueur, 0.05, 0.05), d, Color(0.13, 0.13, 0.12))
			# Barreaux dessinés par découpe : deux triangles au lieu de 36 par barreau.
			var bas := a + dehors * 0.90 + Vector3(0, y + 0.08, 0)
			var h := Vector3(0, 0.88, 0)
			_quad(_surface("grille", milieu.x, milieu.z), [bas, bas + d * longueur, bas + d * longueur + h, bas + h], dehors,
				[Vector2(0, 0), Vector2(longueur, 0), Vector2(longueur, 0.88), Vector2(0, 0.88)])
		if b.sur_rue:
			var travees := maxf(1.0, floorf(longueur / (3.3 + b.graine)))
			for k in int(travees):
				if tirage.randf() < 0.24:
					var pas := longueur / travees
					var p := a + d * (pas * k + 0.35) + dehors * 0.24 + Vector3(0, y + 0.55, 0)
					_boite(p, Vector3(0.82, 0.56, 0.32), d, Color(0.78, 0.77, 0.72).darkened(tirage.randf() * 0.35))
	if not b.sur_rue or longueur < 4.0:
		return
	if tirage.randf() < 0.55:
		var teintes := [Color(0.45, 0.22, 0.13), Color(0.18, 0.30, 0.42), Color(0.42, 0.42, 0.40), Color(0.20, 0.36, 0.26)]
		_boite(milieu + dehors * 0.75 + Vector3(0, 2.78, 0), Vector3(longueur * 0.96, 0.05, 1.5), d, teintes[tirage.randi() % 4])
	if longueur > 5.0 and tirage.randf() < 0.75:
		var fonds := [Color(0.62, 0.10, 0.08), Color(0.08, 0.22, 0.45), Color(0.78, 0.58, 0.10), Color(0.10, 0.36, 0.20), Color(0.80, 0.78, 0.72)]
		var k := tirage.randi() % fonds.size()
		var large := minf(longueur * 0.7, 5.5)
		var centre := milieu + dehors * 0.14 + Vector3(0, 3.32, 0)
		_boite(centre, Vector3(large, 0.72, 0.12), d, fonds[k])
		var texte := Label3D.new()
		texte.text = ENSEIGNES[tirage.randi() % ENSEIGNES.size()]
		texte.font_size = 96
		texte.pixel_size = minf(0.0052, large * 0.9 / (texte.text.length() * 66.0))
		texte.outline_size = 0
		texte.modulate = Color(0.10, 0.10, 0.12) if k in [2, 4] else Color(0.86, 0.85, 0.80)
		texte.shaded = true
		texte.double_sided = false
		texte.visibility_range_end = 90.0
		add_child(texte)
		texte.look_at_from_position(centre + dehors * 0.075, centre - dehors * 4.0, Vector3.UP)

func _poteaux() -> void:
	var tirage := RandomNumberGenerator.new()
	tirage.seed = 5
	var fil := Color(0.02, 0.02, 0.02)
	for v in donnees.voies:
		if v.classe in ["service"]:
			continue
		var ligne := PackedVector2Array()
		for p in v.axe:
			ligne.append(Vector2(p[0], p[1]))
		var courbe := Curve2D.new()
		for p in ligne:
			courbe.add_point(p)
		var longueur := courbe.get_baked_length()
		var precedent := Vector3.INF
		var t := 6.0
		while t < longueur - 3.0:
			var p := courbe.sample_baked(t)
			var q := courbe.sample_baked(minf(t + 0.5, longueur))
			var d := (q - p).normalized()
			var cote: Vector2 = Vector2(-d.y, d.x) * (v.largeur * 0.5 + 0.55)
			var pied := Vector3(p.x + cote.x, 0, p.y + cote.y)
			t += 28.0
			if _sur_chaussee(Vector2(pied.x, pied.z), v):
				precedent = Vector3.INF
				continue
			_boite(pied + Vector3(0, 4.4, 0), Vector3(0.20, 8.8, 0.20), Vector3.RIGHT, Color(0.42, 0.36, 0.29))
			var vers := Vector3(-cote.x, 0, -cote.y).normalized()
			_boite(pied + vers * 0.8 + Vector3(0, 7.6, 0), Vector3(1.6, 0.06, 0.06), vers, Color(0.35, 0.35, 0.34))
			_boite(pied + vers * 1.6 + Vector3(0, 7.55, 0), Vector3(0.55, 0.10, 0.20), vers, Color(0.5, 0.5, 0.48))
			if tirage.randf() < 0.72:
				var lampe := SpotLight3D.new()
				lampe.position = pied + vers * 1.6 + Vector3(0, 7.45, 0)
				lampe.rotation_degrees.x = -90
				lampe.spot_range = 16.0
				lampe.spot_angle = 68.0
				lampe.light_energy = 9.0
				lampe.light_color = Color(1.0, 0.66, 0.34) if tirage.randf() < 0.6 else Color(0.82, 0.90, 1.0)
				lampe.distance_fade_enabled = true
				lampe.distance_fade_begin = 120.0
				lampe.distance_fade_length = 40.0
				lampe.light_volumetric_fog_energy = 1.5
				lampe.visible = false
				lampe.add_to_group("eclairage_public")
				add_child(lampe)
			if precedent.is_finite():
				for k in 4:
					_cable(precedent, pied, 8.5 - k * 0.32, 0.5 + tirage.randf() * 0.7, fil)
			precedent = pied

func _sur_chaussee(p: Vector2, courante: Dictionary) -> bool:
	for v in donnees.voies:
		if v == courante:
			continue
		for i in v.axe.size() - 1:
			var a := Vector2(v.axe[i][0], v.axe[i][1])
			var b := Vector2(v.axe[i + 1][0], v.axe[i + 1][1])
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < v.largeur * 0.5 + 0.3:
				return true
	return false

func _cable(a: Vector3, b: Vector3, y: float, fleche: float, couleur: Color) -> void:
	var avant := a + Vector3(0, y, 0)
	for i in range(1, 9):
		var u := i / 8.0
		var p := a.lerp(b, u) + Vector3(0, y - fleche * 4.0 * u * (1.0 - u), 0)
		var milieu := (avant + p) * 0.5
		_boite(milieu, Vector3(avant.distance_to(p), 0.022, 0.022), p - avant, couleur)
		avant = p

## L'éclairage public suit l'heure. À appeler quand la nuit change.
func eclairer(actif: bool) -> void:
	get_tree().set_group("eclairage_public", "visible", actif)
