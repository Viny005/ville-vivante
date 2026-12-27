extends SceneTree
## Réunit chaque véhicule détaillé en une figure de deux surfaces (opaque, transparente) avec les
## mêmes quatre déformations, et chaque occupant en une seule pièce posée. À relancer quand un modèle change.
## godot --headless --path prototypes/ville_3d --script res://vehicules_loin/assembler.gd -- [nom ...]
const Gabarits = preload("res://gabarits.gd")
const Realiste = preload("res://vehicule_realiste.gd")
const Personnage = preload("res://personnage_realiste.gd")
const Circulation = preload("res://traffic.gd")
const Vehicule = preload("res://traffic_vehicle.gd")
const Figure = preload("res://vehicules_loin/figure_vehicule.gd")
const MODELES := ["taxi","berline","citadine","monospace","tout_terrain","camion","moto_taxi","velo","moto_taxi_125","moto_route_125"]
## Écart accepté avec le modèle détaillé, en mètres, selon ce que l'œil en voit à SEUIL mètres :
## un point d'écran y mesure environ 1,5 cm. Le calcul de Godot est large, l'écart vrai est plus petit.
const ECARTS := {"peinture":.009,"peinture_moto":.009,"vitre":.009,"pneu":.032,"sac_jute":.03}
const ECART := .013
const ECART_INTERIEUR := .045
const INTERIEUR := ["siege_tissu","siege_simili","housse_siege","moquette","tableau_de_bord","ciel_de_toit","tole_interieure","cadran","chassis"]
## Trop petits ou cachés à cette distance.
const OMIS := ["pedales","pieds_siege","aerateurs","cadran_compteurs","cadran_radio","disque_avant_g","disque_avant_d","disque_arriere_g","disque_arriere_d"]
## Motos : crampons, vis et piqûres plus petits que MIETTE disparaissent, les tubes fins sont simplifiés davantage.
const MIETTE := .06
const ECART_MOTO := .02
## Sommets regroupés par petits cubes : le côté du cube au premier niveau, puis pour chaque niveau plus
## léger rangé dans la même pièce : écart annoncé au moteur (mètres) -> côté du cube.
## Godot choisit selon la distance : avec lod_bias à .6 et 720 points de haut, environ 20, 36 et 63 m.
const CUBE := .022
const NIVEAUX := {.062:.042,.115:.075,.2:.13}
const PANNEAUX := 4   ## bandes de couleur de la toile du parasol
const ROLES := {"peinture":1,"peinture_moto":1,"ridelle":2,"plaque_avant":4,"plaque_arriere":4,"plaque_moto":4,
    "feu_rouge":5,"clignotant":7,"enseigne":8}
const FORMES := ["degat_avant","degat_arriere","degat_gauche","degat_droite"]
const OCCUPANT_OMIS := ["_barbe","_teeth_base","_tongue01","_eyelashes","_high-poly","_antenne","_boucle"]
const FORMAT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

func _init() -> void:
    call_deferred("tout")

func tout() -> void:
    DirAccess.make_dir_recursive_absolute(Figure.DOSSIER)
    var voulus := OS.get_cmdline_user_args()
    for modele: String in MODELES:
        if voulus.is_empty() or modele in voulus:
            reunir(modele)
    for couple: Array in _occupants():
        if voulus.is_empty() or couple[0] in voulus:
            poser(couple[0],couple[1])
    quit()

func _occupants() -> Array:
    var liste := []
    for nom: String in Circulation.CONDUCTEURS:
        liste.append([nom,&"Conduite_voiture"])
    for genre: String in Circulation.CONDUCTEURS_PAR_GENRE:
        for nom: String in Circulation.CONDUCTEURS_PAR_GENRE[genre]:
            liste.append([nom,Gabarits.de(genre).pose])
    for nom: String in Vehicule.CLIENTS:
        liste.append([nom,&"Passager_moto"])
    var uniques := {}
    for couple in liste:
        uniques[couple] = true
    return uniques.keys()

