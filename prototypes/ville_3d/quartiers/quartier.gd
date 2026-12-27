extends Node3D
## Quartier bâti à partir d'un relevé réel (quartiers/donnees/*.json) : terrain,
## ruelles, canal, maisons, poteaux, étals. Même contrat que city.gd pour la
## lumière, la pluie et le rendu ; aucune gestion de secteurs ni de sauvegarde.
const Batisseur = preload("res://quartiers/batisseur.gd")
const Maisons = preload("res://quartiers/maisons.gd")
const Architecture = preload("res://architecture/architecture.gd")
const TEXTURES := "res://architecture/textures/"
const FACADES := {"mur_creme":["mur","#d2c6a8"],"mur_ocre":["mur","#b8985f"],"mur_bleu":["mur","#a5b5ba"],"mur_vert":["mur","#a3ae9b"],"mur_ciment":["mur","#9d998f"],
    "mur_rose":["mur","#c6a698"],"mur_blanc":["mur","#d6d3c9"],"mur_saumon":["mur","#c79f7c"],"socle":["mur","#75665a"],
    "parpaing":["parpaing","#e6e1d6"],"ciment":["beton","#d6d0c2"],"beton":["beton","#b9b2a4"],"bois":["bois","#d8c8b4"],"bois_gris":["bois","#a39d93"],"rideau":["rideau","#7f9695"],
    "tole_grise":["tole","#b0b0aa"],"tole_rouille":["tole","#94705a"],"tole_brune":["tole","#6d5c50"],"tole_neuve":["tole","#d6d9d8"],"tole_rouge":["tole","#a9685a"]}
const COULEURS := {"fer":["#26282a",.6,.4],"rouille":["#5a3322",.9,.2],"alu":["#8f989a",.4,.6],"sombre":["#0c0d0d",1.0,0.0],"pneu":["#141414",.9,0.0],
    "reservoir":["#16181a",.5,0.0],"porte_bleue":["#2f5f78",.55,.2],"porte_verte":["#33604a",.55,.2],"porte_brune":["#5b3a28",.7,0.0],"porte_rouge":["#7d2c26",.55,.2],
    "produit_a":["#b7352a",.45,0.0],"produit_b":["#d9a823",.45,0.0],"produit_c":["#2d6a9f",.45,0.0],"produit_d":["#d8d3c4",.5,0.0],
    "enseigne_0":["#1f4f86",.5,0.0],"enseigne_1":["#a8322a",.5,0.0],"enseigne_2":["#2e6b4a",.5,0.0],"enseigne_3":["#b8651d",.5,0.0],
    "linge_a":["#8c3b32",.95,0.0],"linge_b":["#c4beb0",.95,0.0],"linge_c":["#3c5470",.95,0.0],"linge_d":["#a8803a",.95,0.0],"linge_e":["#23272c",.95,0.0],"linge_f":["#7d8f7c",.95,0.0],
    "bidon_a":["#d3a51d",.4,0.0],"bidon_b":["#2f63a0",.4,0.0],"bidon_c":["#cfcdc0",.45,0.0],"bassine_a":["#a83029",.35,0.0],"bassine_b":["#3f8f98",.35,0.0],
    "poteau":["#5a5046",.95,0.0],"parabole":["#c9c8c2",.6,0.0],"cable":["#0f1011",.8,0.0],"sable":["#8a6f4a",1.0,0.0],"verre_lampe":["#e8e2cf",.3,0.0]}
var fichier := "res://quartiers/donnees/bepanda.json"
var reglages: Dictionary
var decor: Dictionary = {}
var donnees: Dictionary
var architecture: Node3D
## Attendus par rendu.gd et world.gd.
var _materials: Dictionary = {}
var puddles: Array = []
var wet_materials: Dictionary = {}
var street_lights: Array[OmniLight3D] = []
var wetness := 0.0
## Points utiles aux habitants : bord de ruelle, et réseau de marche.
var ancrages: Array[Vector3] = []
var reseau := AStar3D.new()
var enseignes: Array[Label3D] = []
var _decor: Node3D
var _corps: StaticBody3D
var _sol: ShaderMaterial
var _eau: ShaderMaterial
var _plan_eau: Node3D
var _octets: PackedByteArray
var _cote := 0
var _canaux := 6
var _demi := 0.0
var _occupation: Dictionary = {}
var _vitres: Dictionary = {}
var _ampoules: StandardMaterial3D
var _herbes: ShaderMaterial
var cabanes := 0                ## baraques du dernier décor construit
var _murets: Array[Vector3] = []

func build() -> void:
    donnees = JSON.parse_string(FileAccess.get_file_as_string(fichier))
    _cote = int(donnees.sol.cote)
    _canaux = donnees.sol.canaux.size()
    _demi = float(donnees.demi_cote)+float(donnees.marge)
    _octets = Marshalls.base64_to_raw(donnees.sol.zlib_base64).decompress(int(donnees.sol.octets),FileAccess.COMPRESSION_DEFLATE)
    architecture = Architecture.new()
    architecture.encrassement = float(decor.get("grime",.55))
    add_child(architecture)
    _relief()
    reconstruire()

## Tout ce qui dépend des réglages F2. Les rues, le relief et le canal ne bougent pas.
func reconstruire() -> void:
    if _decor!=null:
        _decor.queue_free()
        _corps.queue_free()
        for lampe in street_lights:
            lampe.queue_free()
    street_lights.clear()
    enseignes.clear()
    ancrages.clear()
    _occupation.clear()
    _decor = Node3D.new()
    add_child(_decor)
    _corps = StaticBody3D.new()
    add_child(_corps)
    var b := Batisseur.new()
    b.matieres = _matieres()
    _maisons(b)
    _tracer_reseau()
    _canal(b)
    _poteaux(b)
    _ancrer()
    _etals(b)
    b.terminer(_decor,["fer","alu","vitre_a","vitre_b","vitre_c","interieur","cable","sombre"])
    _planter()
    ancrages = ancrages.filter(func(p): return libre(p.x,p.z,.3))
    regler(reglages)
    set_wetness(wetness)

func regler(valeurs: Dictionary) -> void:
    reglages = valeurs.duplicate(true)
    for i in enseignes.size():
        var panneau := enseignes[i]
        panneau.text = str(reglages.enseignes[i%reglages.enseignes.size()].texte)
        architecture._ajuster(panneau)

