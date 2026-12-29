extends SceneTree

const Gabarits = preload("res://gabarits.gd")
const Figure = preload("res://vehicules_loin/figure_vehicule.gd")
const FAMILLES := ["berline", "taxi", "citadine", "monospace", "moto_route_125", "moto_taxi_125"]
var camera := Camera3D.new()
var erreurs := 0


func _initialize() -> void:
    call_deferred("tester")


func verifier(ok: bool, nom: String, point: String) -> void:
    if not ok:
        erreurs += 1
        push_error(nom + " " + point)


func tester() -> void:
    root.add_child(camera)
    var soleil := DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-45, 37, 0)
    var fond := Environment.new()
    fond.background_mode = Environment.BG_COLOR
    fond.background_color = Color("#515d69")
    fond.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    fond.ambient_light_color = Color.WHITE
    fond.ambient_light_energy = 0.6
    camera.environment = fond
    for nom: String in FAMILLES:
        await examiner(nom)
    if erreurs == 0:
        print("FAMILLES_OK")
    quit(1 if erreurs else 0)


func plaque(moto: bool) -> ImageTexture:
    var atlas := Image.load_from_file("res://modeles/vehicules/plaque_caracteres.png")
    atlas.convert(Image.FORMAT_RGB8)
    var lignes := ["VV", "0200"] if moto else ["VV 0200"]
    var image := Image.create_empty(320 if moto else 640, 280 if moto else 160, false, Image.FORMAT_RGB8)
    image.fill(Color8(222, 96, 44))
    for l in lignes.size():
        var x := image.get_width() / 2 - 29 * String(lignes[l]).length()
        for lettre in lignes[l]:
            var rang := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".find(lettre)
            if rang >= 0:
                image.blit_rect(atlas, Rect2i(rang * 64, 0, 64, 112), Vector2i(x, 24 + l * 124))
            x += 58
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)


func rendu() -> PackedByteArray:
    for i in 3:
        await RenderingServer.frame_post_draw
    return root.get_texture().get_image().get_data()


func localiser_rayures(nom: String, matiere: ShaderMaterial, cible: Vector3, distance: float,
        champ_fixe := false) -> Array[int]:
    var comptes: Array[int] = []
    # L'axe testé est horizontal dans l'image, même en perspective.
    var taille := root.get_texture().get_image().get_size()
    for axe in [Vector3.BACK, Vector3.RIGHT]:
        camera.position = cible + (axe.cross(Vector3.UP) + Vector3.UP * 0.3).normalized() * distance
        camera.look_at(cible)
        var intact := (await rendu()).to_int32_array()
        if intact.size() != taille.x * taille.y:
            verifier(false, nom, "format de capture inattendu")
            return []
        for signe in [1, -1]:
            var i := (0 if axe == Vector3.BACK else 2) + (0 if signe == 1 else 1)
            var zones := Vector4.ZERO
            zones[i] = 1.0
            matiere.set_shader_parameter("zones", zones)
            var impact := (await rendu()).to_int32_array()
            matiere.set_shader_parameter("zones", Vector4.ZERO)
            var droite := camera.unproject_position(cible + axe * signe).x > taille.x * 0.5
            var total := 0
            var inverses := 0
            var contrastes := 0
            for p in intact.size():
                if intact[p] != impact[p]:
                    total += 1
                    if champ_fixe:
                        for bit in [0, 8, 16]:
                            if absi(((intact[p] >> bit) & 255) - ((impact[p] >> bit) & 255)) >= 16:
                                contrastes += 1
                                break
                    if (p % taille.x >= taille.x * 0.5) != droite:
                        inverses += 1
            var point := "%s à %s m" % [Figure.ZONES[i], distance]
            comptes.append(total)
            print("POSITION ", matiere.get_shader_parameter("demi"), " ", nom, " ", point, " pixels=", total, " inversés=", inverses)
            if champ_fixe:
                print("CHAMP70 ", nom, " ", point, " pixels=", total, " contrastés=", contrastes)
                verifier((await rendu()).to_int32_array() == intact, nom, "restauration à 70° " + point)
            verifier((champ_fixe or total > 0) and inverses == 0, nom, "localisation " + point)
    return comptes