func _vide() -> Array:
    var t := []
    t.resize(Mesh.ARRAY_MAX)
    t[Mesh.ARRAY_VERTEX] = PackedVector3Array()
    t[Mesh.ARRAY_NORMAL] = PackedVector3Array()
    t[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
    t[Mesh.ARRAY_COLOR] = PackedColorArray()
    t[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array()
    t[Mesh.ARRAY_INDEX] = PackedInt32Array()
    return t

func reunir(modele: String) -> void:
    var racine: Node3D = (load(Realiste.chemin(modele)) as PackedScene).instantiate()
    var moto := modele in Gabarits.MOTOS
    if moto:
        _toile_en_aplats(racine)
    var surfaces := [_vide(),_vide()]
    var deformees := []
    var niveaux := [{},{}]
    for s in 2:
        for palier: float in NIVEAUX:
            niveaux[s][palier] = PackedInt32Array()
        deformees.append([])
        for f in FORMES:
            deformees[s].append([PackedVector3Array(),PackedVector3Array()])
    var genre := Gabarits.genre_du_modele(modele)
    var mailles := racine.find_children("*","MeshInstance3D",true,false)
    var textes := {}
    var planche := _planche(mailles,textes)
    var avant := 0
    for maille: MeshInstance3D in mailles:
        assert(maille.mesh.get_surface_count()==1,"une seule matière par pièce")
        var origine := maille.mesh.surface_get_material(0) as StandardMaterial3D
        var nom := String(maille.name)
        var tableaux := maille.mesh.surface_get_arrays(0)
        avant += tableaux[Mesh.ARRAY_INDEX].size()/3
        if nom in OMIS:
            continue
        var ecart: float = ECART_INTERIEUR if origine.resource_name in INTERIEUR or nom=="volant" else ECARTS.get(origine.resource_name,ECART)
        if moto:
            ecart = maxf(ecart,ECART_MOTO)
            tableaux[Mesh.ARRAY_INDEX] = _sans_miettes(tableaux)
            if tableaux[Mesh.ARRAY_INDEX].is_empty():
                continue
        var indices := _simplifier(tableaux,ecart)
        var texte: bool = textes.has(origine.resource_name)
        var transparent := texte or origine.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
        var role := float(3 if texte else ROLES.get(origine.resource_name,0))
        if origine.resource_name==("reflecteur" if genre=="moto_taxi" else "ampoule"):
            role = 6
        var second := origine.albedo_color.a if transparent else origine.metallic
        var axe := _axe(maille,racine)
        if axe.z>0.0:
            role += .5
        if transparent:
            axe = Vector3(-1-_zone(nom),0,0)
        var couleur := origine.albedo_color
        couleur.a = origine.roughness
        if origine.albedo_texture!=null and role==0.0:
            couleur = Color(.12,.12,.13,origine.roughness)   # cadrans : illisibles d'ici
        var ou := _place(maille,racine)
        var but: Array = surfaces[1 if transparent else 0]
        var formes: Array = deformees[1 if transparent else 0]
        var sources := maille.mesh.surface_get_blend_shape_arrays(0)
        var rangs := FORMES.map(func(f): return maille.find_blend_shape_by_name(f))
        var nouveaux := {}
        var piece := _vide()
        var piece_formes := FORMES.map(func(_f): return [PackedVector3Array(),PackedVector3Array()])
        for i in indices:
            if not nouveaux.has(i):
                nouveaux[i] = piece[Mesh.ARRAY_VERTEX].size()
                piece[Mesh.ARRAY_VERTEX].append(ou*tableaux[Mesh.ARRAY_VERTEX][i])
                piece[Mesh.ARRAY_NORMAL].append((ou.basis*tableaux[Mesh.ARRAY_NORMAL][i]).normalized())
                var uv := Vector2.ZERO
                if tableaux[Mesh.ARRAY_TEX_UV]!=null:
                    uv = tableaux[Mesh.ARRAY_TEX_UV][i]
                if texte:
                    var cadre: Rect2 = textes[origine.resource_name]
                    uv = cadre.position+uv*cadre.size
                piece[Mesh.ARRAY_TEX_UV].append(uv)
                piece[Mesh.ARRAY_COLOR].append(couleur)
                piece[Mesh.ARRAY_CUSTOM0].append_array([role,second,axe.x,axe.y])
                for f in FORMES.size():
                    var source: Array = tableaux if rangs[f]<0 else sources[rangs[f]]
                    piece_formes[f][0].append(ou*source[Mesh.ARRAY_VERTEX][i])
                    piece_formes[f][1].append((ou.basis*source[Mesh.ARRAY_NORMAL][i]).normalized())
            piece[Mesh.ARRAY_INDEX].append(nouveaux[i])
        # Vitres et inscriptions, posées à quelques millimètres de la tôle, gardent leur forme exacte de près.
        but[Mesh.ARRAY_INDEX].append_array(_regrouper(piece,piece_formes,.0005 if transparent else CUBE,but,formes))
        for palier: float in NIVEAUX:
            niveaux[1 if transparent else 0][palier].append_array(_regrouper(piece,piece_formes,NIVEAUX[palier],but,formes))
    var brut := ImporterMesh.new()
    brut.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
    var deformable := mailles.any(func(m): return m.get_blend_shape_count()>0)
    if deformable:
        for f: String in FORMES:
            brut.add_blend_shape(f)
    var total := 0
    for s in 2:
        if surfaces[s][Mesh.ARRAY_INDEX].is_empty():
            continue
        var formes: Array[Array] = []
        if deformable:
            for f in FORMES.size():
                var t := []
                t.resize(Mesh.ARRAY_MAX)
                t[Mesh.ARRAY_VERTEX] = deformees[s][f][0]
                t[Mesh.ARRAY_NORMAL] = deformees[s][f][1]
                formes.append(t)
        var matiere := ShaderMaterial.new()
        matiere.shader = [Figure.CARROSSERIE,Figure.VITRAGE][s]
        if s==1 and planche!=null:
            matiere.set_shader_parameter("textes",planche)
        brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,surfaces[s],formes,niveaux[s],matiere,["carrosserie","vitrage"][s],FORMAT)
        total += surfaces[s][Mesh.ARRAY_INDEX].size()/3
    var paliers := NIVEAUX.keys().map(func(e): return (niveaux[0][e].size()+niveaux[1][e].size())/3)
    var erreur := ResourceSaver.save(brut.get_mesh(),Figure.chemin(modele),ResourceSaver.FLAG_COMPRESS)
    print("%s : %d pièces, %d triangles -> 1 pièce, %d triangles puis %s, %s" % [modele,mailles.size(),avant,total,paliers,error_string(erreur)])
    racine.free()

## Retire les morceaux détachés trop petits pour être vus à SEUIL mètres.
func _sans_miettes(tableaux: Array) -> PackedInt32Array:
    var points: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    var chef := {}   # union des sommets de même position
    for i in indices:
        chef[points[i].snappedf(.0001)] = points[i].snappedf(.0001)
    var racine_de := func(p: Vector3) -> Vector3:
        while chef[p]!=p:
            chef[p] = chef[chef[p]]
            p = chef[p]
        return p
    for t in range(0,indices.size(),3):
        var a: Vector3 = racine_de.call(points[indices[t]].snappedf(.0001))
        for k in [1,2]:
            chef[racine_de.call(points[indices[t+k]].snappedf(.0001))] = a
            a = racine_de.call(a)
    var boites := {}
    for p: Vector3 in chef:
        var r: Vector3 = racine_de.call(p)
        boites[r] = boites[r].expand(p) if boites.has(r) else AABB(p,Vector3.ZERO)
    var gardes := PackedInt32Array()
    for t in range(0,indices.size(),3):
        if boites[racine_de.call(points[indices[t]].snappedf(.0001))].size.length()>=MIETTE:
            gardes.append_array(indices.slice(t,t+3))
    return gardes

## De loin, les images ne sont pas gardées : chaque panneau de la toile reçoit sa couleur moyenne.
func _toile_en_aplats(racine: Node3D) -> void:
    var toile := racine.find_child("parasol_toile",true,false) as MeshInstance3D
    if toile==null:
        return
    var tableaux := toile.mesh.surface_get_arrays(0)
    var origine := toile.mesh.surface_get_material(0) as StandardMaterial3D
    var image := origine.albedo_texture.get_image()
    image.decompress()
    image.clear_mipmaps()
    image.resize(PANNEAUX,1,Image.INTERPOLATE_TRILINEAR)
    var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    for n in PANNEAUX:
        var choisis := PackedInt32Array()
        for t in range(0,indices.size(),3):
            var u := 0.0
            for k in 3:
                u += tableaux[Mesh.ARRAY_TEX_UV][indices[t+k]].x/3.0
            if clampi(int(u*PANNEAUX),0,PANNEAUX-1)==n:
                choisis.append_array(indices.slice(t,t+3))
        var part: Array = tableaux.duplicate()
        part[Mesh.ARRAY_INDEX] = choisis
        var matiere := StandardMaterial3D.new()
        matiere.resource_name = "bache"
        matiere.albedo_color = image.get_pixel(n,0)
        matiere.roughness = origine.roughness
        var maille := ArrayMesh.new()
        maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part)
        maille.surface_set_material(0,matiere)
        var panneau := MeshInstance3D.new()
        panneau.name = "parasol_panneau_%d" % n
        panneau.mesh = maille
        panneau.transform = toile.transform
        toile.get_parent().add_child(panneau)
    toile.free()