# --- Relief ------------------------------------------------------------------

func _octet(ix: int, iz: int, canal: int) -> int:
    return _octets[(clampi(iz,0,_cote-1)*_cote+clampi(ix,0,_cote-1))*_canaux+canal]

func _lire(x: float, z: float, canal: int) -> float:
    var u := x+_demi
    var v := z+_demi
    var i := floori(u)
    var j := floori(v)
    return lerpf(lerpf(_octet(i,j,canal),_octet(i+1,j,canal),u-i),lerpf(_octet(i,j+1,canal),_octet(i+1,j+1,canal),u-i),v-j)

func hauteur(x: float, z: float) -> float:
    return (_lire(x,z,0)-128.0)/50.0

func passage(x: float, z: float) -> float:
    return _lire(x,z,1)/255.0

func distance_canal(x: float, z: float) -> float:
    return _lire(x,z,5)/25.0

func _relief() -> void:
    var masque := Image.create_empty(_cote,_cote,false,Image.FORMAT_RGBA8)
    var canal := Image.create_empty(_cote,_cote,false,Image.FORMAT_R8)
    var physique := PackedFloat32Array()
    physique.resize(_cote*_cote)
    for j in _cote:
        for i in _cote:
            var k := (j*_cote+i)*_canaux
            masque.set_pixel(i,j,Color8(_octets[k+1],_octets[k+2],_octets[k+3],_octets[k+4]))
            canal.set_pixel(i,j,Color8(_octets[k+5],0,0))
            physique[j*_cote+i] = -1.62 if _octets[k+5]<44 else (_octets[k]-128)/50.0
    _sol = ShaderMaterial.new()
    _sol.shader = load("res://quartiers/sol.gdshader")
    _sol.set_shader_parameter("masque_tex",ImageTexture.create_from_image(masque))
    _sol.set_shader_parameter("canal_tex",ImageTexture.create_from_image(canal))
    _sol.set_shader_parameter("etendue",float(_cote))
    _sol.set_shader_parameter("demi",_demi)
    for role in ["color","normal","orm"]:
        _sol.set_shader_parameter("terre_"+role,load(TEXTURES+"laterite_"+role+".jpg"))
    _sol.set_shader_parameter("goudron_color",load("res://materiaux/bitume_couleur.jpg"))
    _sol.set_shader_parameter("goudron_normal",load("res://materiaux/bitume_normale.png"))
    _sol.set_shader_parameter("goudron_orm",load("res://materiaux/bitume_orm.jpg"))
    _sol.set_shader_parameter("taches_tex",load("res://materiaux/taches.png"))
    var pas := 34
    for cz in ceili(float(_cote-1)/pas):
        for cx in ceili(float(_cote-1)/pas):
            _dalle(cx*pas,cz*pas,mini(pas,_cote-1-cx*pas),mini(pas,_cote-1-cz*pas))
    var forme := HeightMapShape3D.new()
    forme.map_width = _cote
    forme.map_depth = _cote
    forme.map_data = physique
    var corps := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    collision.shape = forme
    corps.add_child(collision)
    # Limite de l'essai : au-delà, le décor n'est qu'un arrière-plan.
    var bord := float(donnees.demi_cote)
    for cote in 4:
        var mur := CollisionShape3D.new()
        var boite := BoxShape3D.new()
        boite.size = Vector3(bord*2,12,1)
        mur.shape = boite
        mur.rotation.y = cote*PI*.5
        mur.position = Vector3(sin(cote*PI*.5),0,cos(cote*PI*.5))*bord
        corps.add_child(mur)
    add_child(corps)

func _dalle(x0: int, z0: int, nx: int, nz: int) -> void:
    var points := PackedVector3Array()
    var normales := PackedVector3Array()
    var indices := PackedInt32Array()
    for j in nz+1:
        for i in nx+1:
            var x := x0+i
            var z := z0+j
            points.append(Vector3(x-_demi,(_octet(x,z,0)-128)/50.0,z-_demi))
            normales.append(Vector3((_octet(x-1,z,0)-_octet(x+1,z,0))/100.0,1,(_octet(x,z-1,0)-_octet(x,z+1,0))/100.0).normalized())
    for j in nz:
        for i in nx:
            var k := j*(nx+1)+i
            indices.append_array([k,k+1,k+nx+1,k+1,k+nx+2,k+nx+1])
    var tableaux := []
    tableaux.resize(Mesh.ARRAY_MAX)
    tableaux[Mesh.ARRAY_VERTEX] = points
    tableaux[Mesh.ARRAY_NORMAL] = normales
    tableaux[Mesh.ARRAY_INDEX] = indices
    var maille := ArrayMesh.new()
    maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tableaux)
    maille.surface_set_material(0,_sol)
    var noeud := MeshInstance3D.new()
    noeud.mesh = maille
    noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(noeud)

# --- Matières ----------------------------------------------------------------

func _matieres() -> Dictionary:
    var m := {}
    for nom in FACADES:
        m[nom] = architecture._facade(FACADES[nom][0],Color(FACADES[nom][1]),true)
        var lissage: float = {"tole":.62,"beton":.93}.get(FACADES[nom][0],.35 if nom=="bois_gris" else 0.0)
        m[nom].set_shader_parameter("attenuation",lissage)
    # Planches grisées par le soleil et la pluie : la texture de base est brune et neuve.
    m["bois_gris"].set_shader_parameter("teinte",Color(.70,.79,.86))
    for nom in COULEURS:
        var c: Array = COULEURS[nom]
        var matiere := StandardMaterial3D.new()
        matiere.albedo_color = Color(c[0])
        matiere.roughness = c[1]
        matiere.metallic = c[2]
        m[nom] = matiere
    for nom in ["vitre_a","vitre_b","vitre_c"]:
        m[nom] = _vitrage(nom)
    m["interieur"] = _vitrage("interieur")
    _ampoules = m.verre_lampe
    _ampoules.emission = Color("#ffd9a0")
    _ampoules.emission_enabled = true
    _ampoules.emission_energy_multiplier = 0.0
    return m

