extends SceneTree

const Trafic = preload("res://traffic.gd")
var motos := "motos" in OS.get_cmdline_user_args()
var scenes: Array[PackedScene] = []


func preparer_modeles() -> bool:
    var dossiers := ["res://modeles/vehicules/", "res://modeles/personnages/"]
    if motos:
        dossiers.append("res://modeles/motos/")
    for dossier in dossiers:
        for fichier in DirAccess.get_files_at(dossier):
            var chemin: String = dossier + fichier
            if not fichier.ends_with(".glb") or ResourceLoader.exists(chemin):
                continue
            var document := GLTFDocument.new()
            var etat := GLTFState.new()
            if document.append_from_file(chemin, etat) != OK:
                return false
            var noeud := document.generate_scene(etat)
            if noeud == null:
                return false
            # L'importeur de scènes interprète le suffixe Blender -loop.
            for lecteur: AnimationPlayer in noeud.find_children("*", "AnimationPlayer", true, false):
                for bibliotheque: AnimationLibrary in lecteur.get_animation_library_list().map(lecteur.get_animation_library):
                    for nom in bibliotheque.get_animation_list():
                        if nom.ends_with("-loop"):
                            bibliotheque.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
                            bibliotheque.rename_animation(nom, nom.trim_suffix("-loop"))
            var scene := PackedScene.new()
            var resultat := scene.pack(noeud)
            noeud.free()
            if resultat != OK:
                return false
            scene.take_over_path(chemin)
            scenes.append(scene)
            print("GLB en mémoire ", fichier)
    return true

func _initialize() -> void:
    tester.call_deferred()

func sector(_point: Vector3) -> int:
    return 0

func conditions(_secteur: int, _minute: int) -> Dictionary:
    return {}