func _place(noeud: Node3D, racine: Node3D) -> Transform3D:
    var ou := Transform3D.IDENTITY
    while noeud!=racine:
        ou = noeud.transform*ou
        noeud = noeud.get_parent()
    return ou

## Axe (y, z) des pièces qui tournent ; le troisième nombre distingue le pédalier des roues.
func _axe(maille: Node3D, racine: Node3D) -> Vector3:
    var noeud := maille
    while noeud!=racine:
        var nom := String(noeud.name)
        if nom=="pedalier" or nom in Realiste.ROUES or nom in Realiste.ROUES_DEUX:
            var centre := _place(noeud,racine).origin
            return Vector3(centre.y,centre.z,1.0 if nom=="pedalier" else 0.0)
        noeud = noeud.get_parent()
    return Vector3.ZERO

## Rang de la zone de dégâts d'une vitre dans le vecteur du shader, -1 si elle ne se brise pas.
func _zone(nom: String) -> int:
    for z in Figure.ZONES.size():
        if nom in Realiste.VITRES[Figure.ZONES[z]]:
            return z
    return -1

func _simplifier(tableaux: Array, ecart: float) -> PackedInt32Array:
    var brut := ImporterMesh.new()
    brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,tableaux)
    brut.generate_lods(60.0,25.0,[])
    var choix: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
    for n in brut.get_surface_lod_count(0):
        var essai := brut.get_surface_lod_indices(0,n)
        if brut.get_surface_lod_size(0,n)<=ecart and essai.size()<choix.size():
            choix = essai
    return choix