## Vitres simples : le verre détaillé d'Akwa attend des modèles tournés vers +Z,
## alors qu'ici les murs de toutes les directions partagent un même maillage.
func _vitrage(nom: String) -> StandardMaterial3D:
    var dedans := nom=="interieur"
    if not _vitres.has(nom):
        var matiere := StandardMaterial3D.new()
        matiere.albedo_color = Color("#4a4035") if dedans else Color("#17242a")
        matiere.roughness = .9 if dedans else .07
        matiere.metallic_specular = .3 if dedans else .8
        matiere.emission = Color("#ffc584") if nom!="vitre_c" else Color("#dfe8ff")
        matiere.emission_enabled = true
        matiere.emission_energy_multiplier = 0.0
        _vitres[nom] = matiere
    return _vitres[nom]

func _eclairer_vitres(nuit: bool, etat: Dictionary, minute: int) -> void:
    var t := minute%1440
    var allumees := {
        "vitre_a":nuit and t>=1080 and t<1380,
        "vitre_b":nuit and (t>=1110 or t<60 or t>=315),
        "vitre_c":nuit and t>=1080 and t<1290,
        "interieur":bool(etat.get("open",false)) or (nuit and t>=1080 and t<1290)}
    for nom: String in _vitres:
        var force := .55 if nom!="interieur" else (.34 if nuit else .08)
        _vitres[nom].emission_energy_multiplier = force if allumees[nom] and bool(etat.get("power",false)) else 0.0

# --- Bâti --------------------------------------------------------------------

func _occuper(x: float, z: float, r: float) -> void:
    for i in range(floori((x-r)/4),floori((x+r)/4)+1):
        for j in range(floori((z-r)/4),floori((z+r)/4)+1):
            var cle := Vector2i(i,j)
            if not _occupation.has(cle):
                _occupation[cle] = []
            _occupation[cle].append(Vector3(x,z,r))

## Aucun mur ni objet à moins de r mètres.
func libre(x: float, z: float, r: float) -> bool:
    for i in range(floori((x-r)/4),floori((x+r)/4)+1):
        for j in range(floori((z-r)/4),floori((z+r)/4)+1):
            for o: Vector3 in _occupation.get(Vector2i(i,j),[]):
                if Vector2(x-o.x,z-o.y).length()<r+o.z:
                    return false
    return true

func _solide(t: Transform3D, taille: Vector3) -> void:
    var forme := BoxShape3D.new()
    forme.size = taille
    var noeud := CollisionShape3D.new()
    noeud.shape = forme
    noeud.transform = t
    _corps.add_child(noeud)

func _maisons(b: RefCounted) -> void:
    var m := Maisons.new()
    m.b = b
    m.reglages = reglages
    var bord := float(donnees.demi_cote)+2.0
    for i in donnees.batiments.size():
        var q: Array = donnees.batiments[i]
        var x := float(q[0])
        var z := float(q[1])
        var w := float(q[2])
        var d := float(q[3])
        m.g.seed = hash([int(reglages.graine),i])
        m.details = maxf(absf(x),absf(z))<bord
        b.repere = Transform3D(Basis(Vector3.UP,float(q[4])),Vector3(x,hauteur(x,z)+.10,z))
        var h: float = m.maison(w,d,float(q[5])<5.0,distance_canal(x,z)<10.0)
        # Occupation : cercles le long du plus grand côté.
        var r := minf(w,d)*.5
        var n := maxi(1,ceili((maxf(w,d)-2*r)/maxf(r,.5))+1)
        for k in n:
            var s := (maxf(w,d)*.5-r)*(0.0 if n==1 else lerpf(-1,1,float(k)/(n-1)))
            var p: Vector3 = b.repere*(Vector3(s,0,0) if w>d else Vector3(0,0,s))
            _occuper(p.x,p.z,r*1.12)
        if m.details:
            _solide(b.repere*Transform3D(Basis.IDENTITY,Vector3(0,h*.5-1.0,0)),Vector3(w,h+2.0,d))
    _clotures(b,m)
    for lieu: Dictionary in m.boutiques:
        var panneau := Label3D.new()
        panneau.font_size = 72
        panneau.modulate = Color("#f4ecd8")
        panneau.set_meta("largeur",lieu.large)
        panneau.transform = lieu.place
        panneau.visibility_range_end = 70.0
        _decor.add_child(panneau)
        enseignes.append(panneau)

## Murs de clôture en parpaings devant les cours, là où aucun passage n'existe.
    cabanes = m.cabanes

func _clotures(b: RefCounted, m: RefCounted) -> void:
    var g := RandomNumberGenerator.new()
    g.seed = hash([int(reglages.graine),"clotures"])
    var bord := float(donnees.demi_cote)
    for q: Array in donnees.batiments:
        var x := float(q[0])
        var z := float(q[1])
        if maxf(absf(x),absf(z))>bord or float(q[2])*float(q[3])<30.0 or g.randf()>.6:
            continue
        var recul := g.randf_range(2.0,3.4)
        var haut := g.randf_range(1.25,2.0)
        var portail := g.randf_range(-.25,.25)*float(q[2])
        var peint: String = "parpaing" if g.randf()<.7 else m.MURS[g.randi()%m.MURS.size()]
        var pose := Transform3D(Basis(Vector3.UP,float(q[4])),Vector3(x,0,z))
        var face := float(q[3])*.5+recul
        var demi := float(q[2])*.5+.6
        for bout in [[Vector2(-demi,face),Vector2(portail-.6,face)],[Vector2(portail+.6,face),Vector2(demi,face)],[Vector2(-demi,float(q[3])*.5-.5),Vector2(-demi,face)],[Vector2(demi,float(q[3])*.5-.5),Vector2(demi,face)]]:
            _pan_cloture(b,pose,bout[0],bout[1],haut,peint)
        for o: Vector3 in _murets:
            _occuper(o.x,o.y,o.z)
        _murets.clear()