func tester_gabarits() -> bool:
    var trafic := Trafic.new()
    root.add_child(trafic)
    trafic.reglages.flotte.resize(2)
    trafic.setup()
    var bus := trafic.vehicles[0]
    var auto := trafic.vehicles[1]
    var pieton := Node3D.new()
    trafic.add_child(pieton)
    var volume: AABB = load("res://vehicules_loin/minibus.gd").GABARIT
    var boite: CollisionShape3D
    for enfant in bus.get_children():
        if enfant is CollisionShape3D:
            boite = enfant
            break
    if boite == null:
        return false
    bus.position = Vector3.ZERO
    auto.position = Vector3(0, 0, 10)
    bus.direction = 1
    auto.direction = 1
    if not is_equal_approx(trafic.gap_ahead(bus, []), 5.64):
        return false
    var visuels := {"vehicles":false, "drivers":false, "glass_threshold":.42}
    if trafic.monter_minibus(0, visuels) or bus.realiste != null:
        return false
    visuels.vehicles = true
    var essai := Trafic.new()
    root.add_child(essai)
    essai.reglages.flotte.resize(1)
    essai.regler_nuit(true)
    essai.setup()
    var corps := essai.vehicles[0]
    var collision := corps.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
    var taille: Vector3 = collision.shape.size
    var centre := collision.position
    # Freinage en bout de voie avant le premier habillage, sans recyclage.
    corps.position.z = essai.EDGE * corps.direction
    essai.tick(1.0 / 60.0, corps.position, [], null, 0)
    if not corps.apply_impact(Vector3.BACK * -2, .8):
        return false
    if not essai.monter_minibus(0, visuels) or essai.monter_minibus(0, visuels):
        return false
    var vide: Node3D = corps.realiste
    for distant in [false, true, false]:
        vide.afficher_loin(distant)
        if vide.actif._phare.emission_energy_multiplier != 5.0:
            return false
        if not vide.actif._freinage:
            return false
        if vide.seuil_vitre != .42 or vide.actif.niveaux[&"rear"] != corps.damage.level(&"rear"):
            return false
        if vide.actif.conducteur != null or vide.loin.piece("conducteur_loin").visible:
            return false
    var degat: float = corps.damage.level(&"rear")
    vide.afficher_loin(true)
    essai.reglages.flotte[0].plaque = "LT 842 VV"
    essai.reglages.flotte[0].couleur = "#b34826"
    var plaque_attendue: PackedByteArray = vide.proche._texture_plaque("LT 842 VV").get_image().get_data()
    var conducteur: Node3D
    for montre in [true, false, true, false]:
        visuels.drivers = montre
        visuels.glass_threshold = .55 if montre else .42
        essai.configurer(visuels)
        for vue in [vide.proche, vide.loin]:
            var bande: StandardMaterial3D = vue.piece("bande").get_surface_override_material(0)
            if bande == null or not bande.albedo_color.is_equal_approx(Color("#b34826")):
                return false
            for face in ["plaque_avant", "plaque_arriere"]:
                var mat: StandardMaterial3D = vue.piece(face).get_surface_override_material(0)
                if mat.albedo_texture.get_image().get_data() != plaque_attendue:
                    return false
        if corps.realiste != vide or vide.actif != vide.loin or collision.shape.size != volume.size:
            return false
        if conducteur == null:
            conducteur = vide.proche.conducteur
        if conducteur == null or conducteur != vide.proche.conducteur:
            return false
        for distant in [true, false, true]:
            vide.afficher_loin(distant)
            if vide.actif.conducteur.is_visible_in_tree() != montre or vide.seuil_vitre != visuels.glass_threshold:
                return false
            if vide.actif.niveaux[&"rear"] != degat or not vide.actif._freinage or not vide.actif._nuit:
                return false
    print("MINIBUS_REGLAGES_OK")
    for detail in [false, true]:
        corps.attendre(true)
        visuels.vehicles = detail
        if detail:
            essai.demonter_minibus(0)
        essai.configurer(visuels)
        if detail and (corps.realiste == null or corps.realiste._phare.emission_energy_multiplier != 5.0):
            return false
        if collision.shape.size != taille or collision.position != centre or not collision.disabled:
            return false
        corps.attendre(false)
        if vide.visible or not vide.is_queued_for_deletion() or (corps.realiste != null) != detail:
            return false
        if corps.damage.level(&"rear") != degat or corps.is_taxi != essai.reglages.flotte[0].taxi:
            return false
        if not detail:
            visuels.vehicles = true
            if not essai.monter_minibus(0, visuels):
                return false
            vide = corps.realiste
    essai.regler_nuit(false)
    if corps.realiste._phare.emission_energy_multiplier != 0.0:
        return false
    corps.repair_damage()
    if not is_equal_approx(corps.realiste._stop.emission_energy_multiplier, 2.2):
        return false
    essai._animer(corps, 0.1, false)
    essai.configurer(visuels)
    if not is_equal_approx(corps.realiste._stop.emission_energy_multiplier, .03):
        return false
    print("MINIBUS_FREINAGE_OK")
    print("MINIBUS_NUIT_OK")
    print("MINIBUS_REHABILLAGE_OK")
    essai.free()
    print("MINIBUS_SANS_CONDUCTEUR_OK")
    var camera := Camera3D.new()
    trafic.add_child(camera)
    camera.make_current()
    visuels.drivers = true
    if not trafic.monter_minibus(0, visuels):
        return false
    var minibus: Node3D = bus.realiste
    if boite.shape.size != volume.size or boite.position != volume.get_center():
        return false
    trafic.regler_nuit(true)
    for sens in [-1, 1]:
        bus.direction = sens
        auto.direction = sens
        for premier in [bus, auto]:
            var second := auto if premier == bus else bus
            premier.position = Vector3.ZERO
            second.position = Vector3(0, 0, 10 * sens)
            if not is_equal_approx(trafic.gap_ahead(premier, []), 5.02):
                return false
            premier.attendre(true)
            for distance in [6.97, 6.99]:
                second.position.z = distance * sens
                if trafic.entry_clear(Vector3.ZERO, premier, []) != (distance > 6.98):
                    return false
            for lateral in [2.29, 2.31]:
                second.position = Vector3(lateral, 0, 0)
                if trafic.entry_clear(Vector3.ZERO, premier, []) != (lateral > 2.30):
                    return false
            premier.attendre(false)
            if not tester_insertion(trafic, premier, second, sens):
                push_error("Insertion en file mixte, sens %d" % sens)
                return false
        bus.position = Vector3.ZERO
        auto.position = Vector3(0, 0, 20 * sens)
        pieton.position = Vector3(1.75, 0, 5.5 * sens)
        if not is_equal_approx(trafic.gap_ahead(bus, [pieton]), 2.35):
            return false
        if trafic.entry_clear(Vector3.ZERO, bus, [pieton]):
            return false
        pieton.position.x = 2.1
        if not trafic.entry_clear(Vector3.ZERO, bus, [pieton]):
            return false
        var initiale: float = trafic.reglages.distance_securite
        for marge in [1.0, 8.0]:
            trafic.reglages.distance_securite = marge
            for ecart in [-.01, .01]:
                var seuil := 11.15 if marge == 8.0 else 5.62
                pieton.position = Vector3(0, 0, (seuil + ecart) * sens)
                if trafic.entry_clear(Vector3.ZERO, bus, [pieton]) != (ecart > 0):
                    return false
                pieton.position.z = -(5.62 + ecart) * sens
                if trafic.entry_clear(Vector3.ZERO, bus, [pieton]) != (ecart > 0):
                    return false
        trafic.reglages.distance_securite = initiale
        print("INSERTION_PIETON_OK ", sens)
        # Le bord du piéton dépasse de 50 cm le nez du bus arrivé à EDGE.
        bus.position.z = (trafic.EDGE - 10.0) * sens
        pieton.position.z = (trafic.EDGE + 3.65) * sens
        for marge in [1.0, 8.0]:
            if not is_equal_approx(trafic.gap_ahead(bus, [], marge), 10.0):
                return false
            if not is_equal_approx(trafic.gap_ahead(bus, [pieton], marge), 10.5 - marge):
                return false
        bus.position = Vector3.ZERO
        print("MINIBUS_FIN_RUE_OK ", sens)
        # Le piéton est un obstacle anticipé, sans corps physique.
        bus.rotation.y = 0.0 if sens > 0 else PI
        auto.position.z = 60 * sens
        pieton.position = Vector3(0, 0, 18 * sens)
        bus.speed = 6.0
        var cible: float = 18.0 - 2.8 - .35 - trafic.reglages.distance_securite
        var angle := 0.0
        minibus.afficher_loin(false)
        angle = minibus.actif._angle
        for pas in 300:
            # La caméra recule puis revient dans la bande d'hystérésis.
            var distance := 6.0 if pas < 30 else 25.0 if pas < 120 else 12.5 if pas < 240 else 10.0
            camera.global_position = bus.global_position + Vector3.RIGHT * distance
            minibus._process(0.0)
            if (minibus.actif == minibus.loin) != (pas >= 30 and pas < 240):
                return false
            if not minibus.actif.conducteur.is_visible_in_tree():
                return false
            trafic.tick(1.0 / 60, Vector3.ZERO, [pieton], self, 720)
            var avance: float = bus.position.z * sens
            if avance > cible + .001 or not is_equal_approx(minibus.actif._phare.emission_energy_multiplier, 5.0):
                return false
            var attendu := fmod(angle + avance / float(minibus.actif._rayon), TAU)
            if absf(angle_difference(attendu, minibus.actif._angle)) > .001:
                return false
        if absf(bus.position.z * sens - cible) > .01 or bus.speed > .01:
            return false
        if not is_equal_approx(minibus.actif._stop.emission_energy_multiplier, 2.2):
            return false
        print("MINIBUS_ARRET_OK ", sens, " ", bus.position.z)
        if not tester_chocs(trafic, bus, minibus, sens):
            push_error("Choc du minibus, sens %d" % sens)
            return false
    trafic.free()
    print("GABARITS_OK")
    return true

