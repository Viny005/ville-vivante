extends SceneTree
## Ombre des cheveux sur la peau : pour chaque modèle à boucles, une petite image dans
## les coordonnées de la peau, blanche là où les racines sont serrées. À relancer après
## assembler_coiffures.gd.
## godot --headless --path prototypes/ville_3d --script res://apparence/assembler_ombres.gd
const DOSSIER := "res://modeles/coiffures/"
const COTE := 256
const PORTEE := .012    # mètres : une touffe ombre la peau jusque-là
const SERRE := 16.0     # poids des voisines au milieu d'une chevelure courte

func _init() -> void:
    for fichier in DirAccess.get_files_at(DOSSIER):
        if fichier.get_extension()=="res" and not fichier.ends_with("_ombre.res"):
            _ombrer(fichier.get_basename())
    quit()

func _ombrer(modele: String) -> void:
    var cases := {}
    var bas := INF
    var donnees: PackedFloat32Array = (load(DOSSIER+modele+".res") as MultiMesh).buffer
    for i in range(0,donnees.size(),16):
        var racine := Vector3(donnees[i+3],donnees[i+7],donnees[i+11])
        bas = minf(bas,racine.y)
        var case := Vector3i((racine/PORTEE).floor())
        if not cases.has(case):
            cases[case] = []
        cases[case].append(racine)
    var image := Image.create_empty(COTE,COTE,false,Image.FORMAT_L8)
    var couverts := {}
    var scene: Node = (load("res://modeles/personnages/%s.glb" % modele) as PackedScene).instantiate()
    for maille: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
        if not maille.mesh.surface_get_material(0).resource_name.ends_with("_peau"):
            continue
        var tableaux := maille.mesh.surface_get_arrays(0)
        var points: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
        var plans: PackedVector2Array = tableaux[Mesh.ARRAY_TEX_UV]
        var ordre: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
        for t in range(0,ordre.size(),3):
            var p := [points[ordre[t]],points[ordre[t+1]],points[ordre[t+2]]]
            if maxf(p[0].y,maxf(p[1].y,p[2].y))<bas-PORTEE:
                continue
            var u := [plans[ordre[t]]*COTE,plans[ordre[t+1]]*COTE,plans[ordre[t+2]]*COTE]
            var cadre := Rect2(u[0],Vector2.ZERO).expand(u[1]).expand(u[2]).grow(1.0)
            for y in range(maxi(0,int(cadre.position.y)),mini(COTE,int(cadre.end.y)+1)):
                for x in range(maxi(0,int(cadre.position.x)),mini(COTE,int(cadre.end.x)+1)):
                    # Un point juste hors du triangle prend la valeur du bord : pas de couture.
                    var c := Vector2(x+.5,y+.5)
                    var poids := Geometry2D.get_closest_point_to_segment(c,u[0],u[1])
                    var dedans := Geometry2D.point_is_inside_triangle(c,u[0],u[1],u[2])
                    if not dedans:
                        for bord in [Geometry2D.get_closest_point_to_segment(c,u[1],u[2]),Geometry2D.get_closest_point_to_segment(c,u[2],u[0])]:
                            if bord.distance_to(c)<poids.distance_to(c):
                                poids = bord
                        if poids.distance_to(c)>1.5:
                            continue
                    if couverts.get(Vector2i(x,y),false):
                        continue
                    couverts[Vector2i(x,y)] = dedans
                    var ou: Vector3 = _placer(c if dedans else poids,u,p)
                    image.set_pixel(x,y,Color.from_hsv(0,0,_ombre(ou,cases)))
    scene.free()
    image.generate_mipmaps()
    var erreur := ResourceSaver.save(ImageTexture.create_from_image(image),DOSSIER+modele+"_ombre.res",ResourceSaver.FLAG_COMPRESS)
    print(modele," ",couverts.size()," ",error_string(erreur))

func _placer(c: Vector2, u: Array, p: Array) -> Vector3:
    var aire: float = (u[1]-u[0]).cross(u[2]-u[0])
    if absf(aire)<.000001:
        return p[0]
    var b: float = (c-u[0]).cross(u[2]-u[0])/aire
    var d: float = (u[1]-u[0]).cross(c-u[0])/aire
    return p[0]*(1.0-b-d)+p[1]*b+p[2]*d

func _ombre(ou: Vector3, cases: Dictionary) -> float:
    var somme := 0.0
    var centre := Vector3i((ou/PORTEE).floor())
    for x in range(-1,2):
        for y in range(-1,2):
            for z in range(-1,2):
                for racine: Vector3 in cases.get(centre+Vector3i(x,y,z),[]):
                    somme += maxf(0.0,1.0-racine.distance_to(ou)/PORTEE)
    return minf(1.0,somme/SERRE)
