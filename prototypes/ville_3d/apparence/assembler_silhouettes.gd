extends SceneTree
## Réduit chaque personnage détaillé à une figure éloignée : une matière, une image, peu de triangles,
## même squelette. À relancer quand un modèle change.
## godot --headless --path prototypes/ville_3d --script res://apparence/assembler_silhouettes.gd -- [modele ...]
## puis un import, pour que Godot prépare les images.
const SOURCE := "res://modeles/personnages/"
const SORTIE := "res://modeles/silhouettes/"
const COTE := 512
## Invisibles à cette distance.
const OMIS := ["_barbe","_barbe_loin","_teeth_base","_tongue01","_eyelashes",
    "_antenne","_pagne_noeud","_sandale_bride","_boucle","_lampe","_micro","_matricule","_insigne","_cocarde"]
## Fin du nom -> triangles visés, place dans l'image (en huitièmes de côté).
const PARTS := {"_corps":[2400,4],"_eyebrow":[192,1],"_high-poly":[260,1],"_nattes":[1500,1],"_afro":[700,2],"shoes":[260,1],
    "_hair":[900,2],"tunic":[500,2],"_foulard":[500,2],"suit":[1500,4],"_kaba":[1500,4],
    "_jupe":[1000,4],"_foulard_pan":[60,1],"_tablier":[160,1],"_pagne_ourlet":[80,1],"_casquette":[300,2],"_casquette_visiere":[60,1],
    "_sac":[220,2],"_sac_poche":[60,1],"_sac_bretelle":[80,1],"_sandale":[90,1]}
const SOUS_HABITS := ["pelvis","spine","thigh","calf","clavicle","upperarm"]
const ACCESSOIRE := [120,1]

func _init() -> void:
    DirAccess.make_dir_recursive_absolute(SORTIE)
    var voulus := OS.get_cmdline_user_args()
    for fichier in DirAccess.get_files_at(SOURCE):
        if fichier.get_extension()=="glb" and (voulus.is_empty() or fichier.get_basename() in voulus):
            reduire(fichier.get_basename())
    quit()