## Ajoute à la surface la même pièce, ses sommets regroupés par petits cubes, et rend ses triangles.
## Un seul point par cube, donc aucune fente ; un sommet par orientation, pour garder les arêtes.
func _regrouper(piece: Array, piece_formes: Array, pas: float, but: Array, formes: Array) -> PackedInt32Array:
    var sources: PackedInt32Array = piece[Mesh.ARRAY_INDEX]
    var points: PackedVector3Array = piece[Mesh.ARRAY_VERTEX]
    var normales: PackedVector3Array = piece[Mesh.ARRAY_NORMAL]
    var cubes := {}   # cube -> [somme, nombre, sommet le plus proche du milieu, écart]
    var vus := {}
    for i in sources:
        if vus.has(i):
            continue
        vus[i] = Vector3i((points[i]/pas).floor())
        if not cubes.has(vus[i]):
            cubes[vus[i]] = [Vector3.ZERO,0,-1,INF]
        cubes[vus[i]][0] += points[i]
        cubes[vus[i]][1] += 1
    for i: int in vus:
        var cube: Array = cubes[vus[i]]
        var ecart := points[i].distance_squared_to(cube[0]/cube[1])
        if ecart<cube[3]:
            cube[2] = i
            cube[3] = ecart
    var sommets := {}   # [point, orientation] -> nouveau sommet
    var moyennes := {}
    var faits := {}
    var res := PackedInt32Array()
    for t in range(0,sources.size(),3):
        var coins := [0,0,0]
        for k in 3:
            coins[k] = cubes[vus[sources[t+k]]][2]
        if coins[0]==coins[1] or coins[1]==coins[2] or coins[0]==coins[2]:
            continue
        # Les deux faces d'une tôle mince se confondent : n'en garder qu'une.
        var tri := coins.duplicate()
        tri.sort()
        if faits.has(tri):
            continue
        faits[tri] = true
        for k in 3:
            var n := normales[sources[t+k]]
            var cle := [coins[k],Vector3i((n*1.2).round())]
            if not sommets.has(cle):
                sommets[cle] = but[Mesh.ARRAY_VERTEX].size()
                moyennes[cle] = Vector3.ZERO
                var de: int = coins[k]
                but[Mesh.ARRAY_VERTEX].append(points[de])
                but[Mesh.ARRAY_NORMAL].append(n)
                but[Mesh.ARRAY_TEX_UV].append(piece[Mesh.ARRAY_TEX_UV][de])
                but[Mesh.ARRAY_COLOR].append(piece[Mesh.ARRAY_COLOR][de])
                but[Mesh.ARRAY_CUSTOM0].append_array(piece[Mesh.ARRAY_CUSTOM0].slice(de*4,de*4+4))
                for f in formes.size():
                    formes[f][0].append(piece_formes[f][0][de])
                    formes[f][1].append(piece_formes[f][1][de])
            moyennes[cle] += n
            res.append(sommets[cle])
    for cle: Array in sommets:
        var n: Vector3 = moyennes[cle].normalized()
        but[Mesh.ARRAY_NORMAL][sommets[cle]] = n
    return res