func tester_insertion(trafic: Node3D, entrant: CharacterBody3D, devant: CharacterBody3D, sens: int) -> bool:
    var entree := Vector3(entrant.lane, .035, -trafic.EDGE * sens)
    var initiale: float = trafic.reglages.distance_securite
    for marge in [1.0, 8.0]:
        trafic.reglages.distance_securite = marge
        entrant.attendre(true)
        # Demi-longueurs du minibus et de la voiture, puis marge entre pare-chocs.
        for ecart in [-.01, .01]:
            devant.position = entree + Vector3.BACK * sens * (2.80 + 2.18 + marge + ecart)
            devant.speed = 0.0
            trafic.tick(1.0 / 60, Vector3.ZERO, [], self, 720)
            if entrant.en_attente != (ecart < 0):
                return false
        if not entrant.position.is_equal_approx(entree) or not entrant.visible:
            return false
    trafic.reglages.distance_securite = initiale
    print("INSERTION_OK ", sens, " ", entrant.name)
    return true

func tester_chocs(trafic: Node3D, bus: CharacterBody3D, minibus: Node3D, sens: int) -> bool:
    # Obstacle absent des listes d'anticipation. Seul move_and_collide arrête le bus.
    var mur := StaticBody3D.new()
    var forme := CollisionShape3D.new()
    var bloc := BoxShape3D.new()
    bloc.size = Vector3(1, 2, 1)
    forme.shape = bloc
    mur.add_child(forme)
    mur.position = Vector3(0, 1, 8.5 * sens)
    trafic.add_child(mur)
    for loin in [false, true]:
        bus.position = Vector3.ZERO
        bus.speed = 8.5
        minibus.afficher_loin(loin)
        for pas in 90:
            trafic.tick(1.0 / 60, Vector3.ZERO, [], self, 720)
            if bus.contact_latched:
                break
        if not bus.contact_latched or bus.speed != 0 or absf(bus.position.z * sens - 5.2) > .01:
            return false
        var niveau: float = bus.damage.level(&"front")
        if (niveau >= .72) != loin or niveau <= 0:
            return false
        for vue in [loin, not loin]:
            minibus.afficher_loin(vue)
            if minibus.actif.niveaux[&"front"] != niveau or minibus.actif.niveaux[&"rear"] != 0:
                return false
            if minibus.actif._phare.emission_energy_multiplier != (0.0 if loin else 5.0):
                return false
        print("MINIBUS_CHOC_OK ", sens, " ", bus.position.z, " ", niveau)
    mur.free()
    bus.repair_damage()
    for vue in [true, false]:
        minibus.afficher_loin(vue)
        if minibus.actif.niveaux[&"front"] != 0 or minibus.actif._phare.emission_energy_multiplier != 5:
            return false
    return not bus.contact_latched