func _pan_cloture(b: RefCounted, pose: Transform3D, p: Vector2, q: Vector2, haut: float, matiere: String) -> void:
    var l := p.distance_to(q)
    var n := maxi(1,ceili(l/.6))
    if l<.8:
        return
    for k in n+1:
        var v := p.lerp(q,float(k)/n)
        var ici := pose*Vector3(v.x,0,v.y)
        if passage(ici.x,ici.z)>.12 or distance_canal(ici.x,ici.z)<3.0 or not libre(ici.x,ici.z,.12):
            return
    var milieu := pose*Vector3((p.x+q.x)*.5,0,(p.y+q.y)*.5)
    var u := (q-p).normalized()
    var t := Transform3D(pose.basis*Basis(Vector3.UP,atan2(-u.y,u.x)),Vector3(milieu.x,hauteur(milieu.x,milieu.z),milieu.z))
    b.repere = t
    b.boite(matiere,Vector3(-l*.5,-.5,-.075),Vector3(l*.5,haut,.075),"gdar",.35)
    b.boite("ciment",Vector3(-l*.5-.03,haut,-.10),Vector3(l*.5+.03,haut+.06,.10),"gdhabr")
    _solide(t*Transform3D(Basis.IDENTITY,Vector3(0,haut*.5,0)),Vector3(l,haut+.4,.2))
    for k in n+1:
        var v := p.lerp(q,float(k)/n)
        var ici := pose*Vector3(v.x,0,v.y)
        _murets.append(Vector3(ici.x,ici.z,.12))

# --- Canal -------------------------------------------------------------------

func _canal(b: RefCounted) -> void:
    _plan_eau = Node3D.new()
    _decor.add_child(_plan_eau)
    if _eau==null:
        _eau = ShaderMaterial.new()
        _eau.shader = load("res://quartiers/eau_canal.gdshader")
        _eau.set_shader_parameter("vagues_tex",load("res://materiaux/enduit_normale.png"))
        _eau.set_shader_parameter("taches_tex",load("res://materiaux/taches.png"))
    b.matieres["eau"] = _eau
    var flot := Batisseur.new()
    flot.matieres = {"eau":_eau}
    var bord := float(donnees.demi_cote)
    for ligne: Array in donnees.canal:
        var points := _echantillonner(ligne,2.0)
        for i in points.size()-1:
            var p: Vector2 = points[i]
            var q: Vector2 = points[i+1]
            var u := (q-p).normalized()
            var n := Vector2(-u.y,u.x)
            var np := n if i==0 else (Vector2(-(p-points[i-1]).y,(p-points[i-1]).x).normalized()+n).normalized()
            var suite := points[i+2]-q if i+2<points.size() else u
            var nq := (n+Vector2(-suite.y,suite.x).normalized()).normalized()
            b.repere = Transform3D(Basis.IDENTITY,Vector3(p.x,0,p.y))
            b.decalage = Vector2(i*.31,0)
            var bout := q-p
            var v := func(dep: Vector2, o: Vector2, l: float, y: float) -> Vector3: return Vector3(dep.x+o.x*l,y,dep.y+o.y*l)
            flot.repere = b.repere
            flot.quad("eau",v.call(Vector2.ZERO,np,-1.32,0),v.call(Vector2.ZERO,np,1.32,0),v.call(bout,nq,1.32,0),v.call(bout,nq,-1.32,0))
            b.quad("beton",v.call(Vector2.ZERO,np,-1.32,-1.6),v.call(Vector2.ZERO,np,1.32,-1.6),v.call(bout,nq,1.32,-1.6),v.call(bout,nq,-1.32,-1.6))
            for s in [-1.0,1.0]:
                # Paroi de béton nu qui dépasse du sol, ouverte au droit des passerelles.
                var muret := .02 if _pres_passerelle(p,2.0) or _pres_passerelle(q,2.0) else .42+.10*sin(i*.35+s)
                var hp := _rive(p,np*s)+muret
                var hq := _rive(q,nq*s)+muret
                var a: Vector3 = v.call(Vector2.ZERO,np,s*1.3,-1.6)
                var c: Vector3 = v.call(bout,nq,s*1.3,-1.6)
                var ah: Vector3 = v.call(Vector2.ZERO,np,s*1.3,hp)
                var ch: Vector3 = v.call(bout,nq,s*1.3,hq)
                var ae: Vector3 = v.call(Vector2.ZERO,np,s*1.52,hp)
                var ce: Vector3 = v.call(bout,nq,s*1.52,hq)
                # Paroi vue depuis l'eau.
                if s<0:
                    b.quad("ciment",a,c,ch,ah,1.0,0.0)
                else:
                    b.quad("ciment",c,a,ah,ch,1.0,0.0)
                _double(b,"ciment",ah,ch,ce,ae)
                _double(b,"ciment",ae+Vector3.DOWN*1.1,ce+Vector3.DOWN*1.1,ce,ae)
                if maxf(absf(p.x),absf(p.y))<bord:
                    if i%3==0 and muret>.1:
                        # Barbacane : tuyau qui vide le talus dans le canal.
                        var trou := (ah+ch)*.5+Vector3.DOWN*(muret+.22)
                        b.barre("fer",trou,trou-Vector3(n.x*s,.25,n.y*s)*.16,.07)
                    # Rive porteuse : le relief physique plonge sous le canal.
                    var sol := Vector3(p.x,0,p.y)+(ah+ch)*.5+Vector3.DOWN*muret
                    var dehors := Vector3(n.x*s,0,n.y*s)
                    var axe := Basis(Vector3.UP,atan2(-u.y,u.x))
                    var long := p.distance_to(q)+.2
                    _solide(Transform3D(axe,sol+dehors*.62+Vector3.DOWN*.98),Vector3(long,1.9,1.3))
                    if muret>.1:
                        # Un peu plus haut que le muret : personne ne tombe à l'eau en marchant.
                        _solide(Transform3D(axe,sol+dehors*.11+Vector3.UP*.45),Vector3(long,.95,.24))
                    else:
                        _fermer_abords(b,ah.lerp(ae,.5),ch.lerp(ce,.5))
    flot.terminer(_plan_eau,["eau"])
    for q: Array in donnees.passerelles:
        _passerelle(b,q)

