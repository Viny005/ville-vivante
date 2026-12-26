extends RefCounted
## Accumule des faces par matière et par case de 48 m, puis les pose en quelques
## maillages. Couleur des sommets : R = coulures (1 sous un rebord), G = hauteur
## au-dessus du terrain / 4 m, lues par architecture/facade.gdshader.
const CASE := 48.0
var lots: Dictionary = {}          ## "matière|x|z" -> tableaux
var repere := Transform3D.IDENTITY ## local -> monde du bâtiment en cours
var matieres: Dictionary = {}      ## nom -> Material
var decalage := Vector2.ZERO       ## évite que deux maisons voisines aient les mêmes taches
var quads := 0

func _lot(matiere: String) -> Dictionary:
    var o := repere.origin
    var cle := "%s|%d|%d" % [matiere,floori(o.x/CASE),floori(o.z/CASE)]
    if not lots.has(cle):
        lots[cle] = {"v":PackedVector3Array(),"n":PackedVector3Array(),"t":PackedFloat32Array(),"u":PackedVector2Array(),"c":PackedColorArray(),"i":PackedInt32Array()}
    return lots[cle]

## Quadrilatère vu de l'extérieur : bas gauche, bas droite, haut droite, haut gauche.
func quad(matiere: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, haut := 0.0, bas := 0.0) -> void:
    var l := _lot(matiere)
    var u := b-a
    var v := d-a
    var normale := (repere.basis*u.cross(v)).normalized()
    var tangente := (repere.basis*u).normalized()
    var large := u.length()
    var axe := u/maxf(large,.0001)
    var haute := v-axe*v.dot(axe)
    haute = haute.normalized()
    var debut: int = l.v.size()
    for p: Vector3 in [a,b,c,d]:
        l.v.append(repere*p)
        l.n.append(normale)
        l.t.append_array([tangente.x,tangente.y,tangente.z,1.0])
        l.u.append(Vector2((p-a).dot(axe)+a.dot(axe),-(p-a).dot(haute)-a.dot(haute))*.5+decalage)
        l.c.append(Color(bas if p==a or p==b else haut,clampf(p.y/4.0,0.0,1.0),0.0))
    l.i.append_array([debut,debut+2,debut+1,debut,debut+3,debut+2])
    quads += 1

## Même quadrilatère, visible des deux côtés (tôle, tissu).
func feuille(matiere: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    quad(matiere,a,b,c,d)
    quad(matiere,b,a,d,c)

## Boîte. faces : g gauche, d droite, b bas, h haut, a avant (+Z), r arrière.
func boite(matiere: String, p: Vector3, q: Vector3, faces := "gdhar", haut := 0.0) -> void:
    if "a" in faces: quad(matiere,Vector3(p.x,p.y,q.z),Vector3(q.x,p.y,q.z),Vector3(q.x,q.y,q.z),Vector3(p.x,q.y,q.z),haut)
    if "r" in faces: quad(matiere,Vector3(q.x,p.y,p.z),Vector3(p.x,p.y,p.z),Vector3(p.x,q.y,p.z),Vector3(q.x,q.y,p.z),haut)
    if "d" in faces: quad(matiere,Vector3(q.x,p.y,q.z),Vector3(q.x,p.y,p.z),Vector3(q.x,q.y,p.z),Vector3(q.x,q.y,q.z),haut)
    if "g" in faces: quad(matiere,Vector3(p.x,p.y,p.z),Vector3(p.x,p.y,q.z),Vector3(p.x,q.y,q.z),Vector3(p.x,q.y,p.z),haut)
    if "h" in faces: quad(matiere,Vector3(p.x,q.y,q.z),Vector3(q.x,q.y,q.z),Vector3(q.x,q.y,p.z),Vector3(p.x,q.y,p.z))
    if "b" in faces: quad(matiere,Vector3(p.x,p.y,p.z),Vector3(q.x,p.y,p.z),Vector3(q.x,p.y,q.z),Vector3(p.x,p.y,q.z))

## Tronc de cône vertical ouvert dessous.
func rond(matiere: String, pied: Vector3, r0: float, r1: float, h: float, cotes := 10, dessus := true) -> void:
    for i in cotes:
        var a0 := TAU*i/cotes
        var a1 := TAU*(i+1)/cotes
        var d0 := Vector3(sin(a0),0,cos(a0))
        var d1 := Vector3(sin(a1),0,cos(a1))
        quad(matiere,pied+d0*r0,pied+d1*r0,pied+d1*r1+Vector3.UP*h,pied+d0*r1+Vector3.UP*h)
        if dessus:
            quad(matiere,pied+d0*r1+Vector3.UP*h,pied+d1*r1+Vector3.UP*h,pied+Vector3.UP*h,pied+Vector3.UP*h)

## Barre à section carrée entre deux points (fil, tuyau, chevron).
func barre(matiere: String, a: Vector3, b: Vector3, e: float) -> void:
    var axe := (b-a).normalized()
    var cote := axe.cross(Vector3.UP if absf(axe.y)<.9 else Vector3.RIGHT).normalized()*e*.5
    var dos := cote.cross(axe).normalized()*e*.5
    var coins := [cote+dos,-cote+dos,-cote-dos,cote-dos]
    for i in 4:
        var m: Vector3 = coins[i]
        var n: Vector3 = coins[(i+1)%4]
        quad(matiere,a+m,a+n,b+n,b+m)

func triangle(matiere: String, a: Vector3, b: Vector3, c: Vector3, haut := 1.0) -> void:
    var l := _lot(matiere)
    var normale := (repere.basis*(b-a).cross(c-a)).normalized()
    var tangente := (repere.basis*(b-a)).normalized()
    var axe := (b-a).normalized()
    var debut: int = l.v.size()
    for p: Vector3 in [a,b,c]:
        l.v.append(repere*p)
        l.n.append(normale)
        l.t.append_array([tangente.x,tangente.y,tangente.z,1.0])
        l.u.append(Vector2(p.dot(axe),-p.y)*.5+decalage)
        l.c.append(Color(haut if p==c else haut*.6,clampf(p.y/4.0,0.0,1.0),0.0))
    l.i.append_array([debut,debut+2,debut+1])

func terminer(parent: Node3D, sans_ombre: Array = []) -> int:
    for cle: String in lots:
        var l: Dictionary = lots[cle]
        var tableaux := []
        tableaux.resize(Mesh.ARRAY_MAX)
        tableaux[Mesh.ARRAY_VERTEX] = l.v
        tableaux[Mesh.ARRAY_NORMAL] = l.n
        tableaux[Mesh.ARRAY_TANGENT] = l.t
        tableaux[Mesh.ARRAY_TEX_UV] = l.u
        tableaux[Mesh.ARRAY_COLOR] = l.c
        tableaux[Mesh.ARRAY_INDEX] = l.i
        var maille := ArrayMesh.new()
        maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tableaux)
        var nom := cle.get_slice("|",0)
        if not matieres.has(nom):
            push_error("Matière de quartier inconnue : "+nom)
            continue
        maille.surface_set_material(0,matieres[nom])
        var noeud := MeshInstance3D.new()
        noeud.mesh = maille
        if nom in sans_ombre:
            noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(noeud)
    var total := lots.size()
    lots.clear()
    return total