func tester() -> void:
    if "local" in OS.get_cmdline_user_args() and not tester_gabarits():
        push_error("Échec du contrôle des distances du minibus")
        quit(1)
        return
    var trafic := Trafic.new()
    root.add_child(trafic)
    var modeles := ["taxi", "berline"]
    var loin := motos or "loin" in OS.get_cmdline_user_args()
    if motos:
        modeles = ["moto_taxi_125", "moto_route_125"]
        trafic.motos_particulieres = .5
    elif loin or "pr59" in OS.get_cmdline_user_args():
        modeles.append_array(["citadine", "monospace"])
    trafic.reglages.flotte.resize(modeles.size())
    if loin:
        if not preparer_modeles():
            quit(1)
            return
        for i in modeles.size():
            if motos:
                trafic.reglages.flotte[i].modele = "moto_taxi"
                trafic.reglages.flotte[i].sens = "nord"
                trafic.reglages.flotte[i].taxi = false
                continue
            trafic.reglages.flotte[i].modele = "voiture" if i < 2 else modeles[i]
            trafic.reglages.flotte[i].taxi = i == 0
    trafic.setup()
    if trafic.vehicles.size() != modeles.size():
        quit(1)
        return
    if loin or modeles.size() == 2:
        trafic.configurer({"drivers": true, "vehicles": true, "glass_threshold": .55})
    else:
        # La flotte locale ne propose pas encore les deux nouveaux modèles.
        for i in modeles.size():
            var fiche: Dictionary = trafic.reglages.flotte[i]
            trafic.vehicles[i].habiller(modeles[i], Color(fiche.couleur), fiche.plaque,
                Trafic.CONDUCTEURS[i % 2], true)
    await physics_frame
    for i in 30:
        trafic.tick(1.0 / 60, Vector3.ZERO, [], self, 720)
        await physics_frame
    for i in modeles.size():
        var voiture := trafic.vehicles[i]
        if voiture.aspect.get("modele") != modeles[i] or not verifier(trafic, voiture):
            push_error("Échec circulation ", voiture.aspect, " vitesse=", voiture.speed)
            quit(1)
            return
    if "captures" in OS.get_cmdline_user_args():
        if "local" in OS.get_cmdline_user_args():
            trafic.reglages.flotte.resize(1)
            trafic.setup()
            if not trafic.monter_minibus(0, {"drivers": true, "vehicles": true, "glass_threshold": .55}):
                quit(1)
                return
            await physics_frame
            for pas in 30:
                trafic.tick(1.0 / 60, Vector3.ZERO, [], self, 720)
                await physics_frame
            var bus := trafic.vehicles[0]
            if bus.speed <= 0 or bus.realiste.actif._angle == 0:
                quit(1)
                return
            trafic.regler_nuit(true)
            bus.animate(0, true)
        if not await photographier(trafic):
            quit(1)
            return
    print("CIRCULATION_OK")
    quit()