func reduire(modele: String) -> void:
    var racine: Node = (load(SOURCE+modele+".glb") as PackedScene).instantiate()
    var pieces := []
    for maille: MeshInstance3D in racine.find_children("*","MeshInstance3D",true,false):
        if OMIS.any(func(fin): return String(maille.name).contains(fin)):
            continue
        var reglage: Array = ACCESSOIRE
        for fin: String in PARTS:
            if String(maille.name).contains(fin):
                reglage = PARTS[fin]
        pieces.append([maille,reglage])
    pieces.sort_custom(func(a,b): return a[1][1]>b[1][1])
    var image := Image.create_empty(COTE,COTE,false,Image.FORMAT_RGBA8)
    var places := _ranger(pieces)
    var total := []
    total.resize(Mesh.ARRAY_MAX)
    for champ in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
        total[champ] = PackedVector3Array()
    total[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
    total[Mesh.ARRAY_COLOR] = PackedColorArray()
    total[Mesh.ARRAY_BONES] = PackedInt32Array()
    total[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
    total[Mesh.ARRAY_INDEX] = PackedInt32Array()
    var avant := 0
    for i in pieces.size():
        avant += _ajouter(pieces[i][0],pieces[i][1][0],places[i],image,total)
    # Encore plus simple tout au fond de la rue : Godot choisit selon la taille à l'écran.
    var brut := ImporterMesh.new()
    brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,total)
    brut.generate_lods(60.0,25.0,[])
    var figure := brut.get_mesh()
    var erreur := ResourceSaver.save(figure,SORTIE+modele+".res",ResourceSaver.FLAG_COMPRESS)
    image.save_png(SORTIE+modele+".png")
    print("%s : %d pièces et %d triangles réunis en 1 pièce, %d triangles, %d sommets, %s" % [modele,pieces.size(),avant,
        total[Mesh.ARRAY_INDEX].size()/3,total[Mesh.ARRAY_VERTEX].size(),error_string(erreur)])
    racine.free()

## Place chaque pièce dans l'image, les grandes d'abord. Une grille de 8 cases suffit.
func _ranger(pieces: Array) -> Array:
    var prises := {}
    var places := []
    for piece in pieces:
        var n: int = piece[1][1]
        var trouvee := Rect2i()
        for y in range(0,9-n,n):
            for x in range(0,9-n,n):
                var libre := not trouvee.has_area()
                for c in n*n:
                    libre = libre and not prises.has(Vector2i(x+c%n,y+c/n))
                if libre:
                    trouvee = Rect2i(x,y,n,n)
        assert(trouvee.has_area(),"image trop petite pour toutes les pièces")
        for c in n*n:
            prises[trouvee.position+Vector2i(c%n,c/n)] = true
        places.append(Rect2i(trouvee.position*COTE/8,trouvee.size*COTE/8))
    return places

func _ajouter(maille: MeshInstance3D, but: int, place: Rect2i, image: Image, total: Array) -> int:
    var nom := String(maille.name)
    var tableaux := maille.mesh.surface_get_arrays(0)
    var origine := maille.mesh.surface_get_material(0) as BaseMaterial3D
    var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    var avant := indices.size()/3
    var uv: PackedVector2Array = tableaux[Mesh.ARRAY_TEX_UV]
    if nom.ends_with("_afro"):
        # Une seule des neuf coques, celle du milieu, au centre de la planche.
        var garde := PackedInt32Array()
        for t in range(0,indices.size(),3):
            if Rect2(1/3.0,1/3.0,1/3.0,1/3.0).has_point(uv[indices[t]]) and Rect2(1/3.0,1/3.0,1/3.0,1/3.0).has_point(uv[indices[t+1]]) and Rect2(1/3.0,1/3.0,1/3.0,1/3.0).has_point(uv[indices[t+2]]):
                garde.append_array([indices[t],indices[t+1],indices[t+2]])
        indices = garde
        tableaux[Mesh.ARRAY_INDEX] = indices
    indices = _simplifier(tableaux,but)
    # Partie de l'image d'origine qui sert, répétée si les coordonnées dépassent 1.
    var cadre := Rect2(uv[indices[0]],Vector2.ZERO)
    for i in indices:
        cadre = cadre.expand(uv[i])
    cadre.size = cadre.size.max(Vector2(.001,.001))
    var uni := nom.ends_with("_nattes")   # tresses de quelques millimètres : une seule couleur au loin
    _peindre(image,place,origine,Rect2(0,0,1,1) if uni else cadre,origine.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED and not nom.contains("_high-poly"),uni)
    var fin := origine.resource_name
    var peau := fin.ends_with("_peau")
    var tissu := not peau and not (nom.contains("_eyebrow") or nom.contains("_high-poly") or nom.contains("_nattes") or nom.contains("_afro") or nom.contains("shoes") or nom.contains("_sandale") or nom.contains("_bretelle") or fin.ends_with("_cheveux"))
    # Rouge : peau. Vert : tissu. Bleu : jean à garder, ou costume. Alpha : décoloration.
    var costume := fin.ends_with("suit") and not "casualsuit" in fin
    var pagne := ["kaba","foulard","tunic","pagne","jupe","tablier","_sac","casquette","elegantsuit01","casualsuit03","fedora01"].any(func(f): return fin.ends_with(f))
    var role := Color(1.0 if peau else 0.0,1.0 if tissu else 0.0,1.0 if "casualsuit" in fin else .5 if costume else 0.0,.35 if pagne and not "casualsuit" in fin else 1.0)
    var os: PackedInt32Array = tableaux[Mesh.ARRAY_BONES]
    var poids: PackedFloat32Array = tableaux[Mesh.ARRAY_WEIGHTS]
    # Le corps s'amincit de 8 mm sous les habits : simplifiés, ils le laisseraient dépasser.
    var couvert := {}
    if peau:
        for b in maille.skin.get_bind_count():
            var os_nom := String(maille.skin.get_bind_name(b))
            if os_nom.is_empty():
                os_nom = (maille.get_node(maille.skeleton) as Skeleton3D).get_bone_name(maille.skin.get_bind_bone(b))
            if SOUS_HABITS.any(func(debut): return os_nom.begins_with(debut)):
                couvert[b] = true
        assert(not couvert.is_empty(),"os du corps introuvables")
    var nouveaux := {}
    for i in indices:
        if not nouveaux.has(i):
            nouveaux[i] = total[Mesh.ARRAY_VERTEX].size()
            var point: Vector3 = tableaux[Mesh.ARRAY_VERTEX][i]
            if peau and couvert.has(_os_principal(os,poids,i)):
                point -= tableaux[Mesh.ARRAY_NORMAL][i]*.008
            total[Mesh.ARRAY_VERTEX].append(point)
            total[Mesh.ARRAY_NORMAL].append(tableaux[Mesh.ARRAY_NORMAL][i])
            var part := Vector2(.5,.5) if uni else (uv[i]-cadre.position)/cadre.size
            total[Mesh.ARRAY_TEX_UV].append((Vector2(place.position)+Vector2(2,2)+part*Vector2(place.size-Vector2i(4,4)))/COTE)
            total[Mesh.ARRAY_COLOR].append(role)
            total[Mesh.ARRAY_BONES].append_array(os.slice(i*4,i*4+4))
            total[Mesh.ARRAY_WEIGHTS].append_array(poids.slice(i*4,i*4+4))
        total[Mesh.ARRAY_INDEX].append(nouveaux[i])
    return avant

func _os_principal(os: PackedInt32Array, poids: PackedFloat32Array, sommet: int) -> int:
    var meilleur := sommet*4
    for k in range(sommet*4,sommet*4+4):
        if poids[k]>poids[meilleur]:
            meilleur = k
    return os[meilleur]

## Niveau de détail calculé par Godot, le plus proche du nombre de triangles voulu.
func _simplifier(tableaux: Array, but: int) -> PackedInt32Array:
    var meilleur: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    if meilleur.size()/3<=but:
        return meilleur
    var brut := ImporterMesh.new()
    brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,tableaux)
    brut.generate_lods(60.0,25.0,[])
    for n in brut.get_surface_lod_count(0):
        var essai := brut.get_surface_lod_indices(0,n)
        if absf(log(essai.size()/3.0/but))<absf(log(meilleur.size()/3.0/but)):
            meilleur = essai
    return meilleur

func _peindre(image: Image, place: Rect2i, origine: BaseMaterial3D, cadre: Rect2, ajoure: bool, uni: bool) -> void:
    if origine.albedo_texture==null:
        image.fill_rect(place,origine.albedo_color)
        return
    var source := origine.albedo_texture.get_image()
    source.decompress()
    source.convert(Image.FORMAT_RGBA8)
    if uni:
        source.resize(1,1,Image.INTERPOLATE_LANCZOS)
    else:
        # Réduire d'abord, sinon la copie point par point scintille.
        var voulu := Vector2(place.size)/cadre.size
        if "_afro" in origine.resource_name:
            voulu /= 5.0   # boucles fondues en une masse pleine
        while source.get_width()>voulu.x*2.0:
            source.shrink_x2()
    for y in place.size.y:
        for x in place.size.x:
            var p := cadre.position+cadre.size*(Vector2(x-2,y-2)+Vector2(.5,.5))/Vector2(place.size-Vector2i(4,4))
            var c := source.get_pixel(posmod(int(floor(p.x*source.get_width())),source.get_width()),posmod(int(floor(p.y*source.get_height())),source.get_height()))
            if not ajoure:
                c.a = 1.0
            image.set_pixel(place.position.x+x,place.position.y+y,c)