func _double(b: RefCounted, m: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
    b.quad(m,p0,p1,p2,p3)
    b.quad(m,p1,p0,p3,p2)

func _rive(p: Vector2, dehors: Vector2) -> float:
    var q := p+dehors*2.2
    return hauteur(q.x,q.y)+.10

## Point de la berge le plus proche hors du canal, praticable à pied.
func berge(depuis: Vector3) -> Vector3:
    var choix := reseau.get_point_position(reseau.get_closest_point(depuis))
    var proche := INF
    for id in reseau.get_point_ids():
        var p := reseau.get_point_position(id)
        var d := p.distance_to(depuis)
        if d<proche and distance_canal(p.x,p.z)>2.4:
            proche = d
            choix = p
    return choix

## Vrai sur la largeur d'une passerelle et de ses parapets.
func _sur_passerelle(p: Vector2) -> bool:
    for q: Array in donnees.passerelles:
        var ecart := p-Vector2(q[0],q[1])
        if ecart.length()<3.0 and absf(ecart.dot(Vector2(cos(float(q[2])),-sin(float(q[2])))))<.98:
            return true
    return false

## De part et d'autre d'une passerelle, un muret ferme la berge jusqu'au parapet.
func _fermer_abords(b: RefCounted, a: Vector3, c: Vector3) -> void:
    var pas := maxi(1,ceili(a.distance_to(c)/.1))
    var debut := -1
    for k in pas+1:
        var m: Vector3 = b.repere*a.lerp(c,(k+.5)/pas)
        if k<pas and not _sur_passerelle(Vector2(m.x,m.z)):
            debut = k if debut<0 else debut
        elif debut>=0:
            _muret(b,a.lerp(c,float(debut)/pas),a.lerp(c,float(k)/pas))
            debut = -1

func _muret(b: RefCounted, a: Vector3, c: Vector3) -> void:
    var axe := (c-a).normalized()
    var cote := Vector3(-axe.z,0,axe.x).normalized()*.11
    var haut := Vector3.UP*.45
    for s in [-1.0,1.0]:
        _double(b,"ciment",a+cote*s+Vector3.DOWN*.4,c+cote*s+Vector3.DOWN*.4,c+cote*s+haut,a+cote*s+haut)
    _double(b,"ciment",a-cote+haut,c-cote+haut,c+cote+haut,a+cote+haut)
    for bout: Vector3 in [a,c]:
        _double(b,"ciment",bout-cote+Vector3.DOWN*.4,bout+cote+Vector3.DOWN*.4,bout+cote+haut,bout-cote+haut)
    _solide(Transform3D(Basis(Vector3.UP,atan2(-axe.z,axe.x)),b.repere*((a+c)*.5+Vector3.UP*.45)),Vector3(a.distance_to(c)+.04,.95,.22))

func _pres_passerelle(p: Vector2, r: float) -> bool:
    for q: Array in donnees.passerelles:
        if p.distance_to(Vector2(q[0],q[1]))<r:
            return true
    return false

## Dalle à parapets pleins en béton, comme sur les grands drains de Douala.
func _passerelle(b: RefCounted, q: Array) -> void:
    var u := Vector2(cos(float(q[2])),-sin(float(q[2])))
    var n := Vector2(-u.y,u.x)
    var p := Vector2(q[0],q[1])
    var y := maxf(_rive(p,n),_rive(p,-n))+.06
    b.repere = Transform3D(Basis(Vector3.UP,float(q[2])),Vector3(p.x,y,p.y))
    b.decalage = Vector2.ZERO
    b.boite("ciment",Vector3(-.85,-.20,-2.0),Vector3(.85,0,2.0),"gdhabr")
    for x in [-.93,.93]:
        b.boite("ciment",Vector3(x-.10,-.20,-2.15),Vector3(x+.10,.72,2.15),"gdhar",.4)
        _solide(b.repere*Transform3D(Basis.IDENTITY,Vector3(x,.45,0)),Vector3(.2,1.1,4.3))
    _solide(b.repere*Transform3D(Basis.IDENTITY,Vector3(0,-.10,0)),Vector3(1.7,.2,4.0))
    # Rampes : aucune marche bloquante aux deux bouts.
    for s in [-1.0,1.0]:
        var pied: Vector3 = b.repere*Vector3(0,0,s*3.3)
        var bas := hauteur(pied.x,pied.z)-y
        var a := Vector3(-.85,0,s*2.0)
        var c := Vector3(.85,0,s*2.0)
        var d := Vector3(.85,bas,s*3.3)
        var e := Vector3(-.85,bas,s*3.3)
        _double(b,"ciment",a,c,d,e)
        var pente := atan2(-bas,1.3)
        _solide(b.repere*Transform3D(Basis(Vector3.RIGHT,s*pente),Vector3(0,bas*.5-.06,s*2.65)),Vector3(1.7,.1,1.5))

# --- Réseau de marche --------------------------------------------------------

func _echantillonner(ligne: Array, pas: float) -> Array[Vector2]:
    var points: Array[Vector2] = []
    for i in ligne.size()-1:
        var p := Vector2(ligne[i][0],ligne[i][1])
        var q := Vector2(ligne[i+1][0],ligne[i+1][1])
        var n := maxi(1,roundi(p.distance_to(q)/pas))
        for k in n:
            points.append(p.lerp(q,float(k)/n))
    points.append(Vector2(ligne[-1][0],ligne[-1][1]))
    return points

func _tracer_reseau() -> void:
    reseau.clear()
    var bord := float(donnees.demi_cote)-3.0
    var id := 0
    for rue: Dictionary in donnees.rues:
        var avant := -1
        for p in _echantillonner(rue.points,4.0):
            if maxf(absf(p.x),absf(p.y))>bord:
                avant = -1
                continue
            reseau.add_point(id,Vector3(p.x,hauteur(p.x,p.y),p.y))
            if avant>=0:
                reseau.connect_points(avant,id)
            avant = id
            id += 1
    var fin := id
    for i in fin:
        for j in i:
            if not reseau.are_points_connected(i,j) and reseau.get_point_position(i).distance_to(reseau.get_point_position(j))<4.2 and not _traverse_canal(i,j):
                reseau.connect_points(i,j)
    for q: Array in donnees.passerelles:
        var n := Vector2(sin(float(q[2])),cos(float(q[2])))
        var ids := []
        for s in [-3.3,0.0,3.3]:
            var p: Vector2 = Vector2(q[0],q[1])+n*s
            reseau.add_point(id,Vector3(p.x,hauteur(p.x,p.y),p.y))
            ids.append(id)
            id += 1
        reseau.connect_points(ids[0],ids[1])
        reseau.connect_points(ids[1],ids[2])
        for bout in [ids[0],ids[2]]:
            var meilleur := -1
            for i in fin:
                if not _traverse_canal(i,bout) and (meilleur<0 or reseau.get_point_position(i).distance_to(reseau.get_point_position(bout))<reseau.get_point_position(meilleur).distance_to(reseau.get_point_position(bout))):
                    meilleur = i
            if meilleur>=0 and reseau.get_point_position(meilleur).distance_to(reseau.get_point_position(bout))<9.0:
                reseau.connect_points(meilleur,bout)

    _relier()

## La carte laisse des groupes de ruelles sans lien : les relier par le chemin le
## plus court entre les maisons, comme le font les piétons.
func _relier() -> void:
    const PAS := 1.5
    var demi := int((float(donnees.demi_cote)-3.0)/PAS)
    var grille := AStarGrid2D.new()
    grille.region = Rect2i(-demi,-demi,demi*2+1,demi*2+1)
    grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grille.update()
    for i in range(-demi,demi+1):
        for j in range(-demi,demi+1):
            if distance_canal(i*PAS,j*PAS)<2.1 or not libre(i*PAS,j*PAS,.55):
                grille.set_point_solid(Vector2i(i,j))
    for tour in 12:
        var groupes := _groupes()
        var paires := []
        for i in reseau.get_point_ids():
            for j in reseau.get_point_ids():
                if j<i and groupes[i]!=groupes[j]:
                    paires.append([reseau.get_point_position(i).distance_to(reseau.get_point_position(j)),i,j])
        if paires.is_empty():
            return
        paires.sort()
        var trouve := false
        # Une paire sur sept suffit : les voisines donnent presque le même chemin.
        for rang in range(0,mini(paires.size(),2100),7):
            if _sentier(grille,PAS,paires[rang][1],paires[rang][2]):
                trouve = true
                break
        if not trouve:
            return

func _sentier(grille: AStarGrid2D, pas: float, depart: int, arrivee: int) -> bool:
    var bouts: Array[Vector2i] = []
    for id in [depart,arrivee]:
        var p := reseau.get_point_position(id)
        var case := Vector2i(roundi(p.x/pas),roundi(p.z/pas))
        if not grille.is_in_boundsv(case) or grille.is_point_solid(case):
            return false
        bouts.append(case)
    var chemin := grille.get_id_path(bouts[0],bouts[1])
    if chemin.is_empty():
        return false
    var avant := depart
    for k in range(2,chemin.size()-1,2):
        var id := reseau.get_available_point_id()
        var p := Vector2(chemin[k])*pas
        reseau.add_point(id,Vector3(p.x,hauteur(p.x,p.y),p.y))
        reseau.connect_points(avant,id)
        avant = id
    reseau.connect_points(avant,arrivee)
    return true

func _groupes() -> Dictionary:
    var groupes := {}
    for depart in reseau.get_point_ids():
        if groupes.has(depart):
            continue
        var file := [depart]
        groupes[depart] = depart
        while not file.is_empty():
            for voisin in reseau.get_point_connections(file.pop_back()):
                if not groupes.has(voisin):
                    groupes[voisin] = depart
                    file.append(voisin)
    return groupes

func _traverse_canal(i: int, j: int) -> bool:
    var a := reseau.get_point_position(i)
    var c := reseau.get_point_position(j)
    for k in 9:
        var p := a.lerp(c,k/8.0)
        if distance_canal(p.x,p.z)<1.7:
            return true
    return false

## Bords de ruelle dégagés, dans l'ordre d'un tirage fixe.
func _ancrer() -> void:
    var g := RandomNumberGenerator.new()
    g.seed = 77
    for id in reseau.get_point_ids():
        var p := reseau.get_point_position(id)
        for essai in 3:
            var a := g.randf()*TAU
            var q := p+Vector3(cos(a),0,sin(a))*g.randf_range(1.9,3.6)
            if passage(q.x,q.z)<.75 and distance_canal(q.x,q.z)>2.6 and libre(q.x,q.z,.55):
                ancrages.append(Vector3(q.x,hauteur(q.x,q.z),q.z))
                break
    for i in range(ancrages.size()-1,0,-1):
        var j := g.randi_range(0,i)
        var t := ancrages[i]
        ancrages[i] = ancrages[j]
        ancrages[j] = t

# --- Électricité -------------------------------------------------------------

func _poteaux(b: RefCounted) -> void:
    var g := RandomNumberGenerator.new()
    g.seed = hash([int(reglages.graine),"poteaux"])
    b.decalage = Vector2.ZERO
    var bord := float(donnees.demi_cote)+20.0
    for rue: Dictionary in donnees.rues:
        var points := _echantillonner(rue.points,3.0)
        var avant := Vector3.INF
        var i := 3
        while i<points.size()-1:
            var u := (points[i+1]-points[i]).normalized()
            var n := Vector2(-u.y,u.x)
            var lieu := Vector2.INF
            for s in [1.0,-1.0]:
                var p: Vector2 = points[i]+n*s*(float(rue.largeur)*.5+.35)
                if lieu==Vector2.INF and maxf(absf(p.x),absf(p.y))<bord and libre(p.x,p.y,.25) and distance_canal(p.x,p.y)>2.0:
                    lieu = p
            if lieu==Vector2.INF:
                i += 1
                continue
            var y := hauteur(lieu.x,lieu.y)
            # Poteaux de bois rarement d'aplomb, sans traverse.
            var penche := Basis.from_euler(Vector3(g.randf_range(-.07,.07),g.randf()*TAU,g.randf_range(-.07,.07)))
            var tete := Vector3(lieu.x,y,lieu.y)+penche*Vector3(0,7.8,0)
            b.repere = Transform3D(penche,Vector3(lieu.x,y,lieu.y))
            b.rond("poteau",Vector3(0,-.4,0),.14,.09,8.5,8)
            _occuper(lieu.x,lieu.y,.2)
            _solide(Transform3D(Basis.IDENTITY,Vector3(lieu.x,y+2,lieu.y)),Vector3(.28,4.6,.28))
            if avant.is_finite():
                b.repere = Transform3D(Basis.IDENTITY,avant)
                for k in 4:
                    _fil(b,Vector3.DOWN*k*.22,tete-avant+Vector3.DOWN*k*.22,g.randf_range(.35,1.1))
            _branchements(b,tete,g)
            if g.randf()<float(reglages.lampadaires) and maxf(absf(tete.x),absf(tete.z))<float(donnees.demi_cote):
                var vers := points[i]-lieu
                var pose := Vector3(lieu.x,y+5.6,lieu.y)+Vector3(vers.x,0,vers.y).normalized()*.9
                b.repere = Transform3D(Basis.IDENTITY,pose)
                b.barre("fer",Vector3(-vers.normalized().x*.9,-.15,-vers.normalized().y*.9),Vector3(0,.08,0),.05)
                b.boite("alu",Vector3(-.13,.03,-.13),Vector3(.13,.13,.13))
                b.boite("verre_lampe",Vector3(-.09,-.03,-.09),Vector3(.09,.03,.09),"gdarb")
                var lampe := OmniLight3D.new()
                lampe.position = pose+Vector3.DOWN*.15
                lampe.omni_range = 12.0
                lampe.light_energy = 1.2
                lampe.light_color = Color("#ffc67d")
                lampe.distance_fade_enabled = true
                lampe.distance_fade_begin = 55.0
                lampe.distance_fade_length = 15.0
                lampe.visible = false
                add_child(lampe)
                street_lights.append(lampe)
            avant = tete
            i += g.randi_range(9,12)

func _fil(b: RefCounted, a: Vector3, c: Vector3, fleche: float) -> void:
    var dernier := a
    for k in range(1,9):
        var t := k/8.0
        var p := a.lerp(c,t)+Vector3.DOWN*4.0*fleche*t*(1.0-t)
        b.barre("cable",dernier,p,.022)
        dernier = p

## Câbles tirés du poteau vers les toits voisins, plus nombreux que nécessaire.
func _branchements(b: RefCounted, tete: Vector3, g: RandomNumberGenerator) -> void:
    b.repere = Transform3D(Basis.IDENTITY,tete)
    var tires := 0
    for q: Array in donnees.batiments:
        var ecart := Vector3(float(q[0])-tete.x,0,float(q[1])-tete.z)
        if tires<7 and ecart.length()<22.0 and float(q[2])*float(q[3])>18.0 and g.randf()<.6:
            tires += 1
            var bout := ecart*(1.0-minf(float(q[2]),float(q[3]))*.5/ecart.length())
            _fil(b,Vector3.ZERO,Vector3(bout.x,hauteur(tete.x+bout.x,tete.z+bout.z)+2.7-tete.y,bout.z),g.randf_range(.2,.7))

# --- Étals et végétation -----------------------------------------------------

## Toiles unies et passées, parfois une simple bâche blanche.
const TOILES := ["#c9c5b8","#7d8fae","#c79a3c","#b06a58","#c9c5b8","#5f7f86"]

func _accessoire(nom: String, t: Transform3D, toile := "") -> void:
    var noeud: Node3D = load("res://quartiers/accessoires/%s.glb" % nom).instantiate()
    noeud.transform = t
    for maille: MeshInstance3D in noeud.find_children("*","MeshInstance3D",true,false):
        maille.visibility_range_end = 75.0
        for i in maille.mesh.get_surface_count() if not toile.is_empty() else 0:
            var origine := maille.get_active_material(i) as BaseMaterial3D
            if origine!=null and (origine.albedo_color.s>.4 or origine.albedo_color.v>.75):
                var tissu := StandardMaterial3D.new()
                tissu.albedo_color = Color(toile)
                tissu.roughness = .95
                tissu.cull_mode = BaseMaterial3D.CULL_DISABLED
                maille.set_surface_override_material(i,tissu)
    _decor.add_child(noeud)

func _etals(b: RefCounted) -> void:
    var g := RandomNumberGenerator.new()
    g.seed = hash([int(reglages.graine),"etals"])
    var poses := 0
    for p in ancrages.duplicate():
        if poses>=int(reglages.etals):
            break
        if not libre(p.x,p.z,1.35) or passage(p.x,p.z)>.35:
            continue
        # L'étal regarde la ruelle la plus proche.
        var voie := reseau.get_point_position(reseau.get_closest_point(p))
        var a := atan2(voie.x-p.x,voie.z-p.z)
        var t := Transform3D(Basis(Vector3.UP,a),p)
        _accessoire("etal_fruits" if poses%3!=2 else "table_bar",t)
        _accessoire("parasol_marche",t*Transform3D(Basis(Vector3.UP,g.randf()*TAU),Vector3(-.2,0,-.45)),TOILES[g.randi()%TOILES.size()])
        _accessoire("chaise_plastique",t*Transform3D(Basis(Vector3.UP,g.randf_range(-.5,.5)),Vector3(.5,0,-.95)))
        _solide(t*Transform3D(Basis.IDENTITY,Vector3(0,.5,0)),Vector3(1.8,1,.8))
        _occuper(p.x,p.z,1.3)
        poses += 1
    ancrages = ancrages.filter(func(p): return libre(p.x,p.z,.3))
    # Quelques tas de sable et piles de parpaings de chantier.
    for k in 7:
        var p := ancrages[g.randi()%ancrages.size()]
        if libre(p.x,p.z,1.0):
            b.repere = Transform3D(Basis(Vector3.UP,g.randf()*TAU),p)
            b.rond("sable",Vector3(0,-.1,0),1.05,.12,.65,14)
            _occuper(p.x,p.z,1.0)
    ancrages = ancrages.filter(func(p): return libre(p.x,p.z,.3))

func _planter() -> void:
    var g := RandomNumberGenerator.new()
    g.seed = hash([int(reglages.graine),"arbres"])
    var densite := float(reglages.vegetation)
    var bord := float(donnees.demi_cote)+25.0
    var arbres := 0
    for essai in 3000:
        if arbres>=int(90*densite):
            break
        var x := g.randf_range(-bord,bord)
        var z := g.randf_range(-bord,bord)
        var petit := arbres%3==2 or distance_canal(x,z)<9.0
        if passage(x,z)>.05 or distance_canal(x,z)<3.2 or not libre(x,z,1.0 if petit else 2.1):
            continue
        var modele: String = "bananier" if petit else ["manguier_a","palmier_b","manguier_b","badamier","palmier_a"][g.randi()%5]
        var e := g.randf_range(.75,1.1)*(1.0 if petit else .85)
        var arbre: Node3D = architecture.poser(modele,Vector3(x,hauteur(x,z)-.03,z),g.randf()*TAU,Color.WHITE,"cour",Vector3.ONE*e)
        arbre.reparent(_decor)
        _occuper(x,z,.5 if petit else 1.0)
        if not petit:
            _solide(Transform3D(Basis.IDENTITY,Vector3(x,hauteur(x,z)+1.5,z)),Vector3(.5,3.4,.5))
        arbres += 1
    _herbe(g,densite)
    _semis(g)

## Cailloux, sachets et capsules écrasés dans la terre des ruelles.
func _semis(g: RandomNumberGenerator) -> void:
    var bord := float(donnees.demi_cote)
    var teintes := ["#6d5a48","#6d5a48","#574636","#574636","#8b7a66","#c9c6bc","#4a5a6e","#26282a","#7a4238","#6d5a48"]
    var cases := {}
    for essai in 26000:
        var x := g.randf_range(-bord,bord)
        var z := g.randf_range(-bord,bord)
        if distance_canal(x,z)<1.75 or not libre(x,z,.05) or g.randf()>.25+passage(x,z)*.5+(.5 if distance_canal(x,z)<5.0 else 0.0):
            continue
        var genre := g.randi()%teintes.size()
        var plat := genre>=5 and genre<9
        var e := g.randf_range(.02,.07)*(1.25 if plat else 1.0)
        var t := Transform3D(Basis.from_euler(Vector3(0 if plat else g.randf()*3.0,g.randf()*TAU,0 if plat else g.randf()*3.0)).scaled(Vector3(e,e*(.08 if plat else .7),e)),Vector3(x,hauteur(x,z)+(.006 if plat else e*.1),z))
        var cle := Vector2i(floori(x/40),floori(z/40))
        if not cases.has(cle):
            cases[cle] = []
        cases[cle].append([t,Color(teintes[genre])])
    var caillou := SphereMesh.new()
    caillou.radius = .5
    caillou.height = 1.0
    caillou.radial_segments = 6
    caillou.rings = 3
    var matiere := StandardMaterial3D.new()
    matiere.vertex_color_use_as_albedo = true
    matiere.vertex_color_is_srgb = true
    matiere.roughness = .9
    caillou.material = matiere
    for cle in cases:
        var lot := MultiMesh.new()
        lot.transform_format = MultiMesh.TRANSFORM_3D
        lot.use_colors = true
        lot.mesh = caillou
        lot.instance_count = cases[cle].size()
        for i in cases[cle].size():
            lot.set_instance_transform(i,cases[cle][i][0])
            lot.set_instance_color(i,cases[cle][i][1])
        var noeud := MultiMeshInstance3D.new()
        noeud.multimesh = lot
        noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        noeud.visibility_range_end = 45.0
        _decor.add_child(noeud)

func _herbe(g: RandomNumberGenerator, densite: float) -> void:
    var places: Array[Transform3D] = []
    var bord := float(donnees.demi_cote)+8.0
    for essai in 60000:
        if places.size()>=int(9000*densite):
            break
        var x := g.randf_range(-bord,bord)
        var z := g.randf_range(-bord,bord)
        var berge := distance_canal(x,z)<7.0 and passage(x,z)<.2
        if (berge or g.randf()*255.0<_lire(x,z,4)) and distance_canal(x,z)>1.7 and libre(x,z,.12):
            var e := g.randf_range(.45,1.25)*(1.9 if berge else 1.0)
            places.append(Transform3D(Basis(Vector3.UP,g.randf()*TAU).scaled(Vector3(e,e*g.randf_range(.7,1.3),e)),Vector3(x,hauteur(x,z)-.02,z)))
    if places.is_empty():
        return
    if _herbes==null:
        _herbes = ShaderMaterial.new()
        _herbes.shader = load("res://quartiers/herbe.gdshader")
    var outil := SurfaceTool.new()
    outil.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in 13:
        var a := g.randf()*TAU
        var pied := Vector3(cos(a*3.1),0,sin(a*2.3))*g.randf_range(.02,.17)
        var h := g.randf_range(.12,.36)
        var pointe := pied+Vector3(cos(a)*h*.55,h,sin(a)*h*.55)
        var cote := Vector3(-sin(a),0,cos(a))*.014
        for s in [[pied-cote,0.0],[pied+cote,0.0],[pointe,1.0]]:
            outil.set_normal(Vector3.UP)
            outil.set_uv(Vector2(0,s[1]))
            outil.add_vertex(s[0])
    # Une touffe par case de 45 m : le moteur écarte celles qui sont hors champ.
    var cases := {}
    for t in places:
        var cle := Vector2i(floori(t.origin.x/45),floori(t.origin.z/45))
        if not cases.has(cle):
            cases[cle] = []
        cases[cle].append(t)
    var maille := outil.commit()
    maille.surface_set_material(0,_herbes)
    for cle in cases:
        var lot := MultiMesh.new()
        lot.transform_format = MultiMesh.TRANSFORM_3D
        lot.mesh = maille
        lot.instance_count = cases[cle].size()
        for i in cases[cle].size():
            lot.set_instance_transform(i,cases[cle][i])
        var noeud := MultiMeshInstance3D.new()
        noeud.multimesh = lot
        noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        noeud.visibility_range_end = 80.0
        _decor.add_child(noeud)

# --- Contrat de city.gd ------------------------------------------------------

func update_street_lighting(nuit: bool, conditions, minute: int) -> void:
    var etat: Dictionary = conditions.conditions("cour",minute)
    var courant: bool = etat.get("power",false)
    for lampe in street_lights:
        lampe.visible = nuit and courant
    _ampoules.emission_energy_multiplier = 3.0 if nuit and courant else 0.0
    _eclairer_vitres(nuit,etat,minute)
    architecture.eclairer(nuit,conditions,minute)

func lit_at(ici: Vector3) -> bool:
    for lampe in street_lights:
        if lampe.visible and Vector2(lampe.position.x-ici.x,lampe.position.z-ici.z).length()<8.0:
            return true
    return false

func set_wetness(valeur: float, montrer := true) -> void:
    wetness = clampf(valeur,0,1)
    _sol.set_shader_parameter("humidite",wetness)
    _sol.set_shader_parameter("flaques",wetness if montrer else 0.0)
    architecture.mouiller(wetness)
    # Le canal monte avec la pluie, sans jamais déborder.
    if _plan_eau!=null:
        _plan_eau.position.y = lerpf(-1.32,-.75,wetness)