func verifier_flancs(nom: String, corps: ShaderMaterial, cible: Vector3, distance: float) -> void:
    for sens in [1, -1]:
        for cote in [1, -1]:
            camera.position = cible + Vector3(cote, 0.3, sens).normalized() * distance
            camera.look_at(cible)
            var intact := (await rendu()).to_int32_array()
            var zone := 2 if cote == 1 else 3
            var choc := Vector4.ZERO
            choc[zone] = 1.0
            var point := "%s %s" % [Figure.ZONES[zone], "avant" if sens == 1 else "arrière"]
            for variante in [false, true]:
                corps.set_shader_parameter("demi", Vector2(0.10, 0.26) if variante else Vector2(0.16, 0.36))
                corps.set_shader_parameter("usure_diffuse", 0.45 if variante else 0.0)
                corps.set_shader_parameter("zones", choc)
                var impact := (await rendu()).to_int32_array()
                corps.set_shader_parameter("zones", Vector4.ZERO)
                var total := 0
                var contrastes := 0
                for p in intact.size():
                    if intact[p] != impact[p]:
                        total += 1
                        for bit in [0, 8, 16]:
                            if absi(((intact[p] >> bit) & 255) - ((impact[p] >> bit) & 255)) >= 16:
                                contrastes += 1
                                break
                print("OBLIQUE ", point, " variante=", variante, " pixels=", total, " contrastés=", contrastes)
                verifier((await rendu()).to_int32_array() == intact, nom, "restauration " + point)
                if variante:
                    verifier(total > 0, nom, "flanc invisible " + point)
            corps.set_shader_parameter("usure_diffuse", 0.0)