func photographier(trafic: Node3D) -> bool:
    var soleil := DirectionalLight3D.new()
    root.add_child(soleil)
    soleil.rotation_degrees = Vector3(-38, 25, 0)
    var ciel := Environment.new()
    ciel.background_mode = Environment.BG_COLOR
    ciel.background_color = Color("#8598a7")
    ciel.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    ciel.ambient_light_color = Color.WHITE
    ciel.ambient_light_energy = .65
    var camera := Camera3D.new()
    camera.environment = ciel
    root.add_child(camera)
    camera.make_current()
    for voiture: CharacterBody3D in trafic.vehicles:
        var car := "local" in OS.get_cmdline_user_args()
        var figure: Node3D = voiture.realiste if car else voiture.realiste.figure
        for prise in [6, 25, -6, -25]:
            var distance := absi(prise)
            var direction := Vector3(.42, .20, signi(prise)).normalized()
            # Éviter que le montant du pare-brise masque le conducteur.
            if not motos and prise > 0:
                direction = Vector3(.08, .045, 1).normalized()
            camera.global_position = figure.global_position + voiture.global_basis * direction * distance
            camera.look_at(figure.global_position + Vector3.UP * (1.1 if car else .95))
            camera.fov = rad_to_deg(2 * atan((2.55 if car else 1.35) / distance))
            if not car:
                figure.actualiser()
            await RenderingServer.frame_post_draw
            await RenderingServer.frame_post_draw
            var eloigne: bool = figure.actif == figure.loin if car else figure.entiere
            if eloigne != (distance == 25):
                return false
            if car:
                var vue: Node3D = figure.actif
                if not vue.conducteur.is_visible_in_tree() or vue._phare.emission_energy_multiplier != 5.0:
                    return false
                if not is_equal_approx(vue._stop.emission_energy_multiplier, 2.2):
                    return false
            var face := "avant" if prise > 0 else "arriere"
            var nom := "circulation_%s_%s_%dm.jpg" % [voiture.aspect.modele, face, distance]
            print(nom, " ", voiture.plate_id)
            if root.get_texture().get_image().save_jpg("res://" + nom, .96) != OK:
                return false
    return true