## Inscriptions à bords découpés, réunies dans une seule petite image.
func _planche(mailles: Array, places: Dictionary) -> ImageTexture:
    var bandes := {}
    for maille: MeshInstance3D in mailles:
        var m := maille.mesh.surface_get_material(0) as StandardMaterial3D
        if m.transparency!=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or bandes.has(m.resource_name):
            continue
        var bande := m.albedo_texture.get_image()
        bande.decompress()
        bande.convert(Image.FORMAT_RGBA8)
        bande.resize(roundi(96.0*bande.get_width()/bande.get_height()),96,Image.INTERPOLATE_LANCZOS)
        bandes[m.resource_name] = bande
    if bandes.is_empty():
        return null
    var taille := Vector2i(0,104*bandes.size())
    for bande: Image in bandes.values():
        taille.x = maxi(taille.x,bande.get_width()+8)
    var planche := Image.create_empty(taille.x,taille.y,false,Image.FORMAT_RGBA8)
    var rang := 0
    for nom: String in bandes:
        var ici := Vector2i(4,4+104*rang)
        planche.blit_rect(bandes[nom],Rect2i(Vector2i.ZERO,bandes[nom].get_size()),ici)
        places[nom] = Rect2(Vector2(ici)/Vector2(taille),Vector2(bandes[nom].get_size())/Vector2(taille))
        rang += 1
    planche.fix_alpha_edges()
    planche.generate_mipmaps()
    return ImageTexture.create_from_image(planche)