func verifier_rayures(nom: String, pres: Node3D, corps: ShaderMaterial, cible: Vector3, distance: float) -> void:
    var peintes: Array[MeshInstance3D] = []
    var couche := ShaderMaterial.new()
    couche.shader = preload("res://rayures.gdshader")
    couche.set_shader_parameter("demi", corps.get_shader_parameter("demi"))
    if pres.visible:
        for piece: MeshInstance3D in pres.find_children("*", "MeshInstance3D", true, false):
            for i in piece.mesh.get_surface_count():
                var mat := piece.mesh.surface_get_material(i)
                if mat != null and mat.resource_name in ["peinture", "peinture_moto"]:
                    piece.set_instance_shader_parameter("decalage", piece.global_position)
                    peintes.append(piece)
                    break
    var matiere := couche if pres.visible else corps
    for piece in peintes:
        piece.material_overlay = couche
    # Même ordre que les composantes du paramètre zones, avant vers +Z.
    var vues := [Vector3(0.65, 0, 1), Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
    var moto := nom in Gabarits.MOTOS
    var demi: Vector2 = matiere.get_shader_parameter("demi")
    var visibles := 0
    for i in Figure.ZONES.size():
        camera.position = cible + (vues[i] + Vector3.UP * 0.3).normalized() * distance
        camera.look_at(cible)
        var intact := await rendu()
        var zones := Vector4.ZERO
        zones[i] = 1.0
        matiere.set_shader_parameter("zones", zones)
        var point := "rayures %s à %s m" % [Figure.ZONES[i], distance]
        if moto:
            if await rendu() != intact:
                visibles += 1
            else:
                print(nom, " ", point, " invisibles avec le gabarit de collision")
            matiere.set_shader_parameter("demi", Vector2(0.16, 0.52))
        verifier(await rendu() != intact, nom, point + " invisibles")
        matiere.set_shader_parameter("zones", Vector4.ZERO)
        verifier(await rendu() == intact, nom, point + " après réparation")
        matiere.set_shader_parameter("demi", demi)
    if moto:
        verifier(visibles > 0, nom, "aucune rayure avec le gabarit de collision")
        matiere.set_shader_parameter("demi", Vector2(0.16, 0.52))
        var reference := await localiser_rayures(nom, matiere, cible, distance)
        if nom == "moto_taxi_125":
            matiere.set_shader_parameter("demi", Vector2(0.16, 0.36))
            var essai := await localiser_rayures(nom, matiere, cible, distance)
            if reference.size() == 4 and essai.size() == 4:
                verifier(essai[0] > reference[0], nom, "rayure avant à %s m" % distance)
                for i in range(1, 4):
                    verifier(essai[i] >= reference[i], nom, "recul %s à %s m" % [Figure.ZONES[i], distance])
        var champ := camera.fov
        camera.fov = 70.0
        var initial := await localiser_rayures(nom, matiere, cible, distance, true)
        if nom == "moto_taxi_125":
            print("ESSAI moto-taxi à ", distance, " m")
            matiere.set_shader_parameter("demi", Vector2(0.10, 0.26))
            if not pres.visible:
                corps.set_shader_parameter("usure_diffuse", 0.45)
            var ajuste := await localiser_rayures(nom, matiere, cible, distance, true)
            if not pres.visible:
                corps.set_shader_parameter("usure_diffuse", 0.0)
            # La dernière vue regarde la moto de face. Isoler la peinture
            # pour distinguer une occultation d'un motif trop fin.
            var couverture := 0
            var peinture: Color = corps.get_shader_parameter("peinture")
            if not pres.visible:
                corps.set_shader_parameter("peinture", Color.BLACK)
                var noir := (await rendu()).to_int32_array()
                corps.set_shader_parameter("peinture", Color.WHITE)
                var blanc := (await rendu()).to_int32_array()
                corps.set_shader_parameter("peinture", peinture)
                for p in noir.size():
                    if noir[p] != blanc[p]:
                        couverture += 1
                print("PEINTURE_FACE pixels=", couverture)
                await verifier_flancs(nom, corps, cible, distance)
            for i in ajuste.size():
                var expose := pres.visible or i < 2 or couverture > 0
                verifier(ajuste[i] >= initial[i] and (not expose or ajuste[i] > 0), nom, "champ fixe " + Figure.ZONES[i])
        camera.fov = champ
        matiere.set_shader_parameter("demi", demi)
    for piece in peintes:
        piece.material_overlay = null


func verifier_degats(nom: String, pieces: Array, cible: Vector3, distance: float) -> void:
    var vues := {
        "avant": Vector3(0.6, 0.4, 1),
        "arriere": Vector3(0.6, 0.4, -1),
        "gauche": Vector3(1, 0.4, 0.3),
        "droite": Vector3(-1, 0.4, 0.3),
    }
    for zone: String in vues:
        camera.position = cible + vues[zone].normalized() * distance
        camera.look_at(cible)
        var intact := await rendu()
        var point := "%s à %s m" % [zone, distance]
        for poids in [1.0, 0.0]:
            for piece: MeshInstance3D in pieces:
                var index := piece.find_blend_shape_by_name("degat_" + zone)
                if index >= 0:
                    piece.set_blend_shape_value(index, poids)
            var image := await rendu()
            if poids == 1.0:
                verifier(image != intact, nom, point + " sans effet visible")
            else:
                verifier(image == intact, nom, point + " retour à zéro différent")


func verifier_equipements(nom: String, cible: Vector3, distance: float, corps: ShaderMaterial,
        lampes: Array, texte: ImageTexture, occupants: Array) -> void:
    var originale := texte.get_image()
    var vierge := originale.duplicate() as Image
    vierge.fill(Color8(222, 96, 44))
    vierge.generate_mipmaps()
    for avant in [true, false]:
        camera.position = cible + Vector3(0.25, 0.22, 1 if avant else -1).normalized() * distance
        camera.look_at(cible)
        var intact := await rendu()
        var point := "%s à %s m " % ["avant" if avant else "arrière", distance]
        corps.set_shader_parameter("feux", Vector2(2.2, 0) if avant else Vector2(0, 5))
        for mat: StandardMaterial3D in lampes:
            if (mat.resource_name == "feu_rouge") != avant:
                mat.emission_energy_multiplier = 0
        verifier(await rendu() != intact, nom, point + "feux sans effet")
        corps.set_shader_parameter("feux", Vector2(2.2, 5))
        for mat: StandardMaterial3D in lampes:
            mat.emission_energy_multiplier = 2.2 if mat.resource_name == "feu_rouge" else 5.0
        if not avant or nom not in Gabarits.MOTOS:
            texte.update(vierge)
            verifier(await rendu() != intact, nom, point + "inscription invisible")
            texte.update(originale)
        verifier(await rendu() == intact, nom, point + "équipements non restaurés")
    camera.position = cible + Vector3(1, 0.15, 0.35).normalized() * distance
    camera.look_at(cible)
    var plein := await rendu()
    for occupant: MeshInstance3D in occupants:
        occupant.hide()
        verifier(await rendu() != plein, nom, "occupant invisible à %s m" % distance)
        occupant.show()
        verifier(await rendu() == plein, nom, "occupant non restauré")


# Interface minimale de vehicule_realiste pour exercer la figure du jeu sans importer la ville.
class ModeleEssai extends Node3D:
    var racine: Node3D
    var gabarit: Dictionary
    var conducteur: Node3D
    var passager: Node3D
    var conducteur_nom := "passant_joel"
    var passager_nom := "passant_armand"
    var VITRE_BRISEE: Texture2D
    var _angle := 0.0
    var _pedalage := 0.0
    var _descendu := false
    var ouvert := false

    func deux_roues() -> bool:
        return gabarit.pose == &"Conduite_moto"

    func est_ouvert() -> bool:
        return ouvert

    func poser_roues() -> void:
        pass

    func poser_cycliste() -> void:
        pass


# Correspondance de vehicule_realiste.gd, côtés vus depuis le conducteur.
const FORMES := {&"front": &"degat_avant", &"rear": &"degat_arriere",
                 &"right": &"degat_gauche", &"left": &"degat_droite"}


func verifier_etat_figure(nom: String, figure: Figure, zones: Vector4, point: String) -> void:
    var corps := figure.get_active_material(0) as ShaderMaterial
    verifier(corps.get_shader_parameter("zones") == zones, nom, "rayures" + point)
    if nom in Gabarits.MOTOS:
        return
    var bris := Vector4.ZERO
    var noms := [&"front", &"rear", &"right", &"left"]
    for i in noms.size():
        var index := figure.find_blend_shape_by_name(FORMES[noms[i]])
        verifier(index >= 0 and is_equal_approx(figure.get_blend_shape_value(index), zones[i]),
                nom, String(noms[i]) + point)
        bris[i] = 1.0 if zones[i] >= 0.5 else 0.0
    var verre := figure.get_active_material(1) as ShaderMaterial
    verifier(verre != null and verre.get_shader_parameter("bris") == bris, nom, "vitrage" + point)


func verifier_bascule(nom: String, pres: Node3D, occupants: Array, texte: ImageTexture) -> void:
    var modele := ModeleEssai.new()
    var support := pres.get_parent()
    support.add_child(modele)
    modele.gabarit = Gabarits.de(Gabarits.genre_du_modele(nom))
    modele.racine = pres
    pres.reparent(modele)
    modele.conducteur = occupants[0]
    if occupants.size() > 1:
        modele.passager = occupants[1]
    for personne: Node3D in occupants:
        personne.reparent(modele)
    var figure := Figure.new()
    figure.installer(nom, modele)
    support.add_child(figure)
    figure.feux(2.2, 5.0)
    var mat := figure.get_active_material(0) as ShaderMaterial
    var moto := nom in Gabarits.MOTOS
    # Aller-retour dans les deux marges, puis ouverture et fermeture à distance.
    var trajet := [
        [6, false, false], [12.5, false, false], [17, true, false],
        [21.5, true, false], [25, true, true], [21.5, true, true],
        [17, true, false], [12.5, true, false], [6, false, false],
    ]
    if not moto:
        trajet.append_array([[17, false, false, true], [17, true, false]])
    var zones := Vector4.ZERO
    var feux := Vector2(2.2, 5)
    var detresse := false
    for numero in trajet.size():
        var etape: Array = trajet[numero]
        # Choc de près, second choc de loin, réparation au retour.
        if numero in [0, 1, 4, 8]:
            detresse = numero in [1, 4]
            feux = Vector2(0, 5) if numero == 1 else Vector2(2.2, 0) if numero == 4 else Vector2(2.2, 5)
            figure.feux(feux.x, feux.y)
            figure.detresse(detresse)
            match numero:
                1: zones = Vector4(0.5, 0, 0.25, 0)
                4: zones = Vector4(0.5, 0.375, 0.25, 0.875)
                _: zones = Vector4.ZERO
            figure.degats({&"front": zones.x, &"rear": zones.y, &"right": zones.z, &"left": zones.w},
                    FORMES, 0.5)
        modele.ouvert = etape.size() == 4
        figure.ouvrir(modele.ouvert)
        modele.position.x += 0.25
        camera.position = modele.position + Vector3.BACK * float(etape[0])
        await RenderingServer.frame_post_draw
        var point := " à %s m (x=%s)" % [etape[0], modele.position.x]
        var loin: bool = etape[1]
        var figes: bool = etape[2] and not moto
        verifier(figure.entiere == loin and pres.is_visible_in_tree() != loin, nom, "bascule" + point)
        verifier(figure.visible != modele.ouvert and figure.transform.is_equal_approx(modele.transform * pres.transform),
                nom, "suivi" + point)
        verifier(mat.get_shader_parameter("plaque") == texte and mat.get_shader_parameter("feux") == feux,
                nom, "équipements" + point)
        verifier(mat.get_shader_parameter("detresse") == float(detresse), nom, "détresse" + point)
        verifier_etat_figure(nom, figure, zones, point)
        verifier(figure.figes == figes, nom, "pose" + point)
        for i in occupants.size():
            verifier(occupants[i].is_visible_in_tree() != figes, nom, "occupant" + point)
            if i < figure.occupants.size():
                var pose := figure.occupants[i]
                verifier(pose.mesh != null and pose.is_visible_in_tree() == figes, nom, "doublure" + point)
                if figes:
                    verifier(pose.global_transform.is_equal_approx(occupants[i].global_transform), nom, "siège" + point)
            else:
                verifier(not figes, nom, "pose absente" + point)
    figure.retirer()
    print("BASCULE ", nom, " étapes ", trajet.size())


func examiner(nom: String) -> void:
    var moto := nom in Gabarits.MOTOS
    var gabarit := Gabarits.de(Gabarits.genre_du_modele(nom))
    var chemin := "res://modeles/motos/" if moto else "res://modeles/vehicules/"
    var doc := GLTFDocument.new()
    var etat := GLTFState.new()
    if doc.append_from_file(chemin + nom + ".glb", etat) != OK:
        verifier(false, nom, "GLB")
        return
    var support := Node3D.new()
    root.add_child(support)
    var pres := doc.generate_scene(etat) as Node3D
    support.add_child(pres)
    var loin := MeshInstance3D.new()
    support.add_child(loin)
    loin.mesh = load((chemin if moto else "res://vehicules_loin/figures/") + nom + ".res")
    var corps := loin.get_active_material(0) as ShaderMaterial
    var texte := plaque(moto)
    corps.set_shader_parameter("plaque", texte)
    corps.set_shader_parameter("feux", Vector2(2.2, 5))
    var demi := Vector2(gabarit.large, gabarit.long)
    corps.set_shader_parameter("demi", demi)
    var matieres := {}
    var lampes := []
    var formes := {}
    for piece: MeshInstance3D in pres.find_children("*", "MeshInstance3D", true, false):
        var mat := piece.get_active_material(0) as StandardMaterial3D
        matieres[mat.resource_name] = true
        match mat.resource_name:
            "plaque_avant", "plaque_arriere", "plaque_moto":
                mat.albedo_texture = texte
            "peinture", "peinture_moto":
                if nom != "taxi":
                    mat.albedo_color = Color("#62a7a5")
                corps.set_shader_parameter("peinture", mat.albedo_color)
                corps.set_shader_parameter("vernis", mat.albedo_texture)
            "feu_rouge", "ampoule", "reflecteur":
                if mat not in lampes:
                    lampes.append(mat)
                mat.emission_enabled = true
                mat.emission = Color("#ff2a1c") if mat.resource_name == "feu_rouge" else Color("#fff0cf")
                mat.emission_energy_multiplier = 2.2 if mat.resource_name == "feu_rouge" else 5.0
        for i in piece.get_blend_shape_count():
            formes[piece.mesh.get_blend_shape_name(i)] = true
    var attendues := ["plaque_moto", "reflecteur"] if moto else ["plaque_avant", "plaque_arriere", "ampoule"]
    verifier(matieres.has_all(attendues + ["feu_rouge"]), nom, "plaques et feux")
    var donnees: PackedFloat32Array = loin.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
    var roles := {}
    for i in range(0, donnees.size(), 4):
        roles[int(donnees[i])] = true
    verifier(roles.has_all([1, 4, 5, 6]), nom, "peinture, plaque et feux de loin")
    if not moto:
        for zone in ["avant", "arriere", "gauche", "droite"]:
            var cle := "degat_" + String(zone)
            verifier(formes.has(cle) and loin.find_blend_shape_by_name(cle) >= 0, nom, cle)
    var poses := ["passant_joel_conduite_moto" if moto else "passant_joel_conduite_voiture"]
    if nom == "moto_taxi_125":
        poses.append("passant_armand_passager_moto")
    var occupants := []
    for i in poses.size():
        var corps_pose := MeshInstance3D.new()
        occupants.append(corps_pose)
        corps_pose.mesh = load("res://vehicules_loin/figures/%s.res" % poses[i])
        verifier(corps_pose.mesh != null, nom, poses[i])
        support.add_child(corps_pose)
        corps_pose.position = gabarit.place + Vector3(0, 0, -0.36 * i)
        corps_pose.rotation.y = PI
    var cible := Vector3.UP * (1.0 if moto else 0.8)
    for distant in [false, true]:
        pres.visible = not distant
        loin.visible = distant
        var distance := 25.0 if distant else 6.0
        camera.position = cible + Vector3(1, 0.33, -1 if distant else 1).normalized() * distance
        camera.look_at(cible)
        camera.fov = rad_to_deg(2 * atan((1.28 if moto else 1.55) / distance))
        for i in 5:
            await RenderingServer.frame_post_draw
        var fichier := "res://controle-%s-%s.jpg" % [nom, "loin" if distant else "pres"]
        verifier(root.get_texture().get_image().save_jpg(fichier, 0.94) == OK, nom, fichier)
        await verifier_equipements(nom, cible, distance, corps, lampes, texte, occupants)
        await verifier_rayures(nom, pres, corps, cible, distance)
        if not moto:
            var pieces := [loin] if distant else pres.find_children("*", "MeshInstance3D", true, false)
            await verifier_degats(nom, pieces, cible, distance)
    loin.hide()
    await verifier_bascule(nom, pres, occupants, texte)
    print(nom, " formes ", formes.size(), "/", loin.get_blend_shape_count(), " erreurs cumulees ", erreurs)
    support.queue_free()
    await process_frame
