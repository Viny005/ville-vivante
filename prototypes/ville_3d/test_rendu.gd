extends SceneTree
## Couche de rendu : réglages F2, réversibilité, respect de la météo existante.
const Rendu = preload("res://rendu.gd")
const Config = preload("res://game_config.gd")
var passed := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
        print("OK • ",message)
    else:
        failed += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run")

## Ne compte que le monde du jeu : le téléphone et les objets de l'interface
## s'éclairent dans leur propre monde.
func compter(noeud: Node, type: String) -> int:
    if noeud is SubViewport and noeud.own_world_3d:
        return 0
    var total := 1 if noeud.is_class(type) else 0
    for enfant in noeud.get_children():
        total += compter(enfant,type)
    return total

func identiques(a: Dictionary, b: Dictionary) -> bool:
    for cle in b:
        if (b[cle] is bool and a[cle]!=b[cle]) or (not b[cle] is bool and not is_equal_approx(float(a[cle]),float(b[cle]))):
            return false
    return a.size()==b.size()

func a_l_heure(world: Node3D, minute: int) -> void:
    world.clock_anchor_minute = minute
    world.clock_anchor_elapsed = world.time_elapsed
    world.lighting_minute = -1
    world.update_daylight()

func run() -> void:
    # Configuration.
    var config := Config.new()
    check(config.data.graphics==Rendu.defaults() and config.validate(config.data).is_empty(),"réglages graphiques par défaut valides")
    var ancien := Config.defaults()
    ancien.erase("graphics")
    ancien.names[0] = "Nom conservé"
    check(config.apply(ancien) and config.data.graphics==Rendu.defaults() and config.data.names[0]=="Nom conservé","ancien fichier sans section graphique accepté")
    var partiel := Config.defaults()
    partiel.graphics = {"qualite":3}
    check(config.apply(partiel) and config.data.graphics.qualite==3 and config.data.graphics.halo==Rendu.CHAMPS.halo.defaut,"réglages manquants complétés")
    var refus := 0
    var attendus := 0
    for cle in Rendu.CHAMPS:
        for valeur in [Rendu.CHAMPS[cle].min-1,Rendu.CHAMPS[cle].max+1,NAN,"texte"]:
            var faux := Config.defaults()
            faux.graphics[cle] = valeur
            attendus += 1
            refus += 0 if config.apply(faux) else 1
    for cle in Rendu.OPTIONS:
        var faux := Config.defaults()
        faux.graphics[cle] = 1
        attendus += 1
        refus += 0 if config.apply(faux) else 1
    var bloc := Config.defaults()
    bloc.graphics = []
    check(refus==attendus and not config.apply(bloc),"%d valeurs graphiques invalides rejetées" % attendus)
    var chemin := "user://vv_rendu_test_%s.json" % Time.get_ticks_usec()
    var choisi := Config.defaults()
    choisi.graphics.saturation = .5
    choisi.graphics.inconnu = "x"
    var relu := Config.new()
    check(config.apply(choisi) and config.save_file(chemin) and relu.load_file(chemin) and relu.data==config.data and not relu.data.graphics.has("inconnu"),"enregistrement et relecture, champ inconnu écarté")
    DirAccess.remove_absolute(chemin)

    # Matières.
    var complet := true
    for nom in Rendu.MOYENNES:
        for suffixe in Rendu.CARTES.values():
            var texture: Texture2D = load(Rendu.DOSSIER+nom+suffixe)
            complet = complet and texture!=null and texture.get_width()==1024
    check(complet,"matières complètes : couleur, relief, occlusion et rugosité")
    check(Rendu.classer(Color("#3d4244"),"asphalt")=="bitume" and Rendu.classer(Color("#838c87"),"glass")=="metal_peint" and Rendu.classer(Color("#546c73"),"glass")=="vitre" and Rendu.classer(Color("#786c57"),"solid")=="ecorce","classement des surfaces")

    # Position du soleil : vérifiable sans image.
    var midi := Rendu.direction_soleil(12.33)
    check(midi.z>0.0 and absf(rad_to_deg(asin(midi.y))-62.5)<1.5,"25 décembre à midi : soleil au sud, à environ 62 degrés")
    check(Rendu.direction_soleil(8.0).x>0.0 and Rendu.direction_soleil(16.0).x<0.0 and Rendu.direction_soleil(0.5).y<-.8,"lever à l'est, coucher à l'ouest, nuit noire")

    # Dans le jeu.
    var world = load("res://main.tscn").instantiate()
    root.add_child(world)
    for _i in 5:
        await physics_frame
    var rendu: Node3D = world.rendu
    check(rendu!=null and rendu.actif and rendu.recouverts.size()>20,"%d lots du décor habillés" % rendu.recouverts.size())
    var tous := true
    for noeud in world.city.get_children():
        if noeud is MultiMeshInstance3D:
            var source: Material = noeud.multimesh.mesh.material
            tous = tous and source is StandardMaterial3D
            tous = tous and (noeud.material_override!=null or noeud in rendu.masques or rendu.surfaces[source]=="foliage")
    check(tous,"aucune surface oubliée, matériaux d'origine intacts")
    check(compter(world,"DirectionalLight3D")==1 and compter(world,"WorldEnvironment")==1,"un seul soleil et un seul environnement")
    world.configuration.data.weather.mode = "clear"
    a_l_heure(world,780)
    var plein: float = world.sun.light_energy
    var brume: float = world.scene_environment.fog_density
    var oriente: Vector3 = world.sun.global_basis.z
    check(oriente.is_equal_approx(Rendu.direction_soleil(13.0)),"lumière orientée selon l'heure")
    world.configuration.data.weather.mode = "storm"
    a_l_heure(world,780)
    check(world.sun.light_energy<plein*.3 and world.scene_environment.fog_density>brume,"orage : lumière diffuse et visibilité réduite")
    world.configuration.data.weather.mode = "clear"
    a_l_heure(world,780)
    check(is_equal_approx(world.sun.light_energy,plein) and is_equal_approx(world.scene_environment.fog_density,brume),"retour exact au temps clair")
    a_l_heure(world,60)
    check(rendu.lune and world.sun.light_energy<.05 and rendu.nuit==1.0,"nuit : lune faible, sans seconde lumière")
    a_l_heure(world,780)

    # Atelier F2.
    world.toggle_config_editor()
    var champs: Dictionary = world.config_editor.graphics_fields
    check(champs.size()==Rendu.CHAMPS.size()+Rendu.OPTIONS.size(),"%d réglages graphiques dans F2" % champs.size())
    check(identiques(world.config_editor.collect().graphics,world.configuration.data.graphics),"ouvrir et valider sans rien toucher ne change rien")
    champs.exposition.value = 150
    champs.qualite.value = 0
    champs.relief_murs.value = 120
    champs.saturation.value = 50
    world.config_editor._submit()
    var env: Environment = world.scene_environment
    check(is_equal_approx(world.configuration.data.graphics.exposition,1.5) and is_equal_approx(env.tonemap_exposure,1.8) and is_equal_approx(env.adjustment_saturation,.55),"réglages appliqués immédiatement")
    var archi: Node3D = world.city.architecture
    check(archi._niveau==0 and archi._detail==0.0 and is_equal_approx(archi._relief,1.2) and not env.ssao_enabled and not env.sdfgi_enabled,"qualité basse transmise aux façades")
    world.toggle_config_editor()
    world.config_editor.graphics_fields.qualite.value = 2
    world.config_editor._submit()
    check(archi._niveau==2 and archi._detail==1.0,"façades détaillées en qualité élevée")
    world.toggle_config_editor()
    world.config_editor.graphics_fields.actif.button_pressed = false
    world.config_editor._submit()
    var nus := true
    for noeud in rendu.recouverts:
        nus = nus and noeud.material_override==null
    for noeud in rendu.masques:
        nus = nus and noeud.visible
    # Un module d'architecture peut piloter lui-même la course du soleil.
    var soleil_rendu: bool = ResourceLoader.exists("res://soleil.gd") or world.sun.rotation_degrees.is_equal_approx(Vector3(-48,-34,0))
    check(nus and soleil_rendu and is_equal_approx(world.sun.light_energy,1.05) and env.sky.sky_material==world.sky_material and world.city.puddles[0].layers==1,"rendu désactivé : aspect d'origine retrouvé")
    world.toggle_config_editor()
    world.config_editor.graphics_fields.actif.button_pressed = true
    world.config_editor._submit()
    check(rendu.actif and is_equal_approx(world.sun.light_energy,plein) and world.city.puddles[0].layers==0,"rendu réactivé en cours de partie")
    print("BILAN RENDU ",passed," réussis / ",failed," échecs")
    quit(1 if failed>0 else 0)