## Occupant : modèle placé dans sa pose, simplifié, une couleur par sommet.
func poser(modele: String, pose: StringName) -> void:
    var qui: Node3D = Personnage.new()
    root.add_child(qui)
    qui.installer(modele)
    qui.jouer(pose,0.0,1.0)
    if pose==&"Conduite_velo":
        qui.lecteur.seek(0.0,true)   # jambes accordées au pédalier à l'arrêt
    else:
        qui.lecteur.advance(.4)
    var total := _vide()
    total[Mesh.ARRAY_TEX_UV] = null
    total[Mesh.ARRAY_CUSTOM0] = null
    for maille: MeshInstance3D in qui.find_children("*","MeshInstance3D",true,false):
        if maille.skin==null or not maille.visible or OCCUPANT_OMIS.any(func(fin): return String(maille.name).contains(fin)):
            continue
        var squelette := maille.get_node(maille.skeleton) as Skeleton3D
        var os_places := []
        var os_noms := []
        for b in maille.skin.get_bind_count():
            var os := maille.skin.get_bind_bone(b)
            if os<0:
                os = squelette.find_bone(maille.skin.get_bind_name(b))
            os_places.append(squelette.get_bone_global_pose(os)*maille.skin.get_bind_pose(b))
            os_noms.append(squelette.get_bone_name(os))
        var ou := _place(squelette,qui)
        for s in maille.mesh.get_surface_count():
            _figer(maille.mesh.surface_get_arrays(s),maille.mesh.surface_get_material(s),os_places,os_noms,ou,total)
    var brut := ImporterMesh.new()
    var matiere := ShaderMaterial.new()
    matiere.shader = Figure.OCCUPANT
    brut.add_surface(Mesh.PRIMITIVE_TRIANGLES,total,[],{},matiere)
    brut.generate_lods(60.0,25.0,[])
    var erreur := ResourceSaver.save(brut.get_mesh(),Figure.CHEMIN % (modele+"_"+String(pose).to_lower()),ResourceSaver.FLAG_COMPRESS)
    print("%s %s : %d triangles, %s" % [modele,pose,total[Mesh.ARRAY_INDEX].size()/3,error_string(erreur)])
    qui.free()

func _figer(tableaux: Array, origine: BaseMaterial3D, places: Array, noms: Array, ou: Transform3D, total: Array) -> void:
    var peau := origine.resource_name.ends_with("_peau")
    var image: Image
    if origine.albedo_texture!=null:
        image = origine.albedo_texture.get_image()
        image.decompress()
        image.convert(Image.FORMAT_RGBA8)
        image.clear_mipmaps()
        image.resize(128,128,Image.INTERPOLATE_TRILINEAR)
    var par_sommet: int = tableaux[Mesh.ARRAY_WEIGHTS].size()/tableaux[Mesh.ARRAY_VERTEX].size()
    var nouveaux := {}
    for i in _simplifier(tableaux,.02):
        if not nouveaux.has(i):
            nouveaux[i] = total[Mesh.ARRAY_VERTEX].size()
            var point := Vector3.ZERO
            var normale := Vector3.ZERO
            var fort := 0.0
            var couvert := false
            for k in range(i*par_sommet,(i+1)*par_sommet):
                var poids: float = tableaux[Mesh.ARRAY_WEIGHTS][k]
                if poids<=0.0:
                    continue
                var b: int = tableaux[Mesh.ARRAY_BONES][k]
                point += places[b]*tableaux[Mesh.ARRAY_VERTEX][i]*poids
                normale += places[b].basis*tableaux[Mesh.ARRAY_NORMAL][i]*poids
                if poids>fort:
                    fort = poids
                    couvert = ["pelvis","spine","thigh","calf","clavicle","upperarm"].any(func(d): return noms[b].begins_with(d))
            normale = normale.normalized()
            if peau and couvert:
                point -= normale*.012   # le corps ne doit pas percer les habits simplifiés
            total[Mesh.ARRAY_VERTEX].append(ou*point)
            total[Mesh.ARRAY_NORMAL].append((ou.basis*normale).normalized())
            var couleur := origine.albedo_color
            if image!=null:
                var uv: Vector2 = tableaux[Mesh.ARRAY_TEX_UV][i]
                couleur *= image.get_pixel(posmod(int(uv.x*128),128),posmod(int(uv.y*128),128))
            couleur.a = 1.0
            total[Mesh.ARRAY_COLOR].append(couleur)
        total[Mesh.ARRAY_INDEX].append(nouveaux[i])