func verifier(trafic: Node3D, voiture: CharacterBody3D) -> bool:
    var vue: Node3D = voiture.realiste
    if vue == null or vue.conducteur == null or voiture.speed <= 0 or vue._angle == 0:
        return false
    voiture.animate(0, true)
    for nuit in [true, false, true]:
        trafic.regler_nuit(nuit)
        if not is_equal_approx(vue._stop.emission_energy_multiplier, 2.2):
            return false
        if vue._phare.emission_energy_multiplier != (5.0 if nuit else 0.0):
            return false
    if motos or "loin" in OS.get_cmdline_user_args():
        return verifier_distance(voiture, vue)
    voiture.montrer_detail(false)
    if vue.visible or voiture.plate_labels.size() != 2:
        return false
    for etiquette in voiture.plate_labels:
        if etiquette.text != voiture.plate_id or etiquette.layers == 0:
            return false
    for i in 2:
        voiture.apply_impact(Vector3.FORWARD * 2, 1.0)
    if voiture.rear_lights[0].visible:
        return false
    voiture.montrer_detail(true)
    if not vue.conducteur.is_visible_in_tree() or vue._stop.emission_energy_multiplier != 0.0:
        return false
    voiture.repair_damage()
    if not is_equal_approx(vue._stop.emission_energy_multiplier, 2.2):
        return false
    voiture.animate(0, false)
    print(voiture.aspect.modele, " ", voiture.plate_id, " vitesse=", voiture.speed)
    return is_equal_approx(vue._stop.emission_energy_multiplier, .6)

func verifier_distance(voiture: CharacterBody3D, vue: Node3D) -> bool:
    var figure: MeshInstance3D = vue.figure
    if figure == null or figure.mesh.resource_path.get_file() != voiture.aspect.modele + ".res":
        return false
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.make_current()
    for distance: int in [6, 15, 25, 22, 21, 13, 12]:
        camera.global_position = figure.global_position + Vector3.UP * distance
        figure.actualiser()
        print(distance, " m ", figure.entiere, " ", figure.figes, " ", figure._corps.get_shader_parameter("feux"))
        var assemble := distance > 12
        var fige := not motos and distance > 21
        if motos:
            var client: bool = voiture.aspect.modele == "moto_taxi_125"
            if (vue.passager != null) != client or (client and not vue.passager.is_visible_in_tree()):
                return false
        if figure.entiere != assemble or vue.racine.visible == assemble:
            return false
        if figure.figes != fige or vue.conducteur.is_visible_in_tree() == fige:
            return false
        if fige and (not figure.occupants[0].is_visible_in_tree() or figure.occupants[0].mesh == null):
            return false
        if distance == 25:
            var corps: ShaderMaterial = figure._corps
            if corps.get_shader_parameter("plaque") == null or corps.get_shader_parameter("feux") != Vector2(2.2, 5):
                return false
            if not is_equal_approx(corps.get_shader_parameter("angle_roues"), vue._angle):
                return false
            for i in 2:
                voiture.apply_impact(Vector3.FORWARD * 2, 1.0)
            var niveau: float = voiture.damage.level(&"rear")
            if niveau < .72 or not is_equal_approx(corps.get_shader_parameter("zones").y, niveau):
                return false
            if corps.get_shader_parameter("feux").x != 0:
                return false
    camera.queue_free()
    if vue._stop.emission_energy_multiplier != 0:
        return false
    voiture.repair_damage()
    print("DISTANCE ", voiture.aspect.modele, " vitesse=", voiture.speed)
    return figure._corps.get_shader_parameter("zones") == Vector4.ZERO and is_equal_approx(vue._stop.emission_energy_multiplier, 2.2)
